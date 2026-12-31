extends Node3D
## Два светонепроницаемых кожуха. На ближней стенке — пружинный
## завод, латунная шкала кадров и ручная перемотка. Видоискатель вынесен
## сбоку, поэтому при подходе к окуляру виден край кассеты.
const P=preload("res://story/crossing/press.gd")
const STRING=preload("res://story/crossing/string.gdshader")
const X=P.X
const Y=P.Y
const Z=P.Z
const RUBBER=0x171b23
const HIDE=0x3e3130
const CAST=0x4c5a5f
const INK=0x18202a
const ANODIZED=0x30414d
const BEZEL=0xdee2d4
const GOLD=0xd39143
const FRAME=Basis(Vector3.UP,-PI/2.)
const LENS=Vector3(0.,.079,-.106)
const CUP=Vector3(-.059,.133,.182)
const HANDLE=Vector3(0.,.354,.0)
const SADDLE=Vector3(0.,.079,-.181)
const FLASK_HANDLE=Vector3(-.125,.139,.0)
var cord:=ShaderMaterial.new()
var click:MeshInstance3D
var rail:MeshInstance3D

func prepare():
	var m:=P.new()
	m.box(Vector3(.0,.011,.0),Vector3(.138,.022,.202),ANODIZED,P.STEEL,.0034)
	m.box(Vector3(.0,.027,.0),Vector3(.125,.013,.176),P.BLACK,P.LEATHER,.002)
	m.box(Vector3(.0,.093,.0),Vector3(.131,.128,.211),CAST,P.STEEL,.012)
	m.box(Vector3(.0,.092,.0),Vector3(.136,.117,.199),HIDE,P.LEATHER,.011)
	m.box(Vector3(.0,.148,.0),Vector3(.155,.029,.181),RUBBER,P.LACQUER,.007)
	m.box(Vector3(.0,.036,.0),Vector3(.135,.006,.201),P.RIM,P.STEEL,.0013)
	for s:float in [-1.,1.]:
		m.box(Vector3(s*.067,.093,.0),Vector3(.006,.103,.18),P.BLACK,P.LEATHER,.002)
		m.box(Vector3(s*.071,.103,-.015),Vector3(.003,.051,.131),CAST,P.LACQUER,.001)
		m.box(Vector3(s*.073,.103,-.015),Vector3(.002,.047,.127),INK,P.LEATHER,.0009)
		for z in [-.087,.087]:
			for y in [.046,.135]:
				var c:=Vector3(.071*s,y,z)
				m.cylinder(c,X,.0032,.004,P.RIM,P.STEEL,10)
				m.box(c+X*.002*s,Vector3(.0003,.0008,.004),RUBBER,P.MATTE,0.,Basis(X,.61))
		for z in [-.038,.017]:
			m.cylinder(Vector3(.060*s,.022,z),X,.0035,.006,GOLD,P.BRASS,12)
		# Петли с тремя листами защиты.
		for j in 3:
			m.cylinder(Vector3(.066*s,.054+.022*j,.094),Y,.0041,.0203,CAST if j%2==0 else P.RIM,P.STEEL)
	m.letters(Vector3(-.0742,.117,-.049),"ЛУЧ",.012,P.GOLD,FRAME)
	m.letters(Vector3(-.0742,.104,-.049),"16",.008,P.WHITE,FRAME)
	m.box(Vector3(-.074,.095,-.049),Vector3(.001,.0011,.041),GOLD,P.BRASS)
	for j in range(10):
		var angle:=j*.59
		m.box(Vector3(-.075,.095+.024*sin(angle),.019+.024*cos(angle)),Vector3(.0014,.0014,.005),P.WHITE,P.MATTE,0.,Basis(X,-angle))
	for k in [[-.0748,.021,.005,CAST],[-.078,.016,.005,BEZEL],[-.081,.013,.0035,HIDE],[-.084,.005,.006,P.GOLD]]:
		m.cylinder(Vector3(k[0],.095,.019),X,k[1],k[2],k[3],P.BRASS,32)
	m.beam(Vector3(-.087,.095,.019),Vector3(-.087,.065,-.018),.005,.009,BEZEL,P.STEEL,.001)
	m.cylinder(Vector3(-.094,.065,-.018),X,.006,.019,P.BLACK,P.LEATHER,10)
	m.cylinder(Vector3(-.102,.065,-.018),X,.004,.005,P.GOLD,P.BRASS)
	# Индикатор протяжки плёнки и контрольной лампы.
	m.box(Vector3(.0,.077,.106),Vector3(.085,.062,.009),ANODIZED,P.STEEL,.003)
	m.box(Vector3(.0,.082,.111),Vector3(.071,.037,.005),INK,P.LEATHER,.002)
	m.cylinder(Vector3(.008,.111,.108),Z,.012,.007,BEZEL,P.STEEL)
	m.cylinder(Vector3(.008,.111,.113),Z,.008,.004,0x6a2a19,P.GLASS)
	m.letters(Vector3(.002,.086,.114),"ЛУЧ",.014,P.WHITE)
	m.letters(Vector3(.002,.070,.114),"16",.008,P.GOLD)
	for j in 3:
		m.box(Vector3(.0,.043+.006*j,.109),Vector3(.060,.002,.003),P.BLACK)
	_speed(m)
	_reels(m)
	_carry(m)
	_glass(m)
	m.place(self,"Кинокамера")
	var slider:=P.new()
	slider.cylinder(Vector3(.022,.102,.115),Z,.009,.013,0x982b17,P.LACQUER,18)
	click=slider.place(self,"Привод")
	var l:=P.new()
	for z in [.07,.10]:
		l.cylinder(Vector3(-.074,.111,z),X,.006,.018,P.GOLD,P.BRASS)
		l.rim(Vector3(-.085,.106,z),Z,.008,.0018,P.GOLD,P.BRASS,18)
		l.cylinder(Vector3(-.091,.090,z),Y,.0048,.012,0x8e171b,P.RED,11)
		for j in 3:
			l.cylinder(Vector3(-.091,.084+j*.002,z),Y,.0052,.0007,P.RIM,P.STEEL,11)
	l.place(self,"Крепление")
	_lanyard()

