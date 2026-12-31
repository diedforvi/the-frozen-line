extends "res://tests/field_trip.gd"
## Ускоренный проезд двух маршрутов в настоящей сцене. --fixed-fps 30
## ограничивает размер кадра, а не физику. Секунды считаются по тактам.
## Включаем все действия на дистанции. Не выдаём денег, льда, опыта и пропусков.
const PLAN:=[
	[], [], ["bag","melt"], ["boots","tempo","hold"], ["width","power","bag"],
	["melt","tempo","yield","tank"], ["width","power","boots","bag","auto"],
	["tempo","bag","melt","tank","yield"], ["width","power","boots","tempo","melt","tank"],
	["width","power","bag","yield","melt"]]
# Для сравнения без вложений, умеренных расходов и продуманной специализации.
const MIXED:=[
	[],[],["bag","melt"],["tempo","hold"],["boots","bag"],["width","melt"],
	["auto","power","tank","jump"],["bag","tempo","melt"],["yield","width","power","boots","tank"],
	["tempo","bag","jump","melt","tank"]]
var tag:="direct"
var speed_scale:=1.
var tick_sec:=0.
var moved:=0
var cursor_z:=8.86
var aim_count:=0
var side_step:=0.
var amount_batch:=0.
var goal_cost:=0
var current_next:=1
var next_store:=[]
var tool_date:=[]
var costs:=0
var log_items:=[]
var total_time:=0.
var last_melt:=false
var route_result:=[]
var level_earned:=0.
var last_sale:=0.
var last_area:=0

func go() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>0: tag=args[0]
	goal=clampi(int(args[1]),1,9) if args.size()>1 else 9
	if args.size()>2: speed_scale=clampf(float(args[2]),.65,2.)
	graphical=false
	folder="user://expedition_"+tag+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.run.save_path="user://expedition_"+tag+".sav"
	if tag.ends_with("Chapter"):
		scene.menu_command("restart")
		if not scene.chapter.cinematic:
			printerr("Пропущен переезд при старте")
			quit(2)
			return
		scene.menu_command("skip")
	else:scene.begin(false)
	scene.set_process_input(false)
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	Engine.max_fps=60 if tag.ends_with("Wall") else 0
	print("Начало  ",tag,"  ",goal,"  ",Engine.physics_ticks_per_second,"  ",session.save_path)
	await _advance(135)
	for next in range(1,goal+1):
		if not failed.is_empty(): break
		await _step_to(next)
	_release()
	_save_log()
	if not failed.is_empty():
		printerr("НЕУДАЧА ",failed," ",_now()," target ",last_target)
	else: print("ГОТОВО ",tag," секунд по физике ",frames*tick_sec," из них в движении ",travel," по часам ",(Time.get_ticks_msec()-started)*.001)
	quit(0 if failed.is_empty() else 2)

func _save_log() -> void:
	var file:=FileAccess.open(folder+"route.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"profile":tag,"scale":speed_scale,"physics":Engine.physics_ticks_per_second, "version":Engine.get_version_info().string, "max_fps":Engine.max_fps, "time_scale":Engine.time_scale,"rows":route_result,
			"expedition":_now(),"error":failed,"log":log_items},"\t"))
	file.close()

func _space(z:float) -> float:
	var i:=C.index_at(z)
	var thick:=C.thickness(i)
	var dz:=z+20.*i
	if dz>7.5: thick=maxf(thick,C.thickness(maxi(0,i-1)))
	if dz< -7.5: thick=maxf(thick,C.thickness(mini(499,i+1)))
	return maxf(3.43,2.77+thick*1.34)

