extends Node3D
## Дальний план переезда. Подъём идёт вдоль просвета между елями.
## Точки сцепок отложены по хордам кривой. Вагоны и опоры неподвижны.
const P=preload("res://story/crossing/press.gd")
const G=preload("res://world/geometry.gd")
const Grove=preload("res://landmarks/grove.gd")
const Camp=preload("res://story/crossing/camp.gd")
const L=preload("res://train/layout.gd")
const RIDGE=preload("res://landmarks/alps.scn")
const HILLS=preload("res://landmarks/foothills.scn")
const DISTANT_TREES=preload("res://story/crossing/distant_trees.gdshader")
const TRAIN=preload("res://story/crossing/cars.gdshader")
const LAND=preload("res://story/crossing/land.gdshader")
const SHELL:=[
	preload("res://train/models/far0.res"),
	preload("res://train/models/far1.res"),
	preload("res://train/models/far2.res"),
	preload("res://train/models/far3.res"),
	preload("res://train/models/far4.res")]
const X=P.X
const Y=P.Y
const Z=P.Z
const STOCK:=[1,3,1,1,0,1,1,4,1,1,2,2,0,1,1,1]
const DEPTH=652.
const STEP=20.
const SNOW=0xe6f3ff
const SLATE=0x465564
var woods:=0
var distant:=0
var coach_poses:Array[Transform3D]=[]
var _ridge:=FastNoiseLite.new()
var _rng:=RandomNumberGenerator.new()

func prepare():
	_rng.seed=20410214
	_ridge.seed=23061
	_ridge.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridge.frequency=.031
	_ridge.fractal_octaves=3
	_ridge.fractal_gain=.437
	_train()
	_ground()
	_signal_line()
	if DisplayServer.get_name()!="headless":
		_woods()
		for i in 2:
			var alps:=RIDGE.instantiate() as Node3D
			add_child(alps)
			alps.scale=Vector3(3.55,1.012,3.55) if i==0 else Vector3(5.43,1.147,5.43)
			alps.rotation.y=-.234 if i==0 else -.207

# Значения кривой и шаг опор согласованы с land.gdshader.
static func route(s:float)->Vector3:
	return Vector3(40.5*cos((s-4.4)*.0188),.0,-s)

func _rise(x:float,s:float)->float:
	var offset:=absf(x-route(s).x)
	var wrinkled:=_ridge.get_noise_2d(x,s)
	var foot:=absf(x)+9.*sin(.0421*s)+6.*cos(.107*x+.024*s)
	var ridge:=smoothstep(47.,217.,foot)
	var shoulder:=smoothstep(10.,49.,offset)
	var hill:=smoothstep(17.,305.,s)
	var ceiling:=6.3+5.73*sin(.021*s)+4.*cos(x*.042)
	var m:=ridge*(53.+17.*sin(s*.045+x*.014))
	m+=shoulder*hill*(ceiling+6.6*wrinkled)*smoothstep(27.,67.,absf(x))
	var crest:=smoothstep(114.,356.,foot)
	m+=crest*(28.+_ridge.get_noise_2d(x*.268,s*.247)*52.)
	m+=wrinkled*(.55+ridge*17.)
	return m*smoothstep(5.67,16.3,offset)-.26

func _ground():
	var land:=P.new()
	land.paint(SNOW,P.POWDER)
	const WIDTH=107
	var previous:=.0
	for j in 128:
		var s:=j*3.47-28. if j<78 else previous+9.4
		var sz:=maxf(71.,s*.821)
		for i in WIDTH:
			var u:=float(i)*2./(WIDTH-1)-1.
			var x:=sz*u*(.615+.385*u*u)
			var p:=Vector3(x,_rise(x,s),-s)
			var dx:=X*3.+Y*(_rise(x+1.5,s)-_rise(x-1.5,s))
			var dz:=-Z*3.+Y*(_rise(x,s+1.5)-_rise(x,s-1.5))
			var n:=dx.cross(dz).normalized()
			if j and i:
				var k:=land.vertices.size()
				land.panel(k-WIDTH-1,k-WIDTH,k,k-1)
			land.point(p,n)
		previous=s
	var mat:=ShaderMaterial.new()
	mat.shader=LAND
	land.place(self,"Откос",false,mat)

