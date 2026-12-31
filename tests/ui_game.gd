extends SceneTree
# Маршрут через отрисованные кнопки в логических координатах окна.
# Никаких внешних команд ввода и записи в основной профиль.
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
var scene
var ui
var run
var good:=0
var bad:=0
var folder:=""
var screenshot_count:=0
var clicks:=0
var pages:={}
var path:=""
var new_ui:=false

func _initialize():
	if DisplayServer.get_name()=="headless":
		printerr("Требуется графический рендерер")
		quit(2)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	root.mouse_passthrough=true
	call_deferred("go")

func check(v:bool,what:String):
	if v: good+=1
	else:
		printerr("НЕВЕРНО  ",what,"  ",ui.page)
		bad+=1

func frames(n:int=3):
	for k in n: await process_frame

func snap(title:String,wait_frames:int=4):
	await frames(wait_frames)
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	check(pic.save_png(folder+title+".png")==OK,"снимок")
	screenshot_count+=1
	var area:=Rect2(Vector2.ZERO,ui.size)
	for b in ui.buttons:
		check(area.encloses(b[0]),"кнопка за краем "+str(b[1])+str(b[0]))
	pages[ui.page]=true
	if title in ["game","tools","upgrades","map","settings","vehicle"] or title.begins_with("tech_"): print(title," ",pic.get_size()," ",ui.size," ",ui.buttons.size()," кнопок")

func _key(k:int):
	var e:=InputEventKey.new()
	e.physical_keycode=k as Key
	e.keycode=k as Key
	e.pressed=true
	scene._input(e)
	e.pressed=false
	scene._input(e)

func _mouse(p:Vector2,id:int=1,pressed:bool=true):
	var e:=InputEventMouseButton.new()
	e.button_index=id as MouseButton
	e.pressed=pressed
	e.position=p
	scene._input(e)

func _click(p:Vector2):
	_mouse(p)
	_mouse(p,1,false)
	clicks+=1

func _has(action:String,arg=null):
	for b in ui.buttons:
		if b[1]==action and (arg==null or arg==b[2]): return b
	return []

func action(action_name:String,arg=null):
	await frames()
	var b=_has(action_name,arg)
	# Дальние направления открываются из списка в заголовке схемы.
	if b.is_empty() and ui.page=="upgrades" and action_name in ["branch","group"] and not ui.directory:
		var list_button=_has("directory")
		if not list_button.is_empty():
			_click(list_button[0].get_center())
			await frames(2)
			b=_has(action_name,arg)
	check(not b.is_empty(),"пропущено "+action_name+" "+str(arg))
	if not b.is_empty():
		_click(b[0].get_center())
	await frames(2)

func _transfer(kg:float):
	# Пополнение через тестовую партию воды. В основной профиль не попадает.
	var s:Dictionary=run.d.stations[0]
	s.water+=kg
	s.bill+=kg*1.
	run.sell(s,true)

