## Необязательная визуальная надстройка. Экземпляр на один загруженный двор.
## Не владеет состоянием игры, персонажами и путями, не ищет узлы по именам.
extends Node3D

const Score := preload("res://addons/veronika_atmosphere/station_life/gesture_score.gd")
const Workshop := preload("res://addons/veronika_atmosphere/station_life/prop_workshop.gd")
const MAX_PROPS := 3
const MAX_RESIDENTS := 4
const STEP := 1.0 / 20.0
const OUTSIDE := 40.0
const INSIDE := 34.0
var _station: StringName = &""
var _seed_value := 0
var _enabled := false
var _driven := false
var _reduce := false
var _quiet := false
var _observer: WeakRef
var _props: Dictionary = {}
var _actors: Dictionary = {}
var _clock := 0.0
var _pending := 0.0
var _workshop := Workshop.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_sync_processing()

## Configure is a lifecycle boundary: old visuals/channels are removed. A running
## game should call this once per yard load, NOT each frame. Missing observer = hidden.
func configure(station_id: StringName, seed_value: int, observer: Node3D) -> void:
	clear()
	_station = station_id
	_seed_value = seed_value
	set_observer(observer)

func set_observer(node: Node3D) -> void:
	_observer = weakref(node) if is_instance_valid(node) else null
	_refresh()

func set_enabled(value: bool) -> void:
	if _enabled == value:
		return
	_enabled = value
	_pending = 0.0
	_refresh()
	_sync_processing()

## Reduced motion leaves solid dressing visible, but stops steam, sway and body gestures.
func set_reduced_motion(value: bool) -> void:
	if _reduce == value:
		return
	_reduce = value
	_refresh()

## For cinematics, conversation UI, paused economy, title, loading or any moment
## requiring silence. Keeps stationary scenery but suppresses all visible movement.
func set_quiet(value: bool) -> void:
	if _quiet == value:
		return
	_quiet = value
	_pending = 0.0
	_refresh()

func set_resident_busy(key: StringName, busy: bool) -> void:
	if _actors.has(key) and _actors[key].busy != busy:
		_actors[key].busy = busy
		_refresh()

## marker origin is floor, +Y up, -Z front; marker must be picked by a level designer.
## No automatic placement, collision, light, sound, process callback or material edits on host.
func register_prop(key: StringName, marker: Node3D, style: StringName) -> bool:
	if not _valid_registration(key, marker) or _props.size() >= MAX_PROPS or style not in Workshop.STYLES:
		return false
	var phase := Score.phase_for(_station, key, _seed_value)
	var bundle := _workshop.build(style, floori(phase * 3.0))
	var visual: Node3D = bundle.visual
	visual.visible = false
	marker.add_child(visual)
	_props[key] = {"marker":weakref(marker), "visual":weakref(visual), "parts":bundle.parts, "style":style, "phase":phase, "near":false}
	_refresh()
	_sync_processing()
	return true

## Read-only reference to a resident. Only sample_pose() exposes optional rotations;
## the host's own pose writer chooses whether/how to compose them on decorative joints.
func register_resident(key: StringName, resident: Node3D, motif: StringName) -> bool:
	if not _valid_registration(key, resident) or _actors.size() >= MAX_RESIDENTS or motif not in Score.MOTIFS:
		return false
	_actors[key] = {"marker":weakref(resident), "motif":motif, "phase":Score.phase_for(_station, key, _seed_value), "busy":false, "near":false, "pose":Score.ZERO.duplicate()}
	_refresh()
	_sync_processing()
	return true

func _valid_registration(key: StringName, source: Node3D) -> bool:
	return key != &"" and is_instance_valid(source) and not source.is_queued_for_deletion() and not _props.has(key) and not _actors.has(key)

## Returns new dictionary, radians, never writes originals. Compose with host's
## absolute base pose. Never add frame-to-frame. Unknown/busy/out-of-range -> neutral.
func sample_pose(key: StringName) -> Dictionary:
	if not _actors.has(key) or not _enabled or _quiet or _reduce or not is_inside_tree() or not is_visible_in_tree() or get_tree().paused:
		return Score.ZERO.duplicate()
	var r: Dictionary = _actors[key]
	var source: Node3D = r.marker.get_ref()
	if not _live(source) or not source.is_visible_in_tree() or not _live(_viewer()):
		return Score.ZERO.duplicate()
	return r.pose.duplicate()

func remove_anchor(key: StringName) -> void:
	if _props.has(key):
		_retire(_props[key])
		_props.erase(key)
	_actors.erase(key)
	_sync_processing()

func clear() -> void:
	for key in _props:
		_retire(_props[key])
	_props.clear()
	_actors.clear()
	_clock = 0.0
	_pending = 0.0
	_sync_processing()

