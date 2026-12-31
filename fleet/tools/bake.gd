extends SceneTree

const Hull = preload("res://fleet/tools/vehicles.gd")
const Arm = preload("res://fleet/tools/implement.gd")
const Pilot = preload("res://fleet/tools/conductor.gd")
const AO = preload("res://train/tools/occlusion.gd")
const PATH := "res://fleet/models/"

func store(id: String, mesh: ArrayMesh, shade := true):
	if shade and not OS.get_cmdline_user_args().has("--flat"):
		mesh = AO.bake(mesh, 12, 0.23)
	var err := ResourceSaver.save(mesh, PATH + id + ".res", ResourceSaver.FLAG_COMPRESS)
	assert(err == OK)
	if OS.is_debug_build():
		var count := 0
		for i in mesh.get_surface_count():
			count += mesh.surface_get_array_index_len(i) / 3
		print(id, "  треугольников ", count, ", габариты ", mesh.get_aabb().size.snapped(Vector3.ONE * 0.01))

func _initialize():
	if OS.get_cmdline_user_args().has("--controls"):
		for id in [0, 3, 4, 5]:
			store("hull%d" % id, Hull.new().build(id))
		quit()
		return
	store("guide",Pilot.new().panel())
	store("compass",Pilot.new().compass(),false)
	store("cruise",Pilot.new().speed_face(),false)
	store("mount",Pilot.new().lamp_mount())
	store("spot",Pilot.new().lamp())
	store("optics",Pilot.new().optics())
	store("plow",Pilot.new().plow())
	if not OS.get_cmdline_user_args().has("--pilot"):
		_base()
	_index()
	quit()

func _base():
	for id in 6:
		store("hull%d" % id, Hull.new().build(id))
	store("wheel", Hull.new().wheel())
	store("tread", Hull.new().tread(), false)
	store("helical", Hull.new().helical())
	store("boom", Arm.new().link(false))
	store("piston", Arm.new().link(true))
	store("blade", Arm.new().blade())
	store("crusher", Arm.new().crusher())
	store("guard", Arm.new().guard())
	store("gantry", Arm.new().gantry())
	store("file", Arm.new().file())
	store("needle", Arm.new().needle(), false)
	store("level", Arm.new().level(), false)
	store("beacon", Arm.new().beacon(), false)
	store("pile", Arm.new().pile(), false)

func _index():
	var files := DirAccess.get_files_at(PATH)
	files.sort()
	var file := FileAccess.open("res://fleet/templates.gd", FileAccess.WRITE)
	file.store_line("extends RefCounted")
	file.store_line("# Собрано fleet/tools/bake.gd, имена совпадают с файлами в fleet/models/.")
	file.store_line("const MESHES := {")
	for name in files:
		if name.ends_with(".res"):
			file.store_line('\t"%s": preload("res://fleet/models/%s"),' % [name.get_basename(), name])
	file.store_line("}")
