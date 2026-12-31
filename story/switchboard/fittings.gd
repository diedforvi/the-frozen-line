extends Node3D
## Рабочая сторона щитка смотрит вдоль местной оси +Z. Начало системы
## совпадает с меткой BOARD в почтовом. У крышки и рубильника разные оси.
const PanelSkin=preload("res://story/switchboard/patina.gdshader")
const Crystal=preload("res://story/switchboard/glass.gdshader")
const Grain=preload("res://hands/baked/grain.res")
const Wear=preload("res://hands/baked/wear.res")
const G=preload("res://world/geometry.gd")
const Cloth=preload("res://station/tailor.gd")
const STEEL=Color("#b7bdaf")
const GUN=Color("#434b49")
const INK=Color("#20292c")
const DARK=Color("#151f21")
const EMERALD=Color("#225b57")
const SEA=Color("#337c71")
const ENAMEL=Color("#74a194")
const BRASS=Color("#d49c49")
const EDGE=Color("#f8ce81")
const OLD=Color("#76452a")
const WOOD=Color("#692f1f")
const LINEN=Color("#f0d7a3")
const OXIDE=Color("#b63b1e")
const BLACK=Color("#161718")
const SHAFT=Vector3(0.,-.056,.206)
const HINGE=Vector3(0.,.357,.333)
const REST=Vector3(.228,-.047,.511)
const OPEN=1.452
const HANDLE=Vector3(-.163,-.593,.055)
const STOP=Vector3(.228,-.132,.511)
const ROLL=TAU/6.
var rack:Node3D
var stay:Node3D
var lid:Node3D
var lever:Node3D
var meter:Node3D
var wheel:Node3D
var bag:MeshInstance3D
var lamp:MeshInstance3D
var glass:StandardMaterial3D
var flag:Node3D
var bulb:MeshInstance3D
var seat:Node3D
var wheel_digits:=[]
var cap:Node3D

static func pivot(parent:Node3D,at:Vector3=Vector3.ZERO,angle:=.0) -> Node3D:
	var part:=Node3D.new()
	parent.add_child(part)
	part.position=at
	part.rotation.y=angle
	return part

static func _metal(rough:=.46,shine:=.28) -> ShaderMaterial:
	var skin:=ShaderMaterial.new()
	skin.shader=PanelSkin
	skin.set_shader_parameter("wear",Wear)
	skin.set_shader_parameter("grain",Grain)
	skin.set_shader_parameter("matte",rough)
	skin.set_shader_parameter("metal",shine)
	return skin

static func _stud(m:G,p:Vector3,r:=.008,tone:=BRASS) -> void:
	m.tube(p,p+Vector3.BACK*r*.44,r,r*.79,tone,12)
	m.box(p+Vector3.BACK*r*.452,Vector3(r*1.17,r*.21,.0012),OLD,Basis(Vector3.BACK,.53+p.y*12.1))

static func _bead(d:G,p:Vector3,w:float,h:float,weight:float,tone:Color,z:=.01) -> void:
	for s:float in [-1,1]:
		d.box(p+Vector3.UP*h*.5*s,Vector3(w+weight,weight,z),tone)
		d.box(p+Vector3.RIGHT*w*.5*s,Vector3(weight,h,z),tone)

