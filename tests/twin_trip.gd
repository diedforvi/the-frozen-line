extends "res://tests/ui_game.gd"
## Стенд клапанов. Вручную выставлены точка, покупки и полученные разрешения.
## С этого места проверяются действия в основном цикле, сверка и сохранение.
const T=preload("res://core/twin_head.gd")
const Mock=preload("res://tests/line_fixture.gd")
var graph:=false
var awards:=[]
var reloads:=0

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	graph=DisplayServer.get_name()!="headless"
	if graph:DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	go.call_deferred()

func _shot(key:String):
	if not graph:return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(folder+key+".jpg",.92)==OK,"снимок")
	screenshot_count+=1

func _line(row:Dictionary):
	if row.kind=="clear":
		check(not row.car in awards,"повторная премия")
		awards.append(row.car)

func _balance():
	var d:Dictionary=run.d
	for k in 6:
		var tally:float=d.processed[k]+d.bag[k]
		for store in d.stations+d.vehicles+[d.swift]+d.swift.get("wing",[]):
			tally+=store.stock[k]
			check(store.stock[k]>=.0,"неотрицательный остаток")
		check(absf(tally-d.production[k])<.0001,"сорт "+str(k))
	check(absf(S.weight(d.production)-d.mined)<.0001,"масса добычи")
	var water:float=d.sold
	for s in d.stations+d.vehicles:water+=s.water
	check(absf(d.melted-water)<.0001,"учёт воды")

func _fixture(i:int,k:int,shift:float,open:bool=true,side:float=1.):
	run.save_path="user://twin_%03d_%d.sav"%[i+1,k]
	scene.begin()
	awards.clear()
	var d:Dictionary=run.d
	d.clock=10.4
	if open:Mock.clearances(d)
	d.best=i+1
	d.tools=[0,1,2,3,4,5,6,7,8,9] if k==5 else [0,1]
	d.chapter.radio.clear()
	var v:=S.device(k,Vector3(8.15*side,.0,T.seam(i)+shift),1)
	v.vehicle=true
	d.vehicles.append(v)
	d.next_id+=1
	scene.logistics.layout_changed.emit()
	var player=scene.player
	player.warp(v.pos+Vector3.RIGHT*2.7,.0,-.08)
	scene.route.sync(v.pos,.15,true)
	scene.fleet.mount(k)
	player.yaw=-.0
	player.pitch=.078
	await frames(9)
	check(d.riding==k and scene.fleet.tandem.info.get("base",-1)==i,"зона № %03d"%(i+1))

func _press(on:bool):
	for key in ["primary","secondary"]:
		if on:Input.action_press(key)
		else:Input.action_release(key)

func _restore():
	_balance()
	var cursor:Dictionary=run.d.tandem.duplicate(true)
	var wallet:float=run.d.money
	var mined:float=run.d.mined
	check(scene.save_game() and scene.begin(true) and not run.from_backup,"основная копия")
	reloads+=1
	check(run.d.tandem==cursor and run.d.money==wallet and run.d.mined==mined,"тот же такт, деньги и лёд")
	_balance()

func _run():
	await _fixture(128,5,28.)
	var rig=scene.fleet.tandem
	check(rig.info.width==8.6 and not rig.info.inside,"дальний датчик")
	await _shot("twin_approach")
	Input.action_press("north")
	var pushed:=false
	for t in 180:
		if rig.info.get("inside",false):
			pushed=true
			break
		await frames(1)
	Input.action_release("north")
	check(pushed,"проезд в полосу")
	_press(true)
	await frames(3)
	_press(false)
	await frames(3)
	check(rig.runs==1 and run.d.tandem.get("step",-1)==1,"пуск двух ползунов")
	scene.open_menu("pause")
	var snapshot:Dictionary=run.d.tandem.duplicate()
	var mass:float=run.d.mined
	await frames(19)
	check(run.d.tandem==snapshot and run.d.mined==mass,"пауза между форсунками")
	_restore()
	await frames(16)
	check(run.d.tandem.get("step",-1)>=2,"второй срез после загрузки")
	await _shot("twin_open")
	await frames(58)
	check(run.d.tandem.is_empty() and not T.work(run.d,128) and awards.size()==2,"завершение двух вагонов")
	await _shot("twin_done")
	_restore()
	_press(true)
	await frames(6)
	_press(false)
	check(awards.size()==2,"завершённое не награждается снова")
	_balance()
	print("Пара № 129–130 · ",run.d.rail_kg," кг  ·  премии ",awards)

