extends SceneTree
## Проверка композиции с настоящими вагонами, освещением, деревьями и путём.
const Decor = preload("res://landmarks/decor.gd")
const Kit = preload("res://landmarks/kit.gd")
const Route = preload("res://world/route.gd")
const Session = preload("res://core/session.gd")
var route := Route.new()
var session := Session.new()
var art := Decor.new()
var view := Camera3D.new()
var output := ProjectSettings.globalize_path("res://landmarks/tests/qa.tmp")
var errors := 0

func _init() -> void:
	exercise.call_deferred()

func exercise() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	var marker := FileAccess.open(output.path_join(".gdignore"),FileAccess.WRITE)
	if marker:
		marker.close()
	root.add_child(route)
	route.setup(session)
	route.settings(1,true)
	root.add_child(view)
	view.fov = 69.
	view.far = 500.
	await _frame("01_station",Vector3(5.78,1.91,12.434),Vector3(13.612,2.661,-4.978))
	await _frame("02_mail",Vector3(10.16,1.565,8.941),Vector3(13.362,.891,6.648))
	await _frame("03_tower",Vector3(6.31,1.862,-25.271),Vector3(15.426,6.411,-35.472))
	await _anchor(10,"logs","04_forest",Vector3(6.71,1.88,4.62),.955)
	await _anchor(12,"woodshed","05_woodshed",Vector3(6.191,1.72,4.69),1.39)
	await _anchor(35,"cascade","06_valley",Vector3(25.831,2.16,9.082),8.384)
	await _anchor(38,"gondola","07_gondola",Vector3(-7.74,2.167,19.842),12.69)
	await _frame("08_bridge",Vector3(11.124,5.25,-3680.02),Vector3(17.2,-20.,-3676.9))
	await _frame("08b_span",Vector3(7.8,1.82,-3676.4),Vector3(11.34,2.513,-3709.3))
	await _anchor(70,"pithead","09_pithead",Vector3(10.461,2.01,5.42),5.606)
	await _anchor(70,"ore_cart","10_cart",Vector3(5.721,1.692,3.147),.811)
	await _anchor(85,"warning","11_avalanche",Vector3(6.581,2.071,7.24),1.88)
	await _frame("12_portal",Vector3(7.85,2.274,-6366.82),Vector3(1.671,8.371,-6390.261))
	await _anchor(107,"vent","13_vent",Vector3(5.618,-3.877,6.531),-.831)
	await _anchor(127,"hut","14_lake",Vector3(8.67,1.94,-6.79),1.789,17.74)
	await _anchor(127,"boat","15_boat",Vector3(5.84,1.932,3.912),.687)
	await _anchor(166,"beacon","16_beacon",Vector3(11.733,1.91,13.763),6.539,17.776)
	await _anchor(166,"beacon","17_night",Vector3(12.224,2.383,18.632),7.813,23.1)
	route.queue_free()
	await process_frame
	print("Ошибок ",errors)
	quit(1 if errors else 0)

func _load(eye: Vector3, hour: float) -> void:
	view.position = eye
	session.d.clock = hour
	route.sync(eye,.31,true)
	for key in route.land.chunks:
		art.dress(route.land.chunks[key], key)

func _anchor(key: int, id: String, label: String, from: Vector3, y: float, hour: float = 9.7) -> void:
	_load(Vector3(7.,2.,-60.*key-20.),hour)
	var parent = route.land.chunks[key]
	for child in parent.get_node("Ориентиры").get_children():
		var p: Vector3
		if child is MeshInstance3D and child.mesh == Kit.obtain(id):
			p = child.global_position
		elif child is MultiMeshInstance3D and child.multimesh.mesh == Kit.obtain(id):
			p = child.global_transform * child.multimesh.get_instance_transform(0).origin
		else:
			continue
		var offset := from
		if p.x>0.:
			offset.x *= -1.
		await _frame(label,p+offset,p+Vector3.UP*y,hour)
		print(label, " ",p)
		return
	push_error("Нет опорного объекта " + id + " " + str(key))
	errors += 1

func _frame(label: String, p: Vector3, target: Vector3, hour: float = 9.7) -> void:
	_load(p,hour)
	view.look_at(target)
	for n in 9:
		route.sync(view.position,.018)
		await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var filename := output.path_join(label+".png")
	if root.get_texture().get_image().save_png(filename) != OK:
		errors += 1
		push_error("Не удалось сохранить " + filename)
