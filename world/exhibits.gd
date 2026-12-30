extends RefCounted
const G=preload("res://world/geometry.gd")
const R=preload("res://core/rarities.gd")
const STOOL=Vector3(-1.04,.908,7.794)
const HIT=Vector3(-.77,1.93,7.794)
const DARK=Color("#28282b")
const STEEL=Color("#57666a")
const WOOD=Color("#784328")
const GOLD=Color("#c79b50")
const GLASS=Color("#719d9b")
const PAPER=Color("#f8eaca")
const SNOW=Color("#dce7ed")
const BOX=Vector3(.774,.79,.47)
static var silhouettes:Dictionary={}
static var furniture:Dictionary={}

static func _scope(g,a:Vector3,b:Vector3,r:float,hue:Color) -> void:
	g.tube(a,b,r*.63,r,hue,20)
	var h:=b-a
	for k in [.04,.18,.51,.89,.98]:
		var radius:float=r*(.71+.38*k)
		g.tube(a+h*(k-.026),a+h*(k+.026),radius,radius,GOLD,20)
	g.tube(b,b+h*.03,r*.93,r*.93,DARK,18)
	g.tube(b+h*.03,b+h*.042,r*.72,r*.70,GLASS,18)

static func _mast(g,p:Vector3,length:float,r:float,hue:Color) -> void:
	g.drum(p+Vector3.UP*length*.5,r,length,STEEL,10,r*.36)
	for n in range(5):g.drum(p+Vector3.UP*length*(.83+n*.036),r*1.25,.04,hue)
	g.ellipsoid(p+Vector3.UP*length,Vector3.ONE*r*.88,GOLD,10)

static func _panel(g,from:Vector3,to:Vector3,tint:Color) -> void:
	var rot:=Basis(Vector3.RIGHT,-.21)
	var gap:=to-from
	g.box(from+gap*.5,Vector3(1.284,.072,2.4),DARK,rot)
	for n in range(6):
		for k in range(4):g.box(from+gap*.5+rot*Vector3((k-1.5)*.298,.047,(n-2.5)*.38),Vector3(.283,.026,.354),tint,rot)

