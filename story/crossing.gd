extends Node3D
## Переезд. Кадр собирается по времени, у площадки нет собственной
## физики, ввода, звука или ссылок на партию. Перемотка произвольная.
const Film=preload("res://story/crossing/film.gd")
const Camp=preload("res://story/crossing/camp.gd")
const Saloon=preload("res://story/crossing/saloon.gd")
const Optic=preload("res://story/crossing/optic.gd")
const Valley=preload("res://story/crossing/valley.gd")
const Witness=preload("res://story/crossing/witness.gd")
const SKY=preload("res://story/crossing/sky.gdshader")
const DURATIONS={"hood":4.3,"level":4.,"glass":4.3,"forest":6.8}
const IN={"hood":.0,"level":4.3,"glass":8.3,"forest":12.6}
const BELOW=Vector3(0.,-224.,0.)
const FILM=Vector3(.058,.0,.028)
const FLASK=Vector3(-.232,.0,-.153)
var film:=Film.new()
var view:Camera3D
var set_near:=Camp.new()
var distant:=Valley.new()
var car:=Saloon.new()
var camera:=Optic.new()
var thermos:MeshInstance3D
var driver:=Witness.new()
var env:=Environment.new()
var sky_mat:=ShaderMaterial.new()
var key:=DirectionalLight3D.new()
var flash:OmniLight3D

func install(lens:Camera3D)->void:
	view=lens
	view.current=true
	_atmosphere()
	add_child(film)
	film.prepare()
	set_near.name="Переезд"
	add_child(set_near)
	distant.name="За поворотом"
	add_child(distant)
	distant.position=BELOW
	set_near.prepare()
	distant.prepare()
	car.name="В колее"
	set_near.add_child(car)
	car.prepare()
	film.shade(car,FLASK,Vector2(.192,.186),false)
	film.shade(car,FILM,Vector2(.237,.313),true)
	camera.name="Киноаппарат"
	set_near.add_child(camera)
	camera.prepare()
	thermos=Optic.thermos().place(set_near,"Термос")
	set_near.add_child(driver)
	driver.prepare()
	var side:=Camp.light(set_near,Vector3(-1.172,1.96,.331),Color("ffbd74"),1.394,3.126)
	side.light_specular=.768
	flash=Camp.light(set_near,Vector3(.0,1.694,-.912),Color("ffa54d"),.0,2.1)
	var fill:=Camp.light(set_near,Vector3(.637,1.479,-.281),Color("ffb76c"),.241,1.946)
	fill.light_specular=.38
	var back:=Camp.light(set_near,Vector3(.613,1.74,-.531),Color("97c6e8"),.514,3.117)
	back.light_specular=.48
	sample("hood",.0,true)

func _atmosphere():
	var world:=WorldEnvironment.new()
	world.name="Вечер"
	world.environment=env
	add_child(world)
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	sky_mat.shader=SKY
	sky_mat.set_shader_parameter("luna",Vector3(.238,.088,-.966))
	sky_mat.set_shader_parameter("radius",.043)
	env.sky.sky_material=sky_mat
	env.sky.process_mode=Sky.PROCESS_MODE_QUALITY
	env.sky.radiance_size=Sky.RADIANCE_SIZE_128
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.background_energy_multiplier=.845
	env.ambient_light_color=Color("82a8ca")
	env.ambient_light_energy=.232
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=4.
	env.tonemap_exposure=.927
	env.adjustment_enabled=true
	env.adjustment_contrast=1.052
	env.adjustment_saturation=1.067
	env.fog_enabled=true
	env.fog_light_color=Color("779cbd")
	env.fog_light_energy=.307
	env.fog_sky_affect=.0
	add_child(key)
	key.name="Лунный свет"
	key.look_at_from_position(Vector3(.24,.451,-.8),Vector3.ZERO)
	key.light_color=Color("a7cfff")
	key.light_energy=.563
	key.shadow_enabled=true
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	key.shadow_normal_bias=.391
	key.shadow_bias=.015
	key.directional_shadow_fade_start=.76

