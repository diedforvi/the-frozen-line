extends Node3D
## Optional presentation layer. Disabled by default; no autoload and no side effects
## on WorldEnvironment, Light3D, random streams, input, physics, gameplay or saves.
## Host may use the samples with its own snow instead of creating another emitter.

const Cycle = preload("res://addons/veronika_atmosphere/weather/weather_cycle.gd")
const HostProfile = preload("res://addons/veronika_atmosphere/weather/host_profile.gd")
const SNOW_SHADER = preload("res://addons/veronika_atmosphere/weather/flurries.gdshader")
const HAZE_SHADER = preload("res://addons/veronika_atmosphere/weather/far_veil.gdshader")
const CAP := 640
const MIN_R := 150.0
const SAMPLE_INTERVAL := 0.12

signal mood_sampled(sample: Dictionary)

@export var weather_seed: int = 17041
@export var start_seconds: float = 0.0
@export var enabled := false:
	set(value):
		enabled = value
		if is_node_ready():
			_sync()
@export var own_flurries := false:
	set(value):
		own_flurries = value
		if is_node_ready():
			_sync()
@export var own_horizon := false:
	set(value):
		own_horizon = value
		if is_node_ready():
			_sync()
@export var reduced_motion := false:
	set(value):
		reduced_motion = value
		if is_node_ready():
			_sync()
@export_range(0.0,1.0,0.01) var exposure := 1.0:
	set(value):
		exposure = clampf(value,0.0,1.0) if is_finite(value) else 0.0
		if is_node_ready():
			_sync()
@export_range(0.0,1.0,0.01) var daylight := 1.0:
	set(value):
		daylight = clampf(value,0.0,1.0) if is_finite(value) else 1.0
		if is_node_ready():
			_sync()
@export var ground_y: float = 0.0
@export_range(16, 640, 1) var flake_budget: int = 448:
	set(value):
		flake_budget = clampi(value,16,CAP)
		if is_node_ready() and _snow != null:
			_build_multimesh()
			_sync()

var _anchor: Node3D
var _snow: MultiMeshInstance3D
var _haze: MeshInstance3D
var _snow_mat: ShaderMaterial
var _haze_mat: ShaderMaterial
var _seconds := 0.0
var _preview := -1
var _host_mode := -1
var _transition_started := -1.0
var _transition_from: Dictionary = {}
var _sample: Dictionary = {}
var _since_sample := SAMPLE_INTERVAL
var _held := false
var _inside_sync := false
var _camera_fallback := true

func _ready() -> void:
	top_level = true
	global_basis = Basis.IDENTITY
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_seconds = maxf(start_seconds, 0.0) if is_finite(start_seconds) else 0.0
	_resample()
	_sync()

## With allow_camera_fallback=false, a freed/unset anchor hides local visuals.
func bind_anchor(target: Node3D, allow_camera_fallback := true) -> void:
	_anchor = target
	_camera_fallback = allow_camera_fallback
	if is_node_ready():
		_sync()

func set_seed_value(value: int) -> void:
	weather_seed = value
	if _snow != null:
		_build_multimesh()
	seek_weather(_seconds)

func seek_weather(seconds: float) -> void:
	_seconds = maxf(seconds,0.0) if is_finite(seconds) else 0.0
	_resample()
	if is_node_ready():
		_sync()

## Use for the demo or art direction only. -1 returns to the seeded natural cycle.
func preview_regime(index: int) -> void:
	_host_mode = -1
	_transition_from.clear()
	_preview = clampi(index,-1,4)
	seek_weather(_seconds)

## Attach only the optional far backdrop to an existing game atmosphere, without
## a second emitter or independent weather clock. Host owns clock, saves and macro
## weather. Call at existing sky update interval; camera tracking stays per-frame.
## At restore/teleport pass snap=true to avoid blending an unrelated old profile.
func set_host_weather(weather_id: int, elapsed: float, snap := false) -> void:
	var t := maxf(elapsed,0.0) if is_finite(elapsed) else 0.0
	if weather_id < 0 or weather_id > 3:
		# A future host mode is not one of our presets. Stay attached but silent,
		# with no competing renderer until the host supplies a known mode again.
		_host_mode = -2
		_transition_from.clear()
		_seconds = t
		if own_flurries:
			own_flurries = false
		_resample()
		if is_node_ready():
			_sync()
		return
	var mode := weather_id
	var jump := snap or _host_mode < 0 or t < _seconds or t-_seconds > 4.0
	if jump:
		_transition_from.clear()
	elif _host_mode != mode:
		_transition_from = _sample.duplicate()
		_transition_started = t
	_host_mode = mode
	_preview = -1
	if own_flurries:
		own_flurries = false
	_seconds = t
	_resample()
	if is_node_ready():
		_sync()

## Hold during a host's custom pause/cinematic without changing tree pause policy.
func set_clock_held(value: bool) -> void:
	_held = value

func get_sample() -> Dictionary:
	return _sample.duplicate()

func get_weather_seconds() -> float:
	return _seconds

func get_draw_state() -> Dictionary:
	return {"snow_visible": _snow != null and _snow.visible,
		"horizon_visible": _haze != null and _haze.visible,
		"mesh_instances": _snow.multimesh.instance_count if _snow != null else 0,
		"drawn_instances": _snow.multimesh.visible_instance_count if _snow != null and _snow.visible else 0,
		"surface_budget": int(_snow != null and _snow.visible) + int(_haze != null and _haze.visible)}

func _target() -> Node3D:
	if is_instance_valid(_anchor) and _anchor.is_inside_tree() and not _anchor.is_queued_for_deletion():
		return _anchor
	return get_viewport().get_camera_3d() if _camera_fallback else null