func _retire(slot: Dictionary) -> void:
	var visual: Node3D = slot.visual.get_ref()
	if is_instance_valid(visual) and not visual.is_queued_for_deletion():
		visual.hide()
		visual.queue_free()

func _exit_tree() -> void:
	clear()

func _viewer() -> Node3D:
	return _observer.get_ref() as Node3D if _observer != null else null

func _live(n: Node3D) -> bool:
	return is_instance_valid(n) and not n.is_queued_for_deletion() and n.is_inside_tree()

## The host may pause its simulation without pausing SceneTree. In production,
## enable this mode and call advance(dt) only from the same authoritative yard tick.
func set_host_driven(value: bool) -> void:
	_driven = value
	_pending = 0.0
	_sync_processing()

func _sync_processing() -> void:
	set_process(not _driven and _enabled and (not _props.is_empty() or not _actors.is_empty()))

func _process(delta: float) -> void:
	advance(delta)

## Public to support a deterministic isolated test; normally driven by _process.
## A stalled window does not replay a backlog of gestures when made visible again.
func advance(delta: float) -> void:
	if not _enabled or not is_inside_tree() or get_tree().paused or not is_finite(delta) or delta <= 0.0:
		return
	var dt := minf(delta, 0.2)
	if not _quiet and not _reduce:
		_clock += dt
	_pending += dt
	if _pending + 0.000001 < STEP:
		return
	_pending = fposmod(_pending, STEP)
	_refresh()

func _refresh() -> void:
	var eye := _viewer()
	var on := _enabled and _live(eye) and is_inside_tree() and is_visible_in_tree()
	var animate := on and not _quiet and not _reduce and not get_tree().paused
	var stale: Array[StringName] = []
	for key in _props:
		var s: Dictionary = _props[key]
		var marker := s.marker.get_ref() as Node3D
		var visual := s.visual.get_ref() as Node3D
		if not is_instance_valid(marker) or marker.is_queued_for_deletion() or not is_instance_valid(visual) or visual.is_queued_for_deletion():
			stale.append(key)
			continue
		var within := on and _live(marker) and marker.is_visible_in_tree() and _within(eye, marker, s.near)
		s.near = within
		visual.visible = within
		if within:
			_set_motion(s, animate)
	for key in _actors:
		var r: Dictionary = _actors[key]
		var m := r.marker.get_ref() as Node3D
		if not is_instance_valid(m) or m.is_queued_for_deletion():
			stale.append(key)
			continue
		var near := on and _live(m) and m.is_visible_in_tree() and _within(eye, m, r.near)
		r.near = near
		if animate and near and not r.busy:
			var pose := Score.sample(r.motif, _clock, r.phase)
			# Foreground only; fade to neutral well before geometry is culled.
			var weight := 1.0 - smoothstep(13.0, 24.0, eye.global_position.distance_to(m.global_position))
			for joint in pose:
				pose[joint] = Vector3(pose[joint]) * weight
			r.pose = pose
		else:
			r.pose = Score.ZERO.duplicate()
	for key in stale:
		remove_anchor(key)

func _within(eye: Node3D, source: Node3D, was_near: bool) -> bool:
	var cutoff := OUTSIDE if was_near else INSIDE
	return eye.global_position.distance_squared_to(source.global_position) <= cutoff * cutoff

func _set_motion(s: Dictionary, animate: bool) -> void:
	var phase: float = s.phase
	var t := _clock + phase * 25.0
	match s.style:
		&"tea_break":
			var steam: Node3D = s.parts[0]
			steam.visible = animate
			steam.rotation.y = 0.28 * sin(t*0.65) if animate else 0.0
			steam.scale.y = 0.94 + 0.09*sin(t*0.88) if animate else 1.0
		&"drying_mittens":
			for i in s.parts.size():
				var g: Node3D = s.parts[i]
				var wave := sin(t*1.12 + i*0.92) * (0.44 + 0.56*pow(maxf(0.0,sin(t*0.29)),2.0))
				g.rotation.x = 0.083*wave if animate else 0.0
				g.rotation.z = 0.037*sin(t*0.91 + i*1.55) if animate else 0.0
		&"brush_rack":
			var brush: Node3D = s.parts[0]
			var gust := pow(maxf(0.0,sin(t*0.31)),3.0)
			brush.rotation.z = -0.07 + (0.034*gust*sin(t*2.35) if animate else 0.0)

## Instrumentation for QA; no references or mutable record dictionaries escape.
func stats() -> Dictionary:
	var visible_props := 0
	for k in _props:
		var visual := _props[k].visual.get_ref() as Node3D
		if is_instance_valid(visual) and visual.visible:
			visible_props += 1
	return {"props":_props.size(), "residents":_actors.size(), "visible_props":visible_props, "elapsed":_clock, "enabled":_enabled, "reduced_motion":_reduce, "quiet":_quiet}
