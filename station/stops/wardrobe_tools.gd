extends RefCounted
## Местные оси предметов привязаны к месту хвата. Сетки, в том числе
## мелкая фурнитура, переиспользуются всеми сменами.
const T=preload("res://station/tailor.gd")
const DARK=Color("#282625")
const STEEL=Color("#6c7472")
const METAL=Color("#b9b8a4")
const GOLD=Color("#d4a75d")
const WOOD=Color("#944f28")
const RED=Color("#993b2b")
const FIR=Color("#236153")
const IVORY=Color("#eee3cb")
const INK=Color("#343940")
const TEA=Color("#583721")
const LEATHER=Color("#73402b")
const CORD=Color("#46b366")
const MARK=Vector3(.0,-.091,.0)
const WHEEL=Vector3(.0,-.753,.04)
const AX=Vector3.RIGHT
const AY=Vector3.UP
const AZ=Vector3.BACK
static var items:={}

static func mesh(key:String)->Mesh:
	if items.has(key):return items[key]
	var d:=T.new()
	match key:
		"ruler":_ruler(d)
		"case":_case(d)
		"brush","paint":_brush(d,key=="paint")
		"cup","tea":_mug(d,Vector3.ZERO,RED if key=="cup" else FIR)
		"tray":_tray(d)
		"bag":_bag(d)
		"broom":_broom(d)
		"paper":_paper(d)
		"pencil":_pencil(d)
		"camera":_camera(d)
		"key","hammer","ladle":_handtool(d,key)
		"wire","line":_rope(d,key=="wire")
		"cloth","mitten":_cloth(d,key=="mitten")
		"scrub":_scrub(d)
		_:push_error("Неизвестный предмет в руках "+key)
	items[key]=d.finish(T.cloth())
	return items[key]

static func _ruler(d:T)->void:
	for i in 3:
		var x:=(i-1)*.201
		var p:=AX*x+AZ*(.003 if i==1 else -.003)
		d.box(p,Vector3(.219,.025,.007),Color("#daa745"))
		for j in 20:
			var tick:=p+AX*(.01*j-.1)
			var mark:=RED if j%10==0 else DARK
			var h:=.017 if j%5==0 else .009
			for s:int in [-1,1]:
				d.box(tick+Vector3(.0,.0125-h*.5,s*.004),Vector3(.0019,h,.001),mark)
		if i<2:
			var a:=AX*(x+.1)
			d.tube(a-AZ*.01,a+AZ*.01,.011,.011,LEATHER,9)
			d.tube(a-AZ*.011,a+AZ*.011,.007,.007,GOLD,9)

static func _case(d:T)->void:
	# Высота привязана к колёсам. Зелёная завязка различима с обоих боков.
	var p:=Vector3(.0,-.5,.0)
	d.box(p,Vector3(.298,.447,.225),LEATHER)
	for s:int in [-1,1]:
		var up:=AY*.213*s
		d.box(p+up,Vector3(.31,.038,.236),TEA)
		for j:int in [-1,1]:
			var corner:=p+up+Vector3(.132*j,.0,.0)
			d.box(corner,Vector3(.049,.046,.242),GOLD)
			var clasp:=p+Vector3(s*.088,.184,j*.12)
			d.box(clasp,Vector3(.047,.054,.014),DARK)
			d.box(clasp,Vector3(.036,.024,.021),GOLD)
		var a:=AX*.089*s
		d.tube(a,a-AY*.292,.009,.009,METAL,8)
		d.box(p+a,Vector3(.035,.465,.246),DARK)
		var q:=WHEEL+AX*.103*s
		d.tube(q-AX*.022,q+AX*.022,.043,.043,DARK,12)
		d.tube(q-AX*.024,q+AX*.024,.022,.022,METAL,12)
	d.tube(-AX*.101,AX*.101,.012,.012,DARK)
	for y in [-.062,.026]:
		d.box(p+AY*y,Vector3(.317,.013,.254),CORD)
	var knot:=p+Vector3(.02,.026,-.128)
	d.round_part(knot,Vector3(.022,.019,.016),CORD,9,6)
	for s:int in [-1,1]:
		d.half_ring(knot+Vector3(.046*s,.017,-.008),Vector2(.046,.026),.0,TAU,.007,CORD,12)
		d.rod(knot,knot+Vector3(.029*s,-.113-.018*s,-.017),.013,CORD,.007)

