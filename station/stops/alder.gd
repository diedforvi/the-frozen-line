extends "res://station/stops/yard.gd"
## Ольховая. Площадь между тупиком боковой ветки, нижней станцией
## канатной дороги и автобусным кольцом. Здания стоят под разными углами.
const HALL:=Vector3(19.65,.0,-7.33)
const HALL_TURN:=.32
const BUS:=Vector3(27.5,.0,6.85)
const BUS_TURN:=.29
const ROUTE_Z:=-2.51
const KIOSK:=Vector3(16.92,.0,10.22)
const KIOSK_TURN:=-1.935
const WATER=Color("#38635f")
const JUNIPER=Color("#283f3a")
const IVORY=Color("#f5e1b5")
const ROSE=Color("#aa3826")
const CLAY=Color("#c35636")
const OCTOBER=Color("#c98235")
const TIN=Color("#626863")
const HONEY=Color("#ffcc72")
const PRINT=Color("#352a22")
const BRICK=Color("#8d5437")
const SILT=Color("#a9b5b9")
# Ветка входит под снег со стороны дальнего торца площади.
const HEAD=Vector3(13.132,.0,-19.52)
const CARGO_A=Vector3(13.812,.0,-15.08)
const CARGO_B=Vector3(15.883,.0,-12.843)
const CARGO_END=Vector3(19.844,.0,-14.079)
const JUNCTION:=.104
const BUMPER=Vector3(14.373,.0,-5.337)
const START_AT:=1.16
const STOP_SHORT:=1.85
const HALF_BASE:=.728
const JOINTS:=[4,20]
var _path:=Curve3D.new()
var _trolley:Node3D
var _axles:Array[Node3D]=[]
var _standstill:StaticBody3D
var _angle:=0.
var _route_sign:Label3D
var _turn_signal:MeshInstance3D
var _pennant:MeshInstance3D
var _on_break:MeshInstance3D
var _copy:MeshInstance3D

func build()->void:
	_hall()
	_lower_platform()
	_coach()
	_reserved_seat()
	_fax()
	_news()
	_forecourt()

func animate(t:float,s:Dictionary)->void:
	var line:="Вокзал → Канатка" if s.done else "Канатка → Вокзал"
	if _route_sign.text!=line:_route_sign.text=line
	_on_break.visible=s.returned
	_turn_signal.visible=fposmod(t,1.12)<.48
	_pennant.rotation.y=.27*sin(t*2.7)+.09*sin(t*8.15)

# Вся обстановка привязана к повороту здания, включая людей и лучи.
func _frame(origin:Vector3=Vector3.ZERO,angle:float=0.)->void:
	_angle=angle
	for mesh in [wood,g,glass,light]:
		mesh.place(origin,angle)

func _at(x:float,y:float,z:float)->Vector3:
	return g.offset+g.basis*Vector3(x,y,z)

func _collision(center:Vector3,dims:Vector3)->void:
	solid(g.offset+g.basis*center,dims,g.basis)

func _label(words:String,center:Vector3,h:float,ink:Color,far:float=19.)->Label3D:
	return caption(words,g.offset+g.basis*center,h,_angle-PI*.5,ink,far,true)

func _focus(key:String,label:String,loc:Vector3,dims:Vector3)->void:
	var action:=point(key,label,g.offset+g.basis*loc,dims)
	action.rotation.y=_angle

func _hall()->void:
	_frame(HALL,HALL_TURN)
	# Лица кассиров видны сквозь открытые окна с обеих сторон прилавка.
	_collision(Vector3(3.12,1.85,.0),Vector3(3.76,3.69,9.12))
	# Низкая вставка за прилавком исключает загрузку старой позиции
	# в закрытом служебном помещении. На высоте плеч окно открыто.
	_collision(Vector3(.612,.45,.0),Vector3(1.256,.983,4.994))
	_collision(Vector3(.0,2.994,.0),Vector3(.279,1.301,9.12))
	_collision(Vector3(.0,1.798,.0),Vector3(.239,1.702,.203))
	for side in [-1.,1.]:
		_collision(Vector3(.529,1.85,side*3.51),Vector3(1.43,3.69,2.22))
	wood.box(Vector3(4.906,1.84,.0),Vector3(.188,3.68,9.1),JUNIPER)
	for j in 17:
		wood.box(Vector3(4.798,.105+.21*j,.0),Vector3(.048,.205,8.94),WALL.lerp(CHEST,rng.randf_range(.15,.55)))
	for s in [-1,1]:
		var z:float=s*4.49
		wood.box(Vector3(2.5,1.81,z),Vector3(5.,3.7,.16),BEAM)
		for j in 18:
			wood.box(Vector3(2.5,.1+.20*j,z+s*.082),Vector3(4.985,.193,.069),WATER.darkened(rng.randf_range(.0,.11)))
		for i in [1.32,3.69]:
			wood.box(Vector3(i,1.72,s*4.62),Vector3(1.46,1.94,.13),IVORY)
			light.box(Vector3(i,1.72,s*4.696),Vector3(1.282,1.76,.045),HONEY.darkened(.24))
			for k in [-1.,1.]:wood.box(Vector3(i+k*.236,1.72,s*4.73),Vector3(.048,1.77,.035),WALL)
			wood.box(Vector3(i,1.99,s*4.735),Vector3(1.28,.074,.04),WALL)
			wood.box(Vector3(i,.764,s*4.72),Vector3(1.57,.087,.26),JUNIPER)
			g.box(Vector3(i,.84,s*4.77),Vector3(1.53,.08,.159),SNOW)
	# Настил под большим козырьком без порога на подходе.
	wood.box(Vector3(.8,.009,0.),Vector3(8.43,.076,9.35),BEAM)
	_collision(Vector3(.8,-.012,0.),Vector3(8.43,.15,9.35))
	for j in 42:
		wood.box(Vector3(-.25,.04,-4.55+.222*j),Vector3(6.31,.048,.216),CHEST.darkened(rng.randf_range(.13,.36)))
	g.box(Vector3(.8,3.65,0.),Vector3(8.42,.15,9.24),BEAM)
	for z in [-4.56,-2.496,0.,2.496,4.56]:
		wood.box(Vector3(.0,1.83,z),Vector3(.25,3.66,.214),JUNIPER)
		wood.box(Vector3(-.13,1.87,z),Vector3(.042,3.41,.131),IVORY)
		for y in [.87,2.52,2.73]:
			wood.box(Vector3(-.103,y,z),Vector3(.218,.091,.264),OCTOBER)
	for s in [-1.,1.]:
		var z:float=s*3.55
		wood.box(Vector3(0.,1.84,z),Vector3(.19,3.67,1.98),JUNIPER)
		for j in 18:
			wood.box(Vector3(-.107,.10+.2*j,z),Vector3(.065,.191,1.968),WATER.darkened(rng.randf_range(.0,.12)))
		_counter(s*1.25)
	_posted_times()
	_study()
	_canopy()
	_roof()
	var desk:=_at(.54,.064,1.25)
	crew("sonya",[[desk,HALL_TURN+1.57,"watch",5.5],[desk,HALL_TURN+1.6,"write",5.8],[desk,HALL_TURN+1.9,"read",4.7]])
	var second:=_at(.54,.064,-1.25)
	var window:=BUS+Basis(Vector3.UP,BUS_TURN)*Vector3(-.84,.46,.81)
	crew("raya",[[second,HALL_TURN+1.24,"talk",5.],[second,HALL_TURN+1.71,"write",8.2]],
			[[window,BUS_TURN+1.57,"wave",3.9],[window,BUS_TURN+1.57,"watch",3.8]])
	_frame()
	# Области укрытия уложены вдоль диагональной кромки навеса.
	for z in [-2.46,.0,2.46]:
		shelter(HALL+Basis(Vector3.UP,HALL_TURN)*Vector3(-1.59,1.55,z),Vector3(3.35,3.4,3.46))

