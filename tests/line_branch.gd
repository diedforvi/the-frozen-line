extends "res://tests/ui_game.gd"
## Два варианта рубильника в одном и том же состоянии сцепки. Игровые
## команды, лёд и склады настоящие. Улики, техника и фаза — стенд.
const R=S.Chapter.RouteLine
const Keys=preload("res://tests/line_input.gd")
const Unload=preload("res://core/unload.gd")
var q
var args=OS.get_cmdline_user_args()
var graphic:=false
var masses:=[]
var run_id:=""

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	graphic=DisplayServer.get_name()!="headless"
	if graphic:DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	go.call_deferred()

func shot(file:String):
	if not graphic:return
	await frames(2)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(folder+file+".jpg",.92)==OK,"кадр")
	screenshot_count+=1

func _fixture(j:int):
	run_id="user://line_branch_%d.sav"%j
	run.save_path=run_id
	scene.begin()
	var d:Dictionary=run.d
	var v:Dictionary=d.chapter
	v.ribbon=true
	v.trace={6:true,20:true,52:true}
	v.receiver=1
	v.tape_mark=2
	for action_name in ["switch","phone","exchange"]:S.Chapter.finish(d,action_name,true)
	v.line.done=2
	for i in [109,126,179,202,235,249]:R.collect(d,i,true,true)
	R.flush(d)
	d.best=249
	d.money=9000000.
	check(run.equip(1) and run.improve("cargo") and run.improve("speed") and run.prototype("pilot"),"базовый проект")
	for part in ["pilot_brake","pilot_track","pilot_cruise","pilot_scan","pilot_lamp","pilot_roof","pilot_blade"]:check(run.invest(part),part)
	var v1:=S.device(4,Vector3(7.24,0.,-4700.+3.28),1)
	v1.vehicle=true
	d.vehicles.append(v1)
	d.next_id+=1
	scene.logistics.layout_changed.emit()
	var player=scene.player
	player.warp(v1.pos+Vector3.RIGHT*2.7,.0,-.08)
	scene.route.sync(v1.pos,.15,true)
	scene.fleet.mount(4)
	await frames(12)
	check(d.riding==4,"в кабине")
	d.chapter.radio.clear()

func _flip(j:int):
	Keys.press(scene,"dispatch")
	await frames()
	check(q.kind()=="chalk","осмотр сцепки")
	var money:float=run.d.money
	var mined:float=run.d.mined
	check(await Keys.one(self,scene)=="","номера вагонов")
	check(await Keys.one(self,scene)=="","сверка списков")
	check(q.kind()=="feed","рубильники")
	var old:int=q.state().posts.size()
	scene.menu_command("line_pick",j)
	scene.menu_command("line_next")
	check(q.kind()=="receipt" and q.state().first==j%2,"выбор")
	check(q.state().posts.size()==old+1 and q.state().posts[-1]==235,"один ответ")
	var at:int=q.state().posts.find(235)
	check(scene.save_game() and scene.begin(true),"загрузка сразу после выбора")
	check(q.kind()=="receipt" and q.state().side==j%2 and q.state().posts.find(235)==at,"фидер на месте")
	for step in 3:check(await Keys.one(self,scene)=="","дата и подключение")
	check(q.mode=="result" and q.state().side==j%2,"готова сводка")
	check(run.d.money==money and run.d.mined==mined,"нет выплат или добычи")
	scene.menu_command("line_route")
	check(q.mode=="route" and q.path.size()==250 and q.chosen==235,"перечень пропусков")
	scene.menu_command("line_group",-1)
	check(q.sheet==38,"лист назад")
	scene.menu_command("line_select",228)
	if j==0:await shot("gaps")
	scene.menu_command("line_mark")
	check(ui.page=="" and run.d.marker==228,"метка на выбранный вагон")

func _power(j:int):
	var d:Dictionary=run.d
	var a:Dictionary=d.chapter.line
	check(R.warm(d,235)==(j==1) and R.warm(d,252)==(j==1) and not R.warm(d,253),"границы обогрева")
	check((R.drop_at(d,scene.player.position)==235)==(j!=1),"приёмник по правильную сторону")
	var post=scene.route.services[235].junction
	check(post.feeds[0].visible==(j!=1) and post.feeds[1].visible==(j==1),"видны разные фонари")
	var v:Dictionary=run.vehicle(4)
	var dst:Dictionary=d.stations[0]
	var before:float=d.money
	# Рюкзак и кузов несут разные смеси. Удалённая точка обязана
	# оставить избыток владельцу и не брать груз из соседней машины.
	for i in 6:
		d.bag[i]=.45+i
		v.stock[i]=52.+i
	var total:=[]
	for i in 6:total.append(d.bag[i]+v.stock[i])
	var menu:=Unload.resolve(scene)
	check((menu.type=="yard")==(j!=1),"рабочая развилка")
	var moved:=0.
	if j!=1:
		Keys.press(scene,"transfer")
		moved=S.weight(dst.stock)
		for i in 6:check(absf(total[i]-v.stock[i]-d.bag[i]-dst.stock[i])<.000001,"сорт "+str(i))
		check(moved>0. and run.room(dst)<.001 and S.weight(v.stock)>0.,"неполная сдача из кузова")
		check(d.money==before,"разгрузка не продаёт непринятую воду")
		var store:Array=dst.stock.duplicate()
		Keys.press(scene,"transfer")
		check(dst.stock==store,"полный приёмник")
	var got:float=scene.fleet.work(v,235,true,false,-20.*235)
	check(got>0.,"реальная крышная выемка")
	masses.append(got)
	print("Сторона ",j,"   передано ",moved,"   снято ",got," кг   ",d.player)
	var year:int=a.posts.find(235)
	Keys.press(scene,"dispatch")
	scene.menu_command("line_other")
	check(q.state().side==2,"вторая линия")
	check(scene.save_game() and scene.begin(true) and not run.from_backup,"загрузка после второго включения")
	d=run.d
	a=d.chapter.line
	check(a.side==2 and a.first==j%2 and a.posts.find(235)==year and a.posts.count(235)==1,"первый выбор, год и число ответов после загрузки")
	check(R.warm(d,235) and R.drop_at(d,scene.player.position)==235,"два варианта вместе")
	for i in 6:
		var extra:float=got if i==run.ice_kind(235) else 0.
		check(absf(total[i]+extra-run.vehicle(4).stock[i]-d.bag[i]-d.stations[0].stock[i])<.0001,"после загрузки сорт "+str(i))
	scene.menu_command("line_route")
	scene.menu_command("line_select",228)
	scene.menu_command("line_finish")
	check(ui.page=="" and scene.fleet.pilot.active() and d.pilot.target==228 and d.pilot.clearing,"отправить «Проводника» с листа")
	scene.fleet.pilot.stop()

func go():
	Engine.max_fps=0
	folder="user://snaps/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	q=scene.dispatch
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	for j in 3:
		await _fixture(j)
		await _flip(j)
		_power(j)
		await frames()
	check(masses.size()==3 and masses[1]>masses[0]*1.09 and is_equal_approx(masses[0],masses[2]),"замер прогрева и поручения")
	print("ЗАРЕЧЬЕ    ",good," проверок   ",bad," ошибок  ·   ",masses)
	scene.queue_free()
	await frames(4)
	quit(1 if bad else 0)
