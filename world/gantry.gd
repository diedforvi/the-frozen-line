extends Node3D
## Траверса на консоли старого снегоочистителя. Дальняя опора стоит
## за пределами обеих полос. Пульт доступен со стороны прохода +X.
const G=preload("res://world/geometry.gd")
const Gallery=preload("res://world/steam_gallery.gd")
var _gallery:Gallery
const TwinRail=preload("res://world/twin_rail.gd")
var _twin:TwinRail
const Rail=preload("res://core/rail_frame.gd")
const C=preload("res://core/catalog.gd")
const OXIDE=Color("#763b28")
const RED=Color("#cb4927")
const STRIPE=Color("#edac4a")
const COAL=Color("#283237")
const STEEL=Color("#697474")
const RUST=Color("#885134")
const PALE=Color("#d6d5bd")
const CYAN=Color("#82e9c9")
const H:=10.86
var post_mesh:Mesh
var top:Node3D
var heads:MeshInstance3D
var pulse:MeshInstance3D
var wheel:MeshInstance3D
var jets:GPUParticles3D
var thrust:MeshInstance3D
var _handles:={}

func _rail_mesh()->Mesh:
	var g:=G.new()
	var x:=-11.2
	for e in [-1,1]:
		var f:=Vector3(x+e*.29,.0,-3.)
		g.box(f+Vector3(.0,H*.5,.0),Vector3(.16,H,.29),STEEL)
		g.box(f+Vector3(.0,.32,.0),Vector3(.56,.64,.68),COAL)
		for y in range(2,10,2):
			g.rod(f+Vector3(.0,y,.0),f+Vector3(-.57*e,y+1.,.0),.067,RUST)
		for j in 3:g.box(f+Vector3(.0,.84+j*.43,.0),Vector3(.18,.23,.32),STRIPE)
	g.rod(Vector3(x,7.,-3.),Vector3(-6.3,H-.09,-3.),.19,STEEL)
	g.box(Vector3(-8.82,H,-3.),Vector3(5.43,.34,.31),COAL)
	for k in [0,.47]:
		g.box(Vector3(-6.45,H+k,.0),Vector3(.42,.12,20.),OXIDE if k==0 else PALE)
	g.box(Vector3(-6.45,H+.25,.0),Vector3(.13,.41,20.),STEEL)
	for j in 10:
		g.box(Vector3(-6.29,H+.21,j*2.-9.),Vector3(.22,.38,.064),OXIDE)
	g.tube(Vector3(-6.94,H+.12,-10.),Vector3(-6.94,H+.12,10.),.16,.16,COAL,8,false)
	# Несущая ферма и второй ходовой рельс. Дорожное полотно и
	# сервисная полоса на +X остаются свободными на всю высоту техники.
	g.box(Vector3(.0,H+.77,-3.),Vector3(13.62,.21,.23),STEEL)
	g.rod(Vector3(-6.79,H+1.94,-3.),Vector3(6.76,H+.81,-3.),.19,STEEL)
	for q in 13:
		var step:float=-6.58+q
		var sign_z:int=1 if q%2==0 else -1
		g.rod(Vector3(step,H+.77,-3.),Vector3(step+sign_z,H+1.87-.081*(step+6.6),-3.),.058,RUST)
	g.box(Vector3(6.46,H+.26,0.),Vector3(.171,.49,20.),COAL)
	g.box(Vector3(6.46,H+.02,0.),Vector3(.449,.116,20.),OXIDE)
	g.box(Vector3(6.46,H+.525,0.),Vector3(.494,.101,20.),PALE)
	g.tube(Vector3(6.9,H+.32,-10.),Vector3(6.9,H+.32,10.),.15,.15,COAL,8,false)
	for zz in [-8.,-3.,2.,7.]:
		g.tube(Vector3(6.9,H+.32,zz-.095),Vector3(6.9,H+.32,zz+.095),.18,.18,STRIPE,8,false)
		g.box(Vector3(6.58,H+.23,zz),Vector3(.49,.24,.13),STEEL)
	return g.finish()