func _next(a:Vector3)->Vector3:
	# Фиксированная длина вагона даже на самом крутом изгибе.
	var low:=-a.z+14.
	var high:=-a.z+STEP
	for j in 15:
		var middle:=(low+high)*.5
		if a.distance_squared_to(route(middle))<STEP*STEP:low=middle
		else:high=middle
	return route((low+high)*.5)

func _train():
	var train:=P.group(self,"Полярная стрела")
	var a:=route(-27.)
	var types:=[[],[],[],[],[]]
	var all:=[]
	while a.z> -DEPTH:
		var b:=_next(a)
		var pose:=Transform3D(Basis.looking_at(b-a,Y),(a+b)*.5)
		var model:int=STOCK[coach_poses.size()%STOCK.size()]
		types[model].append(pose)
		coach_poses.append(pose)
		all.append(pose)
		a=b
	for i in types.size():
		var series:=G.batch(train,SHELL[i],types[i],true)
		var enamel:=ShaderMaterial.new()
		enamel.shader=TRAIN
		enamel.set_shader_parameter("enamel",Color.hex((L.COLORS[i][0]<<8)|255))
		enamel.set_shader_parameter("stripe",Color.hex((L.COLORS[i][2]<<8)|255))
		series.material_override=enamel
		series.name="Секция %d"%i
	var roof:=P.new()
	# Плавная шапка пороши огибает рёбра крыши, под каждым люком тёмный стык.
	var profile:=[Vector2(-1.653,3.508),Vector2(-1.637,3.781),Vector2(-1.496,3.993),Vector2(-1.198,4.157),Vector2(-.663,4.209),Vector2(.0,4.231),Vector2(.68,4.216),Vector2(1.206,4.16),Vector2(1.533,3.973),Vector2(1.642,3.687),Vector2(1.655,3.498)]
	var size:=profile.size()
	roof.paint(SNOW,P.POWDER)
	for j in 29:
		var z:=lerpf(-9.365,9.365,j/28.)
		var gain:=smoothstep(8.61,9.36,absf(z))
		for k in size:
			var nr:Vector2=profile[mini(size-1,k+1)]-profile[maxi(0,k-1)]
			var p:=Vector3(profile[k].x,profile[k].y,z)
			p.y+=.04*sin(z*1.76+k*.324)+.028*cos(z*5.1+k*.153)-gain*.116
			var idx:=roof.vertices.size()
			roof.point(p,Vector3(-nr.y,nr.x,gain*.41*signf(z)).normalized())
			if not k or not j:continue
			roof.panel(idx-size-1,idx-1,idx,idx-size)
	for z in [-6.746,-2.253,2.253,6.746]:
		roof.box(Vector3(.0,4.25,z),Vector3(.848,.193,.735),SLATE,P.STEEL)
		roof.box(Vector3(.0,4.389,z),Vector3(.988,.134,.864),SNOW,P.POWDER,.059)
	for s:float in [-1.,1.]:
		roof.box(Vector3(.0,2.018,9.583*s),Vector3(1.54,2.573,.721),P.BLACK)
		roof.box(Vector3(.0,3.312,9.56*s),Vector3(1.69,.176,.622),0xa2b4cb,P.POWDER)
		roof.rod(Vector3(1.58*s,3.459,-9.288),Vector3(1.58*s,3.459,9.288),.047,P.COLD,P.POWDER,8)
		for z in [-6.,6.]:
			roof.box(Vector3(1.387*s,.596,z),Vector3(.357,.547,3.872),P.BLACK)
	var caps:=G.batch(train,roof.mesh(),all,true)
	caps.name="Снег на крышах"

