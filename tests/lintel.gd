extends "res://tests/link_run.gd"
## Повтор последней части входа из копии контрольной точки после выезда трапа.
func go()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not FileAccess.file_exists(args[0]):
		printerr("Укажите отдельную точку с выдвинутым трапом из link_run")
		quit(3)
		return
	graphical=DisplayServer.get_name()!="headless"
	profile="lintel"
	use_side=true
	explore=true
	folder="res://.cache/lintel/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.run.save_path=args[0]
	if not scene.begin(true):
		quit(3)
		return
	session=scene.run
	session.save_path="user://lintel_copy.sav"
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	var i:=C.index_at(player.position.z)
	print("Проба у № ",i+1," в ",player.position," ударов ",session.d.hits," точка ",player.doorway.point)
	if check(session.car_data(i).get("open",false) and not scene.route.ramp_blocked(i),"ступени открыты"):await finish_door(i)
	_release()
	print("Порог ",checks," проверок, ",failed)
	if failed!="":quit(2)
	else:scene._exit_clean()