func _walk(point:Vector3) -> void:
	# При подходе к высокому борту отступаем вбок заранее.
	var start:=frames
	var before:float=session.d.elapsed
	var max_ticks:=280+ceili(point.distance_to(player.position)*16.)
	while failed.is_empty():
		var offset:Vector3=point-player.position
		offset.y=0.
		var gap:=offset.length()
		if gap<.37: break
		if frames-start>74 and player.speed<.15 and player.is_on_floor(): _press("jump")
		if frames-start>max_ticks:
			_fail("Заблокирован путь между %s и %s" % [player.position,point])
			return
		var waypoint:=offset
		if absf(offset.z)>1.5:
			var dir:=signf(offset.z)
			var ahead:float=minf(4.5,absf(offset.z))
			var lateral:float=maxf(_space(player.position.z),_space(player.position.z+dir*ahead))
			waypoint=Vector3(maxf(lateral,lerpf(player.position.x,point.x,ahead/absf(offset.z)))-player.position.x,0.,dir*ahead)
			if lateral>player.position.x+1.: waypoint.z*=.38
		var ready:=_pan(player.camera.global_position+waypoint.normalized()*3.5+Vector3.DOWN*.31)
		if ready:
			Input.action_press("north")
			if gap>2.65: Input.action_press("sprint")
			else: Input.action_release("sprint")
		else: _release()
		await _advance()
	_release()
	await _advance(10)
	travel+=session.d.elapsed-before

func _column() -> void:
	var tool:int=session.d.tool
	var scale:float=1.+(session.value("width")-1.)*.84
	var increments:float=[.52,1.05,1.38,1.19,1.71,1.57,2.03,2.40,4.13,4.71][tool]
	var rows:Array=[
		[.34,.83,1.32,1.81,2.30,2.79,3.28,3.74],
		[.42,1.08,1.74,2.40,3.06,3.72],
		[.52,1.34,2.16,2.98,3.80],
		[.63,1.70,2.77,3.84],
		[.69,2.09,3.56],[.74,2.31,3.66],
		[.96,3.02],[1.24,3.94],[2.30],[2.42]
	][tool]
	var i:=C.index_at(cursor_z)
	if C.thickness(i)>1.78 and tool>=3 and tool<=7: rows=rows.duplicate(); rows.append(4.73)
	if aim_count==0: targets.append(Vector3(2.,1.86,5.84))
	for j in range(rows.size()):
		var h:float=rows[(rows.size()-1-j) if aim_count%2 else j]
		targets.append(Vector3(1.95,h,cursor_z))
	aim_count+=1
	cursor_z-=increments*scale

func _manual(one:bool=false) -> void:
	var spins:=0
	while S.weight(session.d.bag)<session.value("bag")-.0005 and failed.is_empty():
		if targets.is_empty(): _column()
		if cursor_z<-9990.: _fail("Закончилось полотно");return
		var target:Vector3=targets.pop_front()
		var tx:float=_space(target.z)
		if session.d.hits>0 and (absf(target.z-player.position.z)>.91 or absf(player.position.x-tx)>.54):
			await _walk(Vector3(tx,0.,target.z-.27))
		if not failed.is_empty(): return
		await _aim(target)
		var ray:Dictionary=player.look_ray(C.TOOLS[session.d.tool][3])
		if ray.is_empty() or not ray.collider.has_meta("ice_id"):
			skipped+=1
			spins+=1
			await _advance(ceili(8.*speed_scale))
			if spins>160: _fail("Недоступен лёд на пути");return
			continue
		while player.miner.rest>0. and failed.is_empty(): await _advance()
		if not failed.is_empty(): return
		var think:int=[14,13,13,15,16,10,14,10,17,14][session.d.tool]
		if session.value("hold")>0.: think-=6
		await _advance(ceili(think*speed_scale))
		var total:int=session.d.hits
		_press("primary")
		clicks+=1
		while player.miner.windup>=0. and failed.is_empty(): await _advance()
		if session.d.hits>total:
			last_target=target
			if session.d.hits%31==0: await _advance(ceili(64.*speed_scale))
			if one:return
			spins=0
		else:
			spins+=1
			if spins>60: _fail("Нет попаданий");return

