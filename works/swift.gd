extends Node3D
## Личный термоконтейнер «Стриж». Координаты полёта задаёт владелец.
## Два поворотных винта, датчики и лёд занимают одну поверхность.
const Finish=preload("res://works/coating.gdshader")
const PACKED="res://works/baked/swift.res"
const SIZE=Vector3(.96,.51,.56)

static var _mesh:ArrayMesh
static var _cover:ArrayMesh
var _hull:MeshInstance3D
var _glass:MeshInstance3D
var _coating:=ShaderMaterial.new()
var _time:=.48
var _throttle:=0.
var _angle:=.32
var _fill:=-1.

func size_box() -> Vector3:
	return SIZE

func setup() -> void:
	if not _mesh:
		_mesh=load(PACKED) if ResourceLoader.exists(PACKED) else Chassis.new().build()
	if not _cover: _cover=Chassis.new().window()
	if not _hull:
		_hull=MeshInstance3D.new()
		_hull.name="Стриж"
		_hull.mesh=_mesh
		_coating.shader=Finish
		_coating.set_shader_parameter("wear_tex",preload("res://hands/baked/wear.res"))
		_coating.set_shader_parameter("model_id",6)
		_hull.material_override=_coating
		_hull.extra_cull_margin=.12
		add_child(_hull)
		_glass=MeshInstance3D.new()
		_glass.name="Термостекло"
		_glass.mesh=_cover
		_glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material:=StandardMaterial3D.new()
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color=Color(.18,.76,.9,.20)
		material.metallic=.18
		material.roughness=.17
		material.disable_fog=true
		_glass.material_override=material
		add_child(_glass)
	_time=.48
	_angle=.32
	_throttle=0.
	_fill=-1.
	tick(0.,false,0.)

func tick(dt:float,busy:bool,fraction:float) -> void:
	if not _hull: return
	var delta:=maxf(0.,dt)
	_time=fmod(_time+delta,TAU*100.)
	_throttle=lerpf(_throttle,1. if busy else 0.,1.-exp(-delta*6.))
	_angle=fposmod(_angle+delta*(19.5+_throttle*21.6),TAU)
	_coating.set_shader_parameter("elapsed",_time)
	_coating.set_shader_parameter("running",_throttle)
	_coating.set_shader_parameter("shaft",_angle)
	var fill:=clampf(fraction,0.,1.)
	if _fill!=fill:
		_fill=fill
		_coating.set_shader_parameter("supply",fill)

