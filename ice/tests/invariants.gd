extends SceneTree
## Deterministic stress tests of the shipped API. No campaign files are accessed.
const Ice = preload("res://ice/ice.gd")
const Field = preload("res://ice/field.gd")
const Surface = preload("res://ice/surface.gd")
var errors := 0
var checks := 0
var random := RandomNumberGenerator.new()

func _init() -> void:
	exercise.call_deferred()

func exercise() -> void:
	random.seed = 977
	_angled_cuts()
	_limits()
	await _atomic_swaps()
	await _tunnel()
	await _streaming()
	print("invariants ", checks, " checks, ", errors, " failed")
	quit(1 if errors > 0 else 0)

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(message)

func _angled_cuts() -> void:
	var f := Field.new()
	f.setup(4, 3.0, {})
	var point := Vector3(2.94, 1.94, 1.30)
	var r := Vector3(1.13, 0.39, 0.27)
	for direction: Vector3 in [Vector3.BACK, Vector3.UP, Vector3(-1,1,1).normalized(), Vector3(0.01,-1.0,0.0).normalized()]:
		var data := f.snapshot()
		var trial := Field.new()
		trial.setup(4,3., data)
		var total := trial.cut(point, r, 100000., direction)
		var expected := 4.0 / 3.0 * PI * r.x * r.y * r.z * Field.DENSITY
		print("angled ", direction, " kg ",total," analytical ",expected)
		check(absf(total - expected) < expected * 0.13, "angled bore keeps volume")
		check(not trial.contains(point + direction), "longitudinal bore")
		var cross_axis := direction.cross(Vector3.RIGHT).normalized()
		check(trial.contains(point + cross_axis * 0.71), "across the bore")
		check(trial.cut(point, r, 100000., -direction) <= .00005, "inverse orientation same brush")
		var before := trial.signs.duplicate()
		trial.index_signs()
		check(trial.signs == before, "signs match after oriented stroke")

func _limits() -> void:
	var f := Field.new()
	f.setup(12, 1.86, {})
	var total := f.left_kg
	var largest := 0.0
	for i in 180:
		if f.cleared:
			break
		var budget: float = [0.,0.005,0.1,1.,4.,100.,460.,1700.][i % 8]
		var point := Vector3(random.randf_range(1.5, 3.6), random.randf_range(0.0,4.8), random.randf_range(-10,10))
		if i % 11 == 0:
			point = f.next_target()
		var axes := Vector3(random.randf_range(.27, 3.6),random.randf_range(.15,2.7),random.randf_range(.22,2.0))
		var direction := Vector3(random.randfn(),random.randfn(),random.randfn()).normalized()
		var given := f.cut(point, axes, budget, direction)
		total -= given
		check(given >= 0.0 and given <= budget, "never overfill")
		check(f.cleared or absf(total - f.left_kg) < .001, "ledger delta")
		if i % 19 == 18:
			var mass := _mass(f)
			largest = maxf(largest, absf(mass - f.left_kg))
			var saved := f.snapshot()
			var restored := Field.new()
			restored.setup(12,1.86,saved)
			check(restored.values == f.values and restored.signs == f.signs, "save and restore both masks")
			check(restored.next_target() == f.next_target(), "robot resumes in same cell")
			check(restored.snapshot() == saved, "restored bytes")
			f = restored
	print("largest cumulative volume mismatch ", largest, " kg")
	check(largest < .01, "voxel integral reconciles")

func _mass(f: Field) -> float:
	var volume := 0.0
	for v in f.values:
		volume += v
	return volume * Field.SAMPLE_MASS

func _atomic_swaps() -> void:
	var ice := Ice.new()
	root.add_child(ice)
	ice.position.z = -9980.0
	ice.setup(499,5,2.3,{},true)
	var first := Time.get_ticks_usec()
	var point := Vector3(3.66,2.4,-9977.0)
	var total := 0.
	for i in 5:
		total += ice.dig(point,Vector3(3.1,1.31,1.97),5000.,Vector3(-1,.11,.44))
		point.z -= 1.2
	check(ice.is_rebuilding(), "large strokes pending")
	var saved := ice.get_state()
	print("overlapping strokes mass ", total, " initial ", (Time.get_ticks_usec()-first)*.001, "ms")
	var frames := 0
	# В режиме --fixed-fps 300 кадров пустой сцены занимают несколько
	# миллисекунд. Рабочий поток обрабатывает поле в реальном времени.
	var deadline := Time.get_ticks_msec()+5000
	while ice.is_rebuilding() and Time.get_ticks_msec()<deadline:
		await process_frame
		frames += 1
	check(not ice.is_rebuilding(), "async mesh completed")
	print("worker completed in ", frames, " frames")
	check(ice.get_state() == saved, "mesh worker never mutates density")
	_check_geometry(ice)
	for j in 35:
		point = Vector3(random.randf_range(2.,3.8), random.randf_range(.3,4.3), -9980.0+random.randf_range(-9.7,9.7))
		var radius := Vector3.ONE * random.randf_range(.15,.83)
		ice.dig(point,radius,random.randf_range(0.2,80.))
	ice.flush_mesh()
	_check_geometry(ice)
	ice.queue_free()
	await process_frame

