extends SceneTree
## «-- pine» только №066. Полный первый проход сохраняет каждое дело
## в середине, «-- resume» читает эти файлы в другом процессе.
## Входы и ракурсы подставлены. Камера, слои, удар, клавиши и меню игры настоящие.
const H=preload("res://core/halts.gd")
const S=preload("res://core/session.gd")
const Places=preload("res://station/stops/speech.gd")
const PROFILE:="user://halts_run/"
const PATHS:=[
	["chute","cart"],
	["plank","foot_b","bench"],
	["timetable","map","bus"],
	["winch","cradle","models"],
	["tins","board","feed"],
	["photos","tripod","panorama"],
	["ropes","linen","ribbon","vents"],
	["buoys","lens","ship"]]
var game
var halt
var player
var run
var folder:=""
var failures:=0
var checks:=0
var render:=false
var profile:=""
var args:PackedStringArray
var resume:=false
var control:=false
var count:=0

func _initialize()->void:
	args=OS.get_cmdline_user_args()
	render=DisplayServer.get_name()!="headless"
	if render:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	_go.call_deferred()

func expect(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		if failures<=14:push_error(what)
	return ok

func _go()->void:
	resume=args.has("resume")
	control=args.has("control")
	var name:="%dx%d"%[root.size.x,root.size.y] if render else "logic"
	profile=PROFILE+name+("_pine" if args.has("pine") else "_all")+"/"
	folder="res://.cache/halts_run/"+name+("/resume/" if resume else "/first/")
	for p in [folder,profile]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(p))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.quality=1
	game.prefs.opts.fullscreen=false
	game.prefs.opts.scale=1.
	game.configure()
	run.save_path=profile+"route.sav"
	expect(game.begin(false),"Начало")
	await step(4)
	for n in ([1] if args.has("pine") else [1,0,2,3,4,5,6,7]):
		if failures:break
		if resume:
			run.save_path=profile+"middle%d.sav"%n
			if not expect(game.begin(true),"Открыть промежуточный файл № %03d"%(H.SPOTS[n]+1)):break
		else:game.travel(H.SPOTS[n],-1,true)
		await step(4)
		_bind()
		if not expect(halt!=null and halt.zone==n and halt.yard!=null,"Двор %d"%n):break
		await visit(n)
		if failures:break
		print("Двор %d · целей %d · жителей %d · %d проверок"%( [n,halt.yard.props.size(),halt.residents.size(),checks] ))
	if failures==0 and not args.has("pine"):
		await opposite_order()
		_corruptions()
	if failures>0:await shot("failure")
	print("HALTS_RUN resume=",resume," profile=",name," checks=",checks," failures=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _bind()->void:
	halt=game.route.land.halt
	player=game.player

func step(n:int)->void:
	for i in n:await physics_frame
	await process_frame

func shot(label:String)->void:
	if not render:return
	await process_frame
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(folder+label+".png")==OK,"Кадр "+label)

func press(id:String)->void:
	var e:=InputEventAction.new()
	e.action=id
	e.pressed=true
	game._input(e)
	e.pressed=false
	game._input(e)

func _key(k:int)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=true
	game._input(e)
	e.pressed=false
	game._input(e)

func _pose(key:String)->bool:
	var npc:bool=halt.residents.has(key)
	var model=halt.residents[key].person if npc else null
	var body:Node3D=model.contact if npc else halt.yard.props[key]
	var center:Vector3=model.head.global_position if npc else body.global_position
	var space:=body.get_world_3d().direct_space_state
	var capsule:=PhysicsShapeQueryParameters3D.new()
	capsule.shape=player.get_child(0).shape
	capsule.collision_mask=3
	for h in [.0,-.17,.19,-.33]:
		var aim:Vector3=center+Vector3.UP*h
		for gap in [1.73,2.1,1.35,2.55,1.05,2.92]:
			for j in 24:
				var p:Vector3=center+Vector3.LEFT.rotated(Vector3.UP,j*PI/12.)*gap
				p.y=halt.global_position.y+.95
				var floor_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.DOWN*1.1,1))
				if floor_hit.is_empty() or floor_hit.position.y>.63 or floor_hit.normal.y<.85:continue
				p=floor_hit.position+Vector3.UP*.021
				capsule.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.891)
				if not space.intersect_shape(capsule,1).is_empty():continue
				var eye:=p+Vector3.UP*1.619
				var dir:=(aim-eye).normalized()
				var test:=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,eye+dir*3.39,11))
				if test.is_empty() or test.collider!=body:continue
				if key in ["chute","foot_b"] and test.position.distance_to(eye)>2.8:continue
				player.warp(p,atan2(-dir.x,-dir.z),asin(dir.y))
				player.update_cursor()
				return player.cross.get("collider")==body
	return false

