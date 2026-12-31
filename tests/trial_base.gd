extends SceneTree
## Основа испытаний. У каждой серии собственный каталог партии в user://.
## Все нажатия получает игровой экземпляр. Указатель ОС не перемещается.
const S = preload("res://core/session.gd")
const C = preload("res://core/catalog.gd")
const F = preload("res://fleet/layout.gd")
const T = preload("res://core/trial.gd")
const PICS := "res://.cache/trial123/pictures/"
const CENTRE := Vector3(7.7,.0,-C.STEP*T.HOUSE)
var game
var run
var pilot
var view:SubViewport
var slot := ""
var checks := 0
var failed := 0
var loads := 0
var label := ""
var announcements := 0
var completions := 0
var receipts := {}
var funds := .0
var graphics := false
var args := PackedStringArray()

func _initialize():
	args = OS.get_cmdline_user_args()
	graphics = DisplayServer.get_name() != "headless"
	if graphics:
		root.unfocusable = true
		root.mouse_passthrough = true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		if "--offscreen" in args: process_frame.connect(_render)
	call_deferred("_test")

func _render():
	if Engine.get_process_frames()%3==0: RenderingServer.force_draw(false,3./60.)

func _test():
	if not _install("trial_first") or not _begin("Новое прохождение"):
		quit(2)
		return
	await _frames(8)
	_check(not pilot.trial_status().visible and run.d.trial.is_empty(),"на старте нет лишнего приглашения")
	_cycle()
	await _frames(6)
	_check(not pilot.trial_status().visible and announcements==0,"после загрузки нет приглашения")
	await _finished("TRIAL_FIRST")

func _check(pass_check:bool,note:String) -> bool:
	checks += 1
	if not pass_check:
		failed += 1
		if failed < 30: printerr("Ошибка | ",label," | ",note)
	return pass_check

func _frames(n:int):
	for f in n: await physics_frame

func _install(source:String) -> bool:
	seed(1432076)
	var folder := "user://"+source+"/"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK: return false
	slot = folder+"run.sav"
	view = SubViewport.new()
	view.size = Vector2i(1280,800)
	view.world_3d = World3D.new()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game = load("res://main.tscn").instantiate()
	if not game or not game.has_method("begin"): return false
	game.test_mode = true
	view.add_child(game)
	if not game.ui or not game.run: return false
	game.set_process_input(false)
	run = game.run
	run.save_path = slot
	game.prefs.save_path = folder+"options.cfg"
	game.prefs.opts.merge({"fullscreen":false,"autosave":false,"quality":2 if graphics else 0,
		"scale":1.,"snow":graphics,"motion":false,"vsync":false,"fov":66.},true)
	game.configure()
	run.notice.connect(_message)
	run.transaction.connect(_transaction)
	print("Godot ",Engine.get_version_info().string," · ",DisplayServer.get_name()," · ",slot)
	return true

func _begin(name:String,restore:=false) -> bool:
	label = name
	print("\n",label)
	announcements = 0
	completions = 0
	receipts.clear()
	if not _check(game.begin(restore),"партия открыта"): return false
	pilot = game.fleet.pilot
	funds = _balance()
	return true

func _key(action:String):
	var key := InputEventKey.new()
	key.physical_keycode = game.prefs.keys[action]
	key.pressed = true
	game._input(key)
	key.pressed = false
	game._input(key)

func _button(action:String,data:Variant=null) -> bool:
	for b in game.ui.buttons:
		if b[1] != action or (data!=null and data!=b[2]): continue
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = b[0].get_center()
		event.pressed = true
		game._input(event)
		event.pressed = false
		game._input(event)
		return true
	return false

func _message(note:String,_style:String):
	if "пробная смена у оранжереи" in note:
		announcements += 1
		_check(game.prefs.label("map") in note,"показана назначенная клавиша карты")
	if "Смена завершена" in note: completions += 1
	if "смен" in note.to_lower() or "свободен" in note or "завершена" in note:
		print("  %.2f   %s"%[run.d.elapsed,note])

func _transaction(row:Dictionary):
	if row.kind in ["auto","sale"]: return
	funds += row.amount
	if row.kind == "clear":
		_check(not receipts.has(row.car),"единственная награда за № %03d"%(row.car+1))
		_check(row.amount==150+C.zone(row.car)*155+mini(run.d.cleared,60)*22,"сумма награды")
		receipts[row.car] = row.amount

# Приводим деньги к моменту до продаж, добавив ещё не выданный счёт
# и вычтя оценку воды по шести сортам. Тарифы внутри серии неизменны.
func _balance() -> float:
	var total:float = run.d.money
	for s in run.d.stations+run.d.vehicles: total += s.bill
	for i in 6: total -= run.d.processed[i]*run.price_per_litre(i)
	return total

func _audit(note:String):
	var d:Dictionary = run.d
	var stocks:Array = [d.bag,d.swift.stock]
	for a in d.swift.get("wing",[]): stocks.append(a.stock)
	for s in d.stations+d.vehicles: stocks.append(s.stock)
	var residual := []
	for i in 6:
		var rest:float = d.production[i]-d.processed[i]
		for stock in stocks: rest -= stock[i]
		residual.append(rest)
		_check(absf(rest)<.00001,note+" · сорт %d, остаток %.8f кг"%[i,rest])
	_check(absf(d.mined-S.weight(d.production))<.00001,note+" · вся добытая масса")
	_check(absf(d.melted-S.weight(d.processed))<.00001,note+" · вся обработанная масса")
	_check(absf(_balance()-funds)<.0001,note+" · кошелёк %.8f ₽"%(_balance()-funds))
	print("  ",note,"   масса ",d.production,"   проверка ",residual,"   %.5f ₽   Δ %.7f ₽"%[d.money,_balance()-funds])

func _cycle():
	var before:Dictionary = run.d.shift.duplicate(true)
	var trial:Dictionary = run.d.trial.duplicate(true)
	var cars:Array = run.d.vehicles.duplicate(true)
	var player_pos:Vector3 = game.player.position
	var cash:float = run.d.money
	var progress:Dictionary = run.d.progress.duplicate(true)
	var raw:Array = run.d.production.duplicate()
	var cooked:Array = run.d.processed.duplicate()
	if not _check(game.save_game() and game.begin(true),"сохранение и повторная загрузка"): return
	pilot = game.fleet.pilot
	loads += 1
	_check(before==run.d.shift and trial==run.d.trial,"задание и отметка о показе")
	_check(cars==run.d.vehicles and game.player.position.distance_to(player_pos)<.02,"положение и содержимое машин")
	_check(raw==run.d.production and cooked==run.d.processed and cash==run.d.money,"накопленные итоги")
	_check(progress==run.d.progress,"сохранность всех выемок")
	_audit("Загрузка %d"%loads)

func _finished(source:String):
	for action in ["north","south","west","east","sprint","primary","secondary"]: Input.action_release(action)
	game._clear_world()
	game.playing = false
	view.queue_free()
	await _frames(3)
	print(source," checks=",checks," loads=",loads," failures=",failed)
	quit(1 if failed>0 else 0)