func _counter(z:float)->void:
	wood.box(Vector3(0.,.511,z),Vector3(.21,1.024,2.39),WATER)
	for j in 10:
		wood.box(Vector3(-.123,.54,z-1.026+.228*j),Vector3(.06,.778,.218),JUNIPER)
	wood.box(Vector3(0.,2.979,z),Vector3(.18,1.27,2.47),WATER)
	wood.box(Vector3(-.173,1.011,z),Vector3(.62,.096,2.43),WALL)
	g.box(Vector3(-.487,1.028,z),Vector3(.037,.038,2.39),GOLD)
	_collision(Vector3(-.223,.558,z),Vector3(.452,.99,2.395))
	wood.box(Vector3(-.14,2.405,z),Vector3(.182,.157,2.45),IVORY)
	light.box(Vector3(-.14,2.651,z),Vector3(.042,.294,2.23),HONEY.darkened(.14))
	for i in range(-2,3):
		wood.box(Vector3(-.17,2.65,z+.383*i),Vector3(.063,.321,.054),BEAM)
	wood.box(Vector3(-.122,3.096,z),Vector3(.096,.444,1.831),JUNIPER)
	_label("КАССА" if z<.0 else "ДЕЖУРНАЯ",Vector3(-.176,3.1,z),.174,IVORY)
	for side in [-1.,1.]:
		# Боковые стёкла оставляют середину окна открытой.
		glass.box(Vector3(-.053,1.706,z+side*.96),Vector3(.024,1.3,.33),GLINT)
		wood.box(Vector3(-.072,1.735,z+side*.78),Vector3(.067,1.359,.073),IVORY)
	# Пачка билетов, окошко кассового штампа и чай в подстаканнике.
	var slip:=Vector3(-.258,1.077,z-.45)
	g.box(slip,Vector3(.248,.038,.354),PAPER)
	for j in 5:g.box(slip+Vector3(.013*j-.067,.019,j*.055-.124),Vector3(.097,.005,.01),TEAL)
	var handle:=Vector3(-.191,1.056,z+.566)
	g.drum(handle+Vector3.UP*.079,.062,.157,TIN,12,.074)
	g.drum(handle+Vector3.UP*.16,.066,.007,WALL,12)
	g.drum(handle+Vector3.UP*.089,.071,.016,GOLD,12)
	g.rod(handle+Vector3(.0,.035,.057),handle+Vector3(.0,.135,.11),.027,BRASS)
	g.rod(handle+Vector3(.0,.135,.067),handle+Vector3(.0,.135,.11),.027,BRASS)
	var stamp:=Vector3(-.127,1.059,z-.686)
	g.box(stamp+Vector3.UP*.02,Vector3(.12,.044,.17),IRON)
	g.drum(stamp+Vector3.UP*.078,.033,.08,WALL,8)
	g.drum(stamp+Vector3.UP*.129,.047,.038,ROSE,8)

func _posted_times()->void:
	wood.box(Vector3(-.18,1.666,3.5),Vector3(.113,1.697,1.681),BEAM)
	g.box(Vector3(-.245,1.688,3.5),Vector3(.042,1.561,1.576),GOLD)
	g.box(Vector3(-.27,1.695,3.5),Vector3(.025,1.502,1.51),PAPER)
	g.box(Vector3(-.289,2.242,3.5),Vector3(.019,.298,1.512),FASCIA)
	_label("РАСПИСАНИЕ",Vector3(-.303,2.242,3.5),.136,IVORY)
	_label("ПОСЛЕДНИЙ АВТОБУС",Vector3(-.306,1.947,3.495),.088,FASCIA)
	for i in 4:
		var y:=1.834-.214*i
		g.box(Vector3(-.287,y,3.5),Vector3(.014,.012,1.39),BRICK)
		g.box(Vector3(-.29,y-.117,3.5),Vector3(.013,.161,1.323),IVORY if i%2==0 else TRIM)
		g.box(Vector3(-.3,y-.11,2.968),Vector3(.03,.079,.102),ROSE if i==3 else WATER)
		_label(["Гараж","Вокзал","Нижняя площадка","Завод"][i],Vector3(-.309,y-.113,3.568),.083,PRINT)
	_focus("timetable","Прочитать расписание",Vector3(-.27,1.688,3.5),Vector3(.215,1.768,1.698))

func _study()->void:
	# Дверь в служебный отсек, почтовые ячейки и карта на дальней стене.
	wood.box(Vector3(-.187,1.3,-3.527),Vector3(.126,2.58,1.461),IVORY)
	wood.box(Vector3(-.248,1.263,-3.527),Vector3(.043,2.45,1.279),JUNIPER)
	for y in [.684,1.984]:
		wood.box(Vector3(-.284,y,-3.527),Vector3(.041,.733,.976),WATER)
		g.box(Vector3(-.302,y,-3.527),Vector3(.034,.64,.871),JUNIPER)
	g.box(Vector3(-.32,1.431,-3.527),Vector3(.04,.287,.903),BEAM)
	_label("СЛУЖЕБНОЕ",Vector3(-.343,1.429,-3.527),.087,IVORY)
	g.tube(Vector3(-.265,1.095,-3.021),Vector3(-.407,1.095,-3.021),.032,.04,GOLD)
	g.rod(Vector3(-.39,1.095,-3.021),Vector3(-.39,1.095,-3.197),.054,BRASS)
	for side in [-1.,1.]:
		var z:float=side*2.068
		wood.box(Vector3(4.622,1.426,z),Vector3(.38,2.523,1.84),BEAM)
		for row in 5:
			for col in 4:
				var p:=Vector3(4.42,.448+.453*row,z-.671+col*.449)
				wood.box(p,Vector3(.15,.373,.395),CHEST)
				g.box(p+Vector3(-.09,.0,.0),Vector3(.053,.108,.216),PAPER)
				g.box(p+Vector3(-.118,-.09,.0),Vector3(.056,.026,.097),BRASS)
	g.box(Vector3(4.732,1.746,.0),Vector3(.068,1.309,1.931),PAPER)
	g.rod(Vector3(4.691,1.23,-.83),Vector3(4.691,1.931,-.241),.039,ROSE)
	g.rod(Vector3(4.691,1.931,-.241),Vector3(4.691,1.931,.854),.039,ROSE)
	bulb(_at(1.049,2.52,.04),2.34,4.546,Color("#ffdd9c"),true)

func _canopy()->void:
	for z in [-4.31,4.31]:
		var p:=Vector3(-3.12,.0,z)
		wood.box(p+Vector3.UP*1.828,Vector3(.178,3.686,.174),JUNIPER)
		_collision(p+Vector3.UP*1.77,Vector3(.235,3.54,.235))
		g.box(p+Vector3.UP*.176,Vector3(.345,.418,.348),TIN)
		for h in [.442,.541,2.482,3.235]:
			wood.box(p+Vector3.UP*h,Vector3(.246,.066,.238),IVORY)
		for side in [-1.,1.]:
			if z*side>0.:continue
			wood.rod(p+Vector3(.0,2.573,.0),p+Vector3(.0,3.508,side*.894),.124,WATER)
			for k in 4:
				var y:=2.86+.146*k
				wood.box(p+Vector3(.0,y,side*(.161+.147*k)),Vector3(.156,.051,.292),OCTOBER)
		wood.rod(p+Vector3(.0,2.761,.0),p+Vector3(.82,3.451,.0),.147,WATER)
	wood.box(Vector3(-3.135,3.543,.0),Vector3(.225,.216,9.556),JUNIPER)
	# Свет вдоль окон отлично виден из-под опоры канатной дороги.
	for z in [-2.14,2.14]:
		var p:=Vector3(-1.569,3.348,z)
		g.tube(p,p+Vector3.UP*.247,.017,.017,IRON,6)
		g.drum(p,.264,.216,WATER,13,.092)
		light.ellipsoid(p-Vector3.UP*.12,Vector3(.133,.118,.137),GLINT,9,4)
		bulb(_at(-1.569,2.61,z),2.468,5.25,Color("#ffdda1"),true)
	# Путевой указатель над входом под козырёк, с изображением ольховой ветки.
	wood.box(Vector3(-3.409,3.422,.0),Vector3(.222,.991,5.794),IVORY)
	wood.box(Vector3(-3.54,3.422,.0),Vector3(.104,.823,5.632),FASCIA)
	_label("ОЛЬХОВАЯ",Vector3(-3.601,3.424,.0),.515,GLINT,84.)
	for s in [-1.,1.]:
		var p:=Vector3(-3.599,3.378,s*2.437)
		g.rod(p-Vector3(.0,.236,s*.124),p+Vector3(.0,.298,s*.103),.029,IVORY)
		for i in 3:
			var side:=1 if i%2 else -1
			var a:=p+Vector3(.0,-.099+i*.113,s*((-.097+.07*i)+side*.054))
			g.tube(a,a+Vector3(.0,.082,.141*side*s),.051,.004,GOLD,7)