func focus(key:String)->bool:
	if failures:return false
	if game.ui.page!="":game.close_menu()
	for trial in 3:
		if not _pose(key):continue
		await step(3)
		if player.cross.has("collider") and player.cross.collider.get_meta("point","")==key:
			return expect(game.prompt().contains(game.prefs.label("interact")),"Подпись "+key)
	return expect(false,"Нет прямого луча к %s · № %03d"%( [key,H.SPOTS[halt.zone]+1] ))

func _check_talk_card()->void:
	var card:Dictionary=game.route.local.card
	if game.ui.page!="dialogue" or card.is_empty():return
	for zoom in [1.,1.15,1.35]:
		var error:=preload("res://tests/talk_bounds.gd").check(game.ui,card,zoom)
		if not expect(error.is_empty(),error+" · "+card.name+" · "+card.body):return

func open(key:String,save_picture:=false)->void:
	if not await focus(key):return
	press("interact")
	await process_frame
	if not expect(game.ui.page=="dialogue" and game.route.local.object==key,"Доступ к "+key):return
	expect(game.route.local.card.get("halt",-1)==halt.zone,"Граница диалога "+key)
	_check_talk_card()
	if save_picture:await shot("%d_"%halt.zone+key+("_again" if halt.state.returned else ""))

func answer(code:String)->void:
	if failures:return
	var rows:Array=game.route.local.card.get("rows",[])
	var revision:int=halt.tasks.ticket
	var n:=-1
	for j in rows.size():
		if rows[j][1]==code:n=j
	if not expect(n>=0 and game.ui.page=="dialogue","Нет кнопки "+code+" у "+game.route.local.object+" · "+str(rows)):return
	count+=1
	if render and count%2==0:
		await process_frame
		var b:=[]
		for row in game.ui.buttons:
			if row[1]=="answer" and row[2]==code:b=row
		if not expect(not b.is_empty(),"Область нажатия "+code):return
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=b[0].get_center()
		e.pressed=true
		game._input(e)
		e.pressed=false
		game._input(e)
	else:_key(KEY_1+n)
	await process_frame
	expect(halt.tasks.ticket>revision or game.ui.page!="dialogue" or not game.route.local.card.has("halt"),"Нет ответа "+code)
	expect(not halt.reply(code,revision),"Повторный ответ "+code)
	_check_talk_card()

func _pause()->void:
	if failures:return
	var old:Dictionary=run.d.duplicate(true)
	var place:Vector3=player.position
	var npc=halt.residents[halt.residents.keys()[0]].person
	var joints:Transform3D=npc.head.global_transform
	Input.action_press("east")
	await step(12)
	Input.action_release("east")
	expect(run.d==old and place==player.position and npc.head.global_transform==joints,"Пауза останавливает движение, смену и экономику")

func _middle(n:int,tag:="middle")->void:
	if failures:return
	if game.ui.page!="":game.close_menu()
	run.save_path=profile+tag+"%d.sav"%n
	if not expect(game.save_game(),"Запись в середине дела"):return
	var before:Dictionary=halt.state.duplicate(true)
	var stock:Array=run.d.bag.duplicate()
	if not expect(game.begin(true) and not run.from_backup,"Чтение в середине дела"):return
	_bind()
	expect(before==halt.state and stock==run.d.bag,"Положение, смена, вещи, регуляторы после загрузки")
	await step(5)

func _chip(key:String)->void:
	if not await focus(key):return
	var s:Dictionary=halt.state
	var count_before:int=s.chips
	var kg:float=halt.next_mass()
	var stock:Array=run.d.bag.duplicate()
	var mined:float=run.d.mined
	var progress:Dictionary=run.d.progress.duplicate()
	var kind:int=run.ice_kind(H.SPOTS[halt.zone])
	press("primary")
	await step(40)
	if kg>.0:stock[kind]+=kg
	expect(s.chips==count_before+int(kg>.0),"Очередной скол "+key)
	expect(run.d.bag==stock and is_equal_approx(run.d.mined,mined+kg) and run.d.progress==progress,"Учёт массы и разделение с поездом "+key)

