extends Node3D
## Длинный капот смотрит вдоль +X. Левое переднее колесо осело,
## край плоскости у моторного щита чуть выше края у решётки.
const P=preload("res://story/crossing/press.gd")
const GLASS=preload("res://story/crossing/screen.gdshader")
const X=P.X
const Y=P.Y
const Z=P.Z
const RUBBER=0x191f24
const SHELL=0x326474
const EDGE=0x214653
const DULL=0x4d5658
const VELVET=0x5b3931
const CENTRE=-.476
const ROLL=-.091
const H=.986
const ZERO=Vector3(0.,H,0.)
const SCREEN=Vector3(-.669,.035,CENTRE)
const HEIGHT=.535
const SLOPE=.494
const UP=Vector3(-sin(SLOPE),cos(SLOPE),0.)
const FACE=Vector3(cos(SLOPE),sin(SLOPE),0.)
const L=Vector3(0.,0.,-1.)
var reflection:=ShaderMaterial.new()
var pane:MeshInstance3D
var radio:MeshInstance3D

func prepare():
	position=ZERO
	rotation.z=ROLL
	var m:=P.new()
	m.box(Vector3(-1.403,-.416,CENTRE),Vector3(4.23,.661,1.719),EDGE,P.LACQUER,.082)
	m.box(Vector3(-1.384,-.368,CENTRE),Vector3(4.18,.629,1.74),SHELL,P.LACQUER,.062)
	m.box(Vector3(-1.35,-.118,CENTRE),Vector3(4.07,.121,1.766),EDGE,P.LACQUER,.053)
	m.box(Vector3(-.006,-.051,CENTRE),Vector3(1.364,.086,1.736),RUBBER,P.LEATHER,.019)
	m.box(Vector3(.0,-.045,CENTRE),Vector3(1.334,.09,1.72),SHELL,P.LACQUER,.022)
	# Штамповка капота и жалюзи перед стеклом.
	for s:float in [-1.,1.]:
		m.box(Vector3(.0,-.005,CENTRE+.615*s),Vector3(1.162,.014,.028),EDGE,P.LACQUER,.0064)
		m.box(Vector3(.0,.002,CENTRE+.616*s),Vector3(1.163,.006,.022),SHELL,P.LACQUER,.002)
		m.box(Vector3(-1.392,-.151,CENTRE+.889*s),Vector3(4.093,.022,.012),P.RIM,P.CHROME,.003)
		m.box(Vector3(-1.408,-.444,CENTRE+.87*s),Vector3(4.102,.031,.023),P.BLACK,P.LEATHER,.006)
		for j in 17:
			m.box(Vector3(-.586,.0,CENTRE+(.055+.031*j)*s),Vector3(.09,.008,.012),RUBBER,P.LEATHER,.003)
			m.box(Vector3(-.603,.004,CENTRE+(.055+.031*j)*s),Vector3(.06,.006,.006),DULL,P.STEEL,.002)
	for j in 9:
		m.box(Vector3(.718,-.127-.021*j,CENTRE),Vector3(.021,.012,.72),P.RIM if j%2==0 else P.BLACK,P.STEEL,.004)
	m.box(Vector3(.721,-.132,CENTRE),Vector3(.037,.096,.066),P.GOLD,P.BRASS,.008)
	for s:float in [-1.,1.]:
		for z in [.512,.728]:
			var p:=Vector3(.715,-.22,CENTRE+s*z)
			m.cylinder(p,X,.114,.044,RUBBER,P.LEATHER,36)
			m.rim(p+X*.019,X,.105,.009,P.RIM,P.CHROME)
			m.cylinder(p+X*.024,X,.092,.008,0xe6d6ad,P.GLASS,36)
			for k in range(-4,5):
				m.box(p+Vector3(.03,.0,.018*k),Vector3(.002,.16-.004*k*k,.004),P.RIM,P.GLASS)
		for x in [-2.764,.033]:
			_wheel(m,x,s)
	_cabin(m)
	_frost(m)
	m.place(self,"Кузов в колее")
	_window()