func make_panel(space:Node3D) -> void:
	rack=space
	lid=pivot(rack,HINGE)
	lever=pivot(rack,SHAFT)
	var m:=G.new()
	var a:=Vector3(.0,.032,.02)
	m.box(a,Vector3(.538,.694,.036),INK)
	m.box(a+Vector3.BACK*.016,Vector3(.53,.683,.024),EMERALD)
	_bead(m,a+Vector3.BACK*.038,.511,.659,.014,ENAMEL)
	for s:float in [-1.,1.]:
		m.box(Vector3(s*.253,.025,.173),Vector3(.021,.667,.278),SEA)
		m.box(Vector3(s*.248,.026,.307),Vector3(.034,.654,.018),INK)
		m.box(Vector3(s*.247,.026,.314),Vector3(.028,.638,.014),ENAMEL)
		for y:float in [-.27,-.036,.184,.324]:
			_stud(m,Vector3(s*.247,y,.322),.0076)
		for y:float in [.207,.128,.052,-.026,-.099,-.182,-.247]:
			m.box(Vector3(s*.265,y,.168),Vector3(.011,.013,.126),GUN)
		for x:float in [.065,.155,.216]:
			var p:=HINGE+Vector3.RIGHT*s*x
			m.tube(p-Vector3.RIGHT*.022,p+Vector3.RIGHT*.022,.022,.022,OLD,14)
			m.box(p+Vector3(.0,-.015,-.026),Vector3(.039,.042,.044),GUN)
	m.box(Vector3(.0,.355,.175),Vector3(.51,.033,.301),EMERALD)
	m.box(Vector3(.0,-.296,.173),Vector3(.526,.028,.294),EMERALD)
	m.box(Vector3(.0,-.294,.317),Vector3(.531,.033,.014),BRASS)
	m.tube(HINGE-Vector3.RIGHT*.28,HINGE+Vector3.RIGHT*.28,.012,.012,BRASS,16)
	m.node(rack,_metal())
	# Раскладной упор на свободном ребре шкафа. До открывания двери
	# площадка сложена. Упругий шарнир распускается сам.
	stay=pivot(rack,Vector3(.228,-.146,.318))
	m=G.new()
	m.box(STOP-Vector3(0.,.013,.079),Vector3(.083,.022,.231),GUN)
	m.box(STOP-Vector3(0.,.001,.025),Vector3(.078,.005,.107),BRASS)
	m.box(STOP+Vector3(0.,-.014,.031),Vector3(.081,.045,.009),EDGE)
	m.rod(STOP+Vector3(0.,-.019,-.04),Vector3(.227,-.195,.318),.024,OLD,.019)
	for s:float in [-1,1]:_stud(m,STOP+Vector3(.029*s,-.013,.036),.006)
	m.node(stay,_metal()).position=-stay.position
	m=G.new()
	var center:=Vector3(.0,-.315,.0)
	m.box(center,Vector3(.557,.632,.026),EMERALD)
	for s:float in [-1,1]:
		m.box(center+Vector3(s*.273,.0,.0),Vector3(.014,.626,.039),STEEL)
		m.box(center+Vector3(.0,s*.308,.0),Vector3(.557,.017,.041),SEA)
	m.box(center+Vector3.BACK*.014,Vector3(.513,.581,.013),SEA)
	_bead(m,center+Vector3.BACK*.022,.489,.559,.01,ENAMEL)
	_bead(m,center+Vector3.FORWARD*.017,.506,.589,.008,BRASS,.006)
	m.box(center+Vector3.FORWARD*.016,Vector3(.479,.557,.006),EMERALD)
	for s:float in [-1,1]:
		for t:float in [-1,1]:
			_stud(m,center+Vector3(s*.218,t*.244,.024),.014)
			m.tube(center+Vector3(s*.219,t*.237,-.019),center+Vector3(s*.219,t*.237,-.024),.014,.011,BRASS,9)
	for j in 4:
		var y:=.106+j*.073
		for s:float in [-1,1]:
			m.box(Vector3(.178*s,-y,.023),Vector3(.091,.018,.009),INK)
			m.box(Vector3(.178*s,-y+.008,.026),Vector3(.099,.009,.011),ENAMEL)
			m.box(Vector3(.148*s,-y,-.019),Vector3(.104,.012,.008),SEA)
	var h:=Vector3(0.,-.265,.026)
	m.tri(h+Vector3.UP*.14,h+Vector3(-.121,-.091,.0),h+Vector3(.121,-.091,.0),INK)
	h+=Vector3.BACK*.001
	m.tri(h+Vector3.UP*.121,h+Vector3(-.106,-.08,.0),h+Vector3(.106,-.08,.0),EDGE)
	h+=Vector3.BACK*.001
	m.tri(h+Vector3(.022,.069,.0),h+Vector3(-.043,-.021,.0),h+Vector3(.016,-.009,.0),DARK)
	m.tri(h+Vector3(.039,.014,.0),h+Vector3(-.021,-.064,.0),h+Vector3(-.011,.008,.0),DARK)
	for s:float in [-1.,1.]:
		m.tube(HANDLE+Vector3(.063*s,.0,-.042),HANDLE+Vector3(.063*s,.0,.0),.014,.009,BRASS,14)
	m.tube(HANDLE-Vector3.RIGHT*.073,HANDLE+Vector3.RIGHT*.073,.013,.013,BRASS,18)
	m.tube(HANDLE-Vector3.RIGHT*.053,HANDLE+Vector3.RIGHT*.053,.015,.015,OLD,16)
	m.box(Vector3(.0,-.495,.025),Vector3(.324,.087,.013),INK)
	m.box(Vector3(.0,-.495,.033),Vector3(.31,.072,.005),LINEN)
	m.node(lid,_metal(.47,.22))
	G.caption(lid,"ОСТОРОЖНО",Vector3(.0,-.495,.036),.031,.0,INK,false)
	m=G.new()
	var handle:=Vector3.BACK*.111
	m.tube(handle-Vector3.RIGHT*.124,handle+Vector3.RIGHT*.124,.023,.023,OXIDE,24)
	for s:float in [-1,1]:
		for x:float in [.029,.038,.103,.119]:
			var point:=handle+Vector3.RIGHT*x*s
			m.tube(point-Vector3.RIGHT*.003,point+Vector3.RIGHT*.003,.024,.024,EDGE if x>.118 else BRASS,18)
	m.node(lever,_metal(.388,.217))

