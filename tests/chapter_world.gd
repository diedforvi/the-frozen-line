extends "res://tests/ui_game.gd"
## Визуальный стенд с заранее открытым салоном. Реальные лучи из глаз
## персонажа. Переходы по сюжету и накопление проверяются отдельно.
const Ch=preload("res://core/chapter.gd")
const Phone=preload("res://story/telephone.gd")
var pl

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()!="headless":DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	go.call_deferred()

func point(p:Vector3,q:Vector3,tag:String)->void:
	var v:Vector3=q-p-Vector3.UP*1.619
	pl.warp(p,atan2(-v.x,-v.z),atan2(v.y,Vector2(v.x,v.z).length()))
	scene.route.sync(p,.15,true)
	await frames(17)
	pl.update_cursor()
	print(tag,"   ",pl.position,"   ",scene.prompt(),"   ",pl.cross.get("position",Vector3.ZERO))
	if DisplayServer.get_name()!="headless":await snap(tag)

func go()->void:
	var args:=OS.get_cmdline_user_args()
	folder="res://.cache/contact140/views/"+("field" if args.is_empty() else args[0].validate_filename())+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	run.save_path="user://chapter_world.sav"
	scene.begin()
	pl=scene.player
	var v:Dictionary=run.d.chapter
	var p:=Vector3(3.55,.04,5.876)
	await frames(30)
	if DisplayServer.get_name()!="headless":await snap("start")
	await point(Vector3(6.6,.02,8.26),Vector3(13.45,1.58,18.05),"rescue")
	await point(Vector3(10.24,.04,15.34),Vector3(12.97,1.27,16.371),"shifts")
	check("обход" in scene.prompt() and pl.hands.inspect_item,"план обхода виден")
	await point(p,Vector3(1.7,2.,5.8),"paper")
	check(not v.ribbon,"лента в начале")
	for i in [0,6,20,31,65,99]:
		scene.route.mine(i,Vector3(0,2.,-20*i),Vector3.ONE*22.,1.e6,"bot")
		run.car_data(i).open=true
		scene.route.refresh_car(i)
	check(v.ribbon and v.helped and not v.panel,"лента и дежурный свет после работы машин")
	await point(Vector3(.07,.96,5.82),Vector3(-1.3,2.273,4.52),"meter")
	Ch.finish(run.d,"switch",false)
	scene.route.refresh_car(0)
	await point(Vector3(.07,.96,5.82),Vector3(-1.3,2.273,4.52),"meter_done")
	var center:=Vector3(0,0,-620)
	await point(center+Vector3(.1,.956,5.92),center+Phone.NEAR,"near")
	check(pl.cross.get("collider")!=null and pl.cross.collider.get_meta("action","")=="handset" and pl.cross.collider.get_meta("device_id")==0,"местный доступен")
	check(pl.hands.inspect_item and pl.hands._carry_low>.89,"обзор местного аппарата")
	scene.interact()
	check(v.near and not v.answer,"местный не завершает дело")
	await point(center+Vector3(.04,.97,5.08),center+Vector3(0.,2.05,-6.99),"dining")
	await point(center+Vector3(.09,.97,-4.06),center+Phone.FAR,"tables")
	for id in [0,1,3,7,9]:
		if not id in run.d.tools:run.d.tools.append(id)
		run.d.tool=id
		pl.hands.equip(id,true)
		await point(center+Vector3(.06,.97,-5.91),center+Phone.FAR,"far"+str(id))
		check(pl.hands.inspect_item and pl.hands._carry_low>.89,"обзор дальней линии "+str(id))
	check(pl.cross.get("collider")!=null and pl.cross.collider.get_meta("action","")=="handset" and pl.cross.collider.get_meta("device_id")==1,"дальний доступен")
	await point(center+Vector3(.09,.97,-5.95),center+scene.route.cars[31].L.latch(4),"secret")
	check(pl.cross.get("collider")!=null and pl.cross.collider.get_meta("action","")=="secret","рычаг доступен")
	Ch.finish(run.d,"phone",false)
	var post:=Vector3(.0,.0,-1980.)
	var service=scene.route
	await point(post+Vector3(.0,.97,5.91),post+Vector3(-1.,2.44,5.85),"office")
	for j in 2:
		await point(post+Vector3(.11,.97,5.91),service.services[99].clue.jack_point(j),"socket%d"%j)
		check(pl.cross.get("collider")!=null and pl.cross.collider.get_meta("action","")=="patch_jack" and pl.cross.collider.get_meta("device_id")==j,"доступна розетка %d"%j)
	await point(Vector3(5.15,.09,-9986.28),Vector3(3.26,1.58,-9987.65),"stop")
	print("Проверок ",good," ошибок ",bad)
	scene.queue_free()
	await frames(6)
	quit(0 if bad==0 else 1)