func _sales(need:int) -> void:
	var kg:=S.weight(session.d.bag)
	var product:float=0.
	for k in range(6): product+=session.d.bag[k]*C.PRICE[k]*session.value("yield")
	var distance:float=smelter.pos.distance_to(player.position)
	var move:bool=session.can_relocate() and distance>20. and smelter.bill<.001 and S.weight(smelter.stock)<.001
	if move:
		scene.open_menu("network",0)
		await _advance(ceili(268.*speed_scale))
		if not scene.logistics.relocate(0,player.position): _fail("Нет места для переноса");return
		moved+=1
		scene.close_menu()
		await _advance(22)
	var stop:Vector3=smelter.pos+Vector3(-1.78,.0,-1.89)
	await _walk(stop)
	if not failed.is_empty(): return
	await _aim(smelter.pos+Vector3.UP*1.01)
	await _advance(ceili(22.*speed_scale))
	if not failed.is_empty(): return
	if player.cross.is_empty() or player.cross.collider.get_meta("action","")!="works":
		_fail("Нет плавильни в прицеле %s  %s" % [player.position,player.cross]);return
	_press("interact")
	await _advance(13)
	if S.weight(session.d.bag)>.001 or scene.ui.page!="": _fail("Лёд не принят");return
	var before:float=session.d.elapsed
	var empty_first:bool=session.d.tool==0 or session.d.money+product+EPS>=need
	if session.can_relocate() and absf(cursor_z-smelter.pos.z)>17.: empty_first=true
	if empty_first:
		while S.weight(smelter.stock)>EPS and failed.is_empty():
			await _advance()
			if session.d.elapsed-before>20.: _fail("Плавильня остановилась")
		await _advance(ceili(19.*speed_scale))
		if smelter.bill>0.:
			_press("interact")
			await _advance(13)
		waited+=session.d.elapsed-before
	var residual:float=session.d.mined-session.d.sold-S.weight(smelter.stock)-smelter.water-S.weight(session.d.bag)
	if absf(residual)>.002 or session.d.manual!=session.d.mined: _fail("Нарушена масса");return
	var data:=_now()
	data["batch"]=kg
	data["last"]=last_target
	log_items.append(data)
	if session.d.trips%10==0:
		print("Рейс ",tag," ",session.d.trips,"  ",C.mass(session.d.sold),"  ",C.money(session.d.money),"  ",C.index_at(cursor_z)+1,"  ",roundi(frames*tick_sec)," c")
		_save_log()

func _step_to(next:int) -> void:
	var price:int=C.TOOLS[next][1]
	var plan:Array=PLAN[next].duplicate() if tag.begins_with("gear") else []
	if tag.begins_with("mixed"): plan=MIXED[next].duplicate()
	var paid:=0
	var before:=_now()
	var visits:=moved
	if next==1:
		for key in ["seconds","elapsed","frames"]: before[key]=0.
	targets.clear()
	if next>1: cursor_z=last_target.z-.66
	while session.d.money+EPS<price and failed.is_empty():
		if not plan.is_empty() and session.d.money>=session.upgrade_cost(plan[0]):
			var upgrade=plan.pop_front()
			var cost:int=session.upgrade_cost(upgrade)
			scene.open_menu("upgrades")
			await _advance(ceili(224.*speed_scale))
			if cost<0 or not session.improve(upgrade): _fail("Ошибка покупки "+upgrade);return
			paid+=cost
			scene.close_menu()
			continue
		await _manual()
		if not failed.is_empty(): break
		var need:=price if plan.is_empty() else mini(price,session.upgrade_cost(plan[0]))
		await _sales(need)
	if not failed.is_empty(): return
	_press("store")
	await _advance(ceili(194.*speed_scale))
	if scene.ui.page!="tools" or scene.ui.selected!=next: _fail("Ошибка витрины");return
	scene.ui._action("equip",next)
	await _advance(27)
	if session.d.tool!=next or scene.ui.page!="": _fail("Ошибка покупки");return
	var after:=_now()
	var row:={"name":C.TOOLS[next][0],"price":price,"extra":paid,"balance":session.d.money,"carry":before.money,"move_station":moved-visits,
			"wagon":C.index_at(last_target.z)+1,"id":next,"path":tag}
	for key in ["seconds","elapsed","frames","metres","clicks","hits","skipped","wait","travel","aiming","mined","sold","earned","trips"]:
		row[key]=after[key]-before[key]
	row["minutes"]=row.frames*tick_sec/60.
	row["per_min"]=row.earned/row.minutes
	route_result.append(row)
	print("Покупка %s %d ₽%d +%d %.1f/мин %.2f мин · %d рейсов, %d ударов, %.1f кг, вагон %d" % [tag,next,price,paid,row.per_min,row.minutes,row.trips,row.hits,row.sold,row.wagon])
	if not scene.save_game(): _fail("Ошибка записи");return
	var audit:=S.new()
	audit.save_path=session.save_path
	if not audit.load_save() or audit.d!=session.d: _fail("Данные партии изменились");return
	_save_log()
