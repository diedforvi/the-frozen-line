extends Node3D
## Два независимых повторения. Рельсы имеют равный шаг стыков через 16 м.
## Телеграфная линия и рельеф привязаны к 60-метровым секциям.
const G=preload("res://world/geometry.gd")
const SNOW=preload("res://world/journey/roadbed.gdshader")
const PACKED=preload("res://landmarks/schist.res")
const TIE:=.64
const JOINT:=16.
const ROAD:=60.
const WIDTH:=.759
const PROFILE:=[
	Vector3(0.,-.038,.02),Vector3(.32,-.028,.018),Vector3(.59,-.02,.024),
	Vector3(.694,-.059,.007),Vector3(.836,-.059,.007),Vector3(.996,-.022,.02),
	Vector3(1.235,.018,.052),Vector3(1.435,.073,.051),Vector3(1.62,.038,.021),
	Vector3(1.882,.022,.03),Vector3(2.19,.079,.084),Vector3(2.517,.181,.143),
	Vector3(2.86,.241,.205),Vector3(3.21,.203,.166),Vector3(3.831,.094,.1),
	Vector3(4.21,.064,.071),Vector3(5.2,.015,.028),Vector3(6.5,.008,.038),
	Vector3(8.7,.0,.08),Vector3(11.9,.016,.105),Vector3(17.,.017,.09),
	Vector3(21.3,.005,.038),Vector3(26.,-.008,.01),Vector3(28.,-.312,.0)
]
static var _bank:ArrayMesh
static var _track:ArrayMesh
static var _fasteners:ArrayMesh
static var _line:ArrayMesh
static var _marker:ArrayMesh
static var _semaphore:ArrayMesh
static var _lights:ArrayMesh
var _moving:=Node3D.new()
var _bolts:MultiMeshInstance3D
var _posts:Array[MeshInstance3D]=[]

func prepare()->void:
	_moving.name="Рельсовые звенья"
	add_child(_moving)
	if DisplayServer.get_name()=="headless":return
	if not _bank:
		_bank=_ground()
		_track=_sleepers()
		_fasteners=_plates()
		_line=_poles()
		_marker=_picket()
		_semaphore=_signal(false)
		_lights=_signal(true)
	var supports:=[]
	var track:=[]
	for i in range(-2,8):
		var place:=Transform3D(Basis.IDENTITY,Vector3(0.,.0,i*JOINT))
		track.append(place)
		if i<2:supports.append(place)
	G.batch(_moving,_track,track,false)
	_bolts=G.batch(_moving,_fasteners,supports,false)

func section(parent:Node3D,key:int)->void:
	if DisplayServer.get_name()=="headless":return
	var bank:=G.instance(parent,_bank,Vector3.ZERO,false)
	bank.name="Снежное полотно"
	bank.set_instance_shader_parameter(&"anchor",parent.position.z)
	var wire:=G.instance(parent,_line)
	wire.name="Телеграф"
	wire.visibility_range_end=156.
	wire.visibility_range_end_margin=3.
	var post:=G.instance(parent,_marker,Vector3(3.62,.0,-16.+float(key%3)*7.5))
	post.visibility_range_end=67.
	post.visibility_range_end_margin=3.
	_posts.append(post)
	if key in [0,4]:
		var site:=Vector3(-3.51,.0,-5.27 if key==0 else 8.112)
		var signal_box:=G.instance(parent,_semaphore,site)
		signal_box.visibility_range_end=132.
		var lens:=G.instance(parent,_lights,site,false)
		lens.visibility_range_end=132.

func configure(quality:int)->void:
	if _bolts:_bolts.visible=quality>0
	for post in _posts:post.visible=quality>0

func update_position(distance:float)->void:
	_moving.position.z=fposmod(distance,JOINT)