func _roof()->void:
	var rise:=2.76
	# С пружинными кошками на крышу можно запрыгнуть с соседней опоры.
	# Сплошной призматический объём не оставляет пустого чердака.
	var shape:=ConvexPolygonShape3D.new()
	var profile:=PackedVector3Array()
	for x in [-3.833,5.428]:
		profile.append(Vector3(x,6.722,.0))
		for s in [-1.,1.]:
			profile.append(Vector3(x,3.577,s*5.214))
			profile.append(Vector3(x,3.866,s*5.214))
	shape.points=profile
	var top:=CollisionShape3D.new()
	top.shape=shape
	top.transform=Transform3D(g.basis,g.offset)
	touch.add_child(top)
	for side in [-1.,1.]:
		var peak:=Vector3(.812,3.667+rise,0.)
		var edge:=Vector3(.812,3.615,side*5.106)
		var rot:=Basis(Vector3.RIGHT,side*atan2(peak.y-edge.y,5.106))
		var middle:=(peak+edge)*.5
		var span:=edge.distance_to(peak)
		g.box(middle,Vector3(8.997,.222,span+.11),JUNIPER,rot)
		g.box(middle+rot.y*.171,Vector3(9.058,.233,span+.13),SNOW,rot)
		for x in [-3.78,5.421]:
			wood.box(Vector3(x,middle.y,middle.z),Vector3(.149,.296,span+.19),WATER,rot)
			wood.box(Vector3(x,middle.y,middle.z)+rot.y*.026,Vector3(.157,.085,span+.194),IVORY,rot)
			g.box(Vector3(x,middle.y,middle.z)+rot.y*.211,Vector3(.193,.133,span+.188),SNOW,rot)
		for x in [-3.378,4.957]:
			wood.tri(Vector3(x,3.655,.0),Vector3(x,3.655,side*4.935),Vector3(x,6.485,.0),WATER)
			wood.rod(Vector3(x,3.641,side*4.926),Vector3(x,6.353,.0),.193,JUNIPER)
		for j in 9:
			g.ellipsoid(edge+Vector3(j*1.044-4.,.176,.062*side),Vector3(.62,.14,.196),SNOW,7,3)
		# Разную длину сосулек видно снизу с настила.
		for j in 23:
			var tip:=edge+Vector3(-4.37+j*.393,.097,.067*side)
			g.tube(tip,tip-Vector3.UP*rng.randf_range(.17,.61),rng.randf_range(.021,.06),.0,SNOW,5)
		for k in 6:
			var l:float=.599+.42*k
			var h:=6.219-l*.598
			wood.rod(Vector3(-3.43,3.723,l*side),Vector3(-3.43,h,l*side),.093,IVORY)
	# Веерное слуховое окно под коньком.
	var pane:=Vector3(-3.533,4.774,.0)
	for row in [[.824,.08,JUNIPER],[.729,.121,IVORY],[.651,.144,HONEY]]:
		var mesh=light if row[2]==HONEY else wood
		mesh.tube(pane,pane-Vector3.RIGHT*row[1],row[0],row[0],row[2],28)
	for i in 10:
		var ray:=Vector3(.0,cos(i*PI*.2),sin(i*PI*.2))
		wood.rod(pane-Vector3.RIGHT*.153,pane-Vector3.RIGHT*.153+ray*.688,.046,JUNIPER)
	g.tube(pane-Vector3.RIGHT*.18,pane-Vector3.RIGHT*.21,.122,.138,BRASS,16)
	g.box(Vector3(3.846,5.502,-2.393),Vector3(.625,2.58,.743),BRICK)
	for h in [5.684,6.341,6.771]:
		g.box(Vector3(3.846,h,-2.393),Vector3(.751,.144,.86),BEAM)
	g.box(Vector3(3.846,6.868,-2.393),Vector3(.783,.106,.882),SNOW)
	g.drum(Vector3(-2.436,7.195,.0),.031,1.22,BRASS,8)
	var flag:=G.new()
	flag.tri(Vector3.ZERO,Vector3(.0,.094,-.937),Vector3(.0,-.424,.0),CLAY)
	_pennant=flag.node(shell,surface("cloth"))
	_pennant.position=_at(-2.436,7.728,.0)

func _lower_platform()->void:
	# Информационная тумба на нижней площадке не занимает место фермы
	# подвесной дороги, которая в игре переключается при восстановлении.
	_frame(Vector3(21.534,0.,-.121),.0)
	var dims:=Vector3(.628,2.351,2.461)
	_collision(Vector3(.0,1.193,.0),dims)
	g.box(Vector3(.0,1.192,.0),dims,JUNIPER)
	g.box(Vector3(-.211,.281,.0),Vector3(.363,.489,2.56),TIN)
	for s in [-1.,1.]:
		g.box(Vector3(-.324,1.452,s*1.173),Vector3(.141,2.744,.148),ROSE)
		for y in [.622,2.199]:
			g.box(Vector3(-.324,y,s*1.173),Vector3(.18,.091,.192),IVORY)
		g.rod(Vector3(-.34,2.212,s*1.172),Vector3(-1.,2.71,s*1.172),.081,JUNIPER)
	# Эмалированная схема у опоры. Цветные точки отмечают сами места,
	# порядок движения автобуса появляется на его отдельной табличке.
	g.box(Vector3(-.335,1.476,.0),Vector3(.079,1.613,2.146),GOLD)
	g.box(Vector3(-.398,1.476,.0),Vector3(.057,1.547,2.068),IVORY)
	g.box(Vector3(-.434,2.063,.0),Vector3(.029,.338,2.063),JUNIPER)
	_label("ПЛАН ПЛОЩАДИ",Vector3(-.46,2.061,.0),.142,GLINT)
	g.box(Vector3(-.431,.797,.0),Vector3(.02,.173,2.05),WATER)
	_label("НИЖНЯЯ ПЛОЩАДКА",Vector3(-.45,.792,.0),.091,IVORY)
	var pins:=[Vector3(-.456,1.371,-.721),Vector3(-.456,1.588,.0),Vector3(-.456,1.165,.0),Vector3(-.456,1.371,.721)]
	for leg in [[0,1],[0,2],[1,2],[1,3],[2,3]]:
		g.rod(pins[leg[0]],pins[leg[1]],.019,BRASS,.041)
	for i in 4:
		var a:Vector3=pins[i]
		g.tube(a-Vector3.RIGHT*.01,a-Vector3.RIGHT*.035,.078,.078,ROSE if i==2 else JUNIPER,14)
		g.tube(a-Vector3.RIGHT*.034,a-Vector3.RIGHT*.042,.038,.038,IVORY,12)
		_label(["Гараж","Вокзал","Канатка","Завод"][i],a+Vector3(-.033,[-.168,.171,-.15,-.168][i],.0),.093,PRINT)
	_focus("map","Рассмотреть план площади",Vector3(-.422,1.531,.0),Vector3(.191,1.604,2.18))
	g.box(Vector3(-.387,2.525,.0),Vector3(.343,.522,2.5),ROSE)
	_label("КАНАТНАЯ ДОРОГА",Vector3(-.563,2.498,.0),.164,GLINT,40.)
	g.box(Vector3(-.559,2.799,.0),Vector3(1.861,.119,3.073),TIN)
	g.box(Vector3(-.559,2.905,.0),Vector3(1.893,.148,3.108),SNOW)
	_collision(Vector3(-.559,2.855,.0),Vector3(1.893,.243,3.108))
	light.box(Vector3(-.989,2.72,.0),Vector3(.122,.073,1.785),GLINT)
	bulb(_at(-1.152,2.415,.0),1.10,3.58,Color("#ffddba"),true)
	_frame()