func make_meter(parent:Node3D) -> void:
	meter=pivot(parent,Vector3(-1.369,2.273,4.52),PI*.5)
	var m:=G.new()
	m.box(Vector3(.0,.0,.0),Vector3(.588,.718,.097),WOOD)
	_bead(m,Vector3(.0,.0,.045),.564,.696,.016,OLD)
	for i in 12:
		var x:float=(float(i)-5.5)*.043
		m.box(Vector3(x,.0,.049),Vector3(.0018,.66,.003),OLD)
	for s:float in [-1,1]:
		var duct:=Vector3(.113*s,-.496,.078)
		m.tube(duct,duct+Vector3.UP*.315,.018,.018,GUN,16)
		m.tube(duct+Vector3.UP*.219,duct+Vector3.UP*.271,.033,.033,BRASS,12)
		for y:float in [-.273,.274]:
			_stud(m,Vector3(.205*s,y,.059),.017,STEEL)
		for y:float in [-.172,.153]:
			m.box(Vector3(.235*s,y,.099),Vector3(.043,.047,.067),GUN)
			_stud(m,Vector3(.235*s,y,.137),.009,BRASS)
	m.box(Vector3(.0,.0,.097),Vector3(.467,.489,.108),INK)
	m.box(Vector3(.0,.0,.151),Vector3(.451,.47,.031),EMERALD)
	_bead(m,Vector3(.0,.0,.169),.425,.442,.009,BRASS)
	_bead(m,Vector3(.0,.0,.173),.402,.419,.0035,ENAMEL)
	m.box(Vector3(0.,.013,.177),Vector3(.349,.197,.036),OLD)
	m.box(Vector3(0.,.013,.196),Vector3(.325,.171,.026),BRASS)
	m.box(Vector3(0.,.013,.205),Vector3(.302,.143,.02),INK)
	m.box(Vector3(0.,.013,.217),Vector3(.281,.13,.009),BLACK)
	_bead(m,Vector3(.0,.013,.245),.266,.128,.013,GUN,.058)
	_bead(m,Vector3(.0,.013,.275),.271,.131,.009,EDGE,.009)
	_bead(m,Vector3(.0,.013,.268),.315,.162,.024,BRASS,.026)
	m.box(Vector3(.0,.013,.273),Vector3(.009,.125,.016),INK)
	for i in 15:
		var tick:=lerpf(-1.309,1.309,float(i)/14.)
		var small:=i%7!=0
		var point:=Vector3(.0,.151,.277)+Vector3.UP.rotated(Vector3.BACK,tick)*.051
		m.box(point,Vector3(.0023,.007 if small else .015,.003),BRASS if small else EDGE,Basis(Vector3.BACK,tick))
	for s:float in [-1,1]:
		var pin:=Vector3(.125*s,.013,.282)
		m.box(Vector3(.0,.013+s*.084,.281),Vector3(.337,.004,.004),EDGE)
		m.box(Vector3(.0,.013+s*.09,.279),Vector3(.335,.005,.005),OLD)
		m.box(Vector3(.0,.013+s*.066,.279),Vector3(.281,.003,.006),Color("#877247"))
		m.box(Vector3(.158*s,.013,.281),Vector3(.004,.162,.003),EDGE)
		m.box(pin,Vector3(.004,.1,.004),GUN)
		for y:float in [-.071,.071]:
			_stud(m,Vector3(.161*s,.013+y,.283),.0062,STEEL)
		for i in 4:
			var r:=float(i)*.009
			m.box(Vector3((.109+r)*s,-.108,.277),Vector3(.003,.019-.003*i,.006),BRASS)
	_bead(m,Vector3(.0,-.106,.275),.181,.037,.004,BRASS,.004)
	m.box(Vector3(.0,-.106,.274),Vector3(.177,.035,.005),INK)
	for i in 7:
		var x:=(float(i)-3.)*.0235
		m.tube(Vector3(x,-.106,.276),Vector3(x,-.106,.281),.006,.0053,BRASS,8)
		m.tube(Vector3(x,-.106,.281),Vector3(x,-.106,.284),.0032,.003,OLD,8)
	for s:float in [-1,1]:
		# В цилиндре закрыты все соседние позиции, кроме самого окна.
		m.box(Vector3(.0,.013+s*.116,.219),Vector3(.286,.085,.088),EMERALD)
		m.box(Vector3(.0,.013+s*.124,.258),Vector3(.288,.059,.013),INK)
		m.box(Vector3(.0,.013+s*.121,.265),Vector3(.286,.052,.009),EMERALD)
		m.box(Vector3(.0,.013+s*.097,.271),Vector3(.287,.004,.005),ENAMEL)
		m.box(Vector3(.0,.013+s*.059,.276),Vector3(.281,.019,.012),INK)
		m.box(Vector3(.178*s,.013,.218),Vector3(.022,.161,.118),GUN)
		for h:float in [-.171,.184]:_stud(m,Vector3(.166*s,h,.17),.012)
		_stud(m,Vector3(.142*s,.013,.284),.0071)
		for j in 3:
			var r:=.049+j*.028
			m.box(Vector3(r*s,.142,.272),Vector3(.025,.003,.006),EDGE)
			m.box(Vector3(r*s,.138,.272),Vector3(.026,.002,.006),OLD)
	for j in 7:
		var p:=Vector3((j-3)*.035,-.158,.183)
		m.box(p,Vector3(.022,.033,.027),DARK)
		m.tube(p+Vector3.UP*.002+Vector3.BACK*.018,p+Vector3.UP*.002+Vector3.BACK*.022,.007,.006,BRASS,9)
	m.tube(Vector3(.0,.151,.164),Vector3(.0,.151,.276),.034,.029,BRASS,28)
	m.node(meter,_metal(.378,.273))
	for i in 2:
		var drum:=pivot(meter,Vector3(.066*(i*2-1),.013,.154))
		if i==1:wheel=drum
		m=G.new()
		m.tube(Vector3.LEFT*.06,Vector3.RIGHT*.06,.097,.097,DARK,48)
		for edge:float in [-1,1]:
			var c:=Vector3.RIGHT*.056*edge
			m.tube(c-Vector3.RIGHT*.002,c+Vector3.RIGHT*.002,.098,.098,STEEL,26)
		m.node(drum,_metal(.51,.187))
		for j in (2 if i==1 else 1):
			var panel:=pivot(drum)
			panel.rotation.x=-j*ROLL
			m=G.new()
			m.box(Vector3.BACK*.103,Vector3(.119,.099,.014),DARK)
			m.node(panel,_metal(.41,.1))
			var label:=G.caption(panel,str(7-j) if i==1 else "2",Vector3.BACK*.112,.104,.0,Color("#fff0c1"))
			label.font_size=112
			label.pixel_size=.104/112.
			wheel_digits.append(label)
	var sheen:=ShaderMaterial.new()
	sheen.shader=Crystal
	sheen.set_shader_parameter("wear",Wear)
	var window:=QuadMesh.new()
	window.size=Vector2(.255,.102)
	var cover:=MeshInstance3D.new()
	cover.mesh=window
	cover.material_override=sheen
	cover.position=Vector3(.0,.013,.286)
	cover.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	meter.add_child(cover)
	flag=pivot(meter,Vector3(.0,.151,.278))
	m=G.new()
	m.box(Vector3.UP*.022,Vector3(.009,.046,.006),OXIDE)
	m.box(Vector3.UP*.042,Vector3(.011,.006,.006),EDGE)
	m.ellipsoid(Vector3.ZERO,Vector3(.009,.009,.006),EDGE,12,6)
	m.node(flag,_metal())