func _check_geometry(ice: Ice) -> void:
	var f := ice._field
	var dims := (f.dimensions - Vector3i.ONE * 2) / ice._span + Vector3i.ONE
	for z in dims.z:
		for y in dims.y:
			for x in dims.x:
				var block := Vector3i(x,y,z)
				var fresh := Surface.extract(f, block, ice._span)
				check(ice._chunks.has(block) == not fresh.is_empty(), "presence %s" % block)
				if fresh.is_empty() or not ice._chunks.has(block):
					continue
				var body: StaticBody3D = ice._chunks[block]
				var mesh: ArrayMesh = body.get_child(0).mesh
				var gpu := mesh.surface_get_arrays(0)
				check(gpu[Mesh.ARRAY_VERTEX] == fresh[Mesh.ARRAY_VERTEX], "incremental vertices %s" % block)
				check(gpu[Mesh.ARRAY_INDEX] == fresh[Mesh.ARRAY_INDEX], "incremental topology %s" % block)
				var collision: ConcavePolygonShape3D = body.get_child(1).shape
				# Mesh.get_faces() rounds to 0.0001 m when building TriangleMesh.
				# Check the actual unrounded rendering buffer instead.
				var vertices: PackedVector3Array = gpu[Mesh.ARRAY_VERTEX]
				var indices: PackedInt32Array = gpu[Mesh.ARRAY_INDEX]
				var faces := collision.get_faces()
				var exact := faces.size() == indices.size()
				for i in mini(faces.size(),indices.size()):
					if faces[i] != vertices[indices[i]]:
						exact = false
						break
				check(exact, "same triangles for collider %s" % block)

func _tunnel() -> void:
	var ice := Ice.new()
	root.add_child(ice)
	ice.setup(4,2,3.0,{},true)
	var space := ice.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = 2
	var player := CapsuleShape3D.new()
	player.radius = .31
	player.height = 1.76
	query.shape = player
	query.transform = Transform3D(Basis.IDENTITY, Vector3(3.0,1.8,0.0))
	await physics_frame
	await physics_frame
	var origin := Vector3(3,1.8,0)
	var path := Vector3(0.08,0.03,1.0).normalized()
	var start := origin - path * 3.0
	var end := origin + path * 3.0
	var front := PhysicsRayQueryParameters3D.create(Vector3(7,1.80,0),origin,2)
	check(not space.intersect_ray(front).is_empty(), "ice face before drilling")
	ice.dig(origin, Vector3(5.1,1.42,0.72),50000.,path)
	ice.flush_mesh()
	await physics_frame
	await physics_frame
	query.transform.origin = start
	query.motion = end - start
	var motion := space.cast_motion(query)
	check(motion.size() == 2 and motion[0] > 0.999, "player capsule passes through angled tunnel")
	query.transform.origin = start + Vector3.UP * 0.93
	var blocked := space.cast_motion(query)
	var ceiling := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.UP*2., 2)
	var roof := space.intersect_ray(ceiling)
	check(not roof.is_empty() and roof.position.y < 3.4, "intact roof over tunnel")
	var floor_query := PhysicsRayQueryParameters3D.create(origin, origin - Vector3.UP*2., 2)
	var floor_hit := space.intersect_ray(floor_query)
	check(not floor_hit.is_empty() and floor_hit.position.y > 0.15, "intact floor under tunnel")
	print("capsule cast ", motion, " offset ", blocked)
	ice.queue_free()
	await process_frame

func _streaming() -> void:
	var ice := Ice.new()
	root.add_child(ice)
	ice.setup(42,1,1.15,{},false)
	ice.prewarm()
	while not ice.is_warm():
		await process_frame
	ice.promote()
	var kg := ice.dig(ice.next_target(),Vector3(5.6,4.1,3.7),4700.)
	var state := ice.get_state()
	ice.demote()
	check(kg > 0. and not ice.is_rebuilding() and ice.get_state() == state, "demote during update")
	ice.prewarm()
	ice.promote()
	check(ice.get_state() == state, "promote during prewarm")
	var remote := Ice.new()
	remote.setup_robot(42,1,1.15,state)
	var chunks := 0
	while not remote.is_clear() and chunks < 300:
		var target := remote.next_target()
		var worker := remote.dig(target,Vector3(3.6,2.7,2.01),1200.)
		var active := ice.dig(target,Vector3(3.6,2.7,2.01),1200.)
		check(worker == active and worker > 0., "same active/remote dig")
		chunks += 1
	check(ice.is_clear() and ice._chunks.is_empty() and not ice.is_rebuilding(), "cleared while busy")
	check(not ice.get_state().has("field") and ice.progress() == 1., "compact completed state")
	remote.free()
	ice.queue_free()
	await process_frame
