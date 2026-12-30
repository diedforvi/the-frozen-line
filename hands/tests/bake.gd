extends SceneTree
## Офлайн-подготовка статических сеток. Затенение вычисляется лучами Jolt
## в полусфере около вершины. В самой игре эта физика не запускается.

const Model = preload("res://hands/viewmodel.gd")
const Outfit = preload("res://hands/outfit.gd")
const Hand = preload("res://hands/hand_tools.gd")
const Machine = preload("res://hands/machines.gd")
const Extra = preload("res://hands/accessories.gd")
const FOLDER := "res://hands/baked/"
const RAYS := 48

func _init() -> void:
	build.call_deferred()

func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	var args := OS.get_cmdline_user_args()
	var keys := PackedStringArray(["glove","sleeve"])
	for i in 10:
		keys.append("body%d"%i)
		if i >= 5:
			keys.append("motion%d"%i)
		for slot in 5:
			for j in range(1,Extra.count(slot,i)+1):
				var item:=Extra.key(slot,i,j)
				if not item in keys: keys.append(item)
	for key in keys:
		if not args.is_empty() and not args.has(key) and not (key.begins_with("kit_") and args.has("kit")):
			continue
		var m: ArrayMesh
		var length := 0.044
		match key:
			"glove":
				m = Outfit.new().glove()
				length = 0.023
			"sleeve":
				m = Outfit.new().sleeve()
				length = 0.028
			_:
				var id := int(key.right(1))
				if key.begins_with("kit_"):
					var fields:=key.split("_")
					m=Extra.new().construct(int(fields[1]),int(fields[2]),int(fields[3]))
					length=.019
				elif key.begins_with("motion"):
					m = Machine.new().motion(id)
				elif id < 5:
					m = Hand.new().build(id)
				else:
					m = Machine.new().machine(id,Model.LEFT_GRIP[id],Model.PIVOT[id])
		var start := Time.get_ticks_msec()
		var result: ArrayMesh = await bake(m,length,key)
		var err := ResourceSaver.save(result,FOLDER+key+".res",ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			push_error("Не удалось сохранить "+key)
			quit(1)
			return
		print(key," ",result.surface_get_array_len(0)," вершин за ",Time.get_ticks_msec()-start," мс")
	await process_frame
	quit()

func bake(m: ArrayMesh, radius: float, key: String) -> ArrayMesh:
	var world := Node3D.new()
	root.add_child(world)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var polygon := m.create_trimesh_shape()
	polygon.backface_collision = true
	shape.shape = polygon
	world.add_child(body)
	body.add_child(shape)
	await physics_frame
	await physics_frame
	var space := world.get_world_3d().direct_space_state
	var array := m.surface_get_arrays(0)
	var pos: PackedVector3Array = array[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = array[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = array[Mesh.ARRAY_COLOR]
	var triangles: PackedInt32Array = array[Mesh.ARRAY_INDEX]
	var query := PhysicsRayQueryParameters3D.new()
	query.hit_back_faces = true
	var directions := PackedVector3Array()
	for i in RAYS:
		# Равномерный диск, поднятый на полусферу. Получаем косинусное взвешивание.
		var r := sqrt((i+0.5)/float(RAYS))
		var a := i*2.39996323
		directions.append(Vector3(r*cos(a),r*sin(a),sqrt(1.0-r*r)))
	var visibility := PackedFloat32Array()
	for i in pos.size():
		var n := normals[i].normalized()
		# Для виниловой наклейки на лопатке отбрасываем только тень бортиков.
		var decal := key=="body0" and absf(pos[i].x)<0.056 and pos[i].y>0.215 and pos[i].y<0.340 and pos[i].z>0.0
		var p := pos[i]+n*(0.0065 if decal else 0.00055)
		var local := Basis(Quaternion(Vector3.BACK,n))
		var occlusion := 0.0
		query.from = p
		for ray in directions:
			query.to = p+(local*ray)*radius
			var result := space.intersect_ray(query)
			if not result.is_empty():
				var distance := p.distance_to(result.position)
				occlusion += 1.0-smoothstep(0.0,radius,distance)
		visibility.append(1.0-0.77*occlusion/RAYS)
	# Сглаживание соседних проб в пределах одной небольшой грани.
	var accumulated := visibility.duplicate()
	var totals := PackedFloat32Array()
	totals.resize(visibility.size())
	totals.fill(1.0)
	for i in range(0,triangles.size(),3):
		for j in 3:
			var a := triangles[i+j]
			var b := triangles[i+(j+1)%3]
			var k := 0.11*(1.0-smoothstep(0.002,0.011,pos[a].distance_to(pos[b])))
			totals[a] += k
			totals[b] += k
			accumulated[a] += k*visibility[b]
			accumulated[b] += k*visibility[a]
	for i in pos.size():
		colors[i].a *= accumulated[i]/totals[i]
	array[Mesh.ARRAY_COLOR] = colors
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,array)
	world.queue_free()
	return result