static func _ground()->ArrayMesh:
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()
	const ROWS:=80
	var span:=PROFILE.size()*2-1
	for j in ROWS+1:
		for i in span:
			var side:float=signf(i-PROFILE.size()+1)
			var n:=absi(i-PROFILE.size()+1)
			var a:Vector3=PROFILE[maxi(0,n-1)]
			var b:Vector3=PROFILE[mini(PROFILE.size()-1,n+1)]
			var cell:Vector3=PROFILE[n]
			vertices.append(Vector3(cell.x*side,cell.y,-ROAD*.5+j*ROAD/ROWS))
			normals.append(Vector3(-(b.y-a.y)*side/(b.x-a.x),1.,.0).normalized())
			uv.append(Vector2(cell.z,(b.z-a.z)*side/(b.x-a.x)))
			if i<span-1 and j<ROWS:
				var k:=span*j+i
				idx.append_array(PackedInt32Array([k,k+span+1,k+span,k,k+1,k+span+1]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat:=ShaderMaterial.new()
	mat.shader=SNOW
	mat.set_shader_parameter(&"snow_pack",PACKED)
	mesh.surface_set_material(0,mat)
	return mesh

static func _sleepers()->ArrayMesh:
	var g:=G.new()
	var trestle:=Color("594337")
	var rail:=Color("61555a")
	var top:=Color("adbccc")
	for i in 25:
		var z:=TIE*(i+.5)
		var col:=trestle.lerp(Color("8e7660"),.263+.218*sin(i*7.923))
		g.box(Vector3(.0,-.045,z),Vector3(2.59,.091,.221),col,Basis(Vector3.UP,.009*sin(.73*i)))
		var y:=.003+.001*sin(i)
		for s:float in [-1,1]:
			var width:=.195+.083*cos(i*3.371+5.*s)
			g.box(Vector3(s*1.17,y,z),Vector3(width,.015,.195),Color("c0d0da"))
	for s:float in [-1,1]:
		var x:=s*WIDTH
		g.box(Vector3(x,.026,8.),Vector3(.154,.022,15.99),Color("564e4d"))
		g.box(Vector3(x,.054,8.),Vector3(.038,.062,15.99),rail)
		g.box(Vector3(x,.081,8.),Vector3(.093,.037,15.99),rail)
		g.box(Vector3(x,.097,8.),Vector3(.078,.006,15.99),top)
	return g.finish()

static func _plates()->ArrayMesh:
	var g:=G.new()
	var plate:=Color("3c4041")
	var dog:=Color("706155")
	for s:float in [-1,1]:
		g.box(Vector3(s*(WIDTH+.033),.057,.0),Vector3(.035,.042,.57),dog)
		for d:float in [-1.,1.]:
			for z:float in [.083,.22]:
				g.box(Vector3(s*(WIDTH+.055),.058,z*d),Vector3(.024,.024,.024),plate)
		for i in 25:
			var z:=TIE*(i+.5)
			g.box(Vector3(s*WIDTH,.009,z),Vector3(.317,.018,.198),plate)
			for d:float in [-1.,1.]:
				var x:=s*(WIDTH+.093*d)
				g.box(Vector3(x,.028,z),Vector3(.066,.035,.075),dog)
				g.box(Vector3(x,.054,z),Vector3(.04,.018,.04),plate)
	return g.finish()

static func _poles()->ArrayMesh:
	var g:=G.new()
	var timber:=Color("724e38")
	var black:=Color("293743")
	var frost:=Color("d8e5ee")
	var green:=Color("8ab9ac")
	for i in 2:
		var at:=Vector3(-5.372,.0,-18.+30.*i)
		g.place(at)
		g.tube(Vector3.DOWN*.4,Vector3.UP*8.984,.165,.096,timber,10)
		g.tube(Vector3.DOWN*.135,Vector3.UP*1.31,.172,.158,black,10)
		g.drum(Vector3(.0,9.01,.0),.128,.074,frost,10,.072)
		for y:float in [1.32,1.66,7.22,7.39,8.23,8.4]:
			var r:=.171 if y<2. else .139
			g.drum(Vector3(.0,y,.0),r,.052,black,10)
		g.box(Vector3(.0,2.658,-.13),Vector3(.173,.281,.037),Color("e8c175"))
		for j in 2:
			var y:=7.65+j*.94
			var width:=1.302 if j==0 else 2.179
			g.box(Vector3(.0,y,.119),Vector3(width,.134,.138),timber)
			g.box(Vector3(.0,y+.079,.119),Vector3(width-.031,.025,.147),frost)
			for s:float in [-1,1]:
				g.rod(Vector3(.0,y-.45,.083),Vector3(s*.597,y,.082),.048,black)
				for k in j+1:
					var x:=s*(.431 if j==0 else .312+k*(width*.5-.452))
					g.drum(Vector3(x,y+.147,.115),.022,.25,black,7)
					g.drum(Vector3(x,y+.264,.115),.064,.126,green,8,.052)
					g.drum(Vector3(x,y+.262,.115),.078,.027,black,8)
					g.drum(Vector3(x,y+.344,.115),.06,.04,frost,8,.033)
					# Одинаковая высота обоих изоляторов в смежных пролётах.
					var prev:=Vector3(x,y+.264,.115)
					for n in range(1,11):
						var f:=n*.1
						var next:=Vector3(x+.085*sin(PI*f),y+.264-(.468+j*.059+k*.139)*4.*f*(1.-f),.115+30.*f)
						g.rod(prev,next,.021,black)
						prev=next
	return g.finish()

static func _picket()->ArrayMesh:
	var g:=G.new()
	var black:=Color("3b4042")
	g.box(Vector3(.0,.291,.0),Vector3(.157,.91,.162),black)
	g.box(Vector3(.0,.818,.0),Vector3(.163,.472,.168),Color("fcf4da"))
	g.box(Vector3(.0,.916,.0),Vector3(.168,.139,.174),Color("b03425"))
	g.box(Vector3(.0,1.054,.0),Vector3(.191,.034,.202),black)
	g.ellipsoid(Vector3(.0,1.074,.0),Vector3(.141,.051,.157),Color("dbe7f3"),8,4)
	for s:float in [-1,1]:
		g.box(Vector3(.0,.702,s*.089),Vector3(.124,.163,.012),black)
		var number:=Color("ffcc72")
		g.box(Vector3(.0,.752,s*.097),Vector3(.091,.018,.009),number)
		g.box(Vector3(.0,.698,s*.097),Vector3(.019,.115,.008),number,Basis(Vector3.BACK,-s*.49))
	g.ellipsoid(Vector3(.0,.0,.0),Vector3(.463,.171,.484),Color("dbe7f3"),9,5)
	return g.finish()

static func _signal(glowing:bool)->ArrayMesh:
	var g:=G.new()
	var steel:=Color("354357")
	var shade:=Color("172332")
	var red:=Color("c73e34")
	var ice:=Color("d4e5e7")
	if not glowing:
		g.box(Vector3(.0,.393,.0),Vector3(.556,.786,.513),steel)
		g.drum(Vector3(.0,2.745,.0),.128,4.136,ice,12)
		for i in 6:
			g.drum(Vector3(.0,1.053+i*.39,.0),.131,.181,red,12)
		g.box(Vector3(.0,4.538,-.134),Vector3(.78,1.514,.146),shade)
		g.box(Vector3(.0,5.322,-.137),Vector3(.791,.079,.172),ice)
		for s:float in [-1,1]:
			g.rod(Vector3(s*.19,.492,.358),Vector3(s*.19,5.14,.358),.035,steel)
		for i in 14:
			g.rod(Vector3(-.2,.943+i*.3,.358),Vector3(.2,.943+i*.3,.358),.024,steel)
		g.box(Vector3(.0,3.8,.287),Vector3(.68,.083,.792),steel)
	for i in 3:
		var y:=4.096+i*.417
		if glowing:
			if i==2:g.tube(Vector3(.0,y,-.436),Vector3(.0,y,-.442),.135,.121,Color("53ffc1"),16)
			continue
		g.tube(Vector3(.0,y,-.139),Vector3(.0,y,-.428),.217,.177,steel,16)
		g.tube(Vector3(.0,y,-.424),Vector3(.0,y,-.436),.155,.155,shade,16)
		g.box(Vector3(.0,y+.153,-.493),Vector3(.37,.028,.356),shade)
		g.box(Vector3(.0,y+.177,-.49),Vector3(.357,.024,.338),ice)
	return g.finish(G.material(glowing))