func _coach()->void:
	_frame(BUS,BUS_TURN)
	# Автобус с низким полом. Проём перед Раей открыт для луча прицела.
	_collision(Vector3(.0,.664,.0),Vector3(2.449,1.406,8.666))
	_collision(Vector3(.06,1.952,-2.253),Vector3(2.29,1.252,3.836))
	_collision(Vector3(.06,1.952,2.856),Vector3(2.29,1.252,2.939))
	_collision(Vector3(.691,1.952,.50),Vector3(.948,1.252,1.84))
	_collision(Vector3(.0,2.675,.0),Vector3(2.384,.273,8.393))
	_collision(Vector3(.372,3.072,-1.024),Vector3(1.158,.44,1.59))
	g.box(Vector3(.0,.355,.0),Vector3(1.93,.275,8.683),RUBBER)
	g.box(Vector3(.0,.432,.0),Vector3(2.326,.054,8.562),GREY)
	g.box(Vector3(.0,2.607,.0),Vector3(2.406,.273,8.483),IVORY)
	g.box(Vector3(.0,2.779,.0),Vector3(2.321,.122,8.323),SNOW)
	for side in [-1.,1.]:
		var x:float=1.19*side
		g.box(Vector3(x,.836,.0),Vector3(.092,.758,8.591),CLAY)
		g.box(Vector3(x,1.269,.0),Vector3(.105,.254,8.674),IVORY)
		g.box(Vector3(x,1.388,.0),Vector3(.109,.05,8.707),JUNIPER)
		g.box(Vector3(.0,.836,side*4.244),Vector3(2.323,.758,.119),CLAY)
		g.box(Vector3(.0,1.269,side*4.244),Vector3(2.325,.254,.123),IVORY)
		g.box(Vector3(x,2.624,0.),Vector3(.117,.16,8.549),ROSE)
		g.box(Vector3(x,.511,.0),Vector3(.095,.064,8.649),TIN)
		for z in [-3.666,-2.17,-.66,.794,2.301,3.587]:
			if side<0. and z==.794:continue
			g.box(Vector3(x,1.919,z),Vector3(.062,1.152,1.422 if absf(z)<3. else 1.195),RUBBER)
			g.box(Vector3(1.223*side,1.919,z),Vector3(.02,1.032,1.311 if absf(z)<3. else 1.111),WATER)
			glass.box(Vector3(1.234*side,1.919,z),Vector3(.013,1.033,1.312 if absf(z)<3. else 1.111),GLINT)
			g.box(Vector3(1.241*side,2.153,z),Vector3(.03,.036,1.32 if absf(z)<3. else 1.116),TIN)
		for z in [-4.25,-3.04,-1.433,.064,1.527,3.016,4.212]:
			g.box(Vector3(x,1.902,z),Vector3(.105,1.227,.146),IVORY)
		for z in [-2.814,2.725]:_wheel(x,z)
		for z in [-1.482,-.247,1.019]:
			g.box(Vector3(1.223*side,.849,z),Vector3(.034,.482,1.167),ROSE)
			g.box(Vector3(1.241*side,.84,z),Vector3(.013,.435,1.114),CLAY)
			g.box(Vector3(1.253*side,.971,z),Vector3(.03,.052,.247),BRASS)
		g.box(Vector3(.0,.395,side*4.371),Vector3(2.494,.192,.192),TIN)
		g.box(Vector3(.0,.404,side*4.471),Vector3(1.922,.054,.053),RUBBER)
		g.box(Vector3(.0,.688,side*4.312),Vector3(.648,.164,.099),IVORY)
		for j in 3:
			g.box(Vector3(.0,.87+.076*j,side*4.316),Vector3(1.276,.042,.113),JUNIPER)
		for z in [-4.294,4.294]:
			var p:=Vector3(.97*side,.943,z)
			var lens:=p+Vector3(.0,.0,signf(z)*.106)
			g.tube(p,lens,.178,.164,TIN,14)
			light.tube(lens,lens+Vector3(.0,.0,signf(z)*.037),.131,.138,GLINT if z<.0 else CLAY,14)
		# Стёкла кабины утоплены под козырёк, по стеклу лежат дворники.
		var rot:=Basis(Vector3.RIGHT,.095)
		g.box(Vector3(side*.574,1.925,-4.264),Vector3(1.136,1.075,.079),WATER,rot)
		glass.box(Vector3(side*.574,1.925,-4.313),Vector3(1.127,1.066,.022),GLINT,rot)
		g.rod(Vector3(side*.375,1.463,-4.432),Vector3(side*.913,1.904,-4.338),.033,RUBBER)
		g.rod(Vector3(side*.69,1.615,-4.403),Vector3(side*1.05,2.161,-4.349),.053,RUBBER)
		g.rod(Vector3(x,2.355,-4.156),Vector3(x*1.298,2.159,-4.409),.043,IRON)
		g.box(Vector3(x*1.298,2.026,-4.409),Vector3(.171,.333,.08),RUBBER)
		g.box(Vector3(x*1.298,2.026,-4.365),Vector3(.136,.281,.018),TIN)
		g.box(Vector3(x*.906,2.949,.0),Vector3(.044,.045,5.61),TIN)
		for j in 5:
			g.box(Vector3(x*.906,2.855,j*1.369-2.738),Vector3(.034,.286,.034),IRON)
	g.box(Vector3(.0,1.935,-4.361),Vector3(.073,1.148,.06),TIN,Basis(Vector3.RIGHT,.095))
	g.box(Vector3(.0,1.941,4.237),Vector3(2.28,1.075,.038),WATER)
	g.box(Vector3(.0,2.525,-4.292),Vector3(2.056,.29,.097),JUNIPER)
	caption("ОЛЬХОВАЯ",_at(.0,2.517,-4.35),.184,BUS_TURN+PI,GLINT,26.,true)
	g.box(Vector3(-1.276,1.681,ROUTE_Z),Vector3(.046,.469,2.249),JUNIPER)
	light.box(Vector3(-1.307,1.681,ROUTE_Z),Vector3(.026,.397,2.19),PAPER)
	_route_sign=_label("Канатка → Вокзал",Vector3(-1.328,1.687,ROUTE_Z),.172,PRINT,28.)
	_focus("bus","Осмотреть маршрутную табличку",Vector3(-1.314,1.668,ROUTE_Z),Vector3(.198,.63,2.334))
	# Скамья на дальней стороне салона, светильник и поручни.
	g.box(Vector3(.764,1.456,.73),Vector3(.648,.196,1.252),FASCIA)
	g.box(Vector3(.866,1.724,1.33),Vector3(.474,.831,.096),FASCIA)
	g.box(Vector3(.0,2.452,.699),Vector3(.696,.066,1.293),IVORY)
	light.box(Vector3(.0,2.411,.699),Vector3(.378,.044,1.021),GLINT)
	g.tube(Vector3(-.553,2.311,.008),Vector3(-.553,2.311,1.53),.027,.027,BRASS,8)
	bulb(_at(-1.803,2.115,.497),.988,3.546,Color("#ffe0b6"),true)
	bulb(_at(-1.136,1.008,-4.595),1.739,5.463,GLINT)
	_folding_doors()
	var blinker:=G.new()
	blinker.tube(Vector3.ZERO,Vector3.FORWARD*.065,.081,.079,Color("#ffb22d"),10)
	_turn_signal=blinker.node(shell,G.material(true),false)
	_turn_signal.position=_at(-.966,1.231,-4.343)
	_turn_signal.rotation.y=BUS_TURN
	for s in [-1.,1.]:
		# Две глубокие колеи в снегу уходят за лесок.
		for j in 51:
			g.box(Vector3(s*1.034,.009,3.18+j*.195),Vector3(.244,.032,.141),SILT)
	var driver:=_at(-1.902,0.,-4.214)
	crew("anton",[[driver,BUS_TURN+1.79,"watch",6.5],[driver,BUS_TURN-1.49,"work",3.4],
			[_at(-1.801,0.,-5.31),BUS_TURN-2.39,"watch",4.1]])
	_frame()

