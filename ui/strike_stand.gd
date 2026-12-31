extends SubViewport
## Одноразовый образец из того же поля, что монолит на полигоне.
## У стенда свой World3D. В нём нет ни экономики, ни маршрута, ни игрока.
const Ice=preload("res://ice/ice.gd")
const Hands=preload("res://hands/viewmodel.gd")
const Mine=preload("res://core/mining.gd")
const C=preload("res://core/catalog.gd")
const SEED_ID:=120
const RAY_START:=Vector3(8.8,3.54,.0)
const DIST:=1.68
var cam:=Camera3D.new()
var prop:=Hands.new()
var block:Ice
var id:=-1
var kind:=-1
var alt:=false
var kg:=.0
var loaded:=.0
var age:=.0
var span:=.0
var focus:=Vector3.ZERO
var contact:=Vector3.ZERO
var initial:=.0
var shape:={}
var previous:={}
var impact:=-1.
var want:=-1
var source:int
var ice_sort:int
var service
var prep_usecs:=0
var hit_usecs:=0
var mode:="idle"

func _ready()->void:
	own_world_3d=true
	gui_disable_input=true
	size=Vector2i(1056,504)
	msaa_3d=Viewport.MSAA_2X
	camera_setup()
	cam.add_child(prop)
	prop.set_light(.79)
	render_target_update_mode=SubViewport.UPDATE_DISABLED

func camera_setup()->void:
	add_child(cam)
	cam.fov=65.
	cam.near=.04
	cam.far=57.
	cam.current=true
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#b7c8c0")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#eaf5ff")
	env.ambient_light_energy=.75
	cam.environment=env
	var lamp:=DirectionalLight3D.new()
	lamp.light_energy=1.18
	lamp.light_color=Color("#fff6e2")
	lamp.rotation_degrees=Vector3(-36.,-61.,.0)
	lamp.shadow_enabled=true
	lamp.directional_shadow_max_distance=26.
	add_child(lamp)
	var wall:=preload("res://world/geometry.gd").new()
	wall.box(Vector3(.0,-.18,.0),Vector3(80.,.33,90.),Color("#94a9ad"))
	wall.box(Vector3(-7.,6.,.0),Vector3(.32,27.,100.),Color("#233835"))
	for j in range(-24,25):
		wall.box(Vector3(-6.8,6.,j*2.),Vector3(.16,26.,.15),Color("#58615b"))
	for y in range(1,11,2):
		wall.box(Vector3(-6.78,y,.0),Vector3(.125,.046,98.),Color("#e5ba79"))
	for side in [-1,1]:
		var post:=Vector3(-1.,0.,8.77*side)
		wall.box(post+Vector3.UP*4.,Vector3(.34,8.,.45),Color("#8c6438"))
		for k in range(1,16):
			var center:=post+Vector3(.18,k*.5,.0)
			wall.box(center,Vector3(.035,.06,.432 if k%2==0 else .19),Color("#ffe6b6"))
	for j in range(-9,10):
		var loc:=Vector3(-6.48,1.,j*3.2)
		wall.box(loc,Vector3(.4,2.,3.18),Color("#253a3a"))
		wall.box(loc+Vector3(.06,.89,.0),Vector3(.52,.12,3.2),Color("#ad693c"))
		wall.box(loc+Vector3(.25,8.,.0),Vector3(.32,.23,3.),Color("#fde5bf"))
		wall.box(loc+Vector3(.14,6.,.0),Vector3(.33,3.,2.78),Color("#778e92"))
		wall.box(loc+Vector3(.31,6.,.0),Vector3(.055,.058,2.78),Color("#27312f"))
		wall.box(loc+Vector3(.31,6.,.0),Vector3(.055,3.,.059),Color("#27312f"))
	for k in range(-8,9):
		wall.box(Vector3((k+4)*1.25,-.012,.0),Vector3(.04,.01,44.),Color("#879398"))
	wall.node(self)