static func _roof(i:int) -> Mesh:
	var g=G.new()
	var tint:=R.color(i)
	var slot:=Vector3(.825,3.825,-1.)
	g.box(slot,Vector3(.73,.59,4.84),STEEL)
	g.box(slot+Vector3.UP*.317,Vector3(.81,.106,4.97),tint)
	for z in [-2.32,2.32]:g.box(slot+Vector3(0.,.39,z),Vector3(.82,.09,.19),SNOW)
	g.place(slot+Vector3.UP*.375)
	match i:
		6:
			_mast(g,Vector3(0.,0.,-.45),1.81,.08,tint)
			for k in [-1,1]:
				g.rod(Vector3(0.,.07,k*1.24),Vector3(0.,1.43,-.45),.074,STEEL)
				g.tube(Vector3(.0,1.5,-.45),Vector3(.0,1.5,k*1.42-.45),.096,.04,tint)
				g.drum(Vector3(.0,1.5,k*1.42-.45),.15,.22,_tint_or_brass(k))
			g.drum(Vector3(.0,.13,1.76),.35,.27,DARK,16)
			g.drum(Vector3(0.,.29,1.76),.38,.05,SNOW,16)
		52:
			for k in range(4):
				var center:=Vector3(-.69,.06,k*1.22-1.83)
				g.box(center,Vector3(1.76,.18,1.20),tint)
				g.box(center+Vector3(0.,.35,0.),Vector3(1.66,.52,1.06),GLASS)
				for s in [-1,1]:
					g.box(center+Vector3(.475*s,.731,0.),Vector3(1.02,.08,1.187),SNOW if k%2==0 else GLASS,Basis(Vector3.BACK,-s*.333))
					g.box(center+Vector3(.82*s,.371,0.),Vector3(.05,.67,.16),tint)
		99:
			for k in [-1,1]:_mast(g,Vector3(0.,0.,1.54*k),1.93,.085,tint)
			for n in range(4):g.rod(Vector3(0.,1.15+n*.16,-1.54),Vector3(0.,1.15+n*.16,1.54),.026,GOLD)
			for dx in [-.09,.09]:
				g.rod(Vector3(dx,.26,-1.54),Vector3(dx,1.81,1.54),.04,tint)
		148:
			for n in range(9):
				var p:=Vector3(.0,.18,(n-4)*.515)
				g.box(p,Vector3(.84,.317,.45),tint)
				g.box(p+Vector3.UP*.17,Vector3(.9,.05,.5),SNOW)
				for k in [-1,1]:g.ellipsoid(p+Vector3(.421,.0,k*.128),Vector3.ONE*.043,STEEL)
			g.drum(Vector3(.0,.55,.0),.68,.37,DARK,8)
			g.drum(Vector3(.0,.772,.0),.71,.122,SNOW,8)
		185:
			for n in range(3):
				var p:=Vector3(.0,-.08,(n-1)*1.44)
				g.drum(p+Vector3.UP*.379,.355,.78,tint,16)
				for j in range(7):g.drum(p+Vector3.UP*(.80+j*.117),.244,.079,PAPER,14,.14)
				g.drum(p+Vector3.UP*1.58,.116,.391,GOLD)
			g.rod(Vector3(0.,1.67,-1.44),Vector3(0.,1.67,1.44),.073,STEEL)
		220:
			_mast(g,Vector3(0.,0.,-1.69),1.97,.052,GOLD)
			for n in range(3):
				var p:=Vector3(.0,.0,(n-1)*.84+.6)
				g.drum(p+Vector3.UP*.56,.347,1.16,GLASS,16)
				for k in range(6):g.drum(p+Vector3.UP*(k*.212+.03),.36,.044,tint)
				g.ellipsoid(p+Vector3.UP*1.103,Vector3(.38,.206,.385),SNOW,14)
		266:
			for k in [-1,1]:
				var p:=Vector3(.0,.0,1.277*k)
				g.drum(p+Vector3.UP*.55,.224,1.12,WOOD,16,.174)
				g.drum(p+Vector3.UP*1.19,.353,.27,GOLD,16,.043)
				for v in [.14,.39,.86,1.01]:g.drum(p+Vector3.UP*v,.237,.073,DARK)
			g.drum(Vector3.UP*.26,.483,.55,tint,20)
			g.ellipsoid(Vector3.UP*.57,Vector3(.5,.2,.5),SNOW,18)
		343:
			for k in [-1,1]:
				g.rod(Vector3(0.,0.,k*1.78),Vector3(.0,1.43,0.),.148,tint)
				g.rod(Vector3(0.,.0,k*.24),Vector3(.0,1.47,.0),.107,STEEL)
			g.tube(Vector3(-.492,1.327,0.),Vector3(.492,1.327,0.),.391,.391,DARK,20)
			for k in [-1,1]:g.tube(Vector3(k*.43,1.327,0.),Vector3(k*.51,1.327,0.),.525,.525,tint,20)
			g.tube(Vector3(.5,1.327,0.),Vector3(.548,1.327,0.),.18,.18,GOLD,20)
		382:
			_panel(g,Vector3(-.46,.36,-1.),Vector3(.46,.51,.51),Color("#364851"))
			for k in [-1,1]:
				var p:=Vector3(0.,0.,k*1.82)
				_mast(g,p,1.54,.07,tint)
				for a in range(6):
					var side:=Vector3(0.,1.5,.0)+p
					g.rod(side,side+Vector3(.12,.2,.59).rotated(Vector3.UP,TAU*a/6.),.042,GOLD)
		461:
			g.box(Vector3(-.35,.36,.0),Vector3(1.446,.8,2.716),tint)
			for k in range(6):g.box(Vector3(.386,.4,(k-2.5)*.438),Vector3(.09,.434,.33),GOLD)
			g.box(Vector3(-.35,.801,.0),Vector3(1.56,.15,2.82),SNOW)
			g.drum(Vector3(.0,.99,.0),.34,.378,DARK)
			_scope(g,Vector3(.0,1.15,.0),Vector3(.0,1.47,-1.04),.25,tint)
		489:
			g.ellipsoid(Vector3(-.55,-.06,.0),Vector3(1.146,.84,1.84),Color("#dfd5ba"),24,12)
			g.drum(Vector3(.0,.73,.02),.364,.44,STEEL,20)
			_scope(g,Vector3(-.25,.703,-.64),Vector3(.2,2.16,1.44),.413,tint)
	return g.finish()