func _reserved_seat()->void:
	# Уходя на рейс, Рая закрывает свою кассу и оставляет шарф на скамье.
	var details:=G.new()
	details.place(HALL,HALL_TURN)
	var sign:=Vector3(-.171,1.824,-1.25)
	details.box(sign,Vector3(.059,.319,1.144),FASCIA)
	details.box(sign+Vector3.LEFT*.034,Vector3(.019,.264,1.088),PAPER)
	for s in [-1.,1.]:
		details.rod(sign+Vector3(.0,.144,s*.454),sign+Vector3(.0,.533,.0),.014,BEAM)
		details.drum(sign+Vector3(.0,.149,s*.454),.022,.032,BRASS,8)
	details.place(BUS,BUS_TURN)
	details.box(Vector3(.684,1.582,.616),Vector3(.587,.062,.358),HONEY)
	details.box(Vector3(.42,1.406,.616),Vector3(.057,.381,.349),HONEY)
	for j in 3:
		details.box(Vector3(.387,1.378+j*.071,.616),Vector3(.016,.039,.352),ROSE if j!=1 else IVORY)
	for i in 9:
		var p:=Vector3(.414,1.223,.455+i*.04)
		details.rod(p,p+Vector3(-.015,-.079-i%3*.008,.009),.016,HONEY)
	_on_break=details.node(shell,surface("cloth"))
	_on_break.visibility_range_end=26.
	var words:=caption("ПЕРЕРЫВ",HALL+Basis(Vector3.UP,HALL_TURN)*(sign+Vector3.LEFT*.054),
			.161,HALL_TURN-PI*.5,FASCIA,17.,true)
	words.reparent(_on_break)
	_on_break.visible=false

func _fax()->void:
	# Снимок на полке у стакана. Размеры взяты по ширине кассовых билетов.
	var paper:=G.new()
	paper.place(HALL,HALL_TURN)
	var p:=Vector3(-.29,1.173,1.457)
	paper.box(p+Vector3(.034,-.108,.0),Vector3(.20,.012,.341),IVORY)
	paper.box(p+Vector3(.011,.0,.0),Vector3(.009,.223,.324),PAPER)
	paper.box(p+Vector3(.003,.012,.0),Vector3(.007,.16,.292),SILT)
	paper.box(p+Vector3(-.002,-.04,.0),Vector3(.006,.056,.293),TIN)
	for s in [-1.,1.]:
		paper.rod(p+Vector3(-.006,-.047,.042+s*.037),p+Vector3(-.006,.039,.042+s*.022),.005,PRINT)
	paper.box(p+Vector3(-.006,.031,.042),Vector3(.008,.05,.058),BEAM)
	paper.box(p+Vector3(-.006,.059,.042),Vector3(.008,.009,.074),PRINT)
	paper.box(p+Vector3(-.006,-.086,.034),Vector3(.006,.006,.202),TIN)
	paper.box(p+Vector3(.086,-.108,-.123),Vector3(.04,.035,.057),PRINT)
	_copy=paper.node(shell,surface("cloth"))
	_copy.visibility_range_end=13.
	_copy.visible=false

func fax(arrived:bool)->void:
	_copy.visible=arrived

func _folding_doors()->void:
	# Две створки с узкими нижними стёклами. Подножки со следами снега.
	g.box(Vector3(-1.258,1.441,-.652),Vector3(.087,2.172,1.212),RUBBER)
	for s in [-1.,1.]:
		var z:float=-.652+s*.286
		g.box(Vector3(-1.305,1.44,z),Vector3(.039,2.081,.541),IVORY)
		for y in [.881,1.921]:
			g.box(Vector3(-1.328,y,z),Vector3(.024,.901,.439),RUBBER)
			g.box(Vector3(-1.345,y,z),Vector3(.015,.804,.377),WATER)
			glass.box(Vector3(-1.361,y,z),Vector3(.011,.807,.379),GLINT)
		for y in [.596,1.303,2.302]:
			g.box(Vector3(-1.336,y,z+s*.224),Vector3(.064,.061,.092),TIN)
	g.box(Vector3(-1.282,.281,-.652),Vector3(.315,.086,1.212),TIN)
	g.box(Vector3(-1.416,.312,-.652),Vector3(.036,.073,1.212),HONEY)
	for j in 9:
		g.box(Vector3(-1.295,.333,-1.147+j*.116),Vector3(.197,.022,.042),IRON)
	# Связки лыж на верхней раме и чехол с двумя ремнями.
	for j in 4:
		var x:float=-.738+j*.143
		var shade:=ROSE if j<2 else TEAL
		wood.box(Vector3(x,2.917,1.199),Vector3(.115,.046,2.123),shade)
		wood.rod(Vector3(x,2.917,.139),Vector3(x,3.087,-.103),.115,shade,.049)
		g.box(Vector3(x,2.975,1.222),Vector3(.097,.076,.279),IRON)
		for z in [.51,1.831]:g.box(Vector3(x,2.944,z),Vector3(.138,.034,.084),BEAM)
	wood.box(Vector3(.372,3.072,-1.024),Vector3(1.158,.44,1.59),WATER)
	g.box(Vector3(.372,3.287,-1.024),Vector3(1.147,.062,1.613),SNOW)
	for z in [-1.482,-.562]:
		g.box(Vector3(.372,3.079,z),Vector3(1.195,.479,.072),WALL)
		g.box(Vector3(-.239,3.028,z),Vector3(.035,.124,.111),BRASS)

func _wheel(x:float,z:float)->void:
	var wheel:=Vector3(x,.474,z)
	var axis:=Vector3.RIGHT*signf(x)
	g.tube(wheel-axis*.176,wheel+axis*.174,.481,.481,RUBBER,18)
	g.tube(wheel+axis*.174,wheel+axis*.189,.276,.279,TIN,14)
	g.tube(wheel+axis*.189,wheel+axis*.214,.116,.113,JUNIPER,10)
	for j in 6:
		var a:=wheel+axis*.19+Vector3(.0,.188*sin(PI*j/3.),.188*cos(PI*j/3.))
		g.tube(a,a+axis*.019,.035,.032,IRON,6)
	var prev:=wheel+axis*.106+Vector3.BACK*.584
	for i in range(1,13):
		var a:=PI*i/12.
		var p:=wheel+axis*.106+Vector3(.0,.594*sin(a),.584*cos(a))
		g.rod(prev,p,.072,JUNIPER,.084)
		if i>=3 and i<=10:g.rod(prev+Vector3.UP*.057,p+Vector3.UP*.057,.091,SNOW,.036)
		prev=p