func sample(shot:String,u:float,motion:bool)->void:
	var v:=clampf(u,.0,1.)
	var p:=v if motion else (.359 if shot=="hood" else .603)
	if shot=="hood" and motion:p=lerpf(v,smoothstep(.0,1.,v),.517)
	var t:float=IN[shot]+DURATIONS[shot]*v
	var wide:=shot=="forest"
	# Разнос по высоте исключает пересечение света на двух площадках.
	# Обе остаются загружены и отсекаются пирамидой вида.
	view.far=1812. if wide else 139.
	view.near=.266 if wide else .022
	key.directional_shadow_max_distance=63. if wide else 5.42
	env.fog_density=.00185 if wide else .024
	env.ambient_light_color=Color("89a1bc") if wide else Color("97b0c1")
	env.fog_light_color=Color("697f9d") if wide else Color("779cbd")
	env.fog_light_energy=.323 if wide else .311
	key.light_color=Color("b0cce8") if wide else Color("b8d2ee")
	if wide:
		film.set_frame(shot,t,38.,.0,.0)
		var climb:=1.-pow(1.-p,2.4) if motion else .956
		var glide:=1.-pow(1.-p,1.9) if motion else .922
		var eye:=BELOW+Vector3(-4.18+4.18*glide,4.35+37.47*climb,24.13-16.94*glide)
		var pitch:=lerpf(-.024,.119,climb)
		_view(eye,eye+Vector3(.034*(1.-glide),-pitch,-1.)*20.,45.7-.81*glide)
		return
	_action(t,shot=="hood")
	match shot:
		"hood":
			var eye:=Vector3(-.917,1.734,1.448).lerp(Vector3(-.849,1.536,.537),smoothstep(.0,.875,p))
			var aim:=Vector3(-.061,1.445,.012).lerp(Vector3(-.023,1.225,.023),smoothstep(.405,.737,p))
			_view(eye,aim,40.16-8.55*p)
			var rack:=smoothstep(.913,2.1,t)
			var pick:Vector3=thermos.position.lerp(camera.position,rack)+Vector3.UP*.143
			film.set_frame(shot,t,-view.to_local(pick).z,3.54,.0)
		"level":
			if v<.592:
				var dolly:=smoothstep(.0,.611,p) if motion else .525
				var eye:=Vector3(.718,1.284,-.694).lerp(Vector3(.564,1.214,-.706),dolly)
				var aim:=Vector3(.149,1.176,.031).lerp(Vector3(.118,1.173,.027),dolly)
				_view(eye,aim,37.71+2.15*dolly)
				film.set_frame(shot,t,eye.distance_to(aim)-.07,3.27,.0)
			else:
				var focus:=smoothstep(.59,.792,p)
				var eye:=Vector3(-.035,1.129,-.248)
				_view(eye,Camp.SIGN+Vector3(.0,.012,.0),22.7-.64*focus,-.043*(1.-focus) if motion else .0)
				film.set_frame(shot,t,eye.distance_to(Camp.SIGN),3.62,1.)
		"glass":
			var eye:=Vector3(.716,1.333,-.873).lerp(Vector3(.418,1.334,-.614),p)
			var aim:=Vector3(-.809,1.337,-.52).lerp(Vector3(-.826,1.337,-.454),p)
			_view(eye,aim,39.-5.*p)
			film.set_frame(shot,t,eye.distance_to(aim),3.72,.0)

func _view(eye:Vector3,aim:Vector3,fov:float,tilt:=.0):
	view.fov=fov
	view.look_at_from_position(eye,aim,Vector3.UP)
	if tilt!=.0:view.rotate_object_local(Vector3.BACK,tilt)

func _action(t:float,covered:bool):
	var put:=smoothstep(.012,.95,t)
	var ease:=1.-put
	var home:=car.transform
	thermos.transform=home*Transform3D(Basis(Vector3.UP,.267),FLASK)
	thermos.position+=Vector3(.083,.227,.294)*ease+Vector3.UP*.025*sin(put*PI)
	thermos.rotate_object_local(Vector3.BACK,.177*ease)
	var catch:=smoothstep(1.099,2.17,t)
	var lower:=smoothstep(2.227,2.65,t)
	var place:=1.-catch
	var air:=1.-lower
	var stage:=t-4.3
	var level:=smoothstep(.411,1.65,stage)
	var raise:=smoothstep(.36,.86,stage)*(1.-smoothstep(1.339,1.80,stage))
	var roll:float=-Saloon.ROLL*level
	var change:=Basis(Vector3.BACK,roll+.137*raise)
	var foot:=Vector3(-.069,.0,.0)
	var base:=FILM+foot-change*foot
	camera.transform=home*Transform3D(change,base)
	camera.position+=Vector3(.451,-.067,-.033)*place+Vector3(.113,.205,.044)*air+Vector3.UP*.021*sin(PI*catch)
	camera.rotate_object_local(Vector3.UP,-.687*place+.327*air)
	camera.rotate_object_local(Vector3.RIGHT,.038*place+.048*air)
	camera.play(t,air,roll+.137*raise,smoothstep(2.694,2.782,stage)*(1.-smoothstep(2.793,2.869,stage)))
	driver.move(t,camera.transform,thermos.transform,home,covered)
	car.play(t-8.3)
	flash.light_energy=.237*smoothstep(.55,1.837,t-8.3)