static func _brush(d:T,fresh:bool)->void:
	d.tube(-AY*.113,AY*.078,.012,.012,LEATHER,10)
	d.tube(AY*.071,AY*.13,.012,.023,WOOD,10)
	d.box(AY*.139,Vector3(.094,.041,.039),STEEL)
	d.box(AY*.15,Vector3(.097,.012,.043),GOLD)
	for i in 9:
		var long:float=.026+.004*sin(i*1.35)
		d.box(Vector3(.01*i-.04,.177,.0),Vector3(.011,.05,.031),IVORY.darkened(.051*(i%3)))
		d.box(Vector3(.01*i-.04,.198,.0),Vector3(.011,long,.032),Color("#d59236") if fresh else Color("#729281"))

static func _mug(d:T,at:Vector3,tint:Color)->void:
	var p:=at-AX*.094
	d.drum(p,.052,.109,tint,16,.059)
	d.drum(p-AY*.05,.054,.011,tint.darkened(.21),16)
	d.drum(p+AY*.055,.061,.009,IVORY,16)
	d.drum(p+AY*.06,.052,.003,TEA,16)
	d.half_ring(p+AY*.062,Vector2(.046,.006),.26,1.43,.0018,Color("#d8a85f"),6)
	for s:int in [-1,1]:
		var edge:=at+AY*.044*s
		d.tube(edge,edge-AX*.049,.008,.008,tint,9)
	d.tube(at-AY*.046,at+AY*.046,.011,.011,tint,10)

static func _tray(d:T)->void:
	d.box(Vector3(.0,-.028,.0),Vector3(.407,.022,.267),STEEL)
	for s:int in [-1,1]:
		d.box(Vector3(.0,-.009,s*.126),Vector3(.413,.021,.013),METAL)
		d.box(Vector3(s*.203,-.009,.0),Vector3(.013,.023,.264),METAL)
		var p:=AX*.236*s
		d.tube(p-AZ*.081,p+AZ*.081,.012,.012,LEATHER,9)
		for j:int in [-1,1]:
			var at:=p+AZ*.077*j
			d.tube(at,at-AX*.042*s,.008,.008,STEEL,8)
	for i in 3:_mug(d,Vector3(.071+(i-1)*.126,.04,.019),[RED,FIR,INK][i])

static func _bag(d:T)->void:
	var sack:=Color("#ae9165")
	d.loft([[-.193,.148,.098],[-.174,.191,.11],[-.07,.202,.122],
		[.043,.193,.117],[.124,.142,.082],[.153,.076,.044],
		[.177,.103,.059],[.211,.117,.068]],sack,19,.009,.83)
	d.loft([[.129,.146,.094],[.157,.092,.057],[.165,.094,.058]],LEATHER,18,.003)
	d.box(Vector3(.0,-.046,-.125),Vector3(.182,.111,.011),IVORY)
	for signum in [-1,1]:
		d.box(Vector3(.0,-.048,-.132),Vector3(.201,.005,.006),LEATHER,Basis(AZ,.457*signum))
		d.drum(AX*.217*signum,.012,.114,LEATHER)
		for j:int in [-1,1]:
			d.tube(Vector3(.217*signum,.057*j,.0),Vector3(.17*signum,.067*j,.0),.012,.011,LEATHER,8)
	d.round_part(Vector3(.0,-.046,-.14),Vector3(.022,.022,.009),RED)

static func _broom(d:T)->void:
	var wood:=Color("#a26134")
	d.drum(AY*.804,.012,1.478,wood,10)
	d.box(AY*.114,Vector3(.316,.046,.076),FIR)
	d.drum(AY*.143,.023,.084,STEEL,9)
	for i in 15:
		var x:=.019*(i-7)
		var width:=.097+.009*sin(i)
		d.box(Vector3(x,.049,.0),Vector3(.02,width,.071),GOLD.darkened(.14*(i%3)),Basis(AZ,x*.761))
		d.box(Vector3(x,.007,.0),Vector3(.019,.011,.071),LEATHER)
	for s:int in [-1,1]:
		d.rod(AY*.24,Vector3(.134*s,.128,.0),.009,STEEL)