class Chassis:
	extends "res://works/form.gd"
	const PORCELAIN=Color("#ffefd2")
	const POLAR=Color("#eef4f1")
	const NIGHT=Color("#0c293c")
	const MINT=Color("#7afff4")
	const WING=Color("#079494")
	const ORANGE=Color("#ff8b29")
	const PLANE=Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)

	func build() -> ArrayMesh:
		_tank()
		_shell()
		_faceplate()
		for side in [-1,1]:
			_wing(side)
			_duct(side)
		return mesh()

	func window() -> ArrayMesh:
		paint(CYAN,.19,.14)
		loft(Vector3.ZERO,[
			[.056,.120,.129],[.064,.126,.133],[.193,.126,.133],[.204,.120,.129]
		],32,.40,Basis.IDENTITY,false)
		return mesh()

	func _tank() -> void:
		# Термоизолированный бокс защёлкнут между полозьями и верхним замком.
		block(Vector3(0,.044,0),Vector3(.275,.048,.282),PETROL,.023)
		block(Vector3(0,.058,0),Vector3(.285,.029,.292),WING,.013)
		block(Vector3(0,.071,0),Vector3(.271,.011,.280),ALLOY,.004)
		block(Vector3(0,.194,0),Vector3(.272,.023,.278),GRAPHITE,.011)
		block(Vector3(0,.211,0),Vector3(.294,.031,.298),PORCELAIN,.014)
		block(Vector3(0,.224,0),Vector3(.298,.010,.304),ORANGE,.004)
		block(Vector3(0,.136,.125),Vector3(.203,.133,.008),PETROL,.003)
		for s in [-1,1]:
			# Полозья с приподнятыми носками.
			var x:float=.105*s
			paint(NIGHT,.45,.21,4)
			path([Vector3(x,.033,-.157),Vector3(x,.015,-.127),Vector3(x,.012,-.084),
				Vector3(x,.012,.097),Vector3(x,.017,.127),Vector3(x,.032,.150)],
				[.008,.012,.012,.012,.012,.008],12,Vector3.RIGHT,1.,3)
			for k in [-1,1]:
				var z:float=.102*k
				pipe(Vector3(x,.017,z),Vector3(x,.043,z),.0105,ALLOY,.001)
				block(Vector3(.114*s,.132,.119*k),Vector3(.025,.147,.024),PETROL,.009,
					Basis(Vector3.UP,s*k*.77))
				block(Vector3(.119*s,.131,.124*k),Vector3(.022,.115,.014),ALLOY,.005,
					Basis(Vector3.UP,s*k*.77))
			block(Vector3(.130*s,.127,0),Vector3(.011,.115,.052),NIGHT,.005)
			var mark_from:=_v.size()
			block(Vector3(.137*s,.127,0),Vector3(.004,.099,.030),MINT,.002)
			mark(mark_from,48)
			# Съёмные рыжие зажимы охватывают верхнюю крышку.
			block(Vector3(s*.091,.206,-.148),Vector3(.032,.050,.021),GRAPHITE,.005)
			block(Vector3(s*.091,.211,-.157),Vector3(.025,.031,.011),ORANGE,.004)
			pipe(Vector3(s*.091-.017,.221,-.162),Vector3(s*.091+.017,.221,-.162),.004,ALLOY,.001)
		# Подсвеченная снежинка на съёмной кассете.
		pipe(Vector3(0,.128,-.127),Vector3(0,.128,-.142),.041,PETROL,.003,.27,24)
		paint(ALLOY,.36,.53)
		torus(Vector3(0,.128,-.142),Vector3.FORWARD,.039,.0022,28,5)
		snowflake(Vector3(0,.128,-.145),.032,FRONT,POLAR)
		# Блики на термостекле.
		paint(Color("#88dee9"),.23,.09,0,.24)
		for w in [0.,.014]:
			var p:=Vector3(-.085+w,.142,-.134)
			rod(p,p+Vector3(.013,.029,0),.0014,-1,0.,6)
		# Отдельные сколы и кристаллы. Группа 47 опускается с уровнем загрузки.
		var first:=_v.size()
		block(Vector3(0,.100,0),Vector3(.219,.062,.218),Color("#329bbe"),.014)
		var rng:=RandomNumberGenerator.new()
		rng.seed=83
		for i in 4:
			for j in 4:
				var p:=Vector3((i-1.5)*.053,.140+rng.randf_range(-.010,.007),(j-1.5)*.053)
				paint(Color("#3fb4ce").lerp(Color("#d4ffff"),rng.randf_range(.13,.96)),.18,.13,0,.24)
				var dims:=Vector3(.054,.055,.057)*rng.randf_range(.85,1.05)
				var rot:=Basis.from_euler(Vector3(rng.randf_range(-.4,.4),rng.randf_range(-.5,.5),rng.randf_range(-.4,.4)))
				box(p,dims,.005,rot,1)
		mark(first,47)

	func _shell() -> void:
		# Верхняя половина обтекателя вытянута назад и переходит в хвост.
		paint(NIGHT,.40,.32,4)
		loft(Vector3.ZERO,[
			[.222,.105,.119,0,-.015],[.233,.134,.149,0,-.008],
			[.252,.145,.175,0,-.008],[.345,.147,.181,0,-.006],
			[.378,.135,.158,0,-.013],[.398,.108,.125,0,-.020]
		],32,.65)
		paint(POLAR,.41,.13,4)
		loft(Vector3.ZERO,[
			[.239,.121,.133,0,.018],[.255,.147,.165,0,.022],
			[.289,.155,.190,0,.018],[.348,.154,.191,0,.018],
			[.382,.147,.184,0,.003],[.405,.128,.145,0,.008],
			[.422,.089,.092,0,.002],[.427,.020,.023]
		],36,.64)
		# Продольная полоса на спинке.
		paint(WING,.38,.26,4)
		path([Vector3(0,.363,-.187),Vector3(0,.384,-.179),Vector3(0,.406,-.136),
			Vector3(0,.425,-.072),Vector3(0,.431,0),Vector3(0,.425,.079),
			Vector3(0,.410,.146),Vector3(0,.381,.180),Vector3(0,.351,.198)],
			[.022,.025,.025,.025,.025,.025,.024,.021,.015],12,Vector3.RIGHT,.29,3,.54)
		# Габаритный фонарь на наклонной антенне.
		pipe(Vector3(0,.410,.103),Vector3(0,.477,.161),.006,GRAPHITE,.001,.57,10)
		pipe(Vector3(0,.405,.101),Vector3(0,.434,.126),.013,ORANGE,.002,.22,10)
		var first:=_v.size()
		paint(LEMON,.32,.11,0,1.45)
		bulb(Vector3(0,.481,.165),Vector3(.014,.017,.014),Basis.IDENTITY,12,8)
		mark(first,49)
		# Задняя решётка и поперечная планка с именем видны при полёте впереди.
		vent(Vector3(0,.312,.202),Vector2(.137,.069),Basis.IDENTITY,3,PETROL)
		frame_box(Vector3(0,.127,.135),Vector3(.19,.059,.014),PETROL,.006,Basis.IDENTITY,PORCELAIN)
		words("СТРИЖ",Vector3(0,.126,.145),.133,POLAR,Basis.IDENTITY,.13)
		for s in [-1,1]:
			lamp(Vector3(.093*s,.306,.199),Basis.IDENTITY,.010,ENAMEL,9,1.26)

	func _faceplate() -> void:
		# Глянцевое стекло и два бирюзовых зрачка в углублённой маске.
		block(Vector3(0,.322,-.166),Vector3(.264,.130,.058),PETROL,.042)
		block(Vector3(0,.322,-.184),Vector3(.248,.112,.049),GASKET,.039)
		paint(Color("#10263a"),.18,.25)
		bulb(Vector3(0,.321,-.205),Vector3(.113,.046,.014),Basis.IDENTITY,28,12,.59)
		for s in [-1,1]:
			var first:=_v.size()
			paint(MINT,.17,.07,0,1.18)
			bulb(Vector3(.049*s,.326,-.219),Vector3(.012,.024,.006),Basis.IDENTITY,12,8,.69)
			paint(POLAR,.25,.11,0,1.35)
			bulb(Vector3(.049*s-.003,.337,-.225),Vector3(.004,.006,.002),Basis.IDENTITY,8,6)
			mark(first,46)
			paint(ORANGE,.39,.19)
			plate(Vector3(.091*s,.300,-.216),PackedVector2Array([
				Vector2(-.010,.002),Vector2(.010,.002),Vector2(.007,-.002),Vector2(-.007,-.002)
			]),.003,.0007)
			screw(Vector3(.116*s,.339,-.196),Vector3.FORWARD,.0045)
		# Короткий жёлтый нос выступает вперёд относительно визора.
		paint(ORANGE,.35,.15,4)
		loft(Vector3(0,.273,-.193),[
			[0,.032,.016],[.012,.035,.017,0,.004],[.035,.021,.012,0,.001],[.053,.004,.004,0,.002]
		],14,.85,FRONT_AXIS)
		paint(LEMON,.35,.16)
		rod(Vector3(-.015,.287,-.216),Vector3(.015,.287,-.216),.0025,-1,0,7)

	func _wing(s:int) -> void:
		var frame:=RIGHT if s>0 else LEFT
		pipe(Vector3(.133*s,.316,0),Vector3(.18*s,.316,0),.043,PETROL,.004,.51,20)
		pipe(Vector3(.142*s,.316,0),Vector3(.165*s,.316,0),.047,ORANGE,.003,.23,18)
		# Раздвоенный хвост и короткие боковые перья.
		var tail:=Basis(Vector3.RIGHT,-.21)*PLANE
		paint(WING,.37,.31,4)
		plate(Vector3(0,.320,.117),PackedVector2Array([
			Vector2(.021*s,0),Vector2(.099*s,0),Vector2(.139*s,.143),Vector2(.113*s,.154),Vector2(.053*s,.091)
		]),.020,.004,tail)
		paint(ORANGE,.4,.18)
		plate(Vector3(0,.321,.117),PackedVector2Array([
			Vector2(.109*s,.106),Vector2(.130*s,.122),Vector2(.139*s,.143),Vector2(.113*s,.154),
			Vector2(.089*s,.129)
		]),.022,.002,tail)
		block(Vector3(.123*s,.276,.119),Vector3(.026,.037,.106),PETROL,.012,
			Basis(Vector3.RIGHT,-.19)*Basis(Vector3.UP,.27*s))
		screw(Vector3(.144*s,.272,.110),frame.z,.006)

	func _duct(s:int) -> void:
		var center:=Vector3(.308*s,.316,0)
		var start:=_v.size()
		# Канал с закруглёнными губами, защитными рёбрами и сменным вкладышем.
		paint(WING,.38,.29,4)
		var sections:=[[.147,-.035],[.153,-.029],[.156,-.023],[.156,.027],[.152,.035],
			[.145,.040],[.136,.040],[.132,.034],[.132,-.028],[.137,-.035],[.147,-.035]]
		var rings:=[]
		for t in sections:
			rings.append(loop(center+Vector3.UP*t[1],t[0],t[0],0.,40,1.))
		skin(rings)
		paint(PORCELAIN,.4,.20)
		torus(center+Vector3.UP*.036,Vector3.UP,.144,.008,36,7)
		paint(NIGHT,.47,.35)
		torus(center-Vector3.UP*.030,Vector3.UP,.144,.008,36,7)
		paint(ORANGE,.41,.29)
		torus(center-Vector3.UP*.015,Vector3.UP,.155,.004,36,6)
		paint(GRAPHITE,.41,.58)
		for i in 4:
			var a:float=TAU*(i+.5)/4.
			rod(center+Vector3.DOWN*.020,center+Vector3(.138*cos(a),-.020,.138*sin(a)),.007,-1,.0008,8)
		pipe(center-Vector3.UP*.036,center+Vector3.UP*.033,.035,NIGHT,.005,.35,18)
		pipe(center+Vector3.UP*.021,center+Vector3.UP*.039,.029,ORANGE,.004,.28,18)
		screw(center+Vector3.UP*.039,Vector3.UP,.009)
		for i in [1,-1]:
			block(center+Vector3(0,.007,.155*i),Vector3(.051,.035,.011),NIGHT,.006)
			var light_start:=_v.size()
			block(center+Vector3(0,.007,.161*i),Vector3(.037,.013,.004),MINT if i<0 else ENAMEL,.002)
			for k in range(light_start,_d.size()): _d[k].y=1.48
		mark(start,42 if s<0 else 43)
		# Лопасти разного направления компенсируют реактивный момент.
		start=_v.size()
		for i in 5:
			var axis:=Basis(Vector3.UP,TAU*i/5.)
			var plane:=axis*Basis(Vector3.RIGHT,.20*s)*PLANE
			paint(COVER,.41,.56,4)
			plate(center+Vector3.UP*.009,PackedVector2Array([
				Vector2(.026,-.011),Vector2(.093,-.012),Vector2(.123,.002*s),
				Vector2(.121,.015),Vector2(.073,.021),Vector2(.027,.011)
			]),.006,.0016,plane)
			paint(LEMON,.41,.2)
			plate(center+Vector3.UP*.009,PackedVector2Array([
				Vector2(.104,-.006),Vector2(.117,-.002),Vector2(.115,.015),Vector2(.104,.016)
			]),.0068,.0008,plane)
		mark(start,44 if s<0 else 45)