func _signal_line():
	var poles:=P.new()
	var wire:=P.new()
	var last:=Vector3.ZERO
	for i in range(-1,15):
		var s:=37.+i*44.
		var p:=route(s)-X*5.86
		var at:=p+Y*6.79
		poles.cylinder(p+Y*3.48,Y,.159,7.17,0x684c41,P.WOOD,9,.126)
		poles.box(at,Vector3(2.424,.169,.138),SLATE,P.STEEL)
		poles.box(at+Y*.106,Vector3(2.477,.084,.162),SNOW,P.POWDER)
		poles.beam(at-Y,at+X*1.067,.106,.106,SLATE)
		poles.beam(at-Y,at-X*1.067,.106,.106,SLATE)
		for d:float in [-.988,.988]:
			var b:=at+X*d+Y*.19
			poles.cylinder(b,Y,.094,.3,P.COLD,P.GLASS,9)
			if not last.is_zero_approx():
				var path:=[last+X*d+Y*.19]
				for j in range(1,9):
					var u:=j*.125
					path.append((last+X*d+Y*.19).lerp(b,u)-Y*4.*u*(1.-u)*1.246)
				wire.pipe(path,.023,SLATE,P.STEEL,5)
		last=at
		var lamp:=at+Vector3(1.375,-.898,.0)
		poles.beam(lamp-X*1.375,lamp+Y*.13,.103,.08,SLATE,P.STEEL)
		poles.cylinder(lamp,Y,.319,.313,0xffd697,P.BULB,9,.237)
		poles.cylinder(lamp+Y*.194,Y,.419,.173,SLATE,P.STEEL,9,.136)
		Camp.halo(self,lamp+Z*.48,11.+.016*maxf(s,.0),Color("ffad47"),1.)
		if i<4 and i>=0:
			Camp.light(self,lamp-Y*.1,Color("ff9b44"),9.73,10.8)
	poles.place(self,"Путевые фонари")
	wire.place(self,"Провода",false)

func _woods():
	var close:=[]
	var firs:=[[],[],[],[],[],[],[],[],[],[],[],[]]
	var raw:=HILLS.instantiate()
	var atlas:Texture2D=raw.get_child(1).material_override.get_shader_parameter("evergreen")
	raw.free()
	# Вблизи пролёта — только объёмные лапы и стволы.
	for j in range(-4,37):
		var s:float=j*4.31
		var width:=ceili(maxf(6.,(s+26.)*.186))
		for i in range(-width,width+1):
			var x:=i*4.24+_rng.randf_range(-1.984,1.984)
			var z:=s+_rng.randf_range(-1.968,1.968)
			var gap:=absf(x-route(z).x)
			if gap<13.736+1.567*sin(.146*z): continue
			if z<6. and absf(x+3.46)<4.65:continue
			if _rng.randf()<.17:continue
			var size:=_rng.randf_range(.54,1.3)
			if z>51. and absf(x)<40.:size*=lerpf(.618,1.,smoothstep(18.,41.,absf(x)))
			if z<12.:size*=1.143
			if x<12. and x> -12. and z<11.:size*=.928
			var pose:=Basis(Y,_rng.randf()*TAU).scaled_local(Vector3(size,size*_rng.randf_range(.86,1.079),size))
			close.append(Transform3D(pose,Vector3(x,_rise(x,z)-.13,-z)))
	woods=close.size()
	Grove.batch(self,close,1,853)
	var hedge:=ShaderMaterial.new()
	hedge.shader=preload("res://story/crossing/hedge.gdshader")
	hedge.set_shader_parameter("bough",preload("res://landmarks/needles.res"))
	for item in get_children():
		if item is MultiMeshInstance3D and item.name.begins_with("Роща"):
			item.visibility_range_end=.0
			item.material_override=hedge
	for j in 19800:
		var s:=_rng.randf_range(86.,578.)
		var x:=_rng.randf_range(-.862,.862)*s
		var gap:=absf(x-route(s).x)
		if gap<16.56: continue
		var intensity:=.632+.383*_ridge.get_noise_2d(x*1.65,s*1.65)
		if s<135.: intensity*=.364
		if _rng.randf()>intensity:continue
		var p:=Vector3(x,_rise(x,s)-1.17,-s)
		var h:=_rng.randf_range(5.2,15.87)*lerpf(.506,1.,smoothstep(19.,64.,absf(x)))
		var w:=_rng.randf_range(.378,.592)*h
		var axes:=Basis(Y,atan2(-x,s)).scaled_local(Vector3(w,h,1.))
		firs[_rng.randi_range(0,11)].append(Transform3D(axes,p))
		distant+=1
	var mat:=ShaderMaterial.new()
	mat.shader=DISTANT_TREES
	mat.set_shader_parameter("evergreen",atlas)
	for k in 12:
		var panel:=P.new()
		panel.paint(0xffffff,P.MATTE)
		for corner:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			panel.uv=Vector2((k+.021+.958*corner.x)/12.,1.-corner.y)
			panel.point(Vector3(corner.x-.5,corner.y,.0),Z)
		panel.panel(0,1,2,3)
		var grove:=G.batch(self,panel.mesh(mat),firs[k],false)
		grove.name="Опушка %d"%k