static func _tint_or_brass(direction:int) -> Color:
	return GOLD if direction==1 else Color("#bc4b30")

static func decorate(car:Node3D,i:int) -> void:
	if not R.LOTS.has(i):return
	if not silhouettes.has(i):silhouettes[i]=_roof(i)
	G.instance(car,silhouettes[i])
	var tint:=R.color(i)
	var g:=G.new()
	for side in [-1,1]:
		var x:float=side*1.567
		for z in [-8.35,8.35]:
			g.box(Vector3(x,2.044,z),Vector3(.054,2.39,.712),tint)
			for j in range(4):
				g.box(Vector3(x+side*.036,1.35+.398*j,z),Vector3(.037,.096,.549),GOLD,Basis(Vector3.RIGHT,.298))
	g.node(car)
	if car.details:
		g=G.new()
		g.box(Vector3(1.62,1.11,2.821),Vector3(.18,.459,2.864),DARK)
		g.box(Vector3(1.718,1.11,2.821),Vector3(.024,.428,2.839),tint)
		g.node(car)
		G.caption(car,R.LOTS[i][1],Vector3(1.742,1.125,2.821),.214,PI*.5,PAPER)

		var body:=G.collider(car,Vector3(.825,4.108,-1.),Vector3(.754,.5,4.846))
		body.set_meta("car_id",i)
		var upper:=G.collider(car,Vector3(.825,4.93,-1.),Vector3(.423,1.411,1.302 if i in [6,148,266,343,489] else 3.8))
		upper.set_meta("car_id",i)

