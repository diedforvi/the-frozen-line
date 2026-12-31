extends SubViewport
const Hands=preload("res://hands/viewmodel.gd")
const G=preload("res://world/geometry.gd")
var camera:=Camera3D.new()
var stand:=Node3D.new()
var model:Node3D
var motion:MeshInstance3D
var page:=""
var selected:=-1
var timer:=0.
var spin:=0.
var turn:=0.
var roll:=0.
var held:=false
var manual:=false
var baking:=false
var equipment:Array=[]

func _ready() -> void:
	own_world_3d=true
	transparent_bg=true
	gui_disable_input=true
	size=Vector2i(1120,734)
	msaa_3d=Viewport.MSAA_4X
	add_child(camera)
	add_child(stand)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.position=Vector3(0,0,12.)
	camera.near=.025
	camera.far=25.
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.73
	camera.environment=env
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-44.,-24.,0.)
	sun.light_energy=1.18
	add_child(sun)
	render_target_update_mode=SubViewport.UPDATE_DISABLED

func focus(screen:String,key:int,game=null) -> void:
	var layout:Array=[]
	if screen=="factory" and key==0 and game and game.playing:
		var levels:Dictionary=game.run.d.levels
		layout=[levels.melt,levels.tank,levels["yield"],levels.auto]
	if screen==page and key==selected and layout==equipment:return
	equipment=layout
	page=screen
	selected=key
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	if model:
		model.queue_free()
		model=null
	motion=null
	stand.transform=Transform3D.IDENTITY
	timer=0.
	turn=0.
	roll=0.
	held=false
	manual=false
	if page=="tools" and key in range(10):
		var g:=Node3D.new()
		stand.add_child(g)
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://hands/finish.gdshader")
		mat.set_shader_parameter("daylight",1.)
		var main:=G.instance(g,load("res://hands/baked/body%d.res"%key))
		main.material_override=mat
		var bounds:=main.mesh.get_aabb()
		if key>=5:
			motion=G.instance(g,load("res://hands/baked/motion%d.res"%key),Hands.PIVOT[key])
			motion.material_override=mat
			bounds=bounds.merge(AABB(motion.position+motion.mesh.get_aabb().position,motion.mesh.get_aabb().size))
		model=g
		g.position=-bounds.get_center()
		camera.size=maxf(bounds.size.y*[1.17,1.18,.99,1.1,1.02,1.,1.02,1.05,1.,1.08][key],bounds.size.x*1.1)
	elif page=="vehicles":
		model=load("res://fleet/vehicle.gd").new()
		stand.add_child(model)
		model.setup(key)
		var dim:Vector3=model.size_box()
		model.position.y=-dim.y*.45
		stand.rotation.x=.21
		camera.size=maxf(dim.y*1.36,dim.z*.91)
	elif page=="factory" and key==2:
		model=Node3D.new()
		stand.add_child(model)
		var belt=G.new()
		for s in [-1,1]:
			belt.box(Vector3(s*.53,-.01,0),Vector3(.09,.26,3.8),Color("#20374a"))
			belt.box(Vector3(s*.53,.15,0),Vector3(.096,.08,3.8),Color("#ff952e"))
			for q in [-1,1]:
				belt.box(Vector3(s*.45,-.35,q*1.57),Vector3(.16,.71,.18),Color("#1b4858"))
				belt.box(Vector3(s*.45,-.69,q*1.57),Vector3(.24,.065,.28),Color("#f08e24"))
		belt.box(Vector3(0,0,0),Vector3(.97,.21,3.74),Color("#486173"))
		for j in range(14):
			belt.box(Vector3(0,.13,-1.82+j*.28),Vector3(.95,.06,.05),Color("#b2ccda"))
			for side in [-1,1]: belt.ellipsoid(Vector3(side*.574,.008,-1.82+j*.28),Vector3(.033,.06,.06),Color("#9aaabb"),7,4)
		for j in range(4):
			belt.ellipsoid(Vector3(.17*sin(j*4.),.344,j*.81-1.29),Vector3(.28,.26,.33),Color("#80d3f1"),8,4)
		belt.node(model)
		camera.size=3.09
	elif page=="factory":
		model=load("res://works/machine.gd").new()
		stand.add_child(model)
		model.setup(key)
		# В каталоге показана новая отдельно стоящая плавильня.
		# Каскад ставится лишь на подключённую к линии установку.
		if not equipment.is_empty():model.sync_foundry(game.run)
		var dim:Vector3=model.size_box()
		model.position.y=-dim.y*.49
		stand.rotation.x=.17
		camera.size=maxf(dim.y*1.39,dim.x*1.36) if key==0 else dim.y*1.39
	else: return
	if baking: camera.size*=1.24
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	update(0.)

func rotate_view(movement:Vector2) -> void:
	manual=true
	turn+=movement.x*.012
	roll=clampf(roll+movement.y*.006,-.78,.78)

func update(dt:float) -> void:
	if not model: return
	timer+=dt
	var drift:=0. if manual else sin(timer*.52)*.36
	if page=="tools":
		stand.basis=Basis(Vector3.BACK,-1.01)*Basis(Vector3.UP,.27+turn+drift)*Basis(Vector3.RIGHT,-.21+roll)
		if motion: motion.rotation.y=timer*2.
	elif page=="vehicles":
		stand.basis=Basis(Vector3.RIGHT,.32+roll)*Basis(Vector3.UP,2.18+turn+drift)
		model.tick(dt,0.,false,.39,Vector3.ZERO)
	elif page=="factory" and selected==2:
		stand.basis=Basis(Vector3.RIGHT,.49+roll)*Basis(Vector3.UP,2.2+turn+drift)
	elif page=="factory":
		stand.basis=Basis(Vector3.RIGHT,.20+roll)*Basis(Vector3.UP,2.78+turn+drift)
		model.tick(dt,true,.51,true)