func _speed(m:P):
	var centre:=Vector3(.076,.097,-.037)
	m.cylinder(centre,X,.026,.006,0x393e3d,P.STEEL,32)
	m.cylinder(centre+X*.003,X,.0224,.005,GOLD,P.BRASS,32)
	m.cylinder(centre+X*.006,X,.0196,.004,INK,P.LACQUER,32)
	for k in range(-9,10):
		var b:=Basis(X,.269*k)
		m.box(centre+X*.008+b*Y*.0168,Vector3(.001,.0035 if k%3==0 else .002,.0012),BEZEL,P.MATTE,.0,b)
	m.cylinder(centre+X*.01,X,.011,.008,CAST,P.CHROME,18)
	m.rod(centre+X*.015,centre+Vector3(.015,.014,.006),.0014,P.CORD,P.RED,6)
	var frame:=Basis(Y,PI*.5)
	m.letters(Vector3(.076,.115,.019),"ЛУЧ",.0123,P.WHITE,frame)
	m.letters(Vector3(.076,.097,.019),"16",.0101,P.GOLD,frame)
	m.box(Vector3(.076,.081,.017),Vector3(.003,.003,.043),P.GOLD,P.BRASS,.001)
	m.box(Vector3(.078,.081,.014),Vector3(.003,.008,.009),0xd14f29,P.LACQUER,.001)

