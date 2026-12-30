extends RefCounted
## Маленький путевой пост в просвете за линией связи.
## Ночные линзы и окна отделены от непрозрачной геометрии.
const G=preload("res://world/geometry.gd")
const LANTERN=preload("res://world/journey/lantern.gdshader")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const RED:=Color("8f3526")
const WOOD:=Color("663c30")
const TAR:=Color("272d35")
const IRON:=Color("48535d")
const APRON:=Color("314331")
const CREAM:=Color("f1e3be")
const WHITE:=Color("d9edf9")
const INK:=Color("141c2b")
const HOT:=Color("ffcc75")
const AMBER:=Color("ef9742")
const COOL:=Color("507071")
const BRASS:=Color("d29e4a")
static var _frame:ArrayMesh
static var _lit:ArrayMesh
static var _yard:ArrayMesh
static var _lantern:ArrayMesh
static var _haloes:={}
var lamps:Array[OmniLight3D]=[]

func place(section:Node3D,key:int)->void:
	if DisplayServer.get_name()=="headless":return
	if not _yard:
		_yard=_platform(false)
		_lantern=_platform(true)
	if key in [0,3,4,7]:
		var site:=Vector3(8.737,.0,-7.513 if key==0 else .312+key*.847)
		G.instance(section,_yard,site).visibility_range_end=74.
		G.instance(section,_lantern,site,false).visibility_range_end=74.
		var lens:=site+Vector3(-1.107,4.212,.0)
		_halo(section,lens,1.743,false)
		_lamp(section,lens-Vector3(.0,.32,.0),Color("ffba6f"),11.8,4.21)
	if key in [0,4]:
		var signal_pos:=Vector3(-3.51,4.93,(-5.27 if key==0 else 8.112)-.47)
		_halo(section,signal_pos,1.387,true)
	if key!=4:return
	if not _frame:
		var shell:=G.new()
		var lights:=G.new()
		_watchhouse(shell,lights)
		_woodshed(shell,lights)
		_fence(shell)
		_frame=shell.finish()
		_lit=lights.finish(G.material(true))
	var timber:=G.instance(section,_frame)
	timber.name="Пост на перевале"
	timber.visibility_range_end=124.
	G.instance(section,_lit,Vector3.ZERO,false).visibility_range_end=124.
	var entrance:=Vector3(-7.989,2.638,-3.478)
	var shed:=Vector3(-10.612,2.188,4.245)
	_lamp(section,entrance,Color("ff9f52"),6.674,2.514)
	_lamp(section,shed,Color("ffb965"),4.791,1.774)
	_halo(section,entrance+Vector3(.031,.046,.0),1.371,false)
	_halo(section,shed+Vector3(.019,.011,.0),1.21,false)

func configure(level:int)->void:
	for lamp in lamps:lamp.visible=level>0

func _lamp(parent:Node3D,at:Vector3,color:Color,radius:float,intensity:float):
	var lamp:=OmniLight3D.new()
	lamp.light_color=color
	lamp.light_energy=intensity
	lamp.light_specular=.713
	lamp.omni_attenuation=1.42
	lamp.omni_range=radius
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=24.
	lamp.distance_fade_length=7.
	lamp.position=at
	parent.add_child(lamp)
	lamps.append(lamp)

static func _halo(parent:Node3D,place:Vector3,size:float,green:bool):
	if not _haloes.has(green):
		var mat:=ShaderMaterial.new()
		mat.shader=LANTERN
		mat.set_shader_parameter(&"green",green)
		mat.render_priority=1
		var disc:=QuadMesh.new()
		disc.material=mat
		_haloes[green]=disc
	var glow:=G.instance(parent,_haloes[green],place,false)
	glow.scale=Vector3.ONE*size
	glow.visibility_range_end=68.
	glow.extra_cull_margin=1.81

static func _platform(lit:bool)->ArrayMesh:
	var g:=G.new()
	var hood:=Vector3(-1.107,4.497,.0)
	if lit:
		g.drum(hood-Y*.217,.139,.221,HOT,12,.112)
	else:
		g.drum(Y*2.222,.143,4.683,WOOD,12,.104)
		g.drum(Y*.362,.192,1.1,IRON,10,.153)
		g.drum(Y*4.586,.123,.068,WHITE,12,.085)
		g.rod(Y*4.347,hood-Y*.067,.093,TAR)
		g.rod(Y*3.667,hood+X*.341-Y*.117,.062,IRON)
		for y:float in [.896,1.164,3.664,4.329]:
			g.drum(Y*y,.163 if y<2. else .128,.065,IRON,10)
		g.drum(hood-Y*.034,.078,.164,IRON,10)
		g.drum(hood-Y*.113,.274,.142,TAR,12,.081)
		g.drum(hood-Y*.093,.264,.141,WHITE,12,.081)
		g.drum(hood-Y*.352,.162,.042,IRON,12)
		for s:float in [-1,1]:
			g.rod(hood+X*s*.147-Y*.139,hood+X*s*.147-Y*.358,.025,TAR)
	return g.finish(G.material(lit))