static func _paper(d:T)->void:
	d.box(Vector3.ZERO,Vector3(.261,.02,.326),LEATHER)
	d.box(Vector3(.0,.014,-.006),Vector3(.234,.009,.291),IVORY)
	d.box(Vector3(.0,.022,-.122),Vector3(.114,.007,.042),GOLD)
	d.box(Vector3(-.034,.02,-.078),Vector3(.125,.003,.013),RED)
	for i in 9:
		d.box(Vector3(.0,.019,.106-i*.019),Vector3(.188,.002,.0014),Color("#998266"))
		if i>3:d.box(Vector3(-.034,.021,.103-i*.019),Vector3(.099+.03*sin(i),.002,.004),INK)
	d.box(Vector3(.048,.019,.021),Vector3(.002,.003,.186),INK)

static func _pencil(d:T)->void:
	d.tube(-AY*.067,AY*.093,.008,.008,RED,6)
	d.tube(-AY*.067,-AY*.086,.008,.002,GOLD,6)
	d.tube(-AY*.086,MARK,.002,.0,INK,7)
	d.drum(AY*.093,.008,.015,GOLD,8)

static func _camera(d:T)->void:
	d.box(Vector3.ZERO,Vector3(.228,.139,.109),INK)
	d.box(AY*.048,Vector3(.235,.043,.113),METAL)
	d.box(AY*.081,Vector3(.102,.039,.08),INK)
	d.drum(Vector3(.082,.081,.0),.026,.018,STEEL,14)
	for s:int in [-1,1]:
		d.drum(AX*.119*s,.012,.131,LEATHER,10)
	for ring in [[.05,.072,STEEL],[.068,.068,DARK],[.091,.061,METAL],[.097,.058,INK],[.121,.056,STEEL]]:
		var a:Vector3=-AZ*ring[0]
		d.tube(a,a-AZ*.024,ring[1],ring[1],ring[2],18)
	d.tube(-AZ*.145,-AZ*.147,.047,.047,Color("#2b4149"),20)
	d.half_ring(-AZ*.148,Vector2(.04,.04),.45,.895,.0023,Color("#a9ccce"),11)

static func _handtool(d:T,key:String)->void:
	d.tube(-AY*.131,AY*.135,.012,.012,LEATHER if key!="key" else STEEL,9)
	if key=="hammer":
		d.box(AY*.145,Vector3(.167,.051,.041),STEEL)
		d.tube(AY*.145-AX*.086,AY*.145-AX*.11,.028,.028,METAL,9)
	elif key=="key":
		for s:int in [-1,1]:
			var p:=AY*.143*s
			d.half_ring(p,Vector2(.037,.037),PI*.5*s+.531,TAU-1.062,.012,METAL,12)
	else:
		d.tube(-AY*.13,-AY*.294,.009,.009,METAL,9)
		d.round_part(-AY*.321,Vector3(.065,.037,.063),STEEL)
		d.drum(-AY*.309,.064,.012,METAL,12)

static func _rope(d:T,cable:bool)->void:
	var tone:=INK if cable else Color("#96714c")
	d.tube(-AX*.223,AX*.223,.012,.012,tone,8)
	for i in 4:
		var y:float=-.162-.015*i
		d.half_ring(Vector3(-.111,y,.014*i),Vector2(.128,.156+.009*i),.0,TAU,.011,tone.lightened(.018*i),21)
	d.cord([AX*.223,Vector3(.254,-.102,.015),Vector3(.216,-.238,.01),Vector3(.081,-.246,.0)],.011,tone,7)
	d.tube(Vector3(.052,-.246,.0),Vector3(.116,-.246,.0),.016,.016,RED,8)
	d.box(Vector3(-.236,-.141,.017),Vector3(.034,.056,.079),RED)

static func _cloth(d:T,mitten:bool)->void:
	var hue:=Color("#b14c31") if mitten else Color("#a5a18e")
	d.loft([[-.111,.051,.024],[-.089,.061,.027],[-.031,.057,.024],
		[.018,.062,.025],[.078,.05,.027],[.093,.027,.014]],hue,14,.004,.822)
	if mitten:
		d.round_part(Vector3(.061,.007,.0),Vector3(.023,.049,.021),hue,10,5,Basis(AZ,-.462))
		d.box(Vector3(.0,-.073,.0),Vector3(.128,.022,.058),IVORY)
	else:
		for i in 5:d.box(Vector3(-.05+.024*i,-.063,.0),Vector3(.012,.103,.05),STEEL)

static func _scrub(d:T)->void:
	d.box(Vector3.ZERO,Vector3(.132,.043,.071),LEATHER)
	for j in 9:
		d.box(Vector3(.014*(j-4),-.039,.0),Vector3(.012,.052,.064),GOLD.darkened(.09*(j%3)))
