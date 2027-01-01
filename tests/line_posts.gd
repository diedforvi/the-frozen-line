extends "res://tests/ui_game.gd"
## Стенд контактов. Настоящие лучи из глаз, точки механизма и выемка
## реальны. Положение для сравнения и размер тестового реза заданы.
const R=S.Chapter.RouteLine
const Keys=preload("res://tests/line_input.gd")
var args:=OS.get_cmdline_user_args()
var visual:bool
var pl
var results:=[]
var acquired:=0.
var storage:Dictionary
var shots:=["frozen110","open110","ice_edge","coupling","dispatch","tower","autumn","after","phone","source"]

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	visual=DisplayServer.get_name()!="headless"
	if visual:DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	go.call_deferred()

func _setup():
	Engine.max_fps=0
	folder="user://snaps/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	run.save_path="user://line_posts.sav"
	scene.prefs.save_path="user://posts.cfg"
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	scene.begin()
	pl=scene.player
	run.d.clock=10.4
	run.d.sky_timer=3600.
	storage=S.device(1,Vector3(10.,0.,5.),run.d.next_id)
	run.d.next_id+=1
	run.d.stations.append(storage)

func image(name:String):
	if not visual or name not in shots and "all" not in args:return
	await frames(2)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(folder+name+".jpg",.91)==OK,"снимок "+name)
	screenshot_count+=1

func view(position:Vector3,target:Vector3,wait:=6):
	var delta:=target-position-Vector3.UP*1.619
	pl.warp(position,atan2(-delta.x,-delta.z),atan2(delta.y,Vector2(delta.x,delta.z).length()))
	scene.route.sync(position,.16,true)
	await frames(wait)
	pl.update_cursor()

func cut(i:int,p:Vector3,r:Vector3,source:String)->float:
	var amount:float=scene.route.mine(i,p,r,1e6,source)
	storage.stock[run.ice_kind(i)]+=amount
	acquired+=amount
	return amount

func test_unit(i:int)->void:
	var target:=R.at(i)
	var d:Dictionary=run.d
	var src:=Vector3(5.96,.045,target.z+1.04)
	await view(src,target)
	var field=scene.route.fields[i]
	var raw:float=field.total_kg()
	var front:Vector3=R.obstruction(i,field)
	var unit=scene.route.services[i].junction
	check(not d.chapter.line.pieces.has(i) and front!=Vector3.ZERO,"на старте прибор подо льдом %d"%(i+1))
	check(unit.body.collision_layer==0,"нет луча сквозь лёд")
	if i==109:await image("frozen110")
	cut(i,Vector3(1.7,1.73,-20.*i-3.1),Vector3(1.62,1.12,1.12),"player")
	check(not d.chapter.line.pieces.has(i),"дальний удар не вскрывает прибор")
	var amount:=cut(i,target+Vector3.RIGHT*1.24,Vector3(3.21,.94,.87),"player")
	field.flush_mesh()
	await view(Vector3(3.54,.02,target.z),target,16)
	var action:String=pl.cross.get("collider").get_meta("action","") if pl.cross.has("collider") else ""
	if i==109:await image("open110")
	if i==235:await image("dispatch")
	if i==249:await image("coupling")
	if i==343:await image("phone")
	if i==257:await image("source")
	var status:bool=d.chapter.line.pieces.has(i)
	var gear:bool=action=="line_post"
	print("%03d   первичный лёд %s   снято %.1f кг   подо льдом %s   %s   %s"%[i+1,front,amount,R.obstruction(i,field)!=Vector3.ZERO,action,scene.prompt()])
	check(status and gear and amount>0. and unit.body.collision_layer==8,"физическая крышка доступна № %d"%(i+1))
	if gear:
		Keys.press(scene,"interact")
		check(ui.page=="line","вход в связь")
		check(scene.dispatch.mode=="sample" and d.chapter.line.sample==i,"можно осмотреть раньше срока")
		check(R.step(d)==0 and not d.chapter.panel,"без обхода событий")
		await image("found%03d"%(i+1))
		scene.menu_command("line_close")
		await frames()
	check(field.remaining_kg()>0 and raw>field.remaining_kg(),"не требуется весь вагон")
	results.append([i,raw,amount,status,gear])

func check_boundary()->void:
	var i:=6
	var p:=Vector3(5.98,.02,-20.*i-3.)
	var t:=Vector3(3.7,1.71,-20.*i-7.63)
	await view(p,t)
	var active=scene.route.fields[i]
	var s1:=cut(i,Vector3(0,2.,-20.*i),Vector3.ONE*28.,"bot")
	active.flush_mesh()
	await frames(16)
	var left:float=active.remaining_kg()
	check(s1>0. and left>0. and R.waiting(run.d,i),"дождаться проверки связи")
	await image("ice_edge")
	check(scene.route.services[i].junction.flag.visible,"у границы есть флажок")
	var money:float=run.d.money
	var mined:float=run.d.mined
	check(cut(i,t,Vector3.ONE*28.,"player")==0.,"удар в живую полосу")
	check(scene.save_game() and scene.begin(true) and not run.from_backup,"загрузка границы")
	pl=scene.player
	storage=run.station(storage.id)
	await frames(12)
	check(s1+left>0. and R.waiting(run.d,i),"ожидание после загрузки")
	check(absf(S.weight(storage.stock)-acquired)<.01 and run.d.money==money and run.d.mined==mined,"груз после возврата")
	check(run.d.chapter.line.pieces.size()==R.OBJECTS.size(),"собранные детали")
	scene.dispatch.open("archive")
	scene.menu_command("line_sample",461)
	await frames()
	check(scene.dispatch.mode=="sample" and run.d.chapter.line.sample==461,"снимок до осмотра почтового")
	check(scene.save_game() and scene.begin(true) and not run.from_backup,"перезапуск при осмотре находки")
	pl=scene.player
	storage=run.station(storage.id)
	check(scene.dispatch.mode=="sample" and run.d.chapter.line.sample==461 and R.step(run.d)==0,"вернулись к находке")
	scene.menu_command("line_sample",263)
	check(run.d.chapter.line.sample==461,"защита адресации")
	for j in R.OBJECTS:
		scene.menu_command("line_sample",j)
		check(run.d.chapter.line.sample==j,"перечитать найденное "+str(j))
	scene.menu_command("line_close")
	check(absf(S.weight(storage.stock)-acquired)<.01 and run.d.money==money and run.d.mined==mined,"после просмотра нет повторной добычи")
	run.d.chapter.ribbon=true
	S.Chapter.finish(run.d,"switch",true)
	await frames()
	check(not scene.route.services[i].junction.leads.visible,"кабель снят")
	check(is_equal_approx(left,scene.route.fields[i].remaining_kg()),"отвод кабеля не срезает лёд")
	check(money==run.d.money,"за допуск выплат нет")
	await image("after")
	check(cut(i,t,Vector3.ONE*28.,"bot")>0. and run.d.cleared==1,"срез после проверки")
	var paid:float=run.d.money
	check(cut(i,t,Vector3.ONE*28.,"bot")==0. and run.d.money==paid,"нет повторной выплаты")

func go()->void:
	_setup()
	await frames()
	for i in R.OBJECTS:await test_unit(i)
	await check_boundary()
	print("ПРИБОРЫ   ",good," проверок   ",bad," ошибок  ·   ",screenshot_count," кадров   ·   ",acquired," кг")
	scene.queue_free()
	await frames(4)
	quit(1 if bad else 0)