func track(car:Node3D,i:int,detail:bool)->void:
	if not post_mesh:post_mesh=_rail_mesh()
	G.instance(car,post_mesh,Vector3.ZERO,false)
	if i not in Rail.POSTS:return
	var f:=G.new()
	# На старте путевая вывеска свисает над кабиной, оставляя габарит
	# даже для поднятой насадки. Маркировка читается с обеих сторон.
	f.box(Vector3(-.4,H+.81,2.38),Vector3(13.04,.26,.29),STEEL)
	for e in [0,1]:
		f.box(Vector3(3.43+e*2.39,9.78,2.38),Vector3(.084,3.8,.11),COAL)
	f.box(Vector3(4.62,8.07,2.38),Vector3(4.14,1.33,.16),COAL)
	f.box(Vector3(4.62,8.07,2.38),Vector3(4.,1.15,.18),STRIPE)
	for j in 3:
		f.box(Vector3(2.94+j*.24,8.07,2.38),Vector3(.091,.98,.20),COAL,Basis(Vector3.BACK,-.36))
	for x in [3.25,5.9]:
		f.box(Vector3(x,8.81,2.38),Vector3(.35,.15,.4),STEEL)
	f.node(car)
	var nameplate:=G.new()
	for x in [3.25,5.9]:nameplate.box(Vector3(x,8.76,2.38),Vector3(.32,.08,.426),Color("#fff2bf"))
	nameplate.node(car,G.material(true),false)
	for e in [-1,1]:
		var text:=G.caption(car,"РАМА   %03d"%(i+1),Vector3(4.62+.34*e,8.09,2.38+.104*e),.39,0. if e==1 else PI,COAL)
		text.visibility_range_end=110.
	if detail:_controls(car,i)

func _controls(car:Node3D,i:int)->void:
	var desk:=Node3D.new()
	car.add_child(desk)
	desk.position=Vector3(1.48,Rail.ATTACH.y,Rail.ATTACH.z)
	desk.rotation.y=PI*.5
	var g:=G.new()
	g.box(Vector3(.0,.0,-.015),Vector3(2.24,.816,.215),COAL)
	g.box(Vector3(.0,.0,.088),Vector3(2.16,.733,.045),OXIDE)
	g.box(Vector3(.0,.0,.117),Vector3(2.09,.635,.019),STEEL)
	for e in [-1,1]:
		var x:float=e*Rail.PITCH
		g.box(Vector3(x,.0,.116),Vector3(.974,.612,.048),COAL)
		g.box(Vector3(x,.221,.148),Vector3(.955,.123,.028),STRIPE)
		g.tube(Vector3(x,-.072,.14),Vector3(x,-.072,.203),.18,.134,STEEL)
		g.tube(Vector3(x,-.072,.20),Vector3(x,-.072,.21),.12,.12,OXIDE)
		var hinge:=G.new()
		hinge.tube(Vector3(.0,.0,-.001),Vector3(.127*e,.084,.056),.053,.052,PALE)
		hinge.tube(Vector3(.127*e,.084,.056),Vector3(.31*e,.204,.076),.063,.06,RED,12)
		hinge.tube(Vector3(.26*e,.171,.071),Vector3(.281*e,.185,.073),.064,.063,STRIPE,12)
		var bar:=hinge.node(desk)
		bar.position=Vector3(x,-.072,.2)
		_handles[i*e]=bar
		for u in [-1,1]:
			for y in [.139,-.255]:
				g.tube(Vector3(x+.46*u,y,.142),Vector3(x+.46*u,y,.177),.016,.016,PALE,6)
		for n in 2:
			var tail:=Vector3(x+e*(.195+.09*n),-.11,.167)
			g.rod(tail+Vector3(.0,.069,.0),tail+Vector3(e*.061,0.,.0),.024,STRIPE)
			g.rod(tail+Vector3(.0,-.069,.0),tail+Vector3(e*.061,0.,.0),.024,STRIPE)
		var tag:=G.caption(desk,"НАЗАД" if e==-1 else "ВПЕРЁД",Vector3(x,.219,.163),.10,.0,COAL)
		tag.visibility_range_end=14.
		var part:=G.collider(desk,Vector3(x,-.019,.211),Vector3(.984,.57,.19),"rail_frame",i)
		part.set_meta("dir",e)
		part.collision_layer=8
	g.node(desk)

