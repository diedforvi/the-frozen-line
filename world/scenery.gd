extends RefCounted
const G=preload("res://world/geometry.gd")
const C=preload("res://core/catalog.gd")
const WHITE=Color("#ecf5ff")
const BLUE=Color("#233d50")
const ORANGE=Color("#ec6427")
const WOOD=Color("#904b2f")
const LIGHT=Color("#ffdb89")
const GATE:=5.3
const EDGE:=38.64
const HALF:=22.1
const GROUT=Color("#526069")
const STEEL=Color("#384c57")
const SEA=Color("#2a6967")
const OCHRE=Color("#e59a43")
static var landings:={}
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
	tunnel=_tunnel()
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

func bridge(passage:bool=false) -> Mesh:
	var g=G.new()
	g.box(Vector3(0,-.414,0),Vector3(25,.8,20.),BLUE)
	for side in [-1,1]:
		var gap:bool=passage and side==1
		for i in range(5):
			if gap and i in [1,2,3]:continue
			g.rod(Vector3(side*12.,0.,i*4.-10.),Vector3(side*12.,5.8,(i+1)*4.-10.),.32,WOOD)
			g.rod(Vector3(side*12.,5.8,i*4.-10.),Vector3(side*12.,0.,(i+1)*4.-10.),.18,WOOD)
			g.box(Vector3(side*11.4,.74,i*4.-10.),Vector3(.14,1.48,.14),BLUE)
		g.box(Vector3(side*12.,5.92,0),Vector3(.48,.37,20.),WOOD)
		g.box(Vector3(side*12.,6.18,0),Vector3(.57,.18,20.),WHITE)
		for y in [.49,1.4]:
			if gap:
				for s in [-1,1]:
					g.box(Vector3(11.4,y,(10.+GATE)*.5*s),Vector3(.14,.12,10.-GATE),BLUE)
			else:g.box(Vector3(side*11.4,y,0),Vector3(.14,.12,20.),BLUE)
		g.box(Vector3(side*9.5,-11.,0),Vector3(1.1,22.,1.4),BLUE)
		g.rod(Vector3(side*12.,5.9,-9.6),Vector3(-side*12.,5.9,-9.6),.24,WOOD)
	return g.finish()

func _tunnel(passage:bool=false) -> Mesh:
	var g=G.new()
	var ring=G.new()
	var radius:=14.8
	for i in range(20):
		var a:=PI*i/20.
		var b:=PI*(i+1)/20.
		var l:=Vector3(cos(a),sin(a),0)*radius
		var r:=Vector3(cos(b),sin(b),0)*radius
		var p:=Vector3(0,0,10)
		var rock:=Color("#35495e").lightened((i%3)*.035)
		if passage and i<2:
			# Вырез в первых двух гранях свода точно совмещён с проёмом.
			var q:=Vector3(0.,0.,GATE+.134)
			g.quad(l+p,r+p,r+q,l+q,rock)
			g.quad(l-q,r-q,r-p,l-p,rock)
		else:g.quad(l+p,r+p,r-p,l-p,rock)
		if not passage:
			ring.rod(l*.982,r*.982,.63,Color("#725848"))
			ring.rod(l*.967,r*.967,.14,ORANGE)
	for side in [-1,1]:
		var gap:bool=passage and side==1
		# Торцы кабельного канала утоплены в откосах. В одной плоскости
		# с торцом стойки они мерцали на повороте камеры.
		var length_m:=10.-GATE-.196 if gap else 20.
		for z in ([-10.+length_m*.5,10.-length_m*.5] if gap else [0.]):
			g.box(Vector3(side*13.,.84,z),Vector3(.51,1.74,length_m),BLUE)
			for y in [1.73,2.,2.44]:
				g.box(Vector3(side*12.89,y,z),Vector3(.21,.21,length_m),Color("#906340"))
	if not passage:arch=ring.finish()
	return g.finish()

func landing(section:Node3D,zone:int) -> void:
	# Обе площадки привязаны к среднему вагону своей секции. Перила,
	# потолок и проём используют те же размеры, что и тела в Landscape.
	if not landings.has(zone):
		var g:=G.new()
		var lit:=G.new()
		if zone==3:_balcony(g,lit)
		else:_gallery(g,lit)
		landings[zone]=[bridge(true) if zone==3 else _tunnel(true),g.finish(),lit.finish(G.material(true))]
	var parts:Array=landings[zone]
	G.instance(section,parts[0])
	G.instance(section,parts[1])
	G.instance(section,parts[2],Vector3.ZERO,false)
	if zone==6:
		G.caption(section,"К ПОЕЗДУ",Vector3(15.391,3.913,0.),.31,PI*.5,Color("#ffe6b7")).visibility_range_end=33.
		for s in [-1,1]:
			G.instance(section,arch,Vector3(0.,0.,6.3*s))
			_lamp_at(section,Vector3(14.24,2.77,s*3.76),Color("#ffe3a2"),2.6,6.)
			_lamp_at(section,Vector3(24.,5.7,s*19.7),Color("#ffe0a6"),2.8,11.)
			_lamp_at(section,Vector3(36.5,6.6,s*7.9),Color("#8ec9c5"),3.2,12.)
	else:
		for s in [-1,1]:_lamp_at(section,Vector3(12.28,3.54,s*4.77),Color("#ffd387"),1.7,6.5)