func make_lamp(parent:Node3D) -> void:
	# Защитный плафон на серебристом кронштейне у верстака.
	cap=pivot(parent,Vector3(.0,3.257,2.804))
	var m:=G.new()
	# Переходное основание от штатной круглой розетки к новому плафону.
	m.tube(Vector3(.0,-.021,.0),Vector3(.0,.137,.0),.223,.232,INK,24)
	m.tube(Vector3(.0,.116,.0),Vector3(.0,.136,.0),.239,.239,BRASS,24)
	m.tube(Vector3(.0,-.007,.0),Vector3(.0,.004,.0),.231,.231,BRASS,24)
	m.tube(Vector3(.0,.003,.0),Vector3(.0,.097,.0),.227,.232,EMERALD,24)
	m.tube(Vector3(.0,-.045,.0),Vector3(.0,-.02,.0),.16,.228,GUN,24)
	for i in 12:
		var outer:=Vector3.BACK.rotated(Vector3.UP,TAU*i/12.)
		m.tube(outer*.229+Vector3.UP*.059,outer*.236+Vector3.UP*.059,.011,.01,STEEL,8)
	m.box(Vector3(0.,.012,.0),Vector3(.727,.057,.304),GUN)
	for s:float in [-1,1]:
		m.box(Vector3(.0,-.034,.121*s),Vector3(.699,.053,.019),BRASS)
		m.box(Vector3(.0,-.029,.132*s),Vector3(.677,.011,.005),EDGE)
		m.box(Vector3(.326*s,-.034,.0),Vector3(.04,.079,.253),OLD)
		for x:float in [-.264,.0,.264]:
			m.tube(Vector3(x,-.034,.133*s),Vector3(x,-.034,.145*s),.024,.021,STEEL,8)
		for x:float in [-.272,-.09,.09,.272]:
			m.rod(Vector3(x,-.034,.134*s),Vector3(x,-.109,.081*s),.009,BRASS)
			m.rod(Vector3(x,-.109,.081*s),Vector3(x,-.109,.0),.009,BRASS)
	m.tube(Vector3(-.264,-.039,.109),Vector3(-.264,-.091,.109),.027,.023,BRASS,10)
	lamp=m.node(cap,_metal(.31,.46))
	var shade:=Cloth.new()
	shade.loft([[-.103,.274,.068],[-.096,.321,.081],[-.069,.329,.099],
		[-.036,.333,.127],[-.016,.329,.123]],Color("#ffefd2"),24,.0,.285)
	glass=StandardMaterial3D.new()
	glass.roughness=.381
	glass.metallic=.115
	glass.emission_enabled=true
	glass.emission=Color("#ffce78")
	bulb=shade.node(cap,glass)
	m=G.new()
	m.box(Vector3(.0,-.103,.0),Vector3(.551,.006,.136),LINEN)
	m.node(cap,glass)

