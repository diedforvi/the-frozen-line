extends "res://tests/tech_ride.gd"
## Кабина у реальной боковой рукоятки. Вид и ввод проходят через
## обычного персонажа. Луч, лёд, масса и рама работают из основной сцены.
var dir:=1
var target:Vector3

func _aim(point:Vector3,rate:=.037)->void:
	var p=game.player
	var delta:Vector3=(point-p.camera.global_position).normalized()
	var yaw:=wrapf(atan2(-delta.x,-delta.z)-p.yaw,-PI,PI)
	var pitch:float=asin(delta.y)-p.pitch
	var e:=InputEventMouseMotion.new()
	e.relative=Vector2(-yaw,-pitch).limit_length(rate)/(game.prefs.opts.sensitivity*.011)
	game._input(e)

func _watch(n:int,frame:=true)->void:
	for tick in n:
		if faults:return
		if frame:_aim(target)
		await _step()

func _show(label:String)->void:
	var hit:Dictionary=game.player.probe
	var action:String=hit.collider.get_meta("action","") if not hit.is_empty() else ""
	print(label," · ",fleet.comb.selector.info," · ",action," ",hit.get("position",Vector3.ZERO))
	_record(label,true)

func _prepare()->void:
	if "quiet" in flags and run.d.objective:_press("hint")
	dir=-1 if "backward" in flags else 1
	_ok(first in Rail.POSTS and first>=100,"номер пульта")
	target=Rail.plate(first,dir)
	if faults:return
	await _move(-first*C.STEP+8.2,.88,true)
	_show("01_arrival")
	await _watch(29)
	_show("02_aim")
	if faults:return
	if "abort" in flags:
		var before:float=run.d.mined
		_key("jump",true)
		_key("secondary",true)
		await _watch(84)
		_release()
		_ok(run.d.mined==before and run.d.rail_frame.is_empty(),"нажатие по льду не включает раму и крышу")
		await _watch(2)
	for cut in 6:
		var state:String=fleet.comb.selector.info.get("state","")
		if state=="ready":break
		if state in ["ice","blocked"]:
			_key("primary",true)
			await _watch(2)
			_key("primary",false)
		var prev:=state
		for t in 92:
			await _watch(1)
			prev=fleet.comb.selector.info.get("state","")
			if prev=="ready" or faults:break
			if fleet.cooldown<=.001 and t>40 and prev=="ice":break
		if faults:return
		print("Попытка ",cut," · ",state," → ",prev," · ",run.clear_fraction(first))
		if prev=="ready":break
	_show("03_ready")
	_ok(fleet.comb.selector.info.get("state","")=="ready","рычаг свободен и доступен")
	_ok(Rail.lever_at(game.player.probe,first)==dir,"смотрим на нужный рычаг")
	_ok(run.d.rail_kg==at_start.rail_kg and run.d.rail_frame.is_empty(),"до пуска рама не берёт лёд")
	_ok(not game.route.rails.launch_from_cab(game,first,dir),"одного попадания в прицел недостаточно")