func prepare(game,tool:int,sort_id:int,action:=-1)->void:
	service=game
	if source!=tool or sort_id!=ice_sort or mode=="idle" or action>=0:
		if kind!=sort_id:previous={}
		elif kg>.0:previous={"tool":id,"kg":kg,"alt":alt}
		source=tool
		ice_sort=sort_id
		want=action
		mode="prepare"
		age=.0
		impact=-1.
		shape={}
		kg=.0
		loaded=.0

func strike(alternate:bool)->void:
	if mode=="ready":
		want=int(alternate)
		age=.4
	elif mode=="complete":
		prepare(service,source,ice_sort,int(alternate))

func _set_sample()->void:
	var started:=Time.get_ticks_usec()
	if block:block.free()
	block=Ice.new()
	add_child(block)
	id=source
	kind=ice_sort
	block.setup_quarry(-1,kind,SEED_ID,{},false)
	block.prewarm()
	prop.equip(id,true)
	prop.show_hands(true)
	prop.inspect_item=false
	prop.clear_sight=false
	var run=service.run
	prop.sync_mods(run.tier("field_sharp"),run.tier("field_gloves"),run.tier("field_aim"),run.tier("field_frost"),run.enabled("field_aim"))
	prep_usecs=Time.get_ticks_usec()-started
	mode="warming"
	age=.0

func _physics_process(_dt:float)->void:
	if mode!="ray":return
	var ray:=PhysicsRayQueryParameters3D.create(RAY_START,RAY_START+Vector3.LEFT*13.,2)
	var pt:=block.get_world_3d().direct_space_state.intersect_ray(ray)
	if pt.is_empty():return
	focus=pt.position
	contact=pt.normal
	cam.position=focus+Vector3.RIGHT*DIST
	cam.look_at(focus)
	mode="ready"
	age=.0

func _swing()->void:
	alt=want==1
	want=-1
	shape=service.player.miner.form(id,kind,-1,focus,contact,Vector3.LEFT,alt)
	span=Mine.duration(id,alt)
	prop.strike(span,alt)
	service.audio.swing(id,span,alt)
	impact=.4*span
	mode="swing"
	age=.0

func _contact()->void:
	var started:=Time.get_ticks_usec()
	kg=block.dig(shape.origin,shape.radius,initial,shape.axis)
	hit_usecs=Time.get_ticks_usec()-started
	loaded=minf(kg,service.run.value("bag"))
	prop.impact(kg,kind)
	service.audio.hit(id,kg,kind,alt)
	if service.prefs.opts.motion:block.shards(focus,contact,kg)
	mode="cut"

func animate(dt:float)->void:
	if mode=="idle":return
	if mode=="prepare":_set_sample()
	if mode=="warming":
		if not block.is_warm():return
		var started:=Time.get_ticks_usec()
		block.promote()
		# Взмах начинается после готовности геометрии и физики.
		initial=block.remaining_kg()
		prep_usecs+=Time.get_ticks_usec()-started
		render_target_update_mode=SubViewport.UPDATE_ALWAYS
		mode="ray"
	if mode=="ray":return
	age+=dt
	if mode=="ready" and want>=0 and age>=.21:_swing()
	if mode=="swing" and age>=impact:_contact()
	if mode=="cut":
		if age>=span and not block.is_rebuilding():mode="complete"
		prop.inspect_item=age>=impact+.13
	if mode in ["cut","complete"]:
		var size_m:float=maxf(shape.radius.y,maxf(shape.radius.x*.65,shape.radius.z*.56))
		var range_m:=clampf(1.09+size_m*1.93,DIST,12.6)
		var peek:=smoothstep(.0,.53,age-impact) if service.prefs.opts.motion else 1.
		var dist:=lerpf(DIST,range_m,peek)
		var point:=focus.lerp(shape.origin,.25*peek)
		cam.position=point+Vector3(dist,.14*dist*peek,.39*dist*peek)
		cam.look_at(point)
	if mode!="complete" or age<span+2.:
		prop.pose(dt,.0,false,Vector2.ZERO,true)
	elif render_target_update_mode==SubViewport.UPDATE_ALWAYS:
		render_target_update_mode=SubViewport.UPDATE_ONCE
		prop._vp.render_target_update_mode=SubViewport.UPDATE_DISABLED

