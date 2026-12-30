extends SceneTree
## Внешний сценарий для проверки уже экспортированного PCK в отдельном профиле.
func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()!="headless":DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("go")
func go():
	var game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	for j in 35:await process_frame
	print("Проверка готового пакета ",ProjectSettings.get_setting("application/config/version")," · ",OS.has_feature("editor")," · ",game.ui.page)
	game.run.save_path="user://export_frost.sav"
	if not game.begin(false):
		quit(2)
		return
	await process_frame
	var state=game.route.local.state
	game.player.warp(Vector3(6.6,.02,8.26),-1.6,.0)
	for j in 36:await process_frame
	game.open_menu("tools")
	for j in 11:await process_frame
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args().size()>0:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/shop.png")
	game.close_menu()
	var same:int=state.seal
	if not game.save_game() or not game.begin(true):
		quit(2)
		return
	for j in 35:await process_frame
	var site=game.route.land.station
	if game.route.local.state.seal!=same or not is_instance_valid(site.residents.vera.person.head):
		quit(3)
		return
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args().size()>0:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/station.png")
	print("Готово · старт, магазин, запись, станция, повторный вход")
	game._exit_clean()
