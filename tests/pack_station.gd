extends SceneTree
## Запускать с Metal или Vulkan после изменений геометрии, чтобы сериализовать
## в том числе матрицы ёлок в MultiMesh. Разметка станции остаётся в GDScript.
const Kit=preload("res://station/kit.gd")

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		printerr("Для подготовки многократных экземпляров нужен рендерер")
		quit(2)
		return
	root.unfocusable=true
	root.mouse_passthrough=true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("go")

func go()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Kit.DEST))
	Kit.bake=true
	var game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.run.save_path="user://station_modelling.sav"
	game.begin(false)
	await process_frame
	if Kit.library.size()!=7:
		printerr("Подготовлено ",Kit.library.size()," модулей из семи")
		quit(2)
	else:game._exit_clean()