func _reels(m:P):
	for center_z in [-.064,.066]:
		var c:=Vector3(.0,.207,center_z)
		m.cylinder(c,X,.066,.094,ANODIZED,P.LACQUER,42)
		m.cylinder(c,X,.064,.071,INK,P.LACQUER,42)
		for s:float in [-1.,1.]:
			var d:=X*s
			m.cylinder(c+d*.046,d,.065,.008,CAST,P.STEEL,48,.063)
			m.cylinder(c+d*.051,d,.059,.006,INK,P.LACQUER,48,.057)
			m.rim(c+d*.054,d,.058,.0013,P.RIM,P.CHROME,48)
			m.cylinder(c+d*.054,d,.052,.002,0x4d5656,P.STEEL,42)
			m.cylinder(c+d*.055,d,.049,.004,ANODIZED,P.LACQUER,42)
			for i in 5:
				var a:=i*TAU/5.+(.24 if center_z<.0 else .54)
				var offset:=(Y*cos(a)+Z*sin(a))*.033
				m.cylinder(c+d*.057+offset,d,.0127,.0025,CAST,P.STEEL,22)
				m.cylinder(c+d*.058+offset,d,.0106,.0019,0x0d1520,P.LEATHER,22)
				m.cylinder(c+d*.059+offset,d,.0083,.0008,0x131e29,P.LEATHER,22)
				m.cylinder(c+d*.055+offset*1.65,d,.0021,.003,P.RIM,P.STEEL,9)
			m.cylinder(c+d*.059,d,.017,.007,P.RIM,P.STEEL,30,.015)
			m.cylinder(c+d*.064,d,.012,.006,INK,P.LEATHER,24)
			m.cylinder(c+d*.068,d,.008,.004,P.GOLD,P.BRASS,18)
			m.box(c+d*.07,Vector3(.001,.003,.012),INK,P.MATTE,.0,Basis(X,center_z*10.))

func _carry(m:P):
	# Металлическая дужка разгружает крышки кассет. Два раскоса на
	# каждом конце принимают вес через литые башмаки на ободах.
	for s:float in [-1.,1.]:
		var z:=s*.102
		for k:float in [-1.,1.]:
			var p:=Vector3(.034*k,.245,z)
			m.box(p,Vector3(.018,.035,.024),CAST,P.STEEL,.003,Basis(X,.488*s))
			m.beam(p,Vector3(.009*k,.349,.099*s),.011,.016,ANODIZED,P.STEEL,.002)
			m.cylinder(p+Y*.006,X,.005,.021,GOLD,P.BRASS,13)
			m.cylinder(p+Y*.006,X,.0029,.023,INK,P.STEEL,6)
		var bar:=HANDLE+Z*.099*s
		m.box(bar,Vector3(.035,.027,.02),CAST,P.STEEL,.006)
		m.cylinder(bar,Z,.012,.024,GOLD,P.BRASS,24)
		m.cylinder(bar,Z,.008,.026,ANODIZED,P.STEEL,10)
		m.cylinder(HANDLE+Z*.078*s,Z,.0155,.004,GOLD,P.BRASS,24)
		m.cylinder(HANDLE+Z*.084*s,Z,.013,.008,INK,P.LEATHER,24)
	m.cylinder(HANDLE,Z,.014,.156,HIDE,P.LEATHER,32)
	for k in range(-9,10):
		m.cylinder(HANDLE+Z*(.0075*k),Z,.01414,.00074,0x765034,P.LEATHER,28)
	for k in range(-10,11):
		m.rod(HANDLE+Vector3(-.014,.0,k*.007),HANDLE+Vector3(-.014,.0,k*.007+.003),.00046,P.GOLD,P.WOOL,6)

