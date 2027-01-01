extends "res://tests/drive_through.gd"
## Короткий контроль того же манёвра, который входит в общий маршрут.
## Используется слот после № 108, без изменения допусков к работе.
func go()->void:
	if DisplayServer.get_name()!="headless" or "resume" not in OS.get_cmdline_user_args():
		printerr("Только на отдельном стенде с --headless и аргументами resume tactics")
		quit(2)
		return
	var before:=ProjectSettings.globalize_path("user://mach_reference/crossing_108.sav")
	var after:=ProjectSettings.globalize_path(TEST_SAVE)
	if DirAccess.copy_absolute(before,after)!=OK:
		printerr("Нет контрольной точки после № 108")
		quit(2)
		return
	await super()

func _all()->void:
	machine=session.d.riding
	if machine!=5 or session.d.cleared!=108:
		_fail("Точка сравнения после № 108")
		return
	var start:float=session.d.mined
	if not await _detour(108):
		if "tactics" in OS.get_cmdline_user_args():_fail("Нет пуска кожуха")
		elif session.d.mined!=start or not spans.is_empty():_fail("Старое управление")
		return
	if first_drive!=108 or session.d.cleared!=126 or rewards.size()!=18 or spans.size()!=1:
		_fail("Неполный проход")
		return
	if hood_shots!=72 or absf(session.d.mined-start-hood_mass)>.001:
		_fail("Объём по срезам")
		return
	await _check_save()

func _cabin()->void:
	print("Проверено в общем маршруте · ",spans)
