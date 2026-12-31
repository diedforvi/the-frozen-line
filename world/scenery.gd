extends RefCounted
const G=preload("res://world/geometry.gd")
const C=preload("res://core/catalog.gd")
const WHITE=Color("#ecf5ff")
const BLUE=Color("#233d50")
const ORANGE=Color("#ec6427")
const WOOD=Color("#904b2f")
const LIGHT=Color("#ffdb89")
var firs:Array=[]
var rail:Mesh
var mast:Mesh
var lamp:Mesh
var lamp_glass:Mesh
var hut:Mesh
var windows:Mesh
var bank:Mesh
var pier:Mesh
var frame:Mesh
var tunnel:Mesh
var arch:Mesh
var shed:Mesh
var crane:Mesh
var post:Mesh
var snow:=ShaderMaterial.new()
var lake:=ShaderMaterial.new()

func _init() -> void:
	snow.shader=preload("res://world/snow.gdshader")
	lake.shader=snow.shader
	lake.set_shader_parameter("lake",true)
	for i in range(5): firs.append(tree(i))
	rail=track()
	mast=power()
	_lamp()
	_house()
	bank=drift()
	pier=bridge()
	_tunnel()
	_misc()

func tree(seed_id:int) -> Mesh:
	var g=G.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=121*seed_id+33
	var bark=Color("#574138")
	var greens=[Color("#18413d"),Color("#205249"),Color("#254f50"),Color("#35574f"),Color("#165055")]
	var green:Color=greens[seed_id]
	var height:=rng.randf_range(6.,9.)
	var width:=rng.randf_range(1.25,2.1)
	g.drum(Vector3.UP*height*.42,.16,height*.9,bark,7,.035)
	for layer in range(7):
		var radius:=width*(1.-layer*.107)
		var dy:float=height*(.135+.113*layer)
		var h:=height*(.31-layer*.02)
		var angle:=rng.randf_range(0.,TAU)
		var tip:=Vector3(.06,dy+h,0.)
		var next:Array=[]
		for j in range(18):
			var a:float=angle+j*TAU/18.
			var r:float=radius*rng.randf_range(.83,1.08)*(1. if j%2==0 else .7)
			next.append(Vector3(cos(a)*r,dy+rng.randf_range(-.12,.08)-(.14 if j%2==0 else .0),sin(a)*r))
		var snowline:=rng.randf_range(.58,.93)
		for j in range(18):
			var a:Vector3=next[j-1]
			var b:Vector3=next[j]
			var sa:Vector3=tip.lerp(a,snowline)+Vector3.UP*.075
			var sb:Vector3=tip.lerp(b,snowline)+Vector3.UP*.075
			var dark:=green.darkened(rng.randf_range(0.,.16))
			g.tri(b,a,tip,dark)
			g.tri(a,b,Vector3.UP*(dy+.11),dark.darkened(.13))
			g.tri(sb,sa,tip+Vector3.UP*.16,WHITE)
			g.quad(sa,sb,sb-Vector3.UP*.135,sa-Vector3.UP*.135,Color("#caddf1"))
	return g.finish()

func track() -> Mesh:
	var g=G.new()
	for i in range(25):
		g.box(Vector3(0,-.045,9.6-i*.8),Vector3(2.76,.13,.255),Color("#69544b"))
		for side in [-1,1]:
			g.box(Vector3(side*.75,.018,9.6-i*.8),Vector3(.34,.035,.23),BLUE)
	for side in [-1,1]:
		g.box(Vector3(.75*side,.06,0),Vector3(.135,.095,20.),Color("#586976"))
		g.box(Vector3(.75*side,.112,0),Vector3(.158,.018,20.),Color("#abbac1"))
	return g.finish()

func power() -> Mesh:
	var g=G.new()
	g.drum(Vector3(0,4.,0),.148,8.35,Color("#6b5144"),9,.105)
	for y in [6.85,7.88]:
		g.box(Vector3(0,y,0),Vector3(2.62,.13,.14),BLUE)
		g.box(Vector3(0,y+.092,0),Vector3(2.7,.063,.17),WHITE)
		for s in [-1,1]:
			g.rod(Vector3(0,y-.77,0),Vector3(s*.87,y,0),.065,BLUE)
			g.drum(Vector3(s*1.14,y+.17,0),.096,.24,Color("#6b9f9e"),7)
			for i in range(7):
				var t:=float(i)/7.
				var p:Vector3=Vector3(s*1.14,y+.27,-40.*t)
				var q:=p+Vector3(0,0,-40./7.)
				p.y-=.91*sin(PI*t)
				q.y-=.91*sin(PI*(t+1./7.))
				g.rod(p,q,.021,Color("#263848"))
	g.box(Vector3(.13,2.5,0),Vector3(.07,.55,.3),Color("#e7a63a"))
	return g.finish()

