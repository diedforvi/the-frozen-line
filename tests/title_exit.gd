extends SceneTree
## Штатный выход при активных фоновых дорожках. Только отдельный профиль
## scripts/qa_package.py, драйвер Dummy. Для окна требуется ключ window. Партия не создаётся.

func _initialize() -> void:
	var place:=OS.get_user_data_dir().replace("\\","/")
	var display:=DisplayServer.get_name()!="headless"
	if display!=OS.get_cmdline_user_args().has("window") or not "/.cache/qa-" in place or not "/title_probe/home/" in place or FileAccess.file_exists("user://railway.sav"):
		printerr("Требуется отдельный профиль --isolated title_probe без игровых данных")
		quit(2)
		return
	if display:root.unfocusable=true
	call_deferred("_probe")

func _probe() -> void:
	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	for i in 64:await process_frame
	var playing:=0
	for p in scene.audio.get_children():
		if p is AudioStreamPlayer and p.playing:playing+=1
	var valid:bool=not scene.playing and scene.ui.page=="title" and not scene.audio.disabled and scene.audio.music.playing and playing>=2
	print("Главное меню, активных звуковых дорожек ",playing,", состояние ",valid)
	scene.menu_command("quit")
	for p in scene.audio.get_children():
		if p is AudioStreamPlayer and (p.playing or p.stream!=null):valid=false
	if not scene.pause_lock or not scene.audio.disabled:valid=false
	if not valid:
		printerr("Не выполнена остановка дорожек меню")
		quit(2)
		return
	print("Потоки штатно отключены")
	await create_timer(2.).timeout
	printerr("Не сработал выход из главного меню")
	quit(2)