static func _instrument(k:int) -> Mesh:
	var g=G.new()
	var tint:=R.color(k)
	g.box(Vector3(.0,.432,.0),BOX,WOOD)
	g.box(Vector3(.0,.378,.235),Vector3(.712,.73,.027),tint.darkened(.21))
	for j in range(3):
		var y:=.215+j*.208
		g.box(Vector3(.0,y,.251),Vector3(.663,.183,.027),tint)
		g.box(Vector3(0.,y,.284),Vector3(.188,.029,.045),GOLD)
	g.box(Vector3(.0,.823,.0),Vector3(.81,.057,.551),DARK)
	g.box(Vector3(.0,.861,.0),Vector3(.817,.036,.566),WOOD.lightened(.16))
	for j in [-1,1]:
		for side in [-1,1]:
			g.box(Vector3(.344*j,.103,.188*side),Vector3(.072,.203,.074),DARK)
			g.ellipsoid(Vector3(.364*j,.736,.245*side),Vector3.ONE*.016,GOLD,8)
	match k:
		6:
			g.box(Vector3(0.,.946,.0),Vector3(.667,.126,.358),STEEL)
			for s in [-1,1]:
				g.box(Vector3(.276*s,1.07,.0),Vector3(.073,.29,.26),tint)
			g.tube(Vector3(-.2,1.164,.0),Vector3(.23,1.164,.0),.124,.124,DARK,22)
			for s in range(10):
				var t:=Vector3(.0,.112,.0).rotated(Vector3.RIGHT,TAU*s/10.)
				g.rod(Vector3(-.2,1.164,.0)+t,Vector3(.23,1.164,.0)+t,.029,STEEL)
			g.tube(Vector3(-.343,1.164,.0),Vector3(.348,1.164,.0),.054,.054,GOLD)
			g.rod(Vector3(-.318,1.164,.0),Vector3(-.329,1.218,.16),.024,GOLD)
			g.tube(Vector3(.13,1.094,.208),Vector3(.13,1.094,.243),.097,.097,PAPER,14)
			g.rod(Vector3(.13,1.094,.25),Vector3(.087,1.123,.25),.013,PAINT_RED)
		52:
			for n in range(3):
				var p:=Vector3((n-1)*.243,.89,.0)
				g.drum(p+Vector3.UP*.096,.083,.177,Color("#ae562a"),12,.115)
				g.drum(p+Vector3.UP*.191,.12,.028,WOOD,12)
				for m in range(7):
					var root_pos:=p+Vector3.UP*.185
					var t:=Vector3(.123,.14+(m%3)*.039,0.).rotated(Vector3.UP,TAU*m/7.)
					g.tube(root_pos,root_pos+t*.65,.016,.051,tint,7)
					g.tube(root_pos+t*.65,root_pos+t,.051,.003,tint.lightened(.16),7)
				g.ellipsoid(p+Vector3.UP*.422,Vector3.ONE*.043,Color("#e0c449"))
		99:
			g.box(Vector3(.0,1.116,-.031),Vector3(.702,.459,.339),WOOD)
			for j in range(3):
				for l in range(2):
					g.box(Vector3((j-1)*.219,1.039+l*.176,.143),Vector3(.198,.156,.064),DARK)
					g.box(Vector3((j-1)*.219,1.001+l*.176,.176),Vector3(.158,.033+j*.018,.082),PAPER)
			g.rod(Vector3(-.31,.915,.205),Vector3(.31,.915,.205),.046,GOLD)
		148:
			g.box(Vector3(.0,1.088,.0),Vector3(.631,.451,.389),STEEL)
			g.box(Vector3(.0,1.088,.188),Vector3(.574,.392,.062),tint)
			g.tube(Vector3(.0,1.09,.205),Vector3(.0,1.09,.25),.138,.138,DARK,24)
			for j in range(3):
				var e:=Vector3(.0,1.09,.273)
				g.rod(e,e+Vector3.UP.rotated(Vector3.BACK,TAU*j/3.)*.117,.024,GOLD)
			g.tube(Vector3(.0,1.09,.223),Vector3(.0,1.09,.284),.05,.05,GOLD,14)
		185:
			for j in range(5):
				var p:=Vector3((j-2.)*.143,.913,.0)
				g.drum(p,.069,.061,STEEL)
				for k2 in range(6):g.drum(p+Vector3.UP*(.121+.03*k2),.068,.029,PAPER,12,.037)
				g.ellipsoid(p+Vector3.UP*.334,Vector3(.057,.087,.057),tint)
				g.rod(p+Vector3.FORWARD*.14+Vector3.UP*.2,p+Vector3.BACK*.13+Vector3.UP*.2,.016,GOLD)
		220:
			for j in range(6):
				var p:=Vector3((j%3-1.)*.221,.921,(floori(j/3.)-.5)*.216)
				g.drum(p,.102,.069,DARK)
				g.drum(p+Vector3.UP*.093,.087,.175,Color.hex(Catalog.TINT[j]),16)
				g.drum(p+Vector3.UP*.198,.088,.054,GLASS,16,.035)
				g.drum(p+Vector3.UP*.256,.035,.086,GOLD)
		266:
			var p:=Vector3(.0,1.113,-.035)
			g.drum(p-Vector3.UP*.161,.135,.112,GOLD)
			g.ellipsoid(p,Vector3(.172,.201,.172),GOLD,16,10)
			g.drum(p+Vector3.UP*.168,.178,.044,WOOD,20,.064)
			g.rod(p,p+Vector3(0.,-.132,.221),.047,GOLD)
			for s in [-1,1]:
				g.tube(p+Vector3(.15*s,-.023,.0),p+Vector3(.22*s,.091,.0),.02,.024,WOOD,8)
				g.drum(Vector3(.285*s,.948,.052),.07,.128,PAPER,16)
				g.drum(Vector3(.285*s,1.012,.052),.059,.006,WOOD,16)
		343:
			for j in [-1,1]:
				var p:=Vector3(.178*j,1.104,.0)
				g.tube(p-Vector3.BACK*.181,p+Vector3.BACK*.13,.141,.141,WOOD,16)
				for l in range(6):
					var q:=p+Vector3(0.,.0,(l-3.)*.043)
					g.tube(q,q+Vector3.BACK*.041,.154,.154,GOLD,18)
				g.tube(p+Vector3.BACK*.14,p+Vector3.BACK*.179,.169,.169,tint,18)
				g.tube(p+Vector3.BACK*.175,p+Vector3.BACK*.219,.055,.055,STEEL,18)
		382:
			g.box(Vector3(.0,1.094,.0),Vector3(.643,.417,.344),DARK)
			g.box(Vector3(-.09,1.095,.177),Vector3(.432,.342,.019),GLASS.darkened(.45))
			for j in range(26):
				g.rod(_trace_point(j),_trace_point(j+1),.012,Color("#a3e6ba"))
			for j in range(4):g.tube(Vector3(.227,.964+.089*j,.167),Vector3(.227,.964+.089*j,.21),.032,.032,GOLD,12)
		461:
			g.box(Vector3(.0,1.02,.0),Vector3(.536,.277,.317),tint)
			for j in [-1,1]:
				var p:=Vector3(.14*j,1.208,.0)
				g.tube(p-Vector3.BACK*.071,p+Vector3.BACK*.054,.136,.136,DARK,22)
				for n in range(5):g.tube(p,p+Vector3.BACK*.061+Vector3.UP.rotated(Vector3.BACK,TAU*n/5.)*.096,.019,.027,GOLD,7)
			_scope(g,Vector3(.19,1.03,.04),Vector3(.333,1.03,.04),.08,GOLD)
		489:
			for n in range(3):
				var p:=Vector3(.0,1.103,.0)
				g.rod(p,p+Vector3(.179,-.224,.0).rotated(Vector3.UP,TAU*n/3.),.033,GOLD)
			_scope(g,Vector3(-.25,.99,.0),Vector3(.225,1.25,0.),.116,tint)
	return g.finish()