func make_bag(parent:Node3D) -> void:
	var cloth:=Cloth.new()
	var burlap:=Color("#9a7957")
	cloth.loft([[.0,.264,.198],[.021,.303,.228],[.064,.326,.248],[.117,.343,.228],
		[.154,.329,.244],[.204,.304,.223],[.239,.261,.183],[.254,.166,.133]],burlap,32,.012,.773)
	cloth.round_part(Vector3(.343,.104,-.053),Vector3(.101,.11,.094),burlap,14,9)
	cloth.round_part(Vector3(.435,.083,-.059),Vector3(.066,.081,.087),burlap,14,9)
	for x:float in [-.187,.187,.371]:
		var r:=.079 if x>.3 else .237
		for k in 18:
			var a:=TAU*float(k)/18.
			var arc:=Vector3(.0,sin(a)*r*.502,cos(a)*r)
			var tip:=Vector3(.0,sin(a+TAU/18.)*r*.502,cos(a+TAU/18.)*r)
			cloth.tube(Vector3(x,.131,.0)+arc,Vector3(x,.131,.0)+tip,.009,.009,LINEN,5)
	for side:float in [-1,1]:
		cloth.box(Vector3(.0,.127,.252*side),Vector3(.271,.104,.028),LINEN)
		cloth.box(Vector3(.0,.094,.267*side),Vector3(.269,.009,.006),OXIDE)
	for x:float in [-.124,.124]:
		for i in 5:
			var y:=.088+.021*i
			cloth.rod(Vector3(x,y-.005,.267),Vector3(x,y+.005,.267),.0025,OLD)
	for x:float in [-.187,.187]:
		var p:=Vector3(x,.119,.237)
		cloth.box(p,Vector3(.029,.044,.014),OLD)
		cloth.box(p+Vector3.BACK*.008,Vector3(.021,.037,.007),BRASS)
		cloth.box(p+Vector3.BACK*.013,Vector3(.011,.019,.005),LINEN)
	bag=cloth.build(parent,Vector3(.076,.916,2.506))
	G.caption(bag,"ПОЧТА",Vector3(.0,.138,.268),.052,.0,OLD,false)
	var legs:=G.new()
	for x:float in [-.153,.153]:
		for z:float in [-.115,.115]:
			legs.tube(Vector3(x,.0,z),Vector3(x*.79,.42,z*.79),.028,.021,WOOD,9)
	legs.box(Vector3(.0,.38,.0),Vector3(.378,.059,.282),OLD)
	legs.box(Vector3(.0,.425,.0),Vector3(.397,.038,.313),Color("#935b39"))
	seat=legs.node(parent,_metal(.672,.075))
	seat.position=Vector3(-.156,.915,2.763)
