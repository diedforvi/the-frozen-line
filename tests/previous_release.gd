extends SceneTree
# Укажите локальную копию сохранения после -- . Исходный файл открывается только на чтение.
func _initialize():
	call_deferred("go")
func go():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	var game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	var session=game.run
	session.save_path=args[0]
	if not game.begin(true):
		printerr("Не удалось прочитать предыдущую версию")
		quit(2)
		return
	session.save_path="user://compatibility_test.sav"
	var original:Dictionary=session.d.duplicate(true)
	var state:=true
	game.open_menu("pause")
	if not game.save_game() or not game.begin(true): state=false
	game.open_menu("pause")
	for key in ["bag","money","sold","mined","hits","tool","tools","levels","progress","vehicles","stations","cars","ice","player","yaw","pitch","train","mods","relics","elapsed"]:
		if original[key]!=session.d[key]:
			printerr("Изменено поле ",key)
			state=false
	if state: print("Данные из сохранения прошлой версии совпали. Создана новая тестовая копия.")
	quit(0 if state else 2)