func _lamp() -> void:
	var g=G.new()
	var lit=G.new()
	g.drum(Vector3(0,.35,0),.18,.7,BLUE,10,.126)
	g.drum(Vector3(0,2.4,0),.086,4.6,BLUE,10,.06)
	g.drum(Vector3(0,1.12,0),.104,.31,ORANGE)
	g.rod(Vector3(0,4.52,0),Vector3(-.91,4.52,0),.11,BLUE)
	g.rod(Vector3(0,3.8,0),Vector3(-.72,4.51,0),.055,BLUE)
	g.drum(Vector3(-.88,4.39,0),.34,.25,Color("#314c5e"),10,.11)
	g.drum(Vector3(-.88,4.49,0),.30,.16,WHITE,10,.09)
	lit.drum(Vector3(-.88,4.2,0),.19,.15,LIGHT,10,.24)
	lamp=g.finish()
	lamp_glass=lit.finish(G.material(true))

func _house() -> void:
	var g=G.new()
	var f=G.new()
	var ochre=Color("#bf4829")
	var cream=Color("#ffd99f")
	g.box(Vector3(0,1.82,0),Vector3(6,3.64,9.6),ochre)
	g.box(Vector3(0,.24,0),Vector3(6.15,.49,9.73),BLUE)
	for s in [-1,1]:
		g.tri(Vector3(-3.,3.55,4.8*s),Vector3(3.,3.55,4.8*s),Vector3(0.,5.74,4.8*s),WOOD)
		for j in range(13):
			g.box(Vector3(s*3.,.54+j*.242,0),Vector3(.04,.032,9.6),WOOD)
			g.box(Vector3(0,.54+j*.242,s*4.8),Vector3(6.,.032,.04),WOOD)
		for v in [-1,1]: g.box(Vector3(s*2.96,2.,4.76*v),Vector3(.23,3.34,.23),cream)
		for j in [-1,1]:
			var p:=Vector3(s*3.06,1.89,j*2.91)
			g.box(p,Vector3(.14,1.97,1.7),cream)
			f.box(p+Vector3(s*.082,0,0),Vector3(.022,1.65,1.44),LIGHT)
			g.box(p+Vector3(s*.12,0,0),Vector3(.04,1.72,.085),WOOD)
			g.box(p+Vector3(s*.12,.16,0),Vector3(.04,.08,1.46),WOOD)
			g.box(p+Vector3(0,-.87,0),Vector3(.48,.14,1.94),WHITE)
			for a in [-1,1]:
				g.box(Vector3(s*1.51,1.8,a*4.849),Vector3(1.46,1.83,.12),cream)
				f.box(Vector3(s*1.51,1.8,a*4.93),Vector3(1.16,1.51,.02),LIGHT)
				g.box(Vector3(s*1.51,1.8,a*4.964),Vector3(.11,1.68,.04),WOOD)
				g.box(Vector3(s*1.51,2.,a*4.964),Vector3(1.2,.09,.04),WOOD)
		var roof:=Basis(Vector3.BACK,-s*.59)
		g.box(Vector3(s*1.85,4.51,0),Vector3(4.53,.39,10.94),BLUE,roof)
		g.box(Vector3(s*1.85,4.78,0),Vector3(4.68,.38,11.02),WHITE,roof)
		for j in range(20):
			f.ellipsoid(Vector3(s*3.72,3.23,j*.53-5.06),Vector3(.053,.081,.053),LIGHT if j%3!=1 else Color("#ff8b55"),5,3)
	g.box(Vector3(-3.1,1.48,0),Vector3(.1,2.72,1.66),cream)
	g.box(Vector3(-3.18,1.39,0),Vector3(.1,2.56,1.43),Color("#145665"))
	g.box(Vector3(-3.24,2.06,0),Vector3(.1,.8,1.04),Color("#ffc96c"))
	g.box(Vector3(-3.34,1.24,.53),Vector3(.14,.08,.23),cream)
	g.box(Vector3(-3.43,.123,0),Vector3(.96,.27,2.),WOOD)
	g.box(Vector3(-4.1,.07,0),Vector3(.51,.16,2.41),WOOD)
	g.box(Vector3(.88,5.24,2.47),Vector3(.79,2.78,.71),Color("#954d3a"))
	g.box(Vector3(.88,6.6,2.47),Vector3(1.,.2,.92),BLUE)
	g.box(Vector3(.88,6.75,2.47),Vector3(1.06,.14,.95),WHITE)
	hut=g.finish()
	windows=f.finish(G.material(true))

