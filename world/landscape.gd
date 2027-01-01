extends Node3D
const G=preload("res://world/geometry.gd")
const C=preload("res://core/catalog.gd")
const Ridges=preload("res://landmarks/ridges.gd")
const Scenery=preload("res://world/scenery.gd")
const Project=preload("res://landmarks/restoration.gd")
const Gallery=preload("res://world/steam_gallery.gd")
const BLUE=Color("#234155")
const TEAL=Color("#0c6379")
const LIGHT=Color("#ffe6a1")
const ORANGE=Color("#fc742e")
var local
var station
var halt
var site:Project.Site
var halt_key:=-100
var rescue
var outbound
const Plan=preload("res://station/plan.gd")
const District=preload("res://station/district.gd")
const Stop=preload("res://station/stops/stop.gd")
var kit=Scenery.new()
var decoration=preload("res://landmarks/decor.gd").new()
var chunks:Dictionary={}
var queue:Array=[]
var radius:=3
var origin:=-100
var lights:Array=[]
var powder=preload("res://world/powder.gd").new()
var night:=false
var posts:Dictionary={}

func _exit_tree() -> void:
	# После удаления двора его tick больше не заберёт результат фоновой
	# загрузки. У каждого принятого запроса должен быть load_threaded_get.
	for district in Stop.Modules.pending.keys():
		Stop.Modules.finish(district)

func _ready() -> void:
	# Физика основного пути независима от подгрузки декораций.
	G.collider(self,Vector3(0,-.8,-4990),Vector3(98,1.6,10080),"floor")
	G.collider(self,Vector3(0,6.,34.),Vector3(100,16,2))
	G.collider(self,Vector3(0,6.,-10018.),Vector3(100,16,2))

func stamp(p:Vector3,yaw:float,riding:bool,travel:float=.4)->void:
	powder.stamp(p,yaw,riding,travel)

func tick(pos:Vector3,dark:bool,force:bool=false,delta:float=0.) -> void:
	var center:=floori((-pos.z+10.)/60.)
	Stop.Modules.service()
	if center!=origin or force:
		origin=center
		Stop.Modules.warm(center,radius)
		for i in chunks.keys():
			if abs(i-center)>radius:
				if i==0:station=null
				if i==halt_key:
					halt_key=-100
					halt=null
					site=null
				if i==-1:rescue=null
				if i==167:outbound=null
				powder.drop(i)
				chunks[i].queue_free()
				chunks.erase(i)
		queue.clear()
		for step in range(radius+1):
			for i in ([center] if step==0 else [center+step,center-step]):
				if i>=-1 and i<=168 and not chunks.has(i): queue.append(i)
	if dark!=night:
		night=dark
		for l in lights:
			if is_instance_valid(l): l.visible=night
	if queue.size()>0:
		_spawn(queue.pop_front())
		if force:
			while queue.size()>0: _spawn(queue.pop_front())
	if site:
		if site.active!=bool(local.run.d.restored.get(site.zone,false)):
			Project.refresh(chunks[halt_key],halt_key,local.run.d.restored)
			site.set_process(false)
		if site.active and delta>0.:site._process(delta)

func _reserve_yard(section:Node3D)->float:
	# Нужен также соседним участкам. У Сосновой граница секций проходит
	# через двор, в остальных местах соседние склоны начинают отступать.
	for n in range(1,Project.SPOTS.size()):
		var yard_z:float=-C.STEP*Project.SPOTS[n]
		if absf(yard_z-section.position.z)>90.:continue
		section.set_meta("yard_z",yard_z)
		if n in [1,2,4,5]:section.set_meta("terrace",yard_z)
		return yard_z-section.position.z
	return INF

func _east_side(section:Node3D,z:float,zone:int)->void:
	# Каждая секция несёт ровно свою часть границы, включая поперечные
	# ограждения по краям площадки. Старый коридор вдоль поезда сохранён.
	var a:=maxf(-30.,z-Scenery.HALF)
	var b:=minf(30.,z+Scenery.HALF)
	G.collider(section,Vector3(Scenery.EDGE+.39,4.,(a+b)*.5),Vector3(1.,16.,b-a))
	if a> -30.:G.collider(section,Vector3(27.,4.,(a-30.)*.5),Vector3(1.,16.,30.+a))
	if b<30.:G.collider(section,Vector3(27.,4.,(b+30.)*.5),Vector3(1.,16.,30.-b))
	var inner:=11.5 if zone==3 else (13.1 if zone==6 else 26.5)
	for s in [-1,1]:
		var at:float=z+s*Scenery.HALF
		if absf(at)>30.:continue
		G.collider(section,Vector3((39.2+inner)*.5,4.,at+.14*s),Vector3(39.2-inner,16.,.48))

