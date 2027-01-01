extends SceneTree
## Два запуска с одним тестовым профилем. Сначала без аргументов,
## затем с -- resume. Срок появления почты и сколы у жёлоба заданы
## стендом. Дальше нажимаем отрисованные кнопки и сверяем метки HUD.
const SAVE:="user://halt_guidance.sav"
const FAR:=[7,"lens"]
const Jobs=preload("res://core/work_orders.gd")

class Labels:
	extends "res://ui/menus.gd"
	var shown:=[]

	func draw_hud()->void:
		shown.clear()
		super.draw_hud()

	func _marker(dest:Vector3,name_text:String,tint:Color,cutoff:=2.6)->void:
		if game.player.camera.global_position.distance_to(dest)>=cutoff:shown.append(name_text)
		super._marker(dest,name_text,tint,cutoff)

var game
var ui
var checks:=0
var errors:=0

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	_go.call_deferred()

func _check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		errors+=1
		printerr("Указатели · ",what," · ",ui.page," · ",ui.shown)
	return ok

func _frames()->void:
	for i in 3:await process_frame

func _pointers()->void:
	# Небольшой экран после F5, в правом углу напоминание в две строки.
	# Указатели посылки, задачи, разъёма и остатка льда совпадают по лучу.
	var old_top:float=ui.goal_y
	ui.goal_y=128.
	var stip:=Rect2(ui.size.x-442.,128.,414.,63.)
	var aim:=Rect2(ui.center-Vector2(27.,27.),Vector2(54.,54.))
	for p in [Vector2(-1.,0.),Vector2(ui.size.x,.0),Vector2(ui.size.x,ui.size.y),ui.center,ui.center+Vector2(0.,-33.)]:
		ui.marker_boxes.clear()
		for i in 4:
			var placed:Vector2=ui._marker_anchor(p,188.+37.*i)
			var r:Rect2=ui.marker_boxes[i]
			_check(placed.is_equal_approx(r.get_center()) and Rect2(Vector2.ZERO,ui.size).encloses(r),"указатель в поле зрения")
			_check(not r.intersects(stip.grow(6.)) and not r.intersects(aim),"видны обе строки и прицел")
			for j in i:_check(not r.intersects(ui.marker_boxes[j].grow(6.)),"указатели разведены")
	ui.goal_y=old_top
	ui.marker_boxes.clear()

func _click(action:String,data:Variant=null)->void:
	await _frames()
	for b in ui.buttons:
		if b[1]!=action or b[2]!=data:continue
		var event:=InputEventMouseButton.new()
		event.position=b[0].get_center()
		event.button_index=MOUSE_BUTTON_LEFT
		for down in [true,false]:
			event.pressed=down
			game._input(event)
		await _frames()
		return
	_check(false,"нет кнопки "+action+" "+str(data))

func _pin()->void:
	game.open_menu("map")
	await _click("station_tab",8)
	await _click("stop_index",FAR[0])
	await _click("stop_pin",FAR[1])
	_check(game.run.d.halt_pin==FAR and "№ 500" in str(ui.shown),"дальний двор")

func _bag()->void:
	game.open_menu("pack")
	await _click("group",4)
	await _click("thing",game.run.d.personal.cargo.front().id)
	_check(game.run.d.halt_pin==FAR,"простое чтение адреса")
	await _click("personal_visit","timur")

func _notes(n:int)->void:
	game.open_menu("map")
	await _click("station_tab",1)
	if n>=0:await _click("station_entry",n)

func _recipient()->void:
	_check(game.run.d.halt_pin.is_empty() and game.route.local.state.guide=="timur" and "Тимур" in str(ui.shown) and "№ 500" not in str(ui.shown),"выбран адресат")

func _order()->void:
	var labels:=str(ui.shown)
	_check(game.run.d.halt_pin.is_empty() and game.run.d.assignment==0 and Jobs.SITES[0][0] in labels and "№ 500" not in labels and "Тимур" not in labels,"вести по наряду")

func _first()->void:
	game.run.d.next_event=.0
	await _frames()
	var stop=game.route.land.halt
	for i in 2:stop.chip(stop.yard.props.chute)
	var id:int=game.run.d.events.front().id
	stop.tasks.open("cart")
	game.open_menu("dialogue")
	await _click("answer","mail_%d"%id)
	await _click("answer","leave")
	if not _check(game.run.d.personal.cargo.size()==1,"посылка из тележки"):return
	await _pin()
	await _bag()
	_recipient()
	game.open_menu("pause")
	game.menu_command("home")
	_check(ui.page=="title" and FileAccess.file_exists(SAVE),"запись из меню")

