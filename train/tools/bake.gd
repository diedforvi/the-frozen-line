extends SceneTree

const Service = preload("res://train/tools/service.gd")
const Machines = preload("res://train/tools/machines.gd")
const Equipment = preload("res://train/tools/equipment.gd")
const Cabin = preload("res://train/tools/cabin.gd")
const AO = preload("res://train/tools/occlusion.gd")
const Coach = preload("res://train/tools/coach.gd")
const PATH := "res://train/models/"
const STORIES := ["mailroom","saloon","freight","luggage","saloon","plumbing","workshop","locomotive"]

func store(id: String, mesh: ArrayMesh, neighbours:=[]):
	if not id.begins_with("far") and not OS.get_cmdline_user_args().has("--flat"):
		mesh = AO.bake(mesh,12,.29,neighbours,.003 if id.begins_with("story") else .0075)
	var err := ResourceSaver.save(mesh, PATH + id + ".res", ResourceSaver.FLAG_COMPRESS)
	assert(err == OK)
	if OS.is_debug_build():
		var count := 0
		for i in mesh.get_surface_count():
			count += mesh.surface_get_array_index_len(i) / 3
		print(id, "  треугольников ", count, ", габариты ", mesh.get_aabb().size.snapped(Vector3.ONE * 0.01))

func _initialize():
	if OS.get_cmdline_user_args().has("--story"):
		var subset := []
		for token in OS.get_cmdline_user_args():
			if token.is_valid_int(): subset.append(int(token))
		if subset.is_empty(): subset=range(8)
		for kind in subset:
			_story(kind,load(PATH+"coach%d.res"%kind))
		_registry()
		quit()
		return
	if OS.get_cmdline_user_args().has("--cabins"):
		for kind in 8:
			store("cabin%d" % kind, Cabin.new().build(kind))
		_registry()
		quit()
		return
	if OS.get_cmdline_user_args().has("--hulls"):
		var hull_ids:=[]
		for token in OS.get_cmdline_user_args():
			if token.is_valid_int(): hull_ids.append(int(token))
		if hull_ids.is_empty():
			hull_ids=range(8)
			store("leaf", Equipment.new().door())
		for kind in hull_ids:
			store("coach%d" % kind, Coach.new().build(kind,true))
			store("far%d" % kind, Coach.new().build(kind,false))
		_registry()
		quit()
		return
	for id in ["breaker","switch_lever","fan_basket","fan_rotor"]:
		store(id, Service.new().call(id))
	for kind in range(1,8):
		store("machine%d" % kind, Machines.new().build(kind,false))
		store("rotor%d" % kind, Machines.new().build(kind,true))
	if OS.get_cmdline_user_args().has("--service"):
		for kind in 8:
			store("far%d" % kind, Coach.new().build(kind,false))
		_registry()
		quit()
		return
	for kind in 8:
		if OS.get_cmdline_user_args().has("--first") and kind != 0: continue
		var coach:=Coach.new().build(kind,true)
		store("coach%d" % kind, coach)
		_story(kind,coach)
		store("far%d" % kind, Coach.new().build(kind, false))
	store("leaf", Equipment.new().door())
	store("stairs", Equipment.new().steps())
	store("left", Equipment.new().false_wall(-1.0))
	store("right", Equipment.new().false_wall(1.0))
	for kind in 9:
		store("loot%d" % kind, Equipment.new().pickup(kind))
	_registry()
	quit()

func _story(kind:int,coach:ArrayMesh):
	var script=load("res://train/tools/%s.gd"%STORIES[kind])
	var cabin:=Cabin.new().build(kind)
	var story:ArrayMesh=script.new().build(kind)
	store("cabin%d"%kind,cabin,[coach,story])
	store("story%d"%kind,story,[coach,cabin])

func _registry():
	var files := DirAccess.get_files_at(PATH)
	files.sort()
	var file := FileAccess.open("res://train/templates.gd", FileAccess.WRITE)
	file.store_line("extends RefCounted")
	file.store_line("# Собрано train/tools/bake.gd, имена совпадают с файлами в train/models/.")
	file.store_line("const MESHES := {")
	for name in files:
		if name.ends_with(".res"):
			file.store_line('\t"%s": preload("res://train/models/%s"),' % [name.get_basename(), name])
	file.store_line("}")