func _passage(section:Node3D,zone:int)->void:
	kit.landing(section,zone)
	var bridge:=zone==3
	var outer:=12.2 if bridge else 15.08
	var inner:=11.36 if bridge else 12.68
	var x:=11.5 if bridge else 13.1
	# Западный борт сплошной. На востоке сходятся перила с настилом
	# или толстая стена выработки с входом под вентилятором.
	G.collider(section,Vector3(-x,5.,0.),Vector3(.28 if bridge else .84,10.2,20.))
	for side in [-1,1]:
		var z:float=side*(Scenery.HALF+Scenery.GATE)*.5
		G.collider(section,Vector3((inner+outer)*.5,5.,z),Vector3(outer-inner,10.2,Scenery.HALF-Scenery.GATE))
		# Остаток восточного борта за торцом площадки.
		var tail:float=side*(30.+Scenery.HALF)*.5
		G.collider(section,Vector3(x,5.,tail),Vector3(.28 if bridge else .84,10.2,30.-Scenery.HALF))
		# В прыжке голова не должна проходить сквозь подвесы и подкосы.
		if bridge:
			var start:=Vector3(11.81,3.87,side*(Scenery.GATE+.25))
			var end:=Vector3(11.81,5.87,side*3.41)
			var brace:=G.collider(section,(start+end)*.5,Vector3(.23,start.distance_to(end),.23))
			brace.rotation.x=atan2(end.z-start.z,end.y-start.y)
			G.collider(section,Vector3(11.81,3.8,side*5.09),Vector3(.4,.44,.68))
		else:G.collider(section,Vector3(13.96,3.046,side*3.76),Vector3(1.41,.295,.39))
	var low:=5.71 if bridge else 3.16
	G.collider(section,Vector3((inner+outer)*.5,(low+10.)*.5,0.),Vector3(outer-inner,10.-low,2.*Scenery.GATE))
	if not bridge:G.collider(section,Vector3(26.9,10.1,0.),Vector3(23.9,1.,2.*Scenery.HALF))

