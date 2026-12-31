extends Node3D
const P=preload("res://story/crossing/press.gd")
const G=preload("res://world/geometry.gd")
const Grove=preload("res://landmarks/grove.gd")
const HALO=preload("res://story/crossing/halo.gdshader")
const X=P.X
const Y=P.Y
const Z=P.Z
const RED=0xb9362a
const WHITE=0xf2e5c4
const IRON=0x323d48
const SIGN=Vector3(1.45,1.897,-4.47)
var marker:Node3D
var bolts:=[Vector3.ZERO,Vector3.ZERO]

static func light(parent:Node,at:Vector3,tone:Color,energy:float,radius:float)->OmniLight3D:
	var lamp:=OmniLight3D.new()
	lamp.position=at
	lamp.light_color=tone
	lamp.light_energy=energy
	lamp.omni_range=radius
	lamp.omni_attenuation=1.36
	parent.add_child(lamp)
	return lamp

static func halo(parent:Node,at:Vector3,size:float,tone:Color,value:float)->MeshInstance3D:
	var mat:=ShaderMaterial.new()
	mat.shader=HALO
	mat.set_shader_parameter("strength",value)
	mat.set_shader_parameter("colour",tone)
	var item:=QuadMesh.new()
	item.size=Vector2.ONE*size
	item.material=mat
	return G.instance(parent,item,at,false)

func prepare():
	marker=P.group(self,"Две головки",SIGN)
	marker.rotation.y=atan2(-.035-SIGN.x,-.248-SIGN.z)
	var m:=P.new()
	m.box(Vector3(.0,-.271,-.074),Vector3(.144,3.404,.141),0x65412f,P.WOOD,.012)
	m.box(P.O,Vector3(1.736,.506,.061),0xd6e5e3,P.LACQUER,.027)
	m.box(Z*.027,Vector3(1.676,.446,.016),0x124852,P.LACQUER,.007)
	m.letters(Z*.037,"ИНЕЙ",.291,WHITE,P.B,1.073)
	for s:float in [-1.,1.]:
		var here:=Vector3(.692*s,.0,.036)
		m.cylinder(here,Z,.066,.015,0x552c1a,P.STEEL,28)
		m.cylinder(here+Z*.01,Z,.059,.013,P.RIM,P.STEEL,28)
		m.cylinder(here+Z*.018,Z,.046,.023,0x463d36,P.STEEL,6,.041,false)
		m.cylinder(here+Z*.032,Z,.031,.023,0xc0ad8e,P.BRASS,6,.027,false)
		m.cylinder(here+Z*.044,Z,.016,.005,0x443f38,P.STEEL,12)
		bolts[0 if s<0. else 1]=marker.global_transform*(here+Z*.047)
	for i in 12:
		m.ellipsoid(Vector3(-.746+i*.136,.256,.004),Vector3(.117,.026+.012*cos(i*1.36),.058),P.COLD,P.POWDER,P.B,9,5)
	for s:float in [-1.,1.]:
		var b:=Basis(Z,s*.501)
		var c:=Vector3(.0,.879,.019*s)
		m.box(c,Vector3(1.748,.169,.034),WHITE,P.LACQUER,.008,b)
		for j:float in [-1.,1.]:
			for d in [.314,.724]:
				m.box(c+b*X*d*j+Z*.015,Vector3(.186,.175,.012),RED,P.LACQUER,.004,b)
	for j in 3:
		m.cylinder(Vector3(0.,-1.446+j*.32,-.074),Y,.117,.148,WHITE if j%2==0 else P.BLACK)
	m.place(marker,"Иней")
	var lamp:=P.new()
	lamp.beam(Vector3(0.,.411,-.069),Vector3(0.,.457,.256),.037,.029,IRON,P.STEEL)
	lamp.box(Vector3(.0,.412,.255),Vector3(.72,.058,.157),IRON,P.STEEL,.016)
	lamp.box(Vector3(.0,.383,.242),Vector3(.644,.012,.124),P.FIRE,P.BULB)
	lamp.place(marker,"Подсветка")
	light(marker,Vector3(0.,.212,.613),Color("ffde98"),.509,1.39)
	halo(marker,Vector3(.0,.372,.236),.85,Color("ffbc67"),.47)
	_ground()
	_signal()

func _signal():
	var m:=P.new()
	var p:=Vector3(-1.812,.0,-3.46)
	m.cylinder(p+Y*1.569,Y,.085,3.14,IRON,P.STEEL,13)
	for i in 7:m.cylinder(p+Y*(.37+i*.283),Y,.091,.26,P.WHITE if i%2==0 else IRON,P.LACQUER)
	for s:float in [-1.,1.]:
		var c:=p+Vector3(.304*s,2.477,.016)
		m.cylinder(c,Z,.284,.094,IRON,P.LACQUER,26)
		m.cylinder(c+Z*.083,Z,.181,.166,0x171f2d,P.STEEL,26)
		m.cylinder(c+Z*.167,Z,.141,.02,0x611b20 if s<0. else 0xff2415,P.GLASS if s<0. else P.BULB,26)
		if s>0.:halo(self,c+Z*.197,2.59,Color("ff3311"),.9)
	m.box(p+Y*.876,Vector3(1.075,.564,.671),IRON,P.LACQUER,.045)
	m.box(p+Vector3(4.,1.197,.153),Vector3(9.143,.161,.143),P.WHITE,P.LACQUER,.014)
	for j in 8:m.box(p+Vector3(.067+j,1.201,.153),Vector3(.496,.165,.149),RED,P.LACQUER)
	m.place(self,"Шлагбаум")

func _ground():
	var m:=P.new()
	m.box(Vector3(.0,-.143,.0),Vector3(179.,.27,190.),P.COLD,P.POWDER)
	m.place(self,"Пороша",false)
	var poses:=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=1909
	for i in 124:
		var az:=rng.randf_range(-PI,PI)
		var point:=Vector3(cos(az),.0,sin(az))*rng.randf_range(11.,45.)
		if absf(point.z)<4.:continue
		var b:=Basis(Y,az*4.89).scaled(Vector3.ONE*rng.randf_range(.41,1.04))
		poses.append(Transform3D(b,point))
	Grove.batch(self,poses,1,13)
	# Вблизи камеры ветви пишут глубину вместе с кузовом и знаком.
	# Собственный материал не затрагивает лес в партии.
	var hedge:=ShaderMaterial.new()
	hedge.shader=preload("res://story/crossing/hedge.gdshader")
	hedge.set_shader_parameter("bough",preload("res://landmarks/needles.res"))
	for stem in get_children():
		if stem is MultiMeshInstance3D and stem.name.begins_with("Роща"):
			stem.material_override=hedge