func visit(n:int)->void:
	var s:Dictionary=halt.state
	if not expect(halt.residents.size()==H.ROSTER[n].size() and halt.yard.props.size()==H.DEVICES[n].size(),"Размер состава"):return
	var before:float=run.d.money
	var proofs:Dictionary=run.d.chapter.line.duplicate(true)
	if not resume:
		if control:expect(H.SPOTS[n]==-1,"Намеренная ошибка для проверки стенда")
		if n==0 or n==1:
			var key:="chute" if n==0 else "foot_b"
			await open(key)
			await _pause()
			await answer("leave")
			if not await focus(key):return
			var stock:Array=run.d.bag.duplicate()
			run.d.bag[0]+=run.value("bag")-S.weight(stock)-.001
			press("primary")
			await step(31)
			expect(s.chips==0,"Без места в сумке скола нет")
			run.d.bag=stock
			await _chip(key)
		if n==2:
			await open("bus",true)
			await answer("send_bus")
			expect(not s.done and s.help==0 and s.misses==1,"Первая ошибка без решения")
			await answer("turn_bus")
		if n==3:
			await open("winch",true)
			await answer("down")
		if n==4:
			await open("tins",true)
			await answer("left_tin")
			await answer("old")
			await answer("right_tin")
			await answer("new")
			await open("feed",true)
			await answer("flip1")
		if n==5:
			await open("photos",true)
			await answer("align")
			await answer("ccw")
		if n==6:
			await open("vents",true)
			await answer("vent1")
			await answer("test")
		if n==7:
			await open("lens",true)
			await answer("beam1")
			await answer("shine")
		if failures:return
		await _middle(n)
		s=halt.state
	if failures:return
	expect(not s.done and s.help==0,"Середина без решения и помощи")
	var memo:=H.journal(run.d,n)
	expect(not memo.is_empty() and memo!=H.FIRST[n] and memo!=H.ANSWER[n],"Запись о сделанном без ответа "+str(n))
	if n==4:expect(memo.contains("2 из 3"),"Записано число горящих ламп")
	match n:
		0:await _chip("chute")
		1:
			await _chip("foot_b")
			await _chip("foot_b")
			await open("plank",true)
			await answer("lay")
			await open("foot_b",true)
			await answer("wedge")
		2:
			await open("bus",true)
			await answer("send_bus")
		3:
			await open("cradle",true)
			await answer("down")
			await answer("snap")
			await answer("focus")
			await answer("snap")
		4:
			expect(s.heft==3 and s.lunch,"Обед после загрузки")
			await open("feed",true)
			await answer("flip2")
		5:
			await open("photos",true)
			await answer("ccw")
			await answer("plus")
			await answer("align")
			await shot("aligned")
			await open("tripod",true)
			await answer("left_leg")
			await answer("right_leg")
		6:
			await open("vents",true)
			await answer("vent0")
			await answer("vent1")
			await answer("test")
		7:
			await open("lens",true)
			for i in 3:await answer("beam2")
			await answer("shine")
	if failures:return
	expect(s.done and s.help==0,"Решение без разговора и подсказки у "+H.NAMES[n])
	expect(not s.returned,"Решение не подменяет возвращение")
	expect(run.d.money==before and proofs==run.d.chapter.line,"Местное дело не выдаёт денег или сюжетных улик")
	await shot("%d_result"%n)
	if game.ui.page!="":game.close_menu()
	if n==0 or n==1:await _chip("chute" if n==0 else "foot_b")
	if n==0:await _parcel()
	if n==7:
		await open("arkady",true)
		await answer("frame")
		expect(s.framed,"Снимок у смотрителя")
		await shot("frame")
	for key in H.ROSTER[n]:
		await open(key,key==H.ROSTER[n][0])
		if failures:return
		if not Places.question(key,s,run.d).is_empty():
			await answer("story")
			await answer("back")
		await answer("leave")
	if failures:return
	# Уезжаем за границу подгрузки. По дороге на соседнюю станцию
	# жизнь в этом дворе должна остановиться, старое дерево освобождается.
	var old:WeakRef=weakref(halt)
	var paid:float=run.d.money
	var cargo:Array=run.d.bag.duplicate()
	game.travel(35 if n!=1 else 0,-1,true)
	await step(5)
	expect(old.get_ref()==null,"Прежний двор выгружен")
	game.travel(H.SPOTS[n],-1,true)
	await step(4)
	_bind()
	for key in H.DEVICES[n]+H.ROSTER[n]:
		await open(key,key==H.ROSTER[n][0] or key in ["panorama","ship","raya"])
		await answer("leave")
		if failures:return
	expect(halt.state.returned and halt.state.done,"Возврат замечен")
	expect(run.d.money==paid and run.d.bag==cargo,"При возвращении нет новых начислений")
	run.save_path=profile+"done%d.sav"%n
	expect(game.save_game() and game.begin(true),"Запуск после возвращения")
	_bind()
	expect(halt.state.returned and halt.state.done and run.d.money==paid and run.d.bag==cargo,"Результат сохранён")
	await step(4)