func _glass(m:P):
	for band in [
		[.0,.049,.012,ANODIZED,P.LACQUER],[.010,.041,.013,P.RIM,P.STEEL],
		[.022,.042,.013,INK,P.LEATHER],[.034,.035,.017,CAST,P.STEEL],
		[.048,.038,.019,INK,P.LEATHER],[.059,.039,.005,P.GOLD,P.BRASS],
		[.074,.037,.028,INK,P.LEATHER],[.092,.039,.015,CAST,P.STEEL],
		[.104,.044,.014,INK,P.LACQUER],[.114,.048,.009,CAST,P.STEEL],
		[.120,.045,.009,INK,P.LACQUER],[.125,.039,.004,RUBBER,P.LEATHER],
		[.128,.034,.003,0x406875,P.GLASS],[.13,.027,.002,0x183441,P.GLASS],
		[.132,.019,.002,0x0d1520,P.GLASS]]:
		m.cylinder(LENS-Z*band[0],Z,band[1],band[2],band[3],band[4],42)
	# Широкое обрезиненное кольцо остаётся под левой ладонью.
	m.cylinder(SADDLE,Z,.047,.034,INK,P.LEATHER,48)
	for k in 64:
		var b:=Basis(Z,k*TAU/64.)
		m.box(SADDLE+b*Y*.047,Vector3(.002,.0008,.029),RUBBER,P.LEATHER,.0,b)
	for s:float in [-1.,1.]:
		m.cylinder(SADDLE+Z*(.018*s),Z,.046,.002,GOLD,P.BRASS,48)
	m.rim(LENS-Z*.13,Z,.032,.0017,0x327376,P.GLASS,36)
	m.rim(LENS-Z*.133,Z,.019,.0008,0x6d545a,P.GLASS,29)
	m.ellipsoid(LENS-Z*.134+Vector3(-.017,.017,0.),Vector3(.006,.002,.0008),0xbbedfc,P.GLASS,Basis(Z,.657))
	m.ellipsoid(LENS-Z*.134+Vector3(.017,-.015,0.),Vector3(.003,.001,.0008),0x6db6cd,P.BULB,Basis(Z,.657))
	for k in 48:
		var b:=Basis(Z,k*TAU/48.)
		m.box(LENS-Z*.023+b*Y*.042,Vector3(.0019,.002,.012),RUBBER,P.LEATHER,.0,b)
	for k in 20:
		var b:=Basis(Z,k*TAU/20.)
		m.box(LENS-Z*.092+b*Y*.039,Vector3(.0012,.0014,.011 if k%4==0 else .006),P.WHITE,P.MATTE,.0,b)
	m.box(CUP-Z*.081,Vector3(.045,.037,.030),CAST,P.STEEL,.006)
	for band in [[-.172,.016,.147,INK],[-.089,.018,.104,ANODIZED],[-.037,.019,.013,P.RIM],[-.026,.018,.022,CAST],[-.015,.022,.014,INK],[-.006,.026,.008,RUBBER],[.0,.021,.005,CAST],[.003,.016,.005,INK]]:
		m.cylinder(CUP+Z*band[0],Z,band[1],band[2],band[3],P.STEEL if band[0]<-.026 else P.LEATHER,22)
	m.cylinder(CUP+Z*.007,Z,.012,.003,0x274448,P.GLASS,28)
	m.rim(CUP+Z*.003,Z,.024,.004,RUBBER,P.LEATHER,28)
	m.rim(CUP+Z*.009,Z,.013,.0011,P.GOLD,P.BRASS,25)

func _lanyard():
	var controls:=[Vector3(-.091,.085,.070),Vector3(-.094,.043,.067),Vector3(-.118,.009,.069),
		Vector3(-.171,.005,.078),Vector3(-.198,.005,.119),Vector3(-.17,.005,.202),
		Vector3(-.116,.005,.291),Vector3(-.103,.005,.348),Vector3(-.102,-.074,.376),
		Vector3(-.091,-.154,.375),Vector3(-.052,-.188,.38),Vector3(-.010,-.151,.378),
		Vector3(-.026,-.074,.375),Vector3(-.044,.004,.35),Vector3(-.061,.005,.311),
		Vector3(-.078,.005,.239),Vector3(-.142,.005,.188),Vector3(-.167,.005,.13),
		Vector3(-.145,.009,.105),Vector3(-.109,.029,.107),Vector3(-.091,.085,.10)]
	var curve:=[]
	for i in controls.size()-1:
		var a:Vector3=controls[maxi(i-1,0)]
		var b:Vector3=controls[i]
		var c:Vector3=controls[i+1]
		var d:Vector3=controls[mini(i+2,controls.size()-1)]
		for j in 5:
			var p:=b.cubic_interpolate(c,a,d,j*.2)
			if p.z<.336:p.y=maxf(.004,p.y)
			curve.append(p)
	curve.append(controls.back())
	var m:=P.new()
	m.pipe(curve,.00365,P.CORD,P.RED,10)
	for i in m.params.size():
		var f:=float(floori(i/10.))/(curve.size()-1)
		m.params[i]=Vector2(f,(i%10)*.1)
	cord.shader=STRING
	rail=m.place(self,"Красный шнурок",true,cord)
	rail.extra_cull_margin=.41

