extends SceneTree
## Повтор записанных действий у вагона № 001. Углы указаны в градусах
## относительно предыдущего взгляда. В скобках заданы поворот и число
## тактов после удара, минус отмечает второй режим. Воспроизводятся
## и промахи. Обычные числа означают паузу в тактах. Сами выемки,
## направление прицела и доступность прохода рассчитывает игра.
const ROUTE := [
	[4,-27,0],9,"начало",[-39],[-39],[-39],"первые", "сдача",18,"торговля",
	68,"сдача",[-2,-5,-36],"спуск", "north 8",[-1,-4,-39],"край",
	[-10,1,-43],[5,5,-45],[-12,-3,41],[10,5,0],"внизу",
	[18,-4,36],"сбоку",[-12,23,-45],[-9,-5,41],"окно",
	[13,-14,-43],"скол","сдача",[-12,-3,-40],45,"сдача","груз",
	[17,-8,43],"ступень","сдача",[-12,12,-42],"срез",
	[5,-18,43],"снег","сдача",[-12,6,44],"снег2",
	[11,6,43],"снег3","сдача",45,"сдача","выручка",
	[-9,6,43],"проба",[10,5,-43],[7,11,43],"верх",
	[7,-15,43],"слева",[-12,7,-47],"справа","east 6",[-14,-10,0],"кромка",
	[-10,-16,43],"основание",[-5,5,-43],"сдача",[5,5,0],"платформа",
	[11,12,43],"01","north 8",[-12,-3,43],"сдача","02",
	[30,-17,-43],"03",[4,-5,43],"04",[-28,3,-43],"05",[5,1,48],"06",
	[11,6,43],"07",[-12,3,-44],"08",[-25,-13,43],"09",[5,5,-43],"10",
	[28,8,43],"11",[-12,6,-46],"12",[18,2,43],"13",[5,-10,43],"14",
	[-38,5,43],"15","south 9","сдача",9,"16",
	147,"сдача","north 10",[1,4,-43],"17",[4,-3,44],"18",
	[28,-15,43],"19",[-10,3,-47],"20",[-17,-1,43],"21",[5,5,-43],"22",
	[-16,-1,43],"23",[-7,0,43],"24",[7,-8,43],"25",[10,5,-43],"26",
	[11,6,43],"27",[5,-2,43],"28",[-7,-4,43],"29",[5,5,43],"30",
	[10,-4,43],"31",[5,-1,-43],"32",
	[-35,-3,0],"aim",[43],"33",[-2,-1,-45],"34",
	[15,42,0],"reload",[13,20,43],[0,-12,-43],[-12,-3,43],"35",
	"north 12","36",[-13,3,43],[36,-7,43],[-12,-18,-43],"37",
	[-25,-15,43],"south 22","сдача",9,"запас",[5,15,43],117,"сдача","north 16",12,"снова",
	[-6,33,43],[22,-41,-44],[-12,-3,43],[-10,1,-43],"38",[5,18,0],"north 32",9,"39",
	"south 13",[-4,35,0],9,"40",[43],[15,-7,42],[-12,-42,-43],[8,21,0],"41","north 41",9,"42",
	"south 13",9,"43",[13,-21,43],[-12,-8,-43],[7,11,0],"44",
	[-19,0,43],[5,15,43],[22,-12,43],[-12,-3,0],"45",
	[-10,32,43],[9,10,43],[6,-18,0],"46","north 34",9,"47",
	"south 14",[-12,26,-43],[8,6,43],"48",[3,-39,0],"49",
	[-24,28,43],[5,-10,43],[14,-14,0],"north 41",9,"50",
	[-13,15,43],[5,-19,0],"north 27",9,"51"
]
const STATES := ["первые","снег3","11","21","25","32","aim","34","35","36","40","42","44","50","51"]
const DATA := "res://.cache/ice123/"
var game
var checks := 0
var failures := 0
var slots: String
var graphical := false
var flags := OS.get_cmdline_user_args()

func _initialize() -> void:
	graphical = DisplayServer.get_name()!="headless"
	if graphical:
		root.unfocusable = true
		root.mouse_passthrough = true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	_run.call_deferred()

