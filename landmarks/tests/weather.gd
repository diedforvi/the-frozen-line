extends SceneTree
## Автономная проверка дня, заката, снегопада и подвижного прожектора.
const Decor = preload("res://landmarks/decor.gd")
const G = preload("res://world/geometry.gd")
const Scenery = preload("res://world/scenery.gd")
const Air = preload("res://world/atmosphere.gd")
const Car = preload("res://train/car.gd")
const OUTPUT := "res://landmarks/tests/qa.tmp/weather/"
var outdoor := Decor.new()
var menu := Decor.new()
var sky := Air.new()
var stage := SubViewport.new()
var view := Camera3D.new()
var site := Node3D.new()
var moving := Node3D.new()
var kit := Scenery.new()
var visible_pass := false
var checks := 0
var errors := 0

func _initialize() -> void:
	visible_pass = DisplayServer.get_name()!="headless"
	if visible_pass:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	run.call_deferred()

func check(ok: bool,reason: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=8:
			push_error(reason)

func run() -> void:
	if visible_pass:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
		var ignore := FileAccess.open("res://landmarks/tests/qa.tmp/.gdignore",FileAccess.WRITE)
		if ignore:
			ignore.close()
	stage.size = Vector2i(1056,660)
	stage.gui_disable_input = true
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.msaa_3d = Viewport.MSAA_2X
	root.add_child(stage)
	stage.add_child(view)
	stage.add_child(sky)
	stage.add_child(site)
	stage.add_child(moving)
	sky.settings(1,false)
	view.fov = 69.
	view.current = true
	view.far = 600.
	var bank := G.new()
	bank.box(Vector3.DOWN*.22,Vector3(120.,.44,148.),Color.WHITE)
	bank.node(stage,kit.snow,false)
	var glow: Array[OmniLight3D] = []
	for j in 4:
		var pole := Vector3(9.95,0.,-5.8-14.4*j)
		G.instance(site,kit.lamp,pole)
		var glass := G.instance(site,kit.lamp_glass,pole,false)
		glow.append(outdoor.lamp(site,pole+Vector3(-.88,4.2,0.),j==3,glass))
		check(glass.material_override!=null,"Стекло не подчиняется освещению")
	var house := Vector3(17.,0.,.0)
	G.instance(site,kit.hut,house)
	G.instance(site,kit.windows,house,false)
	var porch := outdoor.porch(site,house)
	site.add_child(Car.new())
	site.get_child(-1).setup(0,0,{},true)
	for i in 12:
		var tree := G.instance(site,kit.firs[i%5],Vector3(15.+4.*(i%2),-.19,-9.6-i*2.6))
		tree.scale=Vector3.ONE*1.14
	var old := 1.
	menu.weather(.0,.67,true)
	var beam := menu.beam(moving,Vector3(0.,3.12,.0),Vector3(-.04,-.136,1.),22.,3.36)
	moving.position = Vector3(0.,.0,9.54)
	moving.visible = false
	for i in 81:
		outdoor.weather(float(i)/80.,.31,true)
		check(glow[0].light_energy<=old*3.45+.0001,"Освещение растёт на рассвете")
		old = glow[0].light_energy/3.45
		check(glow[3].visible and is_equal_approx(glow[3].light_energy,3.45),"Тоннель погас")
		check(beam.visible and menu.effects.climate.x==1.,"Погода в меню изменилась от маршрута")
	check(not porch.visible and not glow[0].visible,"Дневной фонарь тратит свет")
	outdoor.weather(.0,.83,false)
	check(porch.visible and glow[0].visible,"Нет вечернего освещения")
	check(outdoor.effects.sources.size()==4 and outdoor.effects.snow.size()==4,"Число ламп и осадков")
	for patch: Node3D in outdoor.effects.snow:
		check(not patch.visible,"Осадки остались после отключения")
	var eye := Vector3(4.16,1.66,.08)
	var aim := Vector3(9.76,2.74,-6.59)
	await _capture("day",eye,aim,9.15,.22,true)
	await _capture("dusk",eye,aim,18.19,.22,true)
	await _capture("clear",eye,aim,22.17,.23,false)
	await _capture("wind",eye,aim,22.17,1.,true)
	await _capture("near",Vector3(7.927,1.67,-4.111),Vector3(9.12,3.4,-5.83),22.17,.85,true)
	await _capture("inside",Vector3(9.11,1.58,-5.98),Vector3(9.92,1.11,-8.17),22.17,.85,true)
	await _capture("porch",Vector3(8.35,1.78,5.91),Vector3(14.03,1.98,1.79),22.17,.89,true)
	moving.visible = true
	var spot := SpotLight3D.new()
	moving.add_child(spot)
	spot.position=Vector3.UP*3.12
	spot.look_at(spot.global_position+Vector3(-.04,-.136,1.))
	spot.light_color=Color("ffe0a6")
	spot.light_energy=13.
	spot.spot_angle=9.
	spot.spot_range=23.
	spot.spot_attenuation=.9
	await _capture("beam",Vector3(11.9,1.67,22.6),Vector3(.0,2.43,13.21),22.17,.93,true)
	moving.position.z+=3.73
	await _capture("travels",Vector3(11.9,1.67,22.6),Vector3(.0,2.43,13.21),22.17,.93,true)
	await _capture("axis",Vector3(1.69,1.67,21.14),Vector3(.0,2.85,13.21),22.17,.93,true)
	var beam_ref: WeakRef = weakref(beam)
	moving.queue_free()
	site.queue_free()
	await process_frame
	await process_frame
	check(beam_ref.get_ref()==null,"Фара осталась в меню")
	check(menu.effects.snow.is_empty() and menu.effects.sources.is_empty(),"В меню остались ссылки")
	check(outdoor.effects.snow.is_empty() and outdoor.effects.sources.is_empty(),"Фонари не выгружены")
	stage.queue_free()
	await process_frame
	await process_frame
	print("Проверок ",checks,", ошибок ",errors)
	quit(1 if errors else 0)

func _capture(key: String,eye: Vector3,target: Vector3,hour: float,wind: float,flakes: bool) -> void:
	if not visible_pass:
		return
	view.look_at_from_position(eye,target)
	sky.wind=wind
	sky.follow(eye,.27,hour,2 if wind>.8 else 0,false)
	outdoor.weather(sky.daylight,wind,flakes)
	menu.weather(sky.daylight,wind,flakes)
	for i in 6:
		await RenderingServer.frame_post_draw
	check(stage.get_texture().get_image().save_png(OUTPUT+key+".png")==OK,"Не удалось снять "+key)