func _news()->void:
	_frame(KIOSK,KIOSK_TURN)
	_collision(Vector3(1.91,1.389,.0),Vector3(1.756,2.822,3.588))
	_collision(Vector3(.506,.453,.0),Vector3(1.063,.968,1.979))
	_collision(Vector3(.0,2.573,.0),Vector3(.218,.492,3.59))
	for side in [-1.,1.]:
		_collision(Vector3(.51,1.389,side*1.361),Vector3(1.154,2.822,.921))
	wood.box(Vector3(2.792,1.389,0.),Vector3(.126,2.822,3.539),JUNIPER)
	wood.box(Vector3(1.424,.006,0.),Vector3(2.84,.086,3.587),WALL)
	wood.box(Vector3(.0,.489,.0),Vector3(.154,.984,3.561),WATER)
	wood.box(Vector3(-.155,.976,.0),Vector3(.601,.115,3.685),BEAM)
	_collision(Vector3(-.195,.524,.0),Vector3(.502,1.043,3.655))
	for s in [-1.,1.]:
		wood.box(Vector3(1.419,1.392,1.753*s),Vector3(2.847,2.827,.112),WATER)
		for j in 13:
			wood.box(Vector3(1.422,.101+j*.212,1.814*s),Vector3(2.853,.205,.048),JUNIPER.lerp(WATER,rng.randf_range(.1,.8)))
		for x in [.0,2.81]:
			wood.box(Vector3(x,1.405,1.762*s),Vector3(.155,2.859,.165),IVORY)
		wood.box(Vector3(.0,1.71,1.364*s),Vector3(.077,1.415,.671),WATER)
		wood.box(Vector3(-.066,1.726,.978*s),Vector3(.132,1.374,.087),IVORY)
		for row in 3:
			var p:=Vector3(-.073,1.274+row*.416,1.338*s)
			g.box(p,Vector3(.062,.371,.507),[IVORY,PAPER,HONEY][row])
			g.box(p+Vector3(-.045,.121,0.),Vector3(.024,.043,.461),[ROSE,WATER,BEAM][row])
			g.box(p+Vector3(-.047,.008,-.099),Vector3(.028,.127,.195),[WALL,BRASS,TEAL][row])
			for j in 4:g.box(p+Vector3(-.054,.046-.049*j,.113),Vector3(.025,.013,.149),PRINT)
		# Стопки газет на верёвках за окном.
		for j in 4:
			var p:=Vector3(2.384,.736+.38*j,.96*s)
			wood.box(p,Vector3(.674,.09,1.668),CHEST)
			g.box(p+Vector3(.0,.161,-.052),Vector3(.587,.257,1.239),PAPER.darkened(j*.06))
			for z in [-.344,.344]:
				g.box(p+Vector3(.0,.171,z),Vector3(.614,.27,.024),WALL)
	var post:=Vector3(-.247,1.057,.51)
	g.box(post,Vector3(.324,.048,.367),IVORY)
	for j in 9:
		g.box(post+Vector3(j*.032-.125,.031,.0),Vector3(.004,.012,.311),PRINT)
		g.box(post+Vector3(.0,.031,j*.037-.148),Vector3(.252,.012,.004),PRINT)
		if j%2==0:g.box(post+Vector3(.051*sin(j),.032,.037*j-.13),Vector3(.031,.01,.037),PRINT)
	g.rod(post+Vector3(.141,.044,-.086),post+Vector3(.04,.044,.142),.011,OCTOBER)
	g.box(Vector3(.0,2.581,.0),Vector3(.212,.494,3.643),ROSE)
	_label("Г А З Е Т Ы",Vector3(-.12,2.579,.0),.309,GLINT,28.)
	g.box(Vector3(.994,2.871,0.),Vector3(4.234,.169,4.36),JUNIPER)
	g.box(Vector3(.994,3.026,0.),Vector3(4.27,.169,4.39),SNOW)
	_collision(Vector3(.994,2.957,.0),Vector3(4.27,.311,4.39))
	# Венец киоска с медной маковкой.
	for j in 8:
		var a:=PI*j*.25
		var b:=PI*(j+1)*.25
		var p:=Vector3(1.314,3.08,.0)
		var q:=p+Vector3.UP*.994
		var l:=p+Vector3(cos(a),0.,sin(a))*1.743
		var r:=p+Vector3(cos(b),0.,sin(b))*1.743
		g.tri(l,q,r,JUNIPER if j%2 else WATER)
		g.rod(l,q,.063,SNOW)
	g.drum(Vector3(1.314,4.183,.0),.104,.391,GOLD,8,.014)
	var feet:=_at(.42,.049,.015)
	crew("vendor",[[feet,KIOSK_TURN+1.482,"write",5.2],[feet,KIOSK_TURN+1.816,"talk",3.9]])
	# Читает у боковой витрины и метёт в сторону от очереди к окну.
	crew("cleaner",[[_at(-1.073,.0,1.323),KIOSK_TURN-1.54,"read",6.6],
			[_at(-1.938,.0,2.447),KIOSK_TURN+1.93,"sweep",4.7]])
	bulb(_at(-.327,2.147,.193),1.774,4.67,Color("#ffdca1"),true)
	_frame()

func _forecourt()->void:
	# Доски лежат только у входа и перед планом. На кольце их бы
	# раздавило автобусом, поэтому дальше видны вытоптанные в снегу следы.
	var paths:=preload("res://station/paths.gd").new()
	paths.rng.seed=149
	paths._trail([[11.81,.242],[13.477,-.337],[14.395,-2.681],[15.535,-4.856]],2.412)
	paths._trail([[11.87,.057],[14.488,.374],[18.16,.031],[20.331,-.015]],2.227)
	paths._trail([[14.087,.638],[15.92,2.966],[18.461,4.591],[22.043,4.344],[24.594,5.052],[25.145,7.63]],2.124)
	paths._trail([[19.053,.844],[20.01,2.104],[23.453,3.719],[25.11,4.891]],1.54)
	paths._trail([[13.316,-.241],[12.804,-3.594],[12.451,-7.03],[11.983,-10.51],[12.31,-13.737]],1.24)
	paths._trail([[15.896,2.771],[16.814,5.373],[16.582,8.938]],1.417)
	var mat:=ShaderMaterial.new()
	mat.shader=paths.PACKED
	var prints:=paths.tread.node(shell,mat,false)
	prints.position.y=.006
	prints.visibility_range_end=49.
	trail([Vector3(14.37,.0,-2.227),Vector3(17.634,.0,-5.844)],1.948)
	trail([Vector3(18.704,.0,-.09),Vector3(21.333,.0,-.09)],2.74)
	for v in [[13.53,-3.013,1.126,.31,.559],[18.35,-1.69,1.008,.268,.581],
			[13.97,4.802,1.046,.288,1.456],[19.1,10.604,1.726,.463,.664],
			[23.59,9.614,1.055,.351,.886],[23.34,-2.617,1.065,.391,.828]]:
		var bank:=Vector3(v[0],-.106,v[1])
		g.ellipsoid(bank,Vector3(v[2],v[3],v[4]),SNOW,10,5)
		g.ellipsoid(bank+Vector3(.32,.0,.203),Vector3(v[2]*.86,v[3]*.71,v[4]),SNOW,9,4)
	# Тупик: малый радиус служебной ветки и старый пружинный упор.
	var before:=HEAD
	var end:=CARGO_END
	var last:=before
	var stop:=Basis.IDENTITY
	for j in 24:
		var p:=_cargo_at((j+1.)/24.)
		var t:=(p-last).normalized()
		var rot:=Basis(Vector3.UP,atan2(t.x,t.z))
		if j==16:_luggage(p,atan2(t.x,t.z))
		wood.box(p+Vector3.UP*.017,Vector3(1.69,.122,.207),BEAM,rot)
		for side in [-1.,1.]:
			var a:Vector3=last+Vector3.UP*.119+stop.x*.587*side
			var b:Vector3=p+Vector3.UP*.119+rot.x*.587*side
			g.rod(a,b,.083,TIN,.104)
			g.rod(a+Vector3.UP*.056,b+Vector3.UP*.056,.112,IRON,.019)
		stop=rot
		last=p
	for side in [-1.,1.]:
		var a:Vector3=end+stop.x*.587*side
		g.rod(a-stop.z*1.168,a+Vector3.UP*.868,.134,IRON)
		g.rod(a,a+Vector3.UP*.967,.142,IRON)
	g.box(end+Vector3.UP*.878,Vector3(2.13,.263,.235),ROSE,stop)
	g.box(end+Vector3.UP*1.049,Vector3(2.188,.149,.27),SNOW,stop)
	solid(end+Vector3.UP*.503-stop.z*.37,Vector3(2.065,1.062,.971),stop)
	_landing()
	_motorcar()
	# Дуга скамеек у разъезда и хвойные куртины на кромке площади.
	_bench(Vector3(14.371,.0,4.719),2.71)
	_bench(Vector3(23.271,.0,9.245),-.952)
	_lamp_post(Vector3(12.336,.0,-10.71))
	_lamp_post(Vector3(21.63,.0,8.25))
	var grove:=[]
	for p in [Vector3(28.,0.,-13.),Vector3(26.56,0.,-9.16),Vector3(32.656,0.,-4.1),
			Vector3(14.7,.0,15.46),Vector3(19.07,.0,16.928),Vector3(23.32,0.,14.19),
			Vector3(34.85,0.,9.2),Vector3(35.544,0.,15.49),Vector3(33.217,0.,-15.239)]:
		var radius:=rng.randf_range(.685,1.201)
		grove.append(Transform3D(Basis(Vector3.UP,rng.randf_range(.0,6.26)).scaled(Vector3.ONE*radius),p))
		g.ellipsoid(p-Vector3.UP*.536,Vector3(2.729*radius,1.03,1.772),SNOW,10,5)
		solid(p+Vector3.UP*2.85,Vector3(.412,5.97,.412))
	preload("res://landmarks/grove.gd").batch(shell,grove,2,149)
	# Носильщик и два догоняющих его пассажира не пересекают стойки.
	for j in 3:
		var z:=2.912+j*.714
		var x:=19.23-1.483*j
		crew(["porter","granny","boy"][j],[
			[Vector3(x,.0,z),-1.62,"carry" if j==0 else "wave",.94],
			[Vector3(22.011-j*.84,.0,z+.268),-1.79,"watch" if j==0 else "talk",4.71],
			[Vector3(17.017-j*.27,.0,z+.268),1.57,"carry" if j==0 else "idle",3.29]])