func _resume()->void:
	if not _check(not game.run.from_backup and game.run.d.personal.cargo.size()==1,"первичный файл и посылка"):return
	var cargo:Array=game.run.d.personal.cargo.duplicate(true)
	var local=game.route.local
	_recipient()
	await _pin()
	await _bag()
	_check(local.state.guide=="" and game.run.d.halt_pin==FAR,"отмена указателя адресата")
	await _notes(0)
	for i in 2:
		await _click("station_help")
		_check(game.run.d.halt_pin==FAR,"подсказка без выбора пути")
	await _click("station_help")
	game.close_menu()
	await _frames()
	_check(game.run.d.halt_pin.is_empty() and local.assistance(0)==3 and "№ 001" in str(ui.shown),"явный запрос следующего шага")
	await _pin()
	await _notes(0)
	await _click("station_help")
	_check(game.run.d.halt_pin==FAR and local.assistance(0)==0,"скрытие подсказки")
	await _click("station_follow")
	_check(game.run.d.halt_pin==FAR and local.state.selected<0,"снятие цели в записях")
	await _click("station_follow")
	_check(game.run.d.halt_pin.is_empty() and local.state.selected==0,"выбор в записях")
	await _pin()
	await _notes(-1)
	await _click("station_mark",0)
	_check(game.run.d.halt_pin==FAR and local.state.selected<0,"снятие цели в списке")
	await _click("station_mark",0)
	_check(game.run.d.halt_pin.is_empty() and local.state.selected==0,"выбор в списке")
	await _pin()
	local.track(-1)
	local.open("tower")
	local.reply("leave")
	_check(game.run.d.halt_pin==FAR and local.state.selected==1,"автоматический переход к другому делу")
	await _notes(1)
	await _click("station_stamp",local.state.seal)
	_check(game.run.d.halt_pin==FAR and local.state.guess==local.state.seal,"сопоставление без указателя")
	await _click("station_point")
	_check(game.run.d.halt_pin.is_empty() and local.state.pointed,"указатель к ящику")
	await _pin()
	await _notes(1)
	await _click("station_point")
	_check(game.run.d.halt_pin==FAR and not local.state.pointed,"снятие указателя к ящику")
	await _bag()
	_recipient()
	await _pin()
	game.travel(8,-1,true)
	game.open_menu("orders",0)
	await _click("order_pick",0)
	_check(game.run.d.halt_pin==FAR,"чтение наряда")
	await _click("order_track",0)
	_order()
	game.menu_command("home")
	game.menu_command("load")
	await _frames()
	_check(not game.run.from_backup,"основной файл с нарядом")
	_order()
	await _pin()
	game.open_menu("orders",0)
	await _click("order_track",0)
	_check(game.run.d.halt_pin==FAR and game.run.d.assignment<0,"отмена маршрута наряда")
	game.menu_command("home")
	game.menu_command("load")
	await _frames()
	_check(not game.run.from_backup and game.run.d.halt_pin==FAR and "№ 500" in str(ui.shown),"сохранение и возврат")
	_check(game.run.d.personal.cargo==cargo and game.run.d.money==0. and game.run.d.crystals==0,"вещи и баланс")

func _go()->void:
	var resume:="resume" in OS.get_cmdline_user_args()
	game=load("res://main.tscn").instantiate()
	# Даём штатной витрине собрать дочерние узлы перед заменой на
	# тот же интерфейс со счётчиком реально показанных указателей.
	root.add_child(game.ui)
	game.ui.free()
	ui=Labels.new()
	game.ui=ui
	game.test_mode=true
	root.add_child(game)
	game.prefs.defaults()
	game.prefs.save_path="user://halt_guidance.cfg"
	game.run.save_path=SAVE
	if _check(game.begin(resume),"открытие маршрута"):
		await _frames()
		_pointers()
		if resume:await _resume()
		else:await _first()
	print("Указатели · повтор ",resume," · проверок ",checks," · ошибок ",errors)
	game.queue_free()
	await _frames()
	quit(0 if errors==0 else 1)
