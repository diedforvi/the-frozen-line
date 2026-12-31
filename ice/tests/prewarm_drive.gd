extends "res://tests/field_heat_salt.gd"
## Та же поездка на «Вихре» до первого соляного поля со сбором времени
## перехода к подробному льду. Измеряется весь шаг, а не только promote.
## Окно без фокуса и отдельный test_mode задаёт сценарий поездки.

const Ice = preload("res://ice/ice.gd")

var _begins: Dictionary = {}
var _prior: Dictionary = {}
var _steps := PackedFloat64Array()
var _missing := 0
var _ready := 0

func _route() -> void:
	var folder := "res://ice/tests/qa.tmp/"
	if not _ok(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK,
			"рабочая папка для отдельной партии"):
		return
	var name := folder+"ice-drive-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	run.save_path = name+".sav"
	game.prefs.save_path = name+".cfg"
	process_frame.connect(_observe)
	await super._route()
	process_frame.disconnect(_observe)
	for suffix: String in [".sav",".sav.bak",".cfg"]:
		var path := name+suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_steps.sort()
	var count := _steps.size()
	if not _ok(count==12,"все двенадцать толстых наносов до соляного поля"):
		return
	var slow := 0
	for elapsed in _steps:
		if elapsed>32.:
			slow += 1
	print("Толщина 2,95 м · готово %d из %d · достроено блоков %d · шаг p50 %.2f мс, максимум %.2f мс · свыше 32 мс %d" %
		[_ready,count,_missing,(_steps[5]+_steps[6])*.5,_steps[-1],slow])

func _observe() -> void:
	var route = game.route
	var now := Time.get_ticks_usec()
	for i in range(route.current+1,mini(route.current+4,C.COUNT)):
		if not is_equal_approx(C.thickness(i),2.95) or not route.fields.has(i):
			continue
		var field: Ice = route.fields[i]
		if not _begins.has(i):
			_begins[i] = now
		if not field._detailed:
			if not _prior.has(i):
				_prior[i] = {"warm":0.}
			var row: Dictionary = _prior[i]
			row.time = now
			row.blocks = field._chunks.size()
			if field.is_warm() and row.warm==0.:
				row.warm = (now-_begins[i])*.001
		elif _prior.has(i):
			var row: Dictionary = _prior[i]
			_prior.erase(i)
			var size := field._chunks.size()
			var step: float = (now-row.time)*.001
			_steps.append(step)
			_missing += size-row.blocks
			_ready += int(row.warm>0.)
			print("Индекс %d · прогрев %.2f мс · до перехода %d из %d блоков · шаг %.2f мс" %
				[i,row.warm,row.blocks,size,step])