func _parcel()->void:
	var job:={"id":run.d.next_id,"cash":90,"pos":Vector3(5.,.04,-18.)}
	run.d.next_id+=1
	S.Post.address(run.d,job)
	run.d.events.append(job)
	await step(3)
	await open("cart",true)
	await answer("mail_%d"%job.id)
	expect(S.Post.letter(run.d,job.id)==job and not game.events.has(job.id),"Посылка вынута из мира один раз")
	await answer("post_open")
	if game.ui.page!="":game.close_menu()
	expect(not S.Post.resolve(run,job.id,"open") and H.envelope(run.d)<0,"Повторная выплата исключена")

func opposite_order()->void:
	run.save_path=profile+"first_lake.sav"
	game.begin(false)
	game.travel(499,-1,true)
	await step(5)
	_bind()
	await open("ship")
	await answer("leave")
	await open("buoys")
	_key(KEY_ENTER)
	await step(2)
	expect(game.ui.page=="" and halt.state.help==0,"Ввод на табличке не открывает наводку")
	await open("arkady")
	expect(not str(game.route.local.card.rows).contains("frame"),"Пока нет снимка")
	expect(not halt.reply("solution",halt.tasks.ticket),"Ответ до наводки не открывается")
	await answer("tip")
	expect(halt.state.help==1,"Наводка по запросу")
	await answer("solution")
	expect(halt.state.help==2,"Ответ только вторым запросом")
	await answer("leave")
	await open("lens")
	await answer("beam1")
	await answer("beam2")
	expect(game.ui.choice==2,"Фокус остался на выбранном колесе")
	for i in 2:
		_key(KEY_ENTER)
		await process_frame
	expect(halt.state.beams==H.MARKS,"Ввод вращает выбранное колесо")
	await answer("shine")
	await answer("leave")
	expect(halt.state.done and not halt.state.framed,"Маяк работает и без снимка")
	await _middle(7,"early")
	if failures:return
	game.travel(193,-1,true)
	await step(5)
	_bind()
	await open("grisha")
	expect(game.route.local.card.body.contains("Аркадия"),"Наблюдение с озера учтено")
	await answer("leave")
	await open("cradle")
	for code in ["down","down","focus","snap","leave"]:await answer(code)
	expect(halt.state.done and halt.state.help==0,"Фотография после маяка")
	game.travel(499,-1,true)
	await step(5)
	_bind()
	await open("arkady")
	await answer("frame")
	await answer("leave")
	expect(halt.state.done and halt.state.framed,"Снимок после маяка")
	await open("arkady")
	expect(not halt.reply("frame",halt.tasks.ticket),"Снимок нельзя вручить дважды")
	await answer("leave")
	await _middle(7,"later")
	game.travel(235,-1,true)
	await step(5)
	_bind()
	await open("marat")
	await answer("tip")
	expect(halt.state.get("lunch_help",0)==1 and halt.state.help==0,"Марат не даёт наводку на работу Аси")
	var clue:String=game.route.local.card.body
	await answer("leave")
	await open("feed")
	for code in ["flip1","flip2","leave"]:await answer(code)
	await open("marat")
	await answer("tip")
	expect(game.route.local.card.body==clue,"Подсказка остаётся после включения света")
	await answer("leave")
	await open("tins")
	await answer("tip")
	expect(halt.state.get("lunch_help",0)==1 and halt.state.help==0,"Отдельная наводка после включения света")
	await answer("solution")
	await answer("back")
	await answer("leave")
	await _middle(4,"later")
	expect(halt.state.get("lunch_help",0)==2 and halt.state.done and not halt.state.lunch,"Подсказка не подменяет второе дело")
	await open("tins")
	await answer("new")
	await answer("leave")
	expect(halt.state.lunch and halt.state.help==0 and run.d.halts[7].framed,"Оба дела и снимок остались")
	await open("marat")
	expect(not halt.reply("tip",halt.tasks.ticket),"Марат больше не предлагает наводку")
	await answer("leave")

func _corruptions()->void:
	var saved:Dictionary=run.d.halts.duplicate(true)
	expect(H.valid(saved),"Формат корректен")
	for invalid in [{8:{}},{0:{"done":true}},{7:{"beams":[1,2,3,4]}}]:
		expect(not H.valid(invalid),"Лишняя станция или неполный объект")
	saved[7].beams[0]=6
	expect(not H.valid(saved),"Недопустимый регулятор")
	saved[7].beams[0]=0
	saved[7].time=NAN
	expect(not H.valid(saved),"Время нечисловое")
