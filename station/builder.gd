extends RefCounted
## Модули зданий собираются из деталей в несколько общих поверхностей.
const G=preload("res://world/geometry.gd")
const Course=preload("res://station/course.gd")
const Kit=preload("res://station/kit.gd")
const LINKS=["touch","lamps","lamps_on","shade_on","props"]
const TIMBER=preload("res://station/timber.gdshader")
const GLASS=preload("res://station/glass.gdshader")
const IRON=Color("#363737")
const GREY=Color("#746d61")
const BRASS=Color("#bd8246")
const GOLD=Color("#e9bb78")
const TRIM=Color("#ead6ad")
const SNOW=Color("#e9f2fa")
const WALL=Color("#755043")
const FASCIA=Color("#8c3424")
const CHEST=Color("#98613f")
const BEAM=Color("#57392d")
const TEAL=Color("#275752")
const LIME=Color("#7fa58b")
const PAPER=Color("#e9dcbf")
const GLINT=Color("#fff2bf")
const MOSS=Color("#394c3e")
const STONE=Color("#67635d")
const LENS=Color("#ab3832")
const RUBBER=Color("#201e1c")
var shell:Node3D
var touch:StaticBody3D
var wood=G.new()
var g=G.new()
var glass=G.new()
var light=G.new()
var lamps:=[]
var lamps_on:=[]
var shade_on:=[]
var props:={}
var rng:=RandomNumberGenerator.new()
static var mats:={}

static func surface(id:String) -> Material:
	if not mats.has(id):
		var m:=ShaderMaterial.new()
		if id=="glass":m.shader=GLASS
		else:
			m.shader=TIMBER
			if id=="iron":
				m.set_shader_parameter("fibre",.09)
				m.set_shader_parameter("varnish",.23)
			if id=="cloth":
				m.set_shader_parameter("fibre",.43)
				m.set_shader_parameter("varnish",.03)
		mats[id]=m
	return mats[id]

func start(parent:Node3D,key:String) -> void:
	shell=Node3D.new()
	shell.name=key
	parent.add_child(shell)
	touch=StaticBody3D.new()
	touch.name="Несущие конструкции"
	touch.collision_mask=0
	shell.add_child(touch)
	rng.seed=707809

func finish() -> void:
	for pair in [[wood,"wood"],[g,"iron"],[glass,"glass"],[light,"lit"]]:
		if pair[0].verts.size()==0:continue
		var m:MeshInstance3D=pair[0].node(shell,G.material(true) if pair[1]=="lit" else surface(pair[1]),pair[1] not in ["lit","glass"])
		m.visibility_range_end=108. if pair[1]!="glass" else 45.
		m.layers=1|(1<<13)

func solid(p:Vector3,w:Vector3,rot:Basis=Basis.IDENTITY) -> void:
	var shape:=BoxShape3D.new()
	shape.size=w
	var part:=CollisionShape3D.new()
	part.shape=shape
	part.transform=Transform3D(rot,p)
	touch.add_child(part)

func caption(label:String,p:Vector3,h:float,heading:float=-PI*.5,tint:Color=TRIM,dist:float=17.,unlit:bool=false) -> Label3D:
	var l:=G.caption(shell,label,p,h,heading,tint,unlit)
	l.visibility_range_end=dist
	return l

func use(parent:Node3D,key:String,p:Vector3,size:Vector3,layer:int=8) -> StaticBody3D:
	var point:=G.collider(parent,p,size,"station")
	point.set_meta("point",key)
	point.collision_layer=layer
	point.collision_mask=0
	props[key]=point
	return point

func item(key:String,size:Vector3,shift:Vector3=Vector3.ZERO) -> StaticBody3D:
	return use(shell,key,Course.NODES[key]+shift,size)

func bulb(p:Vector3,energy:float,radius:float,tone:Color=Color("#ffd99f"),reserve:bool=false) -> OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=p
	l.light_color=tone
	l.light_energy=energy
	l.omni_range=radius
	l.omni_attenuation=1.23
	l.distance_fade_enabled=true
	l.distance_fade_begin=22.
	l.distance_fade_length=7.
	l.light_specular=.51
	l.shadow_enabled=false
	l.light_cull_mask=1
	shell.add_child(l)
	if reserve:lamps.append([l,energy])
	else:lamps_on.append([l,energy])
	return l

func power(level:float,dark:float) -> void:
	for row in lamps:
		row[0].light_energy=row[1]*(.77+.23*dark)
	for row in lamps_on:
		row[0].visible=level>.01
		row[0].light_energy=row[1]*level*(.65+.65*dark)
	for piece in shade_on:piece.visible=level>.1

func active_mesh(data,parent:Node3D=null) -> MeshInstance3D:
	var node:=G.instance(shell if not parent else parent,data.finish(G.material(true)),Vector3.ZERO,false)
	shade_on.append(node)
	return node

func fixture(p:Vector3,stem:float,size:float,permanent:bool=false) -> void:
	g.tube(p,p+Vector3.UP*stem,.012,.014,RUBBER)
	g.drum(p+Vector3.UP*.081,.042,.152,BRASS,12)
	g.drum(p+Vector3.UP*.021,size,.172,TEAL,20,size*.35)
	g.drum(p+Vector3.DOWN*.056,size+.005,.019,BRASS,20)
	g.ellipsoid(p+Vector3.DOWN*.068,Vector3(.119,.111,.119),GREY,12,6)
	var lens:=G.new()
	lens.ellipsoid(p+Vector3.DOWN*.072,Vector3(.122,.111,.122),GLINT,14,7)
	lens.drum(p+Vector3.DOWN*.07,size*.92,.012,Color("#ffe5ac"),22)
	if permanent:lens.node(shell,G.material(true),false)
	else:active_mesh(lens)
	bulb(p+Vector3.DOWN*.25,1.28 if permanent else 3.9,5.1,Color("#ffdaa6"),permanent)

