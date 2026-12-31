extends Node3D
## Одна площадка. У камеры один хозяин, у всех движений — одно время.
const Sequence=preload("res://story/sequence.gd")
const G=preload("res://story/reels/props.gd")
const LENS=preload("res://story/reels/lens.gdshader")
const U=Vector3.UP
const R=Vector3.RIGHT
const Z=Vector3.BACK
const I=Basis.IDENTITY
const H=G.TOP
const AMBER=Color("#ffc382")
const BLUE=Color("#9acfff")
const PAPER=Color("#e7d4af")
const LEAD=Color("#263440")
const WALNUT=Color("#673f2c")
const LINEN=Color("#d3bf99")
const DUST=Color("#85736a")
const CARMINE=Color("#ad3f32")
var environment: Environment
var eye:=Vector3.ZERO
var subject:=Vector3.FORWARD
var field:=45.
var rng:=RandomNumberGenerator.new()
var _lens:ShaderMaterial
var film:MeshInstance3D

func light_room(tint:Color,amount:float,background:=Color("#1c2b38"),exposure:=1.) -> void:
	rng.seed=121719
	environment=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=background
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=tint
	environment.ambient_light_energy=amount
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure=exposure
	environment.tonemap_white=4.
	environment.adjustment_enabled=true
	environment.adjustment_contrast=1.061
	environment.adjustment_saturation=.94
	_lens=ShaderMaterial.new()
	_lens.shader=LENS
	_lens.render_priority=-119
	film=G.patch(self,Vector3.ZERO,2.,2.,_lens)
	film.extra_cull_margin=64.

func frame(p:Vector3,to:Vector3,angle:float,aperture:=.73,softness:=2.75) -> void:
	eye=p
	subject=to
	field=angle
	_lens.set_shader_parameter("focus",p.distance_to(to))
	_lens.set_shader_parameter("aperture",aperture)
	_lens.set_shader_parameter("softness",softness)

func setup() -> void:
	light_room(Color.WHITE,1.)

func pose(_shot:String,_u:float,_motion:bool) -> void:
	frame(Vector3(0.,1.,3.),Vector3(0.,1.,0.),42.)

func suspend() -> void:
	hide()