const PAINT_RED=Color("#b43318")
const Catalog=preload("res://core/catalog.gd")

static func _trace_point(n:int) -> Vector3:
	return Vector3(n*.0146-.281,1.086+.088*sin(float(n)*.62),.201)

static func inside(car:Node3D,i:int) -> MeshInstance3D:
	if not furniture.has(i):furniture[i]=_instrument(i)
	var group:=Node3D.new()
	group.name="Рабочее место"
	group.position=STOOL
	group.rotation.y=PI*.5
	car.add_child(group)
	var fixture:=G.instance(group,furniture[i])
	fixture.layers=1|(1<<14)
	fixture.visibility_range_end=23.
	var g:=G.new()
	g.box(Vector3(.0,1.725,-.285),Vector3(.81,.391,.052),DARK)
	g.box(Vector3(.0,1.725,-.254),Vector3(.794,.368,.012),R.color(i))
	g.box(Vector3(0.,.782,.244),Vector3(.381,.083,.037),DARK)
	for j in range(5):g.box(Vector3(.101*j-.206,1.607,-.231),Vector3(.056,.013,.024),PAPER)
	g.node(group).layers=1|(1<<14)
	G.caption(group,R.LOTS[i][1],Vector3(0.,1.776,-.239),.077,.0,PAPER)
	var b:=G.collider(group,Vector3(0.,.669,0.),Vector3(.793,1.338,.562),"workbench",i)
	b.set_meta("car_id",i)
	var button:=G.new()
	button.box(Vector3(0.,.782,.266),Vector3(.246,.031,.018),Color.WHITE)
	return button.node(group,G.material(true),false)