func _engage()->void:
	if faults:return
	if "abort" in flags:
		_key("jump",true)
		_key("secondary",true)
		await _watch(25)
		_ok(fleet.comb.selector.info.get("progress",.0)>.0,"шток начал движение")
		var pos:Transform3D=fleet.vehicles[v.kind].model._pusher._pad.global_transform
		var clock:float=run.d.elapsed
		_press("map")
		for n in 55:await physics_frame
		_ok(pos==fleet.vehicles[v.kind].model._pusher._pad.global_transform and clock==run.d.elapsed,"пауза на половине хода")
		_press("map")
		await _watch(73)
		_ok(run.d.rail_frame.is_empty(),"кнопка, зажатая в меню, не приводит толкатель")
		_release()
		await _watch(28)
		_ok(run.d.rail_frame.is_empty() and run.d.rail_kg==at_start.rail_kg,"прерванное нажатие")
		await _reload("до пуска")
		await _watch(16)
		_ok(run.d.rail_frame.is_empty() and run.d.rail_kg==at_start.rail_kg,"после загрузки самопуска нет")
	_key("jump",true)
	_key("secondary",true)
	var touched_arm:=false
	for t in 96:
		if not run.d.rail_frame.is_empty() or faults:break
		await _watch(1)
		var progress:float=fleet.comb.selector.info.get("progress",.0)
		if progress>.3 and progress<.75:
			_ok(fleet.vehicles[v.kind].model._arm._spread<=.001,"резцы убраны с пути штока")
		if not touched_arm and progress>.8:
			touched_arm=true
			var arm=fleet.vehicles[v.kind].model._pusher
			var end:Vector3=Rail.tip(first,dir,game.route.rails.lever_pose(first,dir))
			_ok(arm and arm.visible and arm._pad.global_position.distance_to(end)<.003,"башмак на рукояти")
			_show("04_press")
	_release()
	_ok(touched_arm,"нажатие с реальным перемещением")
	if not _ok(not run.d.rail_frame.is_empty(),"рама запущена"):return
	launched=frames
	var lever:Dictionary=run.d.rail_frame
	_ok(lever.dir==dir and lever.base==first and lever.vehicle==v.kind,"состояние рамы")
	_ok(lever.mode==game.route.rails.cab_mode() and lever.mode!=Rail.PAIRED,"один доступный привод")
	_ok(run.d.riding==v.kind and v.kind in [4,5],"из кабины")
	outcome.drive=lever.mode
	_ok(not game.route.rails.launch_from_cab(game,first,-dir),"повторный пуск не снимает первое задание")
	outcome.started=frames/60.
	outcome.natural_progress=run.clear_fraction(first)
	_record("05_launch",true)

func _run()->void:
	await _prepare()
	await _engage()
	if faults:return
	var home:int=first+dir*Rail.reach(first,outcome.drive)
	var destination:float=-home*C.STEP
	var rebooted:=false
	var driving_back:=false
	var drive:="north" if dir>0 else "south"
	for t in 2600:
		if faults:return
		var moving:bool=not run.d.rail_frame.is_empty()
		var speed:float=fleet.speed
		var gap:float=(v.pos.z-destination)*dir
		var off:float=gap-speed*absf(speed)*dir/(2.*run.amount("pilot_brake"))
		if absf(speed)<.05 and absf(gap)<1.1 and not moving:break
		_key(drive,off>.58)
		if off<-.75 or driving_back:
			driving_back=off<-.75
			_key("south" if dir>0 else "north",driving_back)
		var p:Vector3=game.player.camera.global_position
		if moving and absf(run.d.rail_frame.pos-p.z)<15. and t<=126:
			_aim(Vector3(.0,4.14,run.d.rail_frame.pos))
		else:_aim(p+Vector3(-1.6,.37,-4.6*dir))
		await _step()
		if t in [40,111,200]:_record("06_drive_%03d"%t,true)
		if not rebooted and moving and t>126 and "mid" in flags:
			_record("07_pause",true)
			await _reload("в движении")
			rebooted=true
			_ok(not run.d.rail_frame.is_empty() and run.d.rail_frame.phase=="work","рама после загрузки в пути")
			_record("08_resume",true)
		if t>2450:_ok(false,"до конца рамы · "+str(run.d.rail_frame))
	outcome.frame_seconds=(frames-launched)/60.
	outcome.end_z=v.pos.z
	_ok(absf(v.pos.z-destination)<1.1,"на месте последнего реза")
	_ok(run.d.rail_frame.is_empty() and run.d.rail_kg>at_start.rail_kg,"магистраль закончила работу")
	_ok(run.d.comb_kg==at_start.comb_kg,"гребёнка не работала")
	_ok(best_slack>.0,"рукав не сорван")
	if "backward" in flags:
		for i in range(home,first+1):_ok(run.clear_fraction(i)>=1.,"обратная расчистка "+str(i+1))