static func _window(g,glow,p:Vector3,face:Vector3,w:float,h:float,angle:float,tone:Color):
	var rot:=Basis(Y,angle)
	var u:=rot.x
	g.box(p,Vector3(w+.24,h+.253,.114),TAR,rot)
	glow.box(p+face*.074,Vector3(w,h,.026),tone,rot)
	for s:float in [-1.,1.]:
		g.box(p+u*(w*.5+.047)*s+face*.061,Vector3(.129,h+.241,.1),CREAM,rot)
		g.box(p+Y*(h*.5+.078)*s+face*.063,Vector3(w+.263,.137,.157),CREAM,rot)
		g.box(p+u*(w*.5+.091)*s+face*.125,Vector3(.026,h+.217,.022),WOOD,rot)
	g.box(p+face*.143,Vector3(.067,h,.042),WOOD,rot)
	g.box(p+face*.134+Y*h*.157,Vector3(w,.06,.052),WOOD,rot)
	g.box(p+face*.129-Y*(h*.5+.098),Vector3(w+.364,.096,.317),COOL,rot)
	g.box(p+face*.151-Y*(h*.5+.029),Vector3(w+.327,.069,.267),WHITE,rot)
	g.box(p+face*.105+Y*(h*.5+.117),Vector3(w+.376,.106,.217),COOL,rot)

static func _watchhouse(g,glow):
	var c:=Vector3(-11.756,.0,-3.478)
	g.place(c)
	glow.place(c)
	g.box(Y*.249,Vector3(5.766,.499,5.842),IRON)
	g.box(Y*2.054,Vector3(5.612,3.328,5.513),WOOD)
	for i in 18:
		var h:=.491+i*.182
		var tone:=RED.lerp(WOOD,.13+.168*cos(.849*i))
		for s:float in [-1,1]:
			g.box(Vector3(s*2.804,h,.0),Vector3(.083,.173,5.56),tone)
			g.box(Vector3(.0,h,s*2.756),Vector3(5.758,.173,.089),tone)
	for s:float in [-1,1]:
		var a:=X*(s*2.816)
		g.tri(a+Y*3.68-Z*2.78,a+Y*5.239,a+Y*3.68+Z*2.78,RED)
		for j in 17:
			var z:=.312*(j-8)
			var h:=1.561-.538*absf(z)
			g.box(a+Vector3(.035*s,3.67+h*.5,z),Vector3(.07,h,.294),RED)
		g.box(a+Y*3.667,Vector3(.186,.178,5.938),CREAM)
		g.box(a+Y*.482,Vector3(.133,.216,5.72),COOL)
		for b:float in [-1,1]:
			g.box(a+Vector3(.0,2.049,b*2.761),Vector3(.221,3.287,.237),CREAM)
			g.box(a+Vector3(.11*s,2.049,b*2.769),Vector3(.044,3.228,.12),COOL)
			g.rod(a+Y*5.222,a+Vector3(.0,3.487,3.115*b),.164,CREAM)
	for s:float in [-1.,1.]:
		_window(g,glow,Vector3(2.881,2.046,s*1.741),X,.952,1.263,PI*.5,HOT if s>0. else AMBER)
		_window(g,glow,Vector3(s*1.516,2.046,-2.81),-Z,1.178,1.249,PI,HOT if s<0. else AMBER)
		for j in 4:
			g.box(Vector3(2.976,3.419,s*(1.189+.369*j)),Vector3(.224,.219,.119),WOOD)
	# Круглое окно чердака, высокая труба с кирпичной шапкой.
	g.tube(X*2.861+Y*4.235,X*2.967+Y*4.235,.374,.374,CREAM,18)
	glow.tube(X*2.968+Y*4.235,X*2.977+Y*4.235,.294,.294,HOT,18)
	g.box(Vector3(3.005,4.235,.0),Vector3(.042,.558,.068),TAR)
	g.box(Vector3(3.005,4.235,.0),Vector3(.042,.066,.551),TAR)
	var pipe:=Vector3(-1.317,4.611,1.092)
	g.box(pipe+Y*.561,Vector3(.719,2.291,.613),RED)
	for h:float in [.083,.891,1.521]:
		g.box(pipe+Y*h,Vector3(.812,.154,.716),WOOD)
	g.box(pipe+Y*1.725,Vector3(.923,.184,.782),WHITE)
	# Поперечные коньки, снег на свесе и узкие сосульки.
	for s:float in [-1,1]:
		var slope:=Basis(X,s*.504)
		var center:=Vector3(.0,4.435,s*1.646)
		g.box(center,Vector3(6.638,.206,3.831),COOL,slope)
		g.box(center+slope.y*.197,Vector3(6.613,.267,3.822),WHITE,slope)
		g.box(center+slope.z*1.868*s,Vector3(6.737,.226,.139),CREAM,slope)
		for j in 16:
			var q:=Vector3(-3.048+j*.397,3.47,3.258*s)
			g.tube(q,q-Y*(.206+.138*cos(7.23*j)),.051,.004,WHITE,5)
	g.box(Vector3(.0,5.557,.0),Vector3(6.413,.152,.338),WHITE)
	# Крыльцо с навесом, ступенями и фонарём под карнизом.
	g.box(Vector3(2.918,1.638,.0),Vector3(.142,2.186,1.204),CREAM)
	g.box(Vector3(3.002,1.636,.0),Vector3(.052,2.063,1.018),COOL)
	glow.box(Vector3(3.035,2.17,.0),Vector3(.04,.571,.751),HOT)
	g.box(Vector3(3.069,2.17,.0),Vector3(.03,.571,.043),TAR)
	for s:float in [-1.,1.]:
		g.box(Vector3(3.801,1.794,s*.849),Vector3(.135,2.733,.135),WOOD)
		g.box(Vector3(3.439,1.394,s*.847),Vector3(.832,.074,.096),CREAM)
		g.rod(Vector3(3.821,2.451,s*.849),Vector3(3.201,3.188,s*.851),.087,WOOD)
	g.box(Vector3(3.501,3.192,.0),Vector3(1.618,.163,2.016),TAR,Basis(Z,-.146))
	g.box(Vector3(3.498,3.302,.0),Vector3(1.574,.106,2.018),WHITE,Basis(Z,-.146))
	g.box(Vector3(3.42,.51,.0),Vector3(1.265,.184,2.196),WOOD)
	for i in 4:g.box(Vector3(4.024+.214*i,.479-.121*i,.0),Vector3(.313,.147,1.67),WOOD)
	g.drum(Vector3(3.768,2.973,.0),.041,.394,TAR,8)
	g.drum(Vector3(3.768,2.842,.0),.224,.144,TAR,12,.092)
	glow.drum(Vector3(3.768,2.687,.0),.119,.192,HOT,10)