func _spawn(key:int) -> void:
	var section:=Node3D.new()
	section.position.z=-60.*key-20.
	add_child(section)
	chunks[key]=section
	var rng:=RandomNumberGenerator.new()
	rng.seed=8954+key*253
	var main_zone:=C.zone(key*3+1)
	var yard_z:=_reserve_yard(section) if local else INF
	var snowbanks:Array=[]
	# Полотно меняется точно у торца вагона даже на границе блока из трёх вагонов.
	for segment in range(3):
		var i:=key*3+segment
		var zone:=C.zone(i)
		var z:=20.-segment*20.
		powder.place(i,section,z,kit.lake if zone==7 else kit.snow)
		if i>=0 and i<=503: G.instance(section,kit.rail,Vector3(0.,0.,z))
		if zone in [3,6] and z==yard_z:
			_passage(section,zone)
		elif zone==3:
			G.instance(section,kit.pier,Vector3(0.,0.,z))
			for sign in [-1,1]:
				if sign==1 and yard_z==0.:continue
				G.collider(section,Vector3(11.5*sign,4.7,z),Vector3(.28,9.5,20.))
		elif zone==6:
			G.instance(section,kit.tunnel,Vector3(0.,0.,z))
			for q in [-5.,5.]: G.instance(section,kit.arch,Vector3(0.,0.,z+q))
			for sign in [-1,1]:
				if sign==1 and yard_z==0.:continue
				G.collider(section,Vector3(13.1*sign,5.,z),Vector3(.84,10.2,20.))
		elif i%2==0: G.instance(section,kit.mast,Vector3(-9.45,0.,z+8.))
		var lamp_x:=C.lamp_x(i)
		if lamp_x>0.:
			var loc:=Vector3(lamp_x,0.,z+C.LAMP_Z)
			G.instance(section,kit.lamp,loc)
			var glass=G.instance(section,kit.lamp_glass,loc,false)
			G.collider(section,loc+Vector3.UP*2.,Vector3(2.*C.LAMP_HALF,4.,2.*C.LAMP_HALF))
			decoration.lamp(section,loc+Vector3(-.88,4.2,0.),zone==6,glass)
		if i>=0 and i<500 and i%5==0:
			var p:=Vector3(-5.4,0.,z+9.)
			G.instance(section,kit.post,p)
			G.caption(section,"%03d"%(i+1),p+Vector3(0.,1.76,.12),.25)
		if i in C.START and i<C.COUNT:
			var loc:=Vector3(-6.55,0.,z+5.)
			_board(section,loc,C.NAMES[zone].to_upper(),PI/2.)
		if absf(z-yard_z)<Scenery.HALF+6.:
			# В Северной у опор действующей паровой галереи оставляем
			# обвод на уровне ног. Металлоконструкции рисует её узел.
			if Gallery.Hood.zone(i)>=0:
				G.collider(section,Vector3(Gallery.EDGE,5.6,z),Vector3(.49,11.2,.52))
			continue
		if i==0 or i==211 or (zone in [0,4] and i%8==4):
			var p:=Vector3(16.,0.,z)
			if i!=0 or not local:
				G.instance(section,kit.hut,p)
				G.instance(section,kit.windows,p,false)
				G.collider(section,p+Vector3.UP*1.95,Vector3(6.6,4.3,9.86))
				decoration.porch(section,p)
			if i==0:
				_board(section,Vector3(14.5,0.,z+12.),"СТАНЦИЯ  ИНЕЙ",-PI+.13)
				G.instance(section,kit.lamp,Vector3(12.,0.,z+12.3))
				var glass=G.instance(section,kit.lamp_glass,Vector3(12.,0.,z+12.3),false)
				decoration.lamp(section,Vector3(11.12,4.2,z+12.3),false,glass)
			_smoke(section,p+Vector3(2.62,7.035,1.505) if i==0 and local else p+Vector3(.88,6.83,2.47))
		elif zone in [0,4] and i%4==1 and not (i==1 and local):
			var p:=Vector3(14.,0.,z+2.)
			G.instance(section,kit.shed,p)
			G.collider(section,p+Vector3.UP*.43,Vector3(1.,.86,3.9))
		elif (zone==4 and i%6==0) or (zone==5 and i%11==0 and i!=319):
			var p:=Vector3(15.,0.,z)
			G.instance(section,kit.crane,p)
			G.collider(section,p+Vector3.UP*5.,Vector3(.8,10.,2.7))
	Ridges.slopes(section,main_zone)
	var stumps:=preload("res://landmarks/grove.gd").populate(section,key,main_zone)
	for side in [-1,1]:
		if side==1 and key in [-1,0]:
			# Восточная граница отходит за посёлок и возвращается к
			# старой полосе только после тропы к водомеру.
			G.collider(section,Vector3(43.7,4.,0.),Vector3(1.,16.,60.))
			if key==0:
				G.collider(section,Vector3(35.,4.,-21.75),Vector3(17.92,16.,.996))
				G.collider(section,Vector3(27.,4.,-26.),Vector3(1.,16.,8.12))
			else:
				G.collider(section,Vector3(35.,4.,-12.5),Vector3(17.92,16.,.996))
				G.collider(section,Vector3(27.,4.,8.76),Vector3(1.,16.,42.68))
		elif side==1 and absf(yard_z)<Scenery.HALF+30.:
			_east_side(section,yard_z,main_zone)
		else:G.collider(section,Vector3(side*27.,4.,0.),Vector3(1.,16.,60.))
		if main_zone in [3,6]: continue
		for j in range(20):
			var x:=rng.randf_range(11.7,30.5)
			if main_zone in [0,4] and side==1: x+=6.
			var p:=Vector3(side*x,-.29,rng.randf_range(-30.,30.))
			if p.x>0. and p.z+section.position.z> -47. and p.z+section.position.z<29.:continue
			var h:=rng.randf_range(.48,2.2) if main_zone!=5 else rng.randf_range(1.7,4.9)
			var rot:=Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled(Vector3(1.5,h,1.4))
			if side==1 and absf(p.z-yard_z)<Scenery.HALF+5.:continue
			snowbanks.append(Transform3D(rot,p))
	G.batch(section,kit.bank,snowbanks)
	if stumps.size()>0:
		var bodies:=StaticBody3D.new()
		var shape:=CylinderShape3D.new()
		shape.radius=.19
		shape.height=6.
		for pt in stumps:
			var node:=CollisionShape3D.new()
			node.position=pt+Vector3.UP*2.9
			node.shape=shape
			bodies.add_child(node)
		section.add_child(bodies)
	if key==0 and local:section.set_meta("iney",true)
	decoration.dress(section,key)
	if key==0 and local:
		station=District.new()
		station.name="Иней"
		station.position.z=-section.position.z
		section.add_child(station)
		station.install(local)
		_smoke(section,Plan.OVEN-section.position)
		_smoke(section,Plan.HUT+Vector3(.899,5.982,.959)-section.position)
	if key==167:
		outbound=preload("res://world/outbound.gd").new()
		outbound.name="Выходной пост"
		section.add_child(outbound)
		outbound.install(kit.rail)
	if key==-1 and local:
		var camp=preload("res://story/camp.gd").new()
		camp.position.z=-section.position.z
		section.add_child(camp)
		camp.install(true)
		rescue=camp
	if key==-1 and DisplayServer.get_name()!="headless":
		var ridge:Mesh=preload("res://landmarks/terminus.res")
		var barrier:=G.instance(section,ridge,Vector3.ZERO,false)
		barrier.name="За станцией"
		barrier.set_instance_shader_parameter("anchor_z",section.position.z)
		preload("res://landmarks/grove.gd")._plant(section,ridge.get_meta("groups"))
	if local:
		var n:=Project.project_at(key)
		if n<0:return
		halt_key=key
		if n!=0:
			Project.refresh(section,key,local.run.d.restored)
			site=section.get_node("Восстановление")
			site.set_process(false)
		halt=Stop.new()
		halt.position.z=-C.STEP*Project.SPOTS[n]-section.position.z
		section.add_child(halt)
		halt.install(local,n)