func drift() -> Mesh:
	var mesh:Mesh=preload("res://landmarks/drift.res")
	# Общий ресурс подходит всем секциям. Изменяем только копию
	# материала этого мира, превью остаётся самостоятельным.
	var unique:=mesh.duplicate() as ArrayMesh
	unique.surface_set_material(0,snow)
	return unique

func bridge() -> Mesh:
	var g=G.new()
	g.box(Vector3(0,-.414,0),Vector3(25,.8,20.),BLUE)
	for side in [-1,1]:
		for i in range(5):
			g.rod(Vector3(side*12.,0.,i*4.-10.),Vector3(side*12.,5.8,(i+1)*4.-10.),.32,WOOD)
			g.rod(Vector3(side*12.,5.8,i*4.-10.),Vector3(side*12.,0.,(i+1)*4.-10.),.18,WOOD)
			g.box(Vector3(side*11.4,.74,i*4.-10.),Vector3(.14,1.48,.14),BLUE)
		g.box(Vector3(side*12.,5.92,0),Vector3(.48,.37,20.),WOOD)
		g.box(Vector3(side*12.,6.18,0),Vector3(.57,.18,20.),WHITE)
		for y in [.49,1.4]: g.box(Vector3(side*11.4,y,0),Vector3(.14,.12,20.),BLUE)
		g.box(Vector3(side*9.5,-11.,0),Vector3(1.1,22.,1.4),BLUE)
		g.rod(Vector3(side*12.,5.9,-9.6),Vector3(-side*12.,5.9,-9.6),.24,WOOD)
	return g.finish()

func _tunnel() -> void:
	var g=G.new()
	var ring=G.new()
	var radius:=14.8
	for i in range(20):
		var a:=PI*i/20.
		var b:=PI*(i+1)/20.
		var l:=Vector3(cos(a),sin(a),0)*radius
		var r:=Vector3(cos(b),sin(b),0)*radius
		var p:=Vector3(0,0,10)
		g.quad(l+p,r+p,r-p,l-p,Color("#35495e").lightened((i%3)*.035))
		ring.rod(l*.982,r*.982,.63,Color("#725848"))
		ring.rod(l*.967,r*.967,.14,ORANGE)
	for side in [-1,1]:
		g.box(Vector3(side*13.,.84,0),Vector3(.51,1.74,20.),BLUE)
		for y in [1.73,2.,2.44]:
			g.box(Vector3(side*12.89,y,0),Vector3(.21,.21,20.),Color("#906340"))
	tunnel=g.finish()
	arch=ring.finish()

func _misc() -> void:
	var g=G.new()
	for i in [-1,1]:
		g.box(Vector3(0,1.85,3.46*i),Vector3(.23,3.7,.23),BLUE)
		g.rod(Vector3(0,2.43,3.46*i),Vector3(-1.6,3.5,3.46*i),.14,BLUE)
	g.box(Vector3(-.22,3.6,0),Vector3(4.6,.26,9.2),Color("#157786"))
	g.box(Vector3(-.22,3.81,0),Vector3(4.64,.18,9.3),WHITE)
	g.box(Vector3(0.,.58,0),Vector3(.78,.18,3.8),WOOD)
	for j in [-1.,1.]: g.box(Vector3(0,.27,j*1.56),Vector3(.54,.56,.27),BLUE)
	shed=g.finish()
	g=G.new()
	for s in [-1.,1.]:
		g.box(Vector3(0.,5.2,.97*s),Vector3(.42,10.4,.42),ORANGE)
		g.rod(Vector3(0,6.,.93*s),Vector3(-4.,9.67,.67*s),.27,ORANGE)
		g.box(Vector3(-3.1,9.82,.64*s),Vector3(13.5,.4,.42),ORANGE)
		for j in range(6):
			g.rod(Vector3(-9.+2.*j,9.82,.64*s),Vector3(-8.+2.*j,11.,.64*s),.14,ORANGE)
			g.rod(Vector3(-8.+2.*j,11.,.64*s),Vector3(-7.+2.*j,9.82,.64*s),.14,ORANGE)
		g.box(Vector3(-3.1,11.,.64*s),Vector3(13.5,.24,.25),ORANGE)
		g.box(Vector3(-8.,8.12,.23*s),Vector3(.055,3.5,.055),BLUE)
	g.box(Vector3(-8.,6.44,0),Vector3(.47,.32,.78),BLUE)
	g.box(Vector3(2.,9.04,0),Vector3(2.42,2.,2.1),BLUE)
	crane=g.finish()
	g=G.new()
	g.drum(Vector3(0,1.,0),.071,2.,BLUE,6)
	g.box(Vector3(0,1.76,0),Vector3(.89,.76,.14),WHITE)
	g.box(Vector3(0,1.76,.063),Vector3(.82,.67,.06),BLUE)
	post=g.finish()

