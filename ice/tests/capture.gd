extends RefCounted

static func save(window: Viewport, label: String) -> void:
	var directory := ProjectSettings.globalize_path("res://ice/tests/qa.tmp")
	if not DirAccess.dir_exists_absolute(directory):
		var created := DirAccess.make_dir_recursive_absolute(directory)
		if created != OK:
			push_error("Не удалось создать каталог снимков")
			return
		var marker := FileAccess.open(directory.path_join(".gdignore"), FileAccess.WRITE)
		if marker:
			marker.close()
	var path := directory.path_join(label + ".png")
	if window.get_texture().get_image().save_png(path) != OK:
		push_error("Не удалось сохранить снимок " + path)