func _light(parent:Node3D,pos:Vector3,always:bool) -> void:
	var l:=OmniLight3D.new()
	l.position=pos
	l.light_color=Color("#ffb05b")
	l.light_energy=3.45
	l.omni_range=9.8
	l.omni_attenuation=1.5
	l.distance_fade_enabled=true
	l.distance_fade_begin=42.
	l.distance_fade_length=11.
	parent.add_child(l)
	if not always:
		l.visible=night
		lights.append(l)
		l.tree_exiting.connect(func(): lights.erase(l))

func _board(parent:Node3D,pos:Vector3,text:String,angle:float) -> void:
	var root:=Node3D.new()
	root.position=pos
	root.rotation.y=angle
	parent.add_child(root)
	var g=G.new()
	for side in [-1,1]:
		g.box(Vector3(2.07*side,1.56,0),Vector3(.126,3.3,.15),BLUE)
		g.box(Vector3(2.07*side,.61,0),Vector3(.14,.28,.18),ORANGE)
	g.box(Vector3(0,2.7,0),Vector3(4.66,1.04,.17),Color("#dceafa"))
	g.box(Vector3(0,2.7,0),Vector3(4.52,.88,.22),TEAL)
	g.box(Vector3(0,3.25,0),Vector3(4.87,.14,.42),Color("#f4fdff"))
	g.node(root)
	for side in [-1,1]:
		G.caption(root,text,Vector3(0,2.7,.126*side),minf(.42,6.18/text.length()),PI if side==-1 else 0.)

func _smoke(section:Node3D,pos:Vector3) -> void:
	var steam:=GPUParticles3D.new()
	steam.position=pos
	steam.amount=19
	steam.lifetime=5.
	steam.preprocess=2.
	steam.visibility_aabb=AABB(Vector3(-4,-2,-4),Vector3(13,16,11))
	var m:=ParticleProcessMaterial.new()
	m.gravity=Vector3(.48,.16,0.)
	m.direction=Vector3.UP
	m.spread=11.
	m.initial_velocity_max=1.94
	m.initial_velocity_min=1.36
	m.scale_min=.51
	m.scale_max=1.4
	var grad:=Gradient.new()
	grad.colors=PackedColorArray([Color(1,1,1,.46),Color(1,1,1,0.)])
	var tex:=GradientTexture1D.new()
	tex.gradient=grad
	m.color_ramp=tex
	steam.process_material=m
	var mesh:=SphereMesh.new()
	mesh.radial_segments=7
	mesh.rings=4
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material=mat
	steam.draw_pass_1=mesh
	section.add_child(steam)