func _wheel(m:P,x:float,s:float):
	var centre:=Vector3(x,-.676-(.219 if x<0. else .03),CENTRE+.818*s)
	var dir:=Z*s
	m.box(centre+Y*.114,Vector3(.718,.476,.162),RUBBER,P.LEATHER,.072)
	m.cylinder(centre,dir,.314,.198,RUBBER,P.LEATHER,36,.298)
	m.cylinder(centre+dir*.102,dir,.252,.024,P.BLACK,P.LEATHER,36)
	m.cylinder(centre+dir*.122,dir,.192,.019,DULL,P.STEEL,32)
	m.cylinder(centre+dir*.132,dir,.151,.033,P.RIM,P.CHROME,32,.132)
	for k in 6:
		var rot:=Basis(Z,TAU*k/6.)
		m.cylinder(centre+dir*.146+rot*Y*.099,dir,.012,.012,RUBBER,P.STEEL,6)
	for k in 33:
		var rot:=Basis(Z,TAU*k/33.)
		m.box(centre+rot*Y*.31,Vector3(.041,.018,.171),RUBBER,P.LEATHER,.0,rot)
	m.cylinder(centre+dir*.151,dir,.059,.028,SHELL,P.LACQUER,26)

func _cabin(m:P):
	var top:=SCREEN+UP*HEIGHT
	m.box(Vector3(-1.912,.492,CENTRE),Vector3(2.121,.082,1.571),SHELL,P.LACQUER,.035)
	m.box(Vector3(-1.912,.53,CENTRE),Vector3(2.08,.034,1.565),P.COLD,P.POWDER,.016)
	m.box(Vector3(-.787,.01,CENTRE),Vector3(.285,.061,1.688),EDGE,P.LACQUER,.011)
	m.box(Vector3(-2.968,.22,CENTRE),Vector3(.065,.542,1.441),EDGE,P.GLASS,.024,Basis(Z,-.42))
	m.box(Vector3(-1.395,-.01,CENTRE),Vector3(1.462,.066,1.596),RUBBER,P.LEATHER,.024)
	m.box(Vector3(-.819,.096,CENTRE),Vector3(.216,.084,1.416),0x241e20,P.LEATHER,.037)
	m.box(Vector3(-.846,.111,CENTRE-.351),Vector3(.207,.138,.482),P.BLACK,P.LEATHER,.041)
	m.rim(Vector3(-1.129,.148,CENTRE-.338),Vector3(.879,-.431,.0),.186,.016,RUBBER,P.LEATHER)
	m.cylinder(Vector3(-1.036,.093,CENTRE-.338),Vector3(.879,-.431,.0),.038,.226,DULL,P.STEEL)
	m.beam(Vector3(-1.121,.139,CENTRE-.514),Vector3(-1.121,.139,CENTRE-.165),.029,.026,DULL,P.STEEL,.008)
	m.beam(top-UP*.012-X*.061,top-UP*.11-X*.087,.018,.018,RUBBER)
	m.box(top-UP*.122-X*.107,Vector3(.044,.075,.22),0x171d24,P.LEATHER,.014,Basis(Y,.151))
	m.box(top-UP*.122-X*.083,Vector3(.008,.061,.2),DULL,P.STEEL,.003,Basis(Y,.151))
	for s:float in [-1.,1.]:
		var sill:=SCREEN+Z*.782*s
		var crown:=top+Z*.709*s
		m.beam(sill,crown,.077,.061,SHELL,P.LACQUER,.017)
		for x in [-1.813,-2.826]:
			m.beam(Vector3(x,.0,CENTRE+.814*s),Vector3(x-.023,.494,CENTRE+.725*s),.051,.071,EDGE,P.LACQUER,.013)
		m.box(Vector3(-1.436,.0,CENTRE+s*.83),Vector3(1.641,.055,.061),SHELL,P.LACQUER,.012)
		m.box(Vector3(-1.691,.119,CENTRE+s*.356),Vector3(.159,.456,.562),VELVET,P.LEATHER,.058,Basis(Z,.156))
		m.box(Vector3(-1.736,.338,CENTRE+s*.356),Vector3(.134,.146,.299),VELVET,P.LEATHER,.039,Basis(Z,.156))
		m.box(Vector3(-1.832,-.093,CENTRE+s*.88),Vector3(.152,.028,.034),P.RIM,P.CHROME,.01)
		m.beam(sill-X*.118,sill-X*.071+Z*.167*s+Y*.121,.024,.024,P.RIM,P.CHROME,.006)
		m.box(sill-X*.071+Z*.167*s+Y*.121,Vector3(.064,.135,.188),SHELL,P.LACQUER,.027,Basis(Y,-.224*s))
	# Шероховатый приёмник и узкая полоска шкалы на панели.
	var set:=Vector3(-.884,.175,CENTRE+.314)
	m.box(set,Vector3(.094,.082,.211),P.BLACK,P.LEATHER,.009)
	m.box(set+X*.049,Vector3(.009,.041,.107),0x86501c,P.GLASS,.002)
	for i in 2:
		var center:=set+Vector3(.054,.0,.076*(i*2-1))
		m.cylinder(center,X,.019,.018,P.RIM,P.STEEL)
		m.cylinder(center+X*.011,X,.016,.018,P.BLACK,P.LEATHER)
	m.rod(set+Y*.032+Z*.095,set+Z*.027+Y*.198,.0024,P.RIM,P.STEEL)
	var strip:=P.new()
	strip.box(set+X*.056,Vector3(.001,.008,.082),P.FIRE,P.BULB)
	for i in 7:strip.box(set+Vector3(.056,.013,.011*(i-3)),Vector3(.001,.007,.002),P.FIRE,P.BULB)
	radio=strip.place(self,"Шкала",false)