func _lamp_at(section:Node3D,p:Vector3,tint:Color,energy:float,span:float)->void:
	var lamp:=OmniLight3D.new()
	lamp.position=p
	lamp.light_color=tint
	lamp.light_energy=energy
	lamp.omni_range=span
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=37.
	lamp.distance_fade_length=11.
	section.add_child(lamp)

func _railing(g:G,lit:G,a:Vector3,b:Vector3,bays:int)->void:
	var step:=(b-a)/bays
	g.rod(a+Vector3.UP*.1,b+Vector3.UP*.1,.164,STEEL,.20)
	for y in [.46,.88,1.225]:
		g.rod(a+Vector3.UP*y,b+Vector3.UP*y,.082,SEA)
	g.rod(a+Vector3.UP*1.277,b+Vector3.UP*1.277,.102,WHITE,.034)
	for i in bays:
		var p:=a+step*i
		g.box(p+Vector3.UP*.66,Vector3(.123,1.32,.123),BLUE)
		g.box(p+Vector3.UP*.97,Vector3(.144,.248,.144),OCHRE)
		if i%3==0:
			g.box(p+Vector3.UP*1.409,Vector3(.231,.235,.231),STEEL)
			lit.box(p+Vector3.UP*1.449,Vector3(.241,.109,.241),LIGHT)
			g.box(p+Vector3.UP*1.552,Vector3(.253,.054,.253),WHITE)

func _balcony(g:G,lit:G)->void:
	# Консоль держится на треугольных фермах. По внешнему краю идут
	# световые тумбы и поручни с тонкими полосами снега.
	var width:=EDGE-12.31
	var middle:=(EDGE+12.31)*.5
	g.box(Vector3(middle,-.457,0.),Vector3(width+.3,.89,2.*HALF+.38),BLUE)
	for j in 17:
		var p:=Vector3(middle,-.026,HALF*(1.-(j+.5)*2./17.))
		g.box(p,Vector3(width,.08,2.*HALF/17.-.016),Color("#adc2cd").lightened((j%4)*.026))
	for j in range(-2,3):
		var z:=j*(HALF-.17)*.5
		g.box(Vector3(middle,-1.15,z),Vector3(width,.81,.71),SEA)
		g.rod(Vector3(9.5,-15.1,z),Vector3(EDGE-.48,-.77,z),.64,WOOD)
		g.box(Vector3(9.5,-10.65,z),Vector3(1.48,20.,1.54),STEEL)
		for k in range(1,6):
			var h:=14.*(1.-k/6.)
			g.box(Vector3(9.5+k*4.78,-1.23-h*.5,z),Vector3(.31,h,.37),SEA)
			g.rod(Vector3(9.5+(k-1)*4.78,-1.23,z),Vector3(9.5+k*4.78,-1.23-h,z),.223,STEEL)
	for s in [-1,1]:
		var beam:=Vector3(11.81,0.,s*(GATE+.25))
		g.box(beam+Vector3.UP*2.99,Vector3(.53,6.,.50),WOOD)
		g.box(beam+Vector3.UP*.36,Vector3(.712,.74,.675),BLUE)
		g.rod(beam+Vector3.UP*3.87,Vector3(11.81,5.87,s*3.41),.23,SEA)
		for y in [.88,1.28,1.68]:g.box(beam+Vector3.UP*y,Vector3(.571,.215,.535),OCHRE)
		for y in [1.96,4.7,5.45]:
			g.box(beam+Vector3.UP*y,Vector3(.607,.382,.612),STEEL)
			for ix in [-1,1]:
				for iz in [-1,1]:
					g.box(beam+Vector3(.308*ix,y,.193*iz),Vector3(.067,.098,.098),GROUT)
		g.box(beam+Vector3(0.,3.92,-.42*s),Vector3(.39,.17,.59),STEEL)
		lit.box(beam+Vector3(0.,3.71,-.51*s),Vector3(.314,.251,.31),LIGHT)
		_railing(g,lit,Vector3(12.32,0.,HALF*s),Vector3(EDGE,0.,HALF*s),12)
	_railing(g,lit,Vector3(EDGE,0.,HALF),Vector3(EDGE,0.,-HALF),21)
	g.box(Vector3(EDGE,.66,-HALF),Vector3(.129,1.35,.129),BLUE)

