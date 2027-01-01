extends Node3D
const G=preload("res://world/geometry.gd")
var env:=Environment.new()
var sun:=DirectionalLight3D.new()
var sky_mat:=ShaderMaterial.new()
var particles:GPUParticles3D
var snow_settings:ParticleProcessMaterial
var mountains:=preload("res://landmarks/ridges.gd").new()
var daylight:=1.0
var wind:=0.22
var time:=0.0
var timer:=0.
var quality:=1
var draw_snow:=true

# Дополнительное оформление использует тот же эмиттер. Погода игры и звук не меняются.
const MOOD_PATH := "res://addons/veronika_atmosphere/weather/host_profile.gd"
const MOOD_SEED := 17041
var _mood_profile: Script
var _mood_in_game := false
var _mood_exterior := false
var _mood_applied := false
var _mood_base_valid := false
var _mood_elapsed := 0.0
var _mood_weather := 0
var _mood_ratio := 0.0
var _mood_gravity := Vector3.ZERO
var _mood_energy := 0.0
var _mood_sky := 0.08
var _mood_permitted := (not OS.get_cmdline_user_args().has("--no-veronika-atmosphere")
		and not OS.get_cmdline_user_args().has("--no-veronika-weather"))

func set_route_mood(enabled:bool) -> void:
	_mood_in_game = enabled and _mood_permitted
	if _mood_in_game and _mood_profile == null and ResourceLoader.exists(MOOD_PATH):
		_mood_profile = load(MOOD_PATH) as Script
	_refresh_route_mood()

func leave_route_mood() -> void:
	# Постановочная камера использует исходное оформление.
	_mood_exterior=false
	_refresh_route_mood()

func _refresh_route_mood() -> void:
	if not _mood_base_valid:return
	if _mood_applied:
		particles.amount_ratio=_mood_ratio
		snow_settings.gravity=_mood_gravity
		sun.light_energy=_mood_energy
		env.fog_sky_affect=_mood_sky
		_mood_applied=false
	if not (_mood_in_game and _mood_exterior and draw_snow and _mood_profile):return
	var look:Dictionary=_mood_profile.call(&"compose",MOOD_SEED,_mood_elapsed,_mood_weather,
			_mood_ratio,_mood_gravity,_mood_energy,_mood_sky,true,true,true,true)
	particles.amount_ratio=look.snow_ratio
	snow_settings.gravity=look.gravity
	sun.light_energy=look.sun_energy
	env.fog_sky_affect=look.sky_affect
	_mood_applied=true


# В главном меню живёт отдельная позёмка с привязкой к колёсам.
# Не регистрируем второй, постоянно невидимый эмиттер и его материал.
func _init(local_snow:=true) -> void:
	if local_snow:
		particles=GPUParticles3D.new()
		# Ветер меняет гравитацию только у снега текущей сцены.
		snow_settings=preload("res://world/snow_motion.tres").duplicate()
		particles.process_material=snow_settings

func _ready() -> void:
	var world:=WorldEnvironment.new()
	var sky:=Sky.new()
	sky_mat.shader=preload("res://world/winter.gdshader")
	sky.sky_material=sky_mat
	sky.radiance_size=Sky.RADIANCE_SIZE_256
	sky.process_mode=Sky.PROCESS_MODE_REALTIME
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution=0.
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled=true
	env.adjustment_contrast=1.066
	env.adjustment_saturation=1.045
	env.tonemap_white=4.
	env.fog_enabled=true
	env.fog_sky_affect=.08
	env.fog_sun_scatter=.06
	world.environment=env
	add_child(world)
	add_child(sun)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=65.
	sun.shadow_bias=.046
	sun.shadow_normal_bias=1.6
	sun.light_angular_distance=.7
	add_child(mountains)
	if particles:_flakes()
	update_sky(9.2,0)

func settings(level:int,snow:bool) -> void:
	quality=level
	sun.shadow_enabled=quality>0
	sun.directional_shadow_max_distance=95. if level==2 else 56.
	draw_snow=snow
	if particles:particles.amount=[490,1250,2380][level]