func _resample() -> void:
	if _host_mode == -2:
		_sample = {"regime":-1, "title":"Неизвестный режим", "snowfall":0.0, "wind":Vector2.ZERO, "gust":0.0, "haze":0.0, "light_multiplier":1.0, "cycle_seconds":_seconds}
	elif _host_mode >= 0:
		_sample = HostProfile.host_mood(weather_seed,_seconds,_host_mode)
		if not _transition_from.is_empty():
			var w := smoothstep(0.0,18.0,_seconds-_transition_started)
			if w >= 1.0:
				_transition_from.clear()
			else:
				for k in ["snowfall","haze","light_multiplier","gust"]:
					_sample[k] = lerpf(float(_transition_from[k]),float(_sample[k]),w)
				_sample.wind = (_transition_from.wind as Vector2).lerp(_sample.wind,w)
				if w < 0.5:
					_sample.regime = _transition_from.regime
					_sample.title = _transition_from.title
	else:
		_sample = Cycle.sample_at(weather_seed,_seconds,_preview)
	_since_sample = 0.0

func _process(delta: float) -> void:
	if not enabled or _held:
		return
	if _host_mode != -1:
		_sync(false)
		return
	_seconds += delta
	_since_sample += delta
	var publish := _since_sample >= SAMPLE_INTERVAL
	if publish:
		_resample()
	_sync(false)
	# At most roughly eight notifications/second. No signal if no observers.
	# Hold off publication indoors: the host must explicitly restore its base look.
	if publish and exposure > 0.0 and mood_sampled.has_connections():
		mood_sampled.emit(get_sample())

func _sync(_from_setter := true) -> void:
	if _inside_sync:
		return
	_inside_sync = true
	set_process(enabled)
	var target: Node3D = _target()
	var show_field := enabled and exposure > 0.0 and _host_mode != -2 and is_instance_valid(target)
	if show_field:
		global_position = target.global_position
	if show_field and own_flurries and not reduced_motion and _snow == null:
		_make_snow()
	if show_field and own_horizon and _haze == null:
		_make_veil()
	if _snow != null:
		_snow.visible = show_field and own_flurries and not reduced_motion
		if _snow.visible:
			var adv: Vector2 = Cycle.drift_at(weather_seed,_seconds)
			var a := global_position
			_snow_mat.set_shader_parameter("anchor_world",a)
			_snow_mat.set_shader_parameter("drift",Vector2(fposmod(adv.x,24.0),fposmod(adv.y,24.0)))
			_snow_mat.set_shader_parameter("field_time",fposmod(_seconds,768.0))
			_snow_mat.set_shader_parameter("ground_y",ground_y)
			_snow_mat.set_shader_parameter("daylight",daylight)
			_snow_mat.set_shader_parameter("exposure",exposure)
			_snow_mat.set_shader_parameter("snowfall",_sample.snowfall)
			_snow_mat.set_shader_parameter("wind",_sample.wind)
			_snow_mat.set_shader_parameter("gust",_sample.gust)
			_snow.multimesh.visible_instance_count = clampi(ceili((float(_sample.snowfall)+0.05)*flake_budget),0,flake_budget)
	if _haze != null:
		_haze.visible = show_field and own_horizon
		if _haze.visible:
			_haze_mat.set_shader_parameter("haze",_sample.haze)
			_haze_mat.set_shader_parameter("snowfall",_sample.snowfall)
			_haze_mat.set_shader_parameter("exposure",exposure)
			_haze_mat.set_shader_parameter("gust",0.0 if reduced_motion else _sample.gust)
			_haze_mat.set_shader_parameter("daylight",daylight)
			_haze_mat.set_shader_parameter("phase",0.0 if reduced_motion else fposmod(_seconds*0.037,TAU))
	_inside_sync = false

func _make_snow() -> void:
	_snow = MultiMeshInstance3D.new()
	_snow.name = "Flurries"
	_snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_snow.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_snow.custom_aabb = AABB(Vector3(-12.2,-6.2,-12.2),Vector3(24.4,12.4,24.4))
	_snow_mat = ShaderMaterial.new()
	_snow_mat.shader = SNOW_SHADER
	_snow.material_override = _snow_mat
	add_child(_snow)
	_build_multimesh()

func _build_multimesh() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var unit := QuadMesh.new()
	unit.size = Vector2(2.0,2.0)
	mm.mesh = unit
	mm.instance_count = flake_budget
	var rng := RandomNumberGenerator.new()
	rng.seed = weather_seed
	for i in flake_budget:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(),rng.randf(),rng.randf(),(i+0.5)/flake_budget))
	_snow.multimesh = mm

func _make_veil() -> void:
	_haze = MeshInstance3D.new()
	_haze.name = "DistantVeil"
	_haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_haze.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a0 := TAU*float(i)/48.0
		var a1 := TAU*float(i+1)/48.0
		var base0 := Vector3(cos(a0),0,sin(a0))*MIN_R
		var base1 := Vector3(cos(a1),0,sin(a1))*MIN_R
		var verts := [base0+Vector3.DOWN*24,base0+Vector3.UP*171,base1+Vector3.UP*171,
			base1+Vector3.UP*171,base1+Vector3.DOWN*24,base0+Vector3.DOWN*24]
		for k in 6:
			strip.set_uv(Vector2(0.0,1.0 if k in [1,2,3] else 0.0))
			strip.add_vertex(verts[k])
	_haze.mesh = strip.commit()
	_haze_mat = ShaderMaterial.new()
	_haze_mat.shader = HAZE_SHADER
	_haze.material_override = _haze_mat
	add_child(_haze)