func _lamp_post(origin:Vector3)->void:
	_frame(origin)
	g.drum(Vector3.UP*1.691,.081,3.495,JUNIPER,10,.041)
	g.drum(Vector3.UP*.316,.191,.742,JUNIPER,10,.139)
	for h in [.66,.751,2.264,2.611,3.384]:
		g.drum(Vector3.UP*h,.112 if h>2. else .161,.058,BRASS,10)
	_collision(Vector3.UP*1.65,Vector3(.292,3.454,.292))
	for side in [-1.,1.]:
		var tip:=Vector3(.0,3.133,side*.769)
		g.rod(Vector3.UP*2.563,tip-Vector3.UP*.281,.057,JUNIPER)
		g.rod(Vector3.UP*2.839,tip-Vector3.UP*.281,.086,JUNIPER)
		g.drum(tip-Vector3.UP*.224,.097,.142,BRASS,8,.192)
		light.ellipsoid(tip,Vector3(.179,.235,.179),GLINT,9,6)
		g.drum(tip+Vector3.UP*.205,.231,.191,JUNIPER,8,.069)
		g.drum(tip+Vector3.UP*.275,.218,.153,SNOW,8,.035)
	bulb(_at(.0,2.954,.0),2.785,6.83,Color("#ffc67d"))
	_frame()

func _luggage(origin:Vector3,angle:float)->void:
	# Чемоданы пассажиров прибыли на ручной путевой тележке.
	_frame(origin,angle)
	_collision(Vector3(.0,.624,.0),Vector3(1.465,1.263,1.764))
	wood.box(Vector3(.0,.428,.0),Vector3(1.512,.168,1.766),BEAM)
	for s in [-1.,1.]:
		for end in [-1.,1.]:
			var z:float=.584*end
			g.tube(Vector3(.47*s,.284,z),Vector3(.697*s,.284,z),.135,.135,IRON,9)
			g.tube(Vector3(.699*s,.284,z),Vector3(.737*s,.284,z),.058,.058,BRASS,8)
			g.box(Vector3(.711*s,.742,.831*end),Vector3(.063,.749,.062),JUNIPER)
		g.box(Vector3(.711*s,.851,.0),Vector3(.062,.081,1.759),ROSE)
		g.box(Vector3(.0,1.079,.831*s),Vector3(1.449,.067,.062),JUNIPER)
	for j in 3:
		var p:=Vector3(.018,.821,j*.532-.532)
		wood.box(p,Vector3(.998,.622,.421),[CHEST,WATER,BRICK][j])
		for side in [-1.,1.]:
			g.box(p+Vector3(.371*side,.0,.0),Vector3(.052,.639,.448),JUNIPER)
			g.box(p+Vector3(.104*side,.355,.0),Vector3(.038,.091,.032),BRASS)
		g.box(p+Vector3.UP*.397,Vector3(.222,.039,.037),WALL)
		if j==0:
			var knot:=p+Vector3(-.049,.397,.0)
			for s in [-1,1]:
				g.rod(knot,knot+Vector3(s*.096,.0,-.116),.039,Color("#62a968"))
				g.rod(knot+Vector3(s*.096,.0,-.116),knot+Vector3(s*.131,-.096,-.233),.038,Color("#62a968"))
			g.ellipsoid(knot,Vector3(.047,.046,.039),LIME,7,4)
		g.box(p+Vector3(-.496,.104,-.041),Vector3(.031,.177,.153),PAPER)
	_frame()

func _bench(origin:Vector3,angle:float)->void:
	_frame(origin,angle)
	_collision(Vector3(.0,.406,.0),Vector3(.612,.882,2.277))
	for s in [-1.,1.]:
		g.rod(Vector3(-.169,.0,.88*s),Vector3(.244,.923,.88*s),.079,JUNIPER)
		g.rod(Vector3(.233,.0,.88*s),Vector3(-.191,.481,.88*s),.079,JUNIPER)
	for j in 4:
		wood.box(Vector3(-.235+.139*j,.451,.0),Vector3(.123,.078,2.316),CHEST)
	for y in [.724,.892]:
		wood.box(Vector3(.191,y,.0),Vector3(.081,.143,2.343),WALL)
	g.box(Vector3(.191,.975,.0),Vector3(.129,.058,2.322),SNOW)
	_frame()

# Высадка на настиле у окна. Ни дрезина, ни её путь не входят в сохранение.
func stand()->Vector3:
	return Vector3(17.427,.084,-6.527)

func _cargo_at(t:float)->Vector3:
	return HEAD.bezier_interpolate(CARGO_A,CARGO_B,CARGO_END,t)

func _track_length()->float:
	# У собранного из кэша двора новый объект Curve3D. Восстанавливаем
	# только четыре точки пути, без повторного построения видимых рельсов.
	if _path.point_count==0:
		_path.bake_interval=.04
		var join:=_cargo_at(JUNCTION)
		var heading:=(_cargo_at(JUNCTION+.001)-_cargo_at(JUNCTION-.001)).normalized()
		_path.add_point(HEAD,Vector3.ZERO,(CARGO_A-HEAD)*JUNCTION)
		_path.add_point(join,-heading*.408,heading*1.615)
		_path.add_point(Vector3(13.834,.0,-10.715),Vector3(-.171,.0,-2.14),Vector3(.171,.0,2.14))
		_path.add_point(BUMPER,Vector3(-.103,.0,-1.34),Vector3.ZERO)
	return _path.get_baked_length()

func _at_rail(distance:float)->Transform3D:
	var q:=_path.sample_baked(distance)
	var tangent:=_path.sample_baked(distance+.165)-_path.sample_baked(distance-.165)
	return Transform3D(Basis(Vector3.UP,atan2(tangent.x,tangent.z)),q)

func _roll(fraction:float)->Transform3D:
	var distance:=lerpf(START_AT,_track_length()-STOP_SHORT,clampf(fraction,.0,1.))
	_trolley.transform=_at_rail(distance)
	for axle in _axles:axle.rotation.x=distance/.141
	return _trolley.transform

func ride_at(fraction:float)->Transform3D:
	if _standstill.collision_layer!=0:_standstill.collision_layer=0
	return _roll(fraction)

# Момент наезда определяется пройденным путём каждой из двух осей.
func axle_marks()->PackedFloat32Array:
	var limit:=_track_length()
	var x0:=_path.get_closest_offset(_cargo_at(JUNCTION))
	var count:=ceili((limit-x0)/.372)
	var marks:=PackedFloat32Array()
	for n in JOINTS:
		var joint:=lerpf(x0,limit,n/float(count))
		for end in [-HALF_BASE,HALF_BASE]:
			marks.append(inverse_lerp(START_AT,limit-STOP_SHORT,joint+end))
	return marks