func _blocked():
	await _fixture(243,4,3.8,false)
	_press(true)
	await frames(6)
	_press(false)
	check(run.d.tandem.is_empty() and run.d.mined==0. and scene.fleet.tandem.info.live,"под током клапан не срабатывает")
	Mock.clearances(run.d)
	scene.route.release_head()
	var v:Dictionary=run.vehicle(4)
	v.active=false
	var ballast:float=run.room(v)
	v.stock[2]=ballast
	run.d.production[2]=ballast
	run.d.mined=ballast
	await frames(3)
	_press(true)
	await frames(5)
	_press(false)
	check(run.d.tandem.is_empty() and run.d.mined==ballast and scene.fleet.tandem.info.full,"без места не добывает")
	# Реально доступно только 9,5 кг, их нельзя отдать обеим головкам.
	v.stock[2]-=9.5
	run.d.production[2]-=9.5
	run.d.mined-=9.5
	await frames(4)
	_press(true)
	await frames(11)
	_press(false)
	check(run.d.rail_kg>9.44 and run.d.rail_kg<=9.5001 and run.room(v)>=0. and awards.is_empty(),"предел вместимости %.5f"%run.d.rail_kg)
	_restore()
	await frames(5)
	check(run.d.tandem.is_empty() and run.d.mined<=ballast+.00001,"не переполняет при загрузке")

func _reverse():
	await _fixture(346,4,3.45,true,-1.)
	var line=scene.fleet.tandem
	check(line.info.width==5.2 and T.period(run.d,4)==.31,"«Борей» без поздних инструментов")
	Input.action_press("south")
	_press(true)
	await frames(95)
	_press(false)
	Input.action_release("south")
	check(line.pairs==1 and awards.size()==2 and run.d.tandem.is_empty(),"задний ход, противоположный борт")
	_restore()

func _breakaway():
	await _fixture(396,5,29.)
	var line=scene.fleet.tandem
	Input.action_press("north")
	for t in 182:
		if line.info.get("distance",.0)<-4.3:break
		await frames(1)
	check(line.info.inside and absf(scene.fleet.speed)>line.info.limit and scene.prompt().contains("рукава"),"малый ход до пуска у выхода из зоны")
	await _shot("twin_speed")
	_press(true)
	await frames(56)
	_press(false)
	Input.action_release("north")
	check(line.runs==1 and run.d.tandem.is_empty() and line.pairs==0 and run.d.rail_kg>0. and T.work(run.d,396),"обрыв рукава, частичный срез")
	_restore()
	line=scene.fleet.tandem
	await frames(6)
	Input.action_press("south")
	for t in 202:
		if line.info.get("base",-1)==396 and line.info.inside:break
		await frames(1)
	_press(true)
	Input.action_release("south")
	await frames(6)
	_press(false)
	check(not run.d.tandem.is_empty(),"повторная попытка")
	scene.fleet.dismount()
	check(run.d.tandem.is_empty() and run.d.riding==-1,"вышли из кабины")
	_restore()

func go():
	Engine.max_fps=0
	folder="user://snaps/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	run.transaction.connect(_line)
	await _run()
	if not graph or "all" in OS.get_cmdline_user_args():
		await _blocked()
		await _reverse()
		await _breakaway()
	print("СКОБА   ",good," проверок   ",bad," ошибок  ·   ",reloads," загрузок  ·  ",screenshot_count," кадров")
	scene.queue_free()
	await frames(4)
	quit(1 if bad else 0)