func _check(ok: bool, subject: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(subject)

func _wait(n: int) -> void:
	for i in n:
		await physics_frame

func _key(action: String, n: int) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	game._input(event)
	event.pressed = false
	game._input(event)
	await _wait(n)

func _look(x: float, y: float) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(deg_to_rad(x),-deg_to_rad(y))/(game.prefs.opts.sensitivity*.011)
	e.screen_relative = e.relative
	game._input(e)
	await _wait(4)

func _strike(n: int) -> void:
	if n != 0:
		await _key("primary" if n>0 else "secondary",absi(n))

func _mark(label: String) -> void:
	await process_frame
	var p = game.player
	var d: Dictionary = game.run.d
	var foot: Vector3 = p.foot_of_ramp
	var edge: Vector3 = p.doorway.point
	print("%s • ударов %d • %.9f кг • %s • %.4f, %.4f • трап %s • %s %s" %
		[label,d.hits,d.mined,p.position,rad_to_deg(p.yaw),rad_to_deg(p.pitch),foot,p.doorway.description,edge])
	if label in STATES and flags.has("cache"):
		game.run.save_path = DATA+"case-"+label+".sav"
		_check(game.save_game(),"Запись состояния "+label)
	if foot!=Vector3.ZERO or edge!=Vector3.ZERO:
		var actual: Vector3 = p.doorway.guide.anchor
		var aimed_at := foot if foot!=Vector3.ZERO else edge
		_check(actual!=Vector3.ZERO and actual.distance_to(aimed_at)<.16,"Не видна реальная кромка "+label)
	if label=="32":
		_check(foot!=Vector3.ZERO and d.hits==45 and absf(d.mined-130.075772871)<.003,"Ожидалось 45 ударов и 130,076 кг")
	elif label=="34":
		_check(foot==Vector3.ZERO and d.hits==46 and absf(d.mined-130.736974196)<.003,"Ожидалось 46 ударов и 130,737 кг")
	elif label=="51":
		_check(p.position.x<1.4 and p.position.y>.88 and d.hits==66,"Вход в вагон после 66 удачных ударов")

func _init_game() -> void:
	slots = "user://entry-%d-%d/" % [OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(slots))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DATA+"evidence"))
	print("Испытательная партия ",ProjectSettings.globalize_path(slots))
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game.prefs.defaults()
	game.prefs.opts.autosave = false
	game.run.save_path = slots+"case.sav"
	game.prefs.save_path = slots+"settings.cfg"
	game.configure()

func _play() -> void:
	await _wait(40)
	await process_frame
	_check(game.begin(false),"Начало новой игры")
	await _wait(32)
	await _mark("старт")
	await _strike(11)
	await _mark("замах")
	await _wait(3)
	await _mark("первый")
	await _wait(22)
	await _mark("ручка")
	await _strike(38)
	await _strike(38)
	await _mark("ручка2")
	await _key("interact",4)
	await _wait(38)
	await _mark("дверь")
	for command in ROUTE:
		if command is Array:
			if command.size()==3:
				await _look(command[0],command[1])
			await _strike(command[-1])
		elif command is int:
			await _wait(command)
		elif command=="сдача":
			await _key("transfer",7)
		elif command=="reload":
			game.run.save_path = slots+"case.sav"
			_check(game.save_game(),"Сохранение после освобождения трапа")
			await _wait(19)
			_check(game.begin(true),"Возврат после освобождения трапа")
			await _wait(32)
		elif " " in command:
			var pair: PackedStringArray = command.split(" ")
			Input.action_press(pair[0])
			await _wait(int(pair[1]))
			Input.action_release(pair[0])
		else:
			await _mark(command)

func _finish() -> void:
	game.queue_free()
	await process_frame
	await process_frame
	for name in ["case.sav","case.sav.bak","settings.cfg"]:
		if FileAccess.file_exists(slots+name):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slots+name))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slots))
	print("Подход к вагону • проверок ",checks,", ошибок ",failures)
	quit(1 if failures else 0)

func _run() -> void:
	_init_game()
	await _play()
	await _finish()