static func _woodshed(g,glow):
	var c:=Vector3(-13.107,.0,4.245)
	g.place(c)
	glow.place(c)
	g.box(Y*1.285,Vector3(4.374,2.591,4.877),WOOD)
	for j in 21:
		g.box(Vector3(2.181,1.361,-2.301+j*.23),Vector3(.069,2.667,.221),COOL)
	for z:float in [-2.428,-.193,2.427]:
		g.box(Vector3(2.219,1.236,z),Vector3(.143,2.558,.146),WOOD)
	_window(g,glow,Vector3(2.245,1.58,1.038),X,1.097,.798,PI*.5,HOT)
	g.box(Vector3(2.292,1.143,-1.261),Vector3(.134,2.129,1.719),APRON)
	g.rod(Vector3(2.371,.341,-2.047),Vector3(2.371,2.,-.489),.098,WOOD)
	g.box(Vector3(.0,2.679,.0),Vector3(4.889,.191,5.526),TAR,Basis(Z,-.065))
	g.box(Vector3(.0,2.849,.0),Vector3(4.893,.156,5.513),WHITE,Basis(Z,-.065))
	g.drum(Vector3(2.499,2.332,.0),.137,.25,IRON,10)
	glow.drum(Vector3(2.499,2.191,.0),.08,.109,AMBER,10)
	for i in 3:
		for j in 8-i:
			var a:=Vector3(2.401,.144+.243*i,.301+.271*j+.138*i)
			g.tube(a-X*.2,a+X*(.429+.038*sin(1.521*j)),.128,.128,WOOD,8)
			g.tube(a+X*.453,a+X*.461,.103,.106,BRASS,8)

static func _fence(g):
	g.place(Vector3(-7.48,.0,-16.84))
	for j in 11:
		if j in [5,6]:continue
		var z:=2.364*j
		g.box(Vector3(.0,.522,z),Vector3(.174,1.287,.164),TAR)
		g.box(Vector3(.0,1.201,z),Vector3(.204,.088,.197),WHITE)
		if j==4 or j==10:continue
		for h:float in [.359,.963]:
			g.box(Vector3(.101,h,z+1.182),Vector3(.068,.124,2.367),WOOD)
			g.box(Vector3(.101,h+.083,z+1.182),Vector3(.083,.042,2.349),WHITE)
		for k in 6:
			var a:=Vector3(.034,.533,z+.239+.373*k)
			g.box(a,Vector3(.065,.958,.184),WOOD)