func play(seconds:float,drop:float,tilt:float,snap:float):
	cord.set_shader_parameter("t",seconds)
	cord.set_shader_parameter("air",drop)
	cord.set_shader_parameter("roll",tilt)
	click.position.z=-snap*.006

static func thermos()->P:
	var m:=P.new()
	for layer in [
		[.006,.059,.012,P.BLACK,P.LEATHER],[.016,.057,.022,CAST,P.STEEL],[.029,.058,.009,BEZEL,P.CHROME],
		[.13,.055,.209,0x216c67,P.LACQUER],[.043,.056,.004,P.WHITE,P.LACQUER],[.053,.056,.002,P.WHITE,P.LACQUER],
		[.211,.056,.009,P.WHITE,P.LACQUER],[.221,.056,.0018,P.WHITE,P.LACQUER],[.229,.057,.011,P.RIM,P.CHROME],
		[.24,.052,.016,CAST,P.STEEL],[.25,.046,.017,BEZEL,P.CHROME],[.263,.043,.019,INK,P.LEATHER],
		[.293,.05,.058,0xc34029,P.LACQUER],[.32,.048,.005,0xa83422,P.LACQUER],[.266,.052,.006,P.RIM,P.CHROME]]:
		m.cylinder(Y*layer[0],Y,layer[1],layer[2],layer[3],layer[4],40)
	for h in [.016,.032,.222,.242,.318]:
		m.rim(Y*h,Y,.049 if h>.24 else .056,.002,GOLD if h>.24 else P.RIM,P.BRASS if h>.24 else P.STEEL)
	m.pipe([Vector3(-.041,.286,.0),Vector3(-.063,.284,.0),Vector3(-.067,.29,.0),Vector3(-.067,.303,.0),Vector3(-.063,.311,.0),Vector3(-.041,.311,.0)],.005,0xaa2b1d,P.LACQUER)
	for y in [.047,.231]:
		m.box(Vector3(-.053,y,.0),Vector3(.022,.018,.028),P.RIM,P.STEEL,.003)
		m.cylinder(Vector3(-.061,y,.0),Z,.005,.032,GOLD,P.BRASS)
	m.pipe([Vector3(-.06,.047,.0),Vector3(-.111,.047,.0),Vector3(-.125,.062,.0),Vector3(-.125,.216,.0),Vector3(-.111,.231,.0),Vector3(-.06,.231,.0)],.0085,CAST,P.STEEL,14)
	m.cylinder(FLASK_HANDLE,Y,.014,.151,HIDE,P.LEATHER,32)
	for s:float in [-1.,1.]:
		m.cylinder(FLASK_HANDLE+Y*.074*s,Y,.015,.006,GOLD,P.BRASS,22)
		m.cylinder(FLASK_HANDLE+Y*.067*s,Y,.0141,.0017,P.RIM,P.STEEL,22)
	for k in range(-10,11):
		m.cylinder(FLASK_HANDLE+Y*.006*k,Y,.01413,.00078,0x704734,P.LEATHER,32)
	m.cylinder(Vector3(.0,.135,.054),Z,.026,.005,GOLD,P.BRASS,28)
	m.cylinder(Vector3(.0,.135,.057),Z,.022,.003,0x144d4d,P.LACQUER,28)
	for i in 6:
		var b:=Basis(Z,TAU*i/6.)
		var c:=Vector3(.0,.135,.059)
		m.rod(c,c+b*Y*.018,.0012,P.WHITE)
		for s:float in [-1.,1.]:
			m.rod(c+b*Y*.009,c+b*Vector3(.005*s,.014,.0),.0008,P.WHITE)
	return m