func _carriage()->void:
	top=Node3D.new()
	add_child(top)
	var g:=G.new()
	for j in 13:
		var az:=Vector3(-6.46+j,H-.52,.03)
		for k in [-1,1]:g.rod(az+Vector3(0.,-.13,.34*k),az+Vector3(.52,.46,.34*k),.079,OXIDE)
		g.rod(az+Vector3(.52,.46,.35),az+Vector3(1.,-.13,.35),.072,STEEL)
	g.box(Vector3(.0,H-.67,.0),Vector3(13.5,.251,1.11),RED)
	g.box(Vector3(.0,H-.46,.0),Vector3(13.42,.09,.94),PALE)
	for e in [-1,1]:
		g.box(Vector3(e*6.45,H-.219,0.),Vector3(1.35,.49,2.36),STRIPE)
		g.box(Vector3(e*6.006,H-.47,0.),Vector3(1.39,.12,2.65),COAL)
		for s in [-1,1]:
			var p:=Vector3(6.45*e,H-.34,1.08*s)
			g.tube(p+Vector3(-.72,.0,.0),p+Vector3(.72,.0,.0),.296,.296,COAL,10)
			g.box(p+Vector3(.0,.0,.19*s),Vector3(1.18,.16,.17),RED)
		g.tube(Vector3(6.84*e,H-.58,0.),Vector3(6.84*e,H+.31,0.),.141,.141,STEEL,8)
	for x in [-5.98,-3.84,-1.96,.0,1.96,3.84,5.98]:
		g.box(Vector3(x,H-.91,.0),Vector3(.43,.58,.82),COAL)
		g.drum(Vector3(x,H-1.27,.0),.244,.35,STRIPE)
		g.drum(Vector3(x,H-1.57,.0),.161,.33,STEEL)
		g.drum(Vector3(x,H-1.8,.0),.133,.18,COAL)
	g.node(top)
	var strip:=G.new()
	var spray:=G.new()
	for x in [-5.98,-3.84,-1.96,.0,1.96,3.84,5.98]:
		strip.drum(Vector3(x,H-1.674,.0),.182,.066,CYAN)
		var offset:float=x/6.
		var origin:=Vector3(x,.0,.0)
		var bottom:=Vector3(.62*x,-4.76-absf(offset)*2.77,.0)
		spray.tube(origin,bottom,.022,.03,Color("#c1eee5"),5,false)
		for s in [-1,1]:spray.tube(origin,bottom+Vector3(s*.47,.0,.22*s),.009,.017,PALE,4,false)
	heads=strip.node(top,G.material(true),false)
	pulse=spray.node(top,G.material(true),false)
	pulse.position=Vector3(.0,H-1.92,.0)
	var wheel_g:=G.new()
	wheel_g.tube(Vector3(-.42,.0,.0),Vector3(.42,.0,.0),.376,.376,COAL)
	for j in 8:
		var t:=TAU*j/8.
		wheel_g.box(Vector3(.44,.209*cos(t),.209*sin(t)),Vector3(.042,.284,.064),STRIPE,Basis(Vector3.RIGHT,t))
	wheel=wheel_g.node(top)
	wheel.position=Vector3(7.126,H-.35,.0)
	var cap:=G.new()
	for s in [-1,1]:
		var a:=Vector3(s*6.43,H-.775,.0)
		cap.box(a,Vector3(.51,.198,.711),Color("#ff9a49"))
		for j in [-1,1]:cap.box(a+Vector3(.0,.0,j*.57),Vector3(.367,.151,.251),Color("#fff9d8"))
	thrust=cap.node(top,G.material(true),false)
	_mist()