func _corner(u:float,v:float,depth:float=.0)->Vector3:
	var z:float=(.5-u)*lerpf(1.55,1.402,v)
	return SCREEN+Z*z+UP*v*HEIGHT+FACE*depth

func _window():
	var frame:=P.new()
	var glass:=P.new()
	glass.paint(0xffffff,P.GLASS)
	for uv:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
		glass.uv=uv
		glass.point(_corner(uv.x,uv.y),FACE)
	glass.panel(0,1,2,3)
	reflection.shader=GLASS
	pane=glass.place(self,"Лобовое стекло",false,reflection)
	for s:float in [.0,1.]:
		var a:=_corner(s,.0)
		var b:=_corner(s,1.)
		frame.rod(a,b,.027,RUBBER,P.LEATHER)
		frame.rod(a+FACE*.021,b+FACE*.021,.009,P.RIM,P.CHROME)
		a=_corner(.0,s)
		b=_corner(1.,s)
		frame.rod(a,b,.019,RUBBER,P.LEATHER)
		frame.rod(a+FACE*.016,b+FACE*.016,.0065,P.RIM,P.CHROME)
		var hub:=_corner(.447+.433*s,.001,.024)
		var join:=_corner(.243+.433*s,.092,.032)
		var left:=join-L*.223-UP*.017
		var right:=join+L*.216+UP*.017
		frame.cylinder(hub,FACE,.013,.021,DULL,P.STEEL)
		frame.cylinder(hub+FACE*.009,FACE,.008,.009,P.RIM,P.STEEL,6,.007,false)
		frame.beam(hub+FACE*.01,join,.009,.009,DULL,P.STEEL)
		frame.beam(left,right,.012,.013,RUBBER,P.LEATHER)
		frame.rod(left+FACE*.005,right+FACE*.005,.0033,P.RIM,P.STEEL)
		frame.rod(join,left+L*.103,.004,DULL,P.STEEL)
		frame.rod(join,right-L*.113,.004,DULL,P.STEEL)
	frame.place(self,"Щётки и хром")

func _frost(m:P):
	var rng:=RandomNumberGenerator.new()
	rng.seed=417
	for i in 97:
		var z:=rng.randf_range(-.826,.826)
		var x:float=rng.randf_range(-.67,-.602) if i<75 else rng.randf_range(.27,.609)
		if i>=75:z=rng.randf_range(-.826,-.76)
		var r:=rng.randf_range(.013,.079)
		m.ellipsoid(Vector3(x,-.004,CENTRE+z),Vector3(r,r*.32,r*.676),P.COLD,P.POWDER,P.B,8,4)
	for i in 46:
		var x:=rng.randf_range(-.61,.62)
		var z:=rng.randf_range(-.671,.243)
		if x>-.349 and x<.294 and z>-.299: continue
		var r:=rng.randf_range(.002,.008)
		m.ellipsoid(Vector3(x,.001,z),Vector3(r,r*.41,r),P.COLD,P.POWDER,P.B,6,3)
	for i in 30:
		var c:=SCREEN+UP*HEIGHT+Z*rng.randf_range(-.747,.747)
		m.ellipsoid(c+Vector3(-.054,.031,.0),Vector3(.059,.017,.127)*rng.randf_range(.652,1.39),P.COLD,P.POWDER,P.B,8,4)

func play(time:float):
	reflection.set_shader_parameter("t",time)
	radio.visible=time<.0 or not ((time>1.3 and time<1.46) or (time>2.48 and time<2.66))