func go():
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	path="user://ui_test_%d.sav" % root.size.y
	run.save_path=path
	scene.prefs.save_path="user://ui_test_%d.cfg" % root.size.y
	scene.prefs.defaults()
	folder="res://.cache/view%d/"%root.size.y
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	ui.file_found=false
	ui.resume={}
	await snap("title",28)
	await action("new")
	if ui.page=="confirm": await action("restart")
	check(scene.playing and scene.chapter.cinematic and ui.page=="episode","вступление")
	if scene.chapter.cinematic:await action("skip")
	check(scene.playing and ui.page=="","новая игра")
	await snap("game",27)
	_mouse(Vector2.ZERO,1)
	_mouse(Vector2.ZERO,1,false)
	await create_timer(.29).timeout
	await snap("hit",2)
	_key(KEY_B)
	await snap("tools",12)
	check(ui.selected==1 and run.d.money==0.,"скребок по умолчанию")
	check(_has("equip").is_empty(),"заблокированная кнопка")
	var start_time:float=run.d.elapsed
	_click(Vector2(ui.lx+1000,ui.ly+599))
	_key(KEY_ENTER)
	await frames()
	check(ui.page=="tools" and run.d.tools==[0],"ни нажатие, ни Enter не дают бесплатную покупку")
	_mouse(Vector2.ZERO,MOUSE_BUTTON_WHEEL_DOWN)
	check(ui.selected==2,"прокрутка")
	_key(KEY_LEFT)
	check(ui.selected==1,"стрелки")
	_key(KEY_0)
	check(ui.selected==9,"цифры")
	await snap("rotor")
	await action("select",6)
	await action("sample")
	check(ui.ice_sample==1 and ui.selected==6,"смена образца")
	_mouse(ui.hero.get_center())
	var drag:=InputEventMouseMotion.new()
	drag.relative=Vector2(120.,40.)
	scene._input(drag)
	_mouse(ui.hero.get_center(),1,false)
	check(ui.preview.manual and ui.preview.turn>0.,"вращение")
	await action("restore_view")
	await action("select",1)
	_transfer(C.TOOLS[1][1])
	await snap("enough")
	await action("equip",1)
	check(run.d.money==0. and run.d.tool==1 and ui.page=="","покупка")
	check(run.d.elapsed>=start_time and run.d.elapsed-start_time<.33,"ход часов в магазине")
	_key(KEY_B)
	await action("select",1)
	await snap("equipped")
	check(_has("equip").is_empty(),"уже экипировано")
	await action("select",0)
	await snap("owned")
	await action("equip",0)
	check(run.d.tool==0,"экипировка")
	_key(KEY_B)
	await action("tab","upgrades")
	_transfer(180.)
	await action("tech_node","swift")
	await snap("tech_locked")
	await action("tech_node","bag")
	check(ui.picked=="bag","переход к условию")
	await action("level","bag")
	check(run.d.levels.bag==1,"уровень рюкзака")
	_transfer(40.)
	await action("tech_node","swift")
	await snap("upgrades")
	await action("tech_node","boots")
	await action("level","boots")
	await action("tech_node","swift")
	check(_has("buy_kit").is_empty(),"доступно по условиям, но нет денег")
	_transfer(2400.)
	await frames(8)
	await snap("tech_available")
	await action("buy_kit","swift")
	check(run.d.mods.has("swift"),"покупка проекта")
	await snap("tech_installed")
	await action("swift_toggle")
	check(not run.d.swift.active,"остановка дрона")
	for k in range(1,4):
		await action("group",k)
		if k==1: await action("tech_node","geyser")
		if k==2: await action("tech_node","relay")
		await snap("branch"+str(k))
	await action("tab","vehicles")
	await action("select",5)
	await snap("vehicle")
	await action("tab","factory")
	await action("select",5)
	await snap("factory")
	await action("tab","network")
	await snap("network")
	await action("swift_destination",0)
	check(run.d.swift.chosen==0,"выбран приёмник")
	await action("tab","pack")
	await snap("pack")
	for k in [1,2]:
		await action("group",k)
		await snap("bag"+str(k))
	await action("tab","map")
	await snap("map")
	await action("zone",7)
	await action("map_aim",499)
	check(_has("move",499).is_empty(),"неразведанный путь")
	await snap("lake")
	await action("mark")
	check(run.d.marker==499,"путевая метка")
	_key(KEY_TAB)
	run.find_in_car(0)
	run.find_in_car(0,true)
	await action("tab","archive")
	ui.notes.clear()
	await snap("archive")
	for k in [1,2]:
		await action("group",k)
		await snap("journal"+str(k))
	await action("tab","stats")
	await snap("stats")
	await action("tab","settings")
	await snap("settings")
	await action("cfg_tab",1)
	await snap("keys")
	await action("bind","winch")
	_key(KEY_T)
	check(scene.prefs.keys.winch==KEY_T,"привязка")
	await action("bind","winch")
	_key(KEY_ESCAPE)
	check(ui.page=="settings" and ui.capture=="","отмена")
	await action("reset")
	check(scene.prefs.keys.winch==KEY_Q,"сброс")
	await action("tab","help")
	for k in range(6):
		await action("help_page",k)
		await snap("help"+str(k))
	_key(KEY_ESCAPE)
	await frames()
	_key(KEY_ESCAPE)
	await snap("pause")
	await action("save")
	check(run.has_save(),"ручное сохранение")
	await action("home")
	await snap("resume")
	await action("load")
	await frames(7)
	check(run.d.mods.has("swift") and not run.d.swift.active and run.d.swift.chosen==0 and run.d.relics.size()==2,"загрузка")
	print("UI: ",good," успешно  ",bad," ошибок  ",screenshot_count," снимков, ",clicks," кликов, ",pages.size()," страниц")
	quit(0 if bad==0 else 2)