func _mist()->void:
	# Морозная пыль у сопел. Частицы короткоживущие и отделяются
	# от головки, поэтому видно и скорость, и направление движения.
	jets=GPUParticles3D.new()
	jets.amount=172
	jets.lifetime=.53
	jets.emitting=false
	jets.visibility_aabb=AABB(Vector3(-8.,-5.,-20.),Vector3(16.,13.,40.))
	jets.fixed_fps=40
	var p:=ParticleProcessMaterial.new()
	p.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents=Vector3(4.44,.115,.31)
	p.direction=Vector3(0.,-.73,0.)
	p.spread=53.
	p.initial_velocity_min=3.
	p.initial_velocity_max=8.1
	p.gravity=Vector3(4.5,13.4,-1.47)
	p.scale_min=.51
	p.scale_max=1.36
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.16,.54,1.])
	ramp.colors=PackedColorArray([Color("#def2fb22"),Color("#e9faffab"),Color("#cfdfe9a7"),Color("#f5faff00")])
	var grad:=GradientTexture1D.new()
	grad.gradient=ramp
	p.color_ramp=grad
	jets.process_material=p
	var shape:=QuadMesh.new()
	shape.size=Vector2(1.72,1.72)
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var puff:=GradientTexture2D.new()
	puff.fill=GradientTexture2D.FILL_RADIAL
	puff.fill_from=Vector2(.5,.5)
	puff.fill_to=Vector2(1.,.5)
	puff.gradient=Gradient.new()
	puff.gradient.colors=PackedColorArray([Color(1.,1.,1.,.74),Color(1.,1.,1.,.0)])
	mat.albedo_texture=puff
	shape.material=mat
	jets.draw_pass_1=shape
	jets.position=Vector3(.0,5.3,.0)
	jets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top.add_child(jets)

func steam_hit(z:float,depth:float,x:float)->void:
	if _gallery:_gallery.shot(z,depth,x)

func update(machine,pos:Vector3,light:float)->void:
	if not _gallery and Gallery.nearby(pos.z,machine.run.d) and DisplayServer.get_name()!="headless":
		_gallery=Gallery.new()
		add_child(_gallery)
	if _gallery:_gallery.sync(pos,machine.run.d.elapsed,light,machine.run.d)
	if not _twin and TwinRail.nearby(pos.z,machine.run.d) and DisplayServer.get_name()!="headless":
		_twin=TwinRail.new()
		add_child(_twin)
	if _twin:_twin.sync(machine.run.d,pos)
	# На каждом борту не больше одной пары в детальной зоне. Ключи
	# прошлых вагонов удаляются после выгрузки их моделей.
	for key in _handles.keys():
		var bar=_handles[key]
		if not is_instance_valid(bar):
			_handles.erase(key)
			continue
		var dir:=signi(key)
		bar.rotation.z=-Rail.PUSH_ANGLE*dir*machine.lever_pose(absi(key),dir)
	var a:Dictionary=machine.run.d.rail_frame
	var i:=Rail.owner(C.index_at(pos.z))
	var rolling:bool=not a.is_empty() and absf(pos.z-a.pos)<138.
	var park:=.0
	if not rolling:
		if i<0 or a.get("base",-1)==i:
			if top:top.visible=false
			if jets:jets.emitting=false
			return
		park=-C.STEP*i+2.38
		var home=machine.run.d.cars.get(i,{}).get("rail_return")
		if home is Dictionary and home.get("z") is float and home.get("time") is float and is_finite(home.z) and is_finite(home.time):
			park=move_toward(home.z,park,absf(machine.run.d.elapsed-home.time)*26.)
		if absf(pos.z-park)>128.:
			if top:top.visible=false
			if jets:jets.emitting=false
			return
	if not top:_carriage()
	top.visible=true
	top.position.z=a.pos if rolling else park
	heads.visible=rolling and a.phase=="work"
	thrust.visible=rolling or light<.4
	wheel.rotation.x=-top.position.z/.376
	pulse.visible=heads.visible and machine.flash>.0
	jets.emitting=pulse.visible and absf(pos.z-top.position.z)<86.
	if rolling:
		pulse.scale.y=.64+machine.flash*2.
		pulse.rotation.z=.021*sin(machine.run.d.elapsed*18.)
