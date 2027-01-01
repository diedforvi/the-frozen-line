extends Node
## Opt-in passive decoration. No automatic discovery, RNG global, physics,
## input, save/load, IO or scene-wide settings. Call bind only for known-safe
## mounts. The host supplies the player car index on change (not every frame).
const Recipes = preload("detail_catalog.gd")
const Factory = preload("batch_factory.gd")
const LAST_CAR := 499
const MAX_RADIUS := 3

var _seed: int = 17011
var _enabled := true
var _reduced := false
var _focus := -100
var _radius := 2
var _bindings: Dictionary = {}
var _views: Dictionary = {}
var _factory := Factory.new()

func setup(world_seed: int, radius: int = 2, reduced_detail: bool = false) -> void:
	var rr := clampi(radius,0,MAX_RADIUS)
	if _seed == world_seed and _radius == rr and _reduced == reduced_detail:
		return
	_seed = world_seed
	_radius = rr
	_reduced = reduced_detail
	_rebuild_window()

func set_enabled(value: bool) -> void:
	if _enabled == value:
		return
	_enabled = value
	_rebuild_window()

func set_focus_index(car_index: int) -> void:
	# A negative index means outside the train. A huge index does not wrap.
	var n := car_index if _valid(car_index) else -100
	if n == _focus:
		return
	_focus = n
	_sync_window()

func bind_body(car_index: int, host: Node3D, safe_mount: Transform3D, family_override: int = -1) -> void:
	_bind(car_index,&"body",host,safe_mount,family_override)

func bind_trackside(car_index: int, static_ground: Node3D, safe_mount: Transform3D) -> void:
	_bind(car_index,&"ground",static_ground,safe_mount,-1)

func unbind_car(car_index: int) -> void:
	_detach(car_index)
	_bindings.erase(car_index)

func clear_bindings() -> void:
	for i: int in _views.keys():
		_detach(i)
	_bindings.clear()

func get_statistics() -> Dictionary:
	var pieces := 0
	var batches := 0
	for i: int in _views:
		for branch in _views[i].nodes:
			if not is_instance_valid(branch):
				continue
			for c in branch.get_children():
				if c is MultiMeshInstance3D:
					batches += 1
					pieces += c.multimesh.instance_count
	return {"registered":_bindings.size(),"visible_indices":_views.size(),"batches":batches,"instances":pieces}

func _exit_tree() -> void:
	# Siblings may be in the middle of world teardown; do not remove their
	# children synchronously from inside SceneTree's recursive exit.
	for i: int in _views.keys():
		for n in _views[i].nodes:
			if is_instance_valid(n):
				n.visible = false
				n.queue_free()
	_views.clear()
	_bindings.clear()

static func _valid(i: int) -> bool:
	return i >= 0 and i <= LAST_CAR

static func _usable_frame(t: Transform3D) -> bool:
	if not t.is_finite():
		return false
	# Discard shears/non-unit axes and pathological input, not valid positions.
	return absf(t.basis.determinant()-1.0)<0.012 and t.basis.is_conformal() and absf(t.basis.x.length()-1.0)<0.005

func _bind(i: int, kind: StringName, host: Node3D, mount: Transform3D, family: int) -> void:
	if not _valid(i) or not is_instance_valid(host) or not _usable_frame(mount):
		return
	var refs: Dictionary = _bindings.get(i,{})
	# Render instances never retain a strong host reference; unbind on stream-out.
	refs[kind] = {"host":weakref(host),"mount":mount,"family":family}
	_bindings[i] = refs
	_detach(i)
	_sync_one(i)

func _rebuild_window() -> void:
	for i: int in _views.keys():
		_detach(i)
	_sync_window()

func _sync_window() -> void:
	for i: int in _views.keys():
		if not _enabled or not _valid(_focus) or absi(i-_focus)>_radius:
			_detach(i)
	if not _enabled or not _valid(_focus):
		return
	for i in range(maxi(0,_focus-_radius),mini(LAST_CAR,_focus+_radius)+1):
		_sync_one(i)

func _sync_one(i: int) -> void:
	if not _enabled or not _valid(_focus) or absi(i-_focus)>_radius or not _bindings.has(i):
		return
	var high := absi(i-_focus) <= 1 and not _reduced
	if _views.has(i) and _views[i].high == high:
		return
	_detach(i)
	var nodes: Array[Node3D] = []
	var refs: Dictionary = _bindings[i]
	for kind: StringName in refs.keys():
		var entry: Dictionary = refs[kind]
		var host := (entry.host as WeakRef).get_ref() as Node3D
		if host == null or host.is_queued_for_deletion():
			refs.erase(kind)
			continue
		var parts: Array = Recipes.body_recipe(i,_seed,high,entry.family) if kind==&"body" else Recipes.ground_recipe(i,_seed,high)
		var node := Node3D.new()
		node.name = "VAtmosBody" if kind==&"body" else "VAtmosTrackside"
		node.transform = entry.mount
		_factory.populate(node,parts)
		host.add_child(node)
		nodes.append(node)
	if refs.is_empty():
		_bindings.erase(i)
	if not nodes.is_empty():
		_views[i] = {"high":high,"nodes":nodes}

func _detach(i: int) -> void:
	if not _views.has(i):
		return
	for n in _views[i].nodes:
		if is_instance_valid(n):
			# Hide synchronously, free safely at frame end.
			n.visible = false
			# Remove from host now so same-frame rebinding cannot duplicate nodes.
			var parent: Node = n.get_parent()
			if parent != null:
				parent.remove_child(n)
			n.queue_free()
	_views.erase(i)