func follow(pos:Vector3,delta:float,hour:float,weather:int,tunnel:bool,distance:float=INF, mood_elapsed:float=-1.0, mood_seek:bool=false) -> void:
	# Вызов без часов партии (меню, поездка или прогрев) оставляет штатное небо.
	var outdoors := not tunnel and mood_elapsed >= 0.0 and is_finite(mood_elapsed)
	var crossing := outdoors != _mood_exterior
	_mood_exterior = outdoors
	if outdoors: _mood_elapsed = mood_elapsed
	mountains.follow(pos,distance)
	if particles:
		particles.position=pos+Vector3(-wind*2.,7.,0.)
		particles.emitting=draw_snow and not tunnel
		particles.visible=draw_snow and not tunnel
	time+=delta
	timer+=delta
	if timer>.13:
		timer=0.
		wind=move_toward(wind,[.22,.065,1.,.38][weather],.01)
		update_sky(hour,weather)
	elif (crossing or mood_seek) and (_mood_applied or _mood_in_game):
		# Только оформление: часы, ветер и расчёт daylight не продвигаем.
		_refresh_route_mood()

static func sun_height(altitude:float)->float:
	return smoothstep(-.18,.34,altitude)

static func daylight_at(hour:float)->float:
	return sun_height(sin((hour-6.)*TAU/24.))

func update_sky(hour:float,weather:int) -> void:
	var theta=(hour-6.)*TAU/24.
	var altitude:=sin(theta)
	var dir:=Vector3(cos(theta)*.78,altitude,-.53).normalized()
	daylight=sun_height(altitude)
	var sunset:=1.-smoothstep(.0,.40,absf(altitude-.06))
	sky_mat.set_shader_parameter("sunlight",dir)
	sky_mat.set_shader_parameter("day",daylight)
	sky_mat.set_shader_parameter("afterglow",sunset)
	sky_mat.set_shader_parameter("storm",maxf(0.,wind-.2))
	sky_mat.set_shader_parameter("time_s",time)
	var light_pos:=Vector3(dir.x,maxf(.23,absf(dir.y)),dir.z)
	sun.look_at_from_position(light_pos,Vector3.ZERO,Vector3.UP)
	sun.light_color=Color("#b7cdff").lerp(Color("#fff0cf"),daylight).lerp(Color("#ffad73"),sunset*.87)
	sun.light_energy=lerpf(.24,1.45,daylight)*(1.-wind*.49)
	env.ambient_light_color=Color("#6a85b8").lerp(Color("#b8daff"),daylight)
	env.ambient_light_energy=lerpf(.47,.80,daylight)
	env.fog_density=.0031+wind*.004+(.005 if weather==3 else 0.)
	env.fog_light_color=Color("#51668b").lerp(Color("#c0def3"),daylight).lerp(Color("#ffa880"),sunset*.45)
	env.fog_light_energy=lerpf(.6,1.06,daylight)
	if particles:
		particles.amount_ratio=clampf(wind*1.2,.09,1.)
		snow_settings.gravity=Vector3(wind*1.8,-.38-wind*.22,.09)
		# Владелец уже вычислил базовые величины; хранить их, а не прошлый результат.
		# Прежний хозяинский вклад в дальнее небо не обновляется в update_sky().
		if _mood_applied:env.fog_sky_affect=_mood_sky
		_mood_applied=false
		_mood_ratio=particles.amount_ratio
		_mood_gravity=snow_settings.gravity
		_mood_energy=sun.light_energy
		_mood_sky=env.fog_sky_affect
		_mood_weather=weather
		_mood_base_valid=true
		if _mood_in_game:_refresh_route_mood()

func _flakes() -> void:
	particles.amount=1250
	particles.lifetime=6.
	particles.preprocess=3.
	particles.local_coords=false
	particles.visibility_aabb=AABB(Vector3(-25,-26,-24),Vector3(50,41,48))
	var quad:=QuadMesh.new()
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color(.95,.99,1.,.73)
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale=true
	var tex:=GradientTexture2D.new()
	tex.width=32
	tex.height=32
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(.99,.5)
	var grad:=Gradient.new()
	grad.colors=PackedColorArray([Color.WHITE, Color(1.,1.,1.,.82), Color(1.,1.,1.,0.)])
	grad.offsets=PackedFloat32Array([0.,.39,1.])
	tex.gradient=grad
	m.albedo_texture=tex
	m.distance_fade_mode=BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance=.5
	m.distance_fade_max_distance=2.2
	quad.material=m
	particles.draw_pass_1=quad
	particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