func park()->void:
	_roll(1.)
	_standstill.collision_layer=1

func _landing()->void:
	var limit:=_track_length()
	var x0:=_path.get_closest_offset(_cargo_at(JUNCTION))
	var last:=_at_rail(x0)
	var count:=ceili((limit-x0)/.372)
	for i in count:
		var now:=_at_rail(lerpf(x0,limit,(i+1.)/count))
		if i>=2:
			wood.box(now.origin+Vector3.UP*.012,Vector3(1.663,.113,.202),BEAM,now.basis)
		for s in [-1.,1.]:
			var a:Vector3=last*Vector3(.587*s,.119,.0)
			var b:Vector3=now*Vector3(.587*s,.119,.0)
			g.rod(a,b,.083,TIN,.104)
			g.rod(a+Vector3.UP*.056,b+Vector3.UP*.056,.112,IRON,.019)
			if i>3:g.box(b-Vector3.UP*.039,Vector3(.206,.033,.128),IRON,now.basis)
			if (i+1) in JOINTS:
				var cap:=b+now.basis*Vector3(.053*s,.004,.0)
				g.box(cap,Vector3(.029,.063,.366),JUNIPER,now.basis)
				for k in [-1.,1.]:
					g.box(cap+now.basis*Vector3(.017*s,.011,.106*k),Vector3(.024,.031,.034),TIN,now.basis)
		last=now
	# Низкий путевой упор оставляет проход со стороны площади.
	var fence:=_at_rail(limit)
	for s in [-1.,1.]:
		var p:Vector3=fence*Vector3(s*.587,.0,.0)
		g.rod(p-fence.basis.z*.687,p+Vector3.UP*.566,.102,TIN)
		g.rod(p,p+Vector3.UP*.671,.117,TIN)
	g.box(BUMPER+Vector3.UP*.63,Vector3(1.617,.214,.159),ROSE,fence.basis)
	g.box(BUMPER+Vector3.UP*.76,Vector3(1.638,.056,.166),SNOW,fence.basis)
	solid(BUMPER+Vector3(.0,.361,-.124),Vector3(1.673,.808,.415),fence.basis)
	# Ступень между открытой стороной кузова и полом под козырьком.
	var p:=Vector3(15.709,.0,-7.65)
	var rot:=Basis(Vector3.UP,.165)
	for i in 16:
		wood.box(p+Vector3(.03*i,.023,.174*i-1.339),Vector3(1.301,.102,.164),CHEST,rot)
	for i in 4:
		g.box(p+Vector3(-.577+.118*i,.083,.614*i-1.141),Vector3(.073,.021,.34),HONEY,rot)
	solid(p+Vector3(.18,-.004,.0),Vector3(1.297,.14,2.718),rot)

func _motorcar()->void:
	_trolley=Node3D.new()
	_trolley.name="Служебная дрезина"
	shell.add_child(_trolley)
	var metal:=G.new()
	var oak:=G.new()
	var lamp:=G.new()
	metal.box(Vector3(.0,.391,.0),Vector3(1.357,.147,1.96),JUNIPER)
	for j in 13:
		oak.box(Vector3(.0,.481,j*.154-.924),Vector3(1.48,.078,.147),CHEST.lerp(BEAM,.21*(j%3)))
	for s in [-1.,1.]:
		var wheel:=G.new()
		wheel.tube(Vector3(-.706,0.,.0),Vector3(.706,.0,.0),.032,.032,IRON,9)
		for k in [-1.,1.]:
			var p:=Vector3(.584*k,.0,.0)
			wheel.tube(p-Vector3.RIGHT*.069,p+Vector3.RIGHT*.069,.141,.141,TIN,15)
			wheel.tube(p+Vector3.RIGHT*k*.072,p+Vector3.RIGHT*k*.094,.118,.118,JUNIPER,14)
			wheel.tube(p-Vector3.RIGHT*k*.076,p-Vector3.RIGHT*k*.058,.163,.163,IRON,14)
			for i in 4:
				var a:float=i*PI/2.
				var b:=p+Vector3(k*.107,.063*sin(a),.063*cos(a))
				wheel.tube(b-Vector3.RIGHT*.016,b+Vector3.RIGHT*.016,.013,.013,BRASS,6)
		var axle:=wheel.node(_trolley,surface("iron"))
		axle.position=Vector3(.0,.325,s*HALF_BASE)
		_axles.append(axle)
		metal.box(Vector3(.0,.443,s*1.022),Vector3(1.515,.16,.068),ROSE)
		metal.box(Vector3(.0,.407,s*1.065),Vector3(1.47,.038,.033),TIN)
		for k in [-1.,1.]:
			metal.box(Vector3(.671*s,.957,.784*k),Vector3(.051,.97,.051),TEAL)
			metal.box(Vector3(.672*s,1.32,.784*k),Vector3(.069,.07,.07),BRASS)
		metal.box(Vector3(.0,1.424,.785*s),Vector3(1.391,.053,.05),TEAL)
		metal.box(Vector3(.0,1.397,.786*s),Vector3(.977,.019,.054),GOLD)
		metal.box(Vector3(.668*s,.792,-.465),Vector3(.069,.554,.061),JUNIPER)
		metal.box(Vector3(.668*s,1.022,-.621),Vector3(.068,.063,.361),TEAL)
	for i in 4:
		oak.box(Vector3(.0,.882,-.642+.095*i),Vector3(1.271,.071,.089),WALL)
		if i<3:oak.box(Vector3(.0,1.149+.091*i,-.767),Vector3(1.283,.078,.045),WALL)
	for s in [-1.,1.]:
		metal.box(Vector3(s*.516,.668,-.473),Vector3(.081,.398,.301),TEAL)
	metal.box(Vector3(.345,.757,.649),Vector3(.55,.564,.581),TEAL)
	metal.box(Vector3(.345,1.124,.641),Vector3(.578,.18,.63),ROSE)
	metal.box(Vector3(.345,1.214,.641),Vector3(.553,.059,.606),FASCIA)
	for i in 5:metal.box(Vector3(.174+.079*i,1.141,.315),Vector3(.044,.075,.025),RUBBER)
	for i in 5:metal.box(Vector3(.324,.69+.061*i,.354),Vector3(.371,.024,.056),TIN)
	metal.tube(Vector3(.351,1.055,.33),Vector3(.351,1.052,.191),.077,.066,TIN,11)
	metal.tube(Vector3(.351,1.052,.191),Vector3(.351,1.049,.18),.055,.055,PAPER,11)
	metal.rod(Vector3(.351,1.052,.168),Vector3(.378,1.08,.168),.009,ROSE)
	metal.tube(Vector3(.165,1.19,.478),Vector3(.164,1.435,.36),.022,.022,BRASS,8)
	metal.ellipsoid(Vector3(.164,1.435,.36),Vector3(.054,.058,.054),BEAM,9,5)
	metal.tube(Vector3(-.398,.769,.821),Vector3(-.398,.77,1.081),.12,.148,JUNIPER,13)
	metal.tube(Vector3(-.398,.77,1.061),Vector3(-.398,.77,1.083),.161,.161,BRASS,13)
	lamp.tube(Vector3(-.398,.77,1.084),Vector3(-.398,.77,1.099),.136,.135,GLINT,13)
	metal.box(Vector3(-.4,.613,.825),Vector3(.034,.209,.034),TEAL)
	metal.node(_trolley,surface("iron"))
	oak.node(_trolley,surface("wood"))
	lamp.node(_trolley,G.material(true),false)
	# Стоянка принадлежит двору, а не парку машин игрока. При проезде
	# контакт снят, но сама форма никогда не едет сквозь персонажа.
	_standstill=StaticBody3D.new()
	_standstill.name="Стоянка дрезины"
	_standstill.collision_mask=0
	var hull:=CollisionShape3D.new()
	hull.shape=BoxShape3D.new()
	hull.shape.size=Vector3(1.508,1.443,2.139)
	hull.position.y=.718
	_standstill.add_child(hull)
	shell.add_child(_standstill)
	park()
	_standstill.transform=_trolley.transform