func _gallery(g:G,lit:G)->void:
	var x0:=15.05
	var width:=EDGE-x0
	var mid:=(x0+EDGE)*.5
	var concrete:=Color("#66757a")
	var grout:=Color("#404f54")
	var rust:=Color("#8b4f38")
	# Узкий портал под штатным вентилятором и служебная выработка.
	g.box(Vector3(13.955,3.916,0.),Vector3(2.57,1.512,2.*GATE+.02),STEEL)
	g.box(Vector3(13.69,3.274,0.),Vector3(2.11,.237,2.*GATE),SEA)
	g.box(Vector3(15.275,3.917,0.),Vector3(.173,.842,4.58),OCHRE)
	g.box(Vector3(15.366,3.917,0.),Vector3(.031,.731,4.47),SEA)
	for s in [-1,1]:
		var arrow:=Vector3(15.393,4.03,1.78*s)
		for i in [-1,1]:
			lit.rod(arrow,arrow+Vector3(0.,-.157,.179*i),.039,LIGHT)
		lit.box(arrow+Vector3.DOWN*.125,Vector3(.03,.297,.041),LIGHT)
	g.box(Vector3(14.81,7.79,0.),Vector3(.53,9.23,2.*HALF+.4),concrete)
	for s in [-1,1]:
		g.box(Vector3(13.91,1.56,s*(GATE+.196)),Vector3(2.42,3.29,.392),STEEL)
		for k in 5:
			g.box(Vector3(12.658,.468+.49*k,s*(GATE+.196)),Vector3(.11,.23,.361),OCHRE)
		g.box(Vector3(13.96,3.057,3.76*s),Vector3(1.41,.2,.39),grout)
		lit.box(Vector3(13.97,2.949,3.76*s),Vector3(1.24,.099,.251),LIGHT)
		# Бетонная стена входит в толщу стального косяка, иначе
		# на внутренней грани портала мелькают совпадающие треугольники.
		g.box(Vector3(14.81,1.67,s*(GATE+.2+HALF)*.5),Vector3(.53,3.58,HALF-GATE-.2),concrete)
		g.box(Vector3(mid,6.1,s*(HALF+.22)),Vector3(width+.64,12.4,.459),concrete)
		g.box(Vector3(mid,1.21,s*(HALF-.046)),Vector3(width,2.46,.104),SEA)
		g.box(Vector3(mid,2.36,s*(HALF-.081)),Vector3(width,.127,.148),OCHRE)
		lit.box(Vector3(24.,6.24,s*(HALF-.831)),Vector3(2.5,.161,.28),LIGHT)
		g.box(Vector3(24.,6.43,s*(HALF-.64)),Vector3(2.86,.241,1.24),STEEL)
		for j in 6:
			var p:=Vector3(x0+1.93+3.89*j,0.,s*(HALF-.225))
			g.box(p+Vector3.UP*5.31,Vector3(.46,10.64,.48),grout)
			g.rod(p+Vector3.UP*7.28,p+Vector3(0.,9.85,-s*2.04),.41,STEEL)
	g.box(Vector3(EDGE+.22,6.1,0.),Vector3(.46,12.4,2.*HALF+.43),concrete)
	g.box(Vector3(EDGE-.046,1.21,0.),Vector3(.104,2.46,2.*HALF),SEA)
	g.box(Vector3(EDGE-.081,2.36,0.),Vector3(.148,.127,2.*HALF),OCHRE)
	for j in 11:
		var a:=Vector3(x0+width*j/11.,9.93+1.91*sin(PI*j/11.),0.)
		var b:=Vector3(x0+width*(j+1)/11.,9.93+1.91*sin(PI*(j+1)/11.),0.)
		var q:=Vector3.BACK*(HALF+.2)
		g.quad(a-q,b-q,b+q,a+q,grout.lightened((j%2)*.027))
		for k in range(-4,5):
			var dz:=Vector3.BACK*(k*5.)
			g.rod(a+dz,b+dz,.47,STEEL,.53)
	for j in range(-4,5):
		var p:=Vector3(EDGE-.162,.0,j*5.)
		g.box(p+Vector3.UP*4.88,Vector3(.49,9.86,.49),grout)
		g.box(p+Vector3.UP*1.46,Vector3(.54,.42,.55),SEA)
		g.box(p+Vector3.UP*5.41,Vector3(1.28,.64,.59),STEEL)
		g.box(p+Vector3.UP*8.15,Vector3(.818,.66,.72),STEEL)
		g.rod(p+Vector3.UP*9.72,p+Vector3.LEFT*width+Vector3.UP*9.72,.23,grout)
		if absi(j)==2:
			g.box(p+Vector3(-.72,6.87,0.),Vector3(1.22,.55,2.78),SEA)
			lit.box(p+Vector3(-.75,6.541,0.),Vector3(1.16,.155,2.46),Color("#8ec9c5"))
	for i in 3:
		var p:=Vector3(EDGE-.62,7.72+.424*i,0.)
		g.tube(p+Vector3.FORWARD*HALF,p+Vector3.BACK*HALF,.164,.164,rust if i!=1 else STEEL,9,false)
		for j in range(-4,5):
			g.tube(p+Vector3.BACK*(j*5.-.1),p+Vector3.BACK*(j*5.+.1),.213,.213,OCHRE,9,false)
	g.box(Vector3(mid,-.033,0.),Vector3(width,.085,2.*HALF),grout)
	for i in 6:
		for j in 11:
			var p:=Vector3(x0+width*(i+.5)/6.,-.032,HALF*(1.-(j+.5)*2./11.))
			g.box(p,Vector3(width/6.-.012,.092,2.*HALF/11.-.012),concrete.darkened(((i+j*3)%5)*.021))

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

