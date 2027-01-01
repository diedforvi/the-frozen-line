extends "res://station/stops/yard.gd"
## Боковой зал тоннеля. По левую руку от ворот тёплый пост, по правую
## стенд спасателей. В развилке над дорожкой сходятся три воздуховода.
const JADE:=Color("#236357")
const BOTTLE:=Color("#173933")
const VERMILION:=Color("#bb462e")
const OCHRE:=Color("#d28839")
const ZINC:=Color("#84918a")
const COAL:=Color("#323d3e")
const BONE:=Color("#e2cd9e")
const AQUA:=Color("#aae6d5")
const ROPE:=Color("#eec269")
const BUS:=Vector3(26.65,0.,12.51)
const TURN:=-.34
const VALVES:=Vector3(29.35,1.43,-5.4)
const STREAM:=Vector3(29.35,1.86,-2.4)
const RACK:=Vector3(23.95,0.,-3.9)
const FRAME:=Vector3(24.68,0.,5.1)
var last_air:=Vector3i(-1,-1,-1)
var wheels:=[]
var needles:=[]
var strips:=[]
var hot:MeshInstance3D
var clean:MeshInstance3D
var dry_pair:MeshInstance3D

func build()->void:
	_gate()
	_aid()
	_air()
	_hoist()
	_bus()
	_threshold()
	_shadows()
	_shifts()

func _shifts()->void:
	# Фельдшер отходит в сторону от полки. Открытая часть прилавка
	# остаётся свободна и при первой встрече, и при возвращении.
	var patrol:=[
		[Vector3(18.9,0.,-1.11),2.1,"watch",10.],
		[Vector3(20.42,0.,-2.21),1.81,"read",4.],
		[Vector3(22.84,0.,-2.81),-1.05,"work",8.],
		[Vector3(20.34,0.,-2.24),.4,"watch",2.]]
	crew("zoya",patrol,[patrol[2],patrol[3],patrol[0],patrol[1]])
	crew("rescue1",[[FRAME+Vector3(-.69,0.,-1.46),-1.95,"pull",6.],
		[FRAME+Vector3(-.71,0.,-.93),-1.78,"measure",4.]])
	crew("rescue2",[[FRAME+Vector3(-.71,0.,1.4),-1.08,"work",9.],
		[FRAME+Vector3(-.74,0.,1.16),-.97,"pull",5.]])
	crew("electric",[[Vector3(28.55,0.,-1.44),-.59,"watch",8.],
		[Vector3(28.71,0.,-.47),-1.28,"work",5.],
		[Vector3(28.61,0.,-1.36),-.68,"measure",4.]])
	crew("seamstress",[[Vector3(19.49,0.,-5.62),0.,"work",12.],
		[Vector3(20.79,0.,-5.63),.14,"measure",3.],
		[Vector3(20.91,0.,-6.83),-1.08,"warm",6.],
		[Vector3(20.76,0.,-5.676),1.2,"watch",.3]])
	var bus_pose:=Transform3D(Basis(Vector3.UP,TURN),BUS)
	crew("driver",[[bus_pose*Vector3(-2.814,0.,-2.492),TURN-PI,"sweep",6.],
		[bus_pose*Vector3(-3.84,0.,-2.34),TURN-2.88,"watch",3.],
		[bus_pose*Vector3(-2.96,0.,-2.37),TURN-PI,"warm",3.]])

func _gate()->void:
	# Под большим вентилятором остаётся 2,61 м над проходом.
	var sign_at:=Vector3(12.29,2.93,0.)
	solid(sign_at,Vector3(.32,.62,6.11))
	g.box(sign_at,Vector3(.28,.62,6.11),BRASS)
	g.box(sign_at,Vector3(.32,.54,6.02),BOTTLE)
	for side in [-1,1]:
		var yaw:float=side*PI*.5
		caption("Г О Р Н А Я",sign_at+Vector3(.17*side,0.,0.),.389,yaw,GLINT,55.,true)
		for end in [-1,1]:
			var p:=sign_at+Vector3(.17*side,0.,end*2.35)
			light.rod(p+Vector3(0.,-.146,-.399),p+Vector3(0.,.151,-.066),.038,GOLD)
			light.rod(p+Vector3(0.,.151,-.066),p+Vector3(0.,-.146,.26),.038,GOLD)
			light.rod(p+Vector3(0.,-.024,.058),p+Vector3(0.,.098,.193),.038,GLINT)
			light.rod(p+Vector3(0.,.098,.193),p+Vector3(0.,-.146,.444),.038,GLINT)
		g.box(Vector3(12.53,3.126,side*2.64),Vector3(.46,.13,.14),IRON)
	# За воздуховодами видны створки аварийной галереи.
	var p:=Vector3(37.17,0.,2.1)
	solid(p+Vector3(.701,3.23,0.),Vector3(2.162,6.46,10.06))
	g.box(p+Vector3(.718,3.21,0.),Vector3(2.026,6.42,9.98),COAL)
	for side in [-1,1]:
		var door:=p+Vector3(-.31,2.62,side*2.099)
		g.box(door,Vector3(.12,5.24,4.18),TEAL)
		for k in 6:
			g.box(door+Vector3(-.068,k*.82-2.01,0.),Vector3(.07,.105,4.1),JADE)
		g.box(door+Vector3(-.097,-1.,0.),Vector3(.04,.296,4.1),BONE)
		g.box(door+Vector3(-.106,-.76,0.),Vector3(.04,.119,4.1),OCHRE)
		for end in [-1,1]:
			g.box(door+Vector3(-.14,0.,end*1.989),Vector3(.171,5.33,.16),COAL)
		light.box(p+Vector3(-.39,3.11,4.539*side),Vector3(.235,3.81,.171),GOLD)
	g.box(p+Vector3(-.356,5.716,0.),Vector3(.296,.739,8.514),BOTTLE)
	caption("СПАСАТЕЛЬНЫЙ ПОСТ   07",p+Vector3(-.531,5.71,0.),.343,-PI*.5,BONE,31.,true)
	for k in 10:
		for side in [-1,1]:
			g.box(Vector3(16.7+k*1.97,.022,1.32*side),Vector3(1.37,.009,.093),OCHRE)
	for x in [20.,29.]:
		for z in [-9.,2.]:
			var pos:=Vector3(x,5.7,z)
			for side in [-1,1]:
				g.rod(pos+Vector3(0.,0.,.94*side),Vector3(x,11.914,.94*side+z),.029,IRON)
			g.box(pos,Vector3(.58,.226,2.425),JADE)
			g.box(pos+Vector3.UP*.15,Vector3(.318,.105,2.237),COAL)
			light.box(pos-Vector3.UP*.124,Vector3(.452,.062,2.29),GLINT)
			if z==2.:bulb(pos-Vector3.UP*.33,3.7,9.,Color("#f9e3b8"),true)

func _aid()->void:
	# Жилой вагончик затянут поперёк штольни. Над входом навес
	# на деревянных стойках, открытый к пути и к пульту.
	var bunks:=Vector3(21.67,1.67,-12.1)
	solid(bunks,Vector3(8.99,3.34,6.06))
	wood.box(bunks,Vector3(8.97,3.3,6.01),WALL)
	# Низкий дощатый пол отличается от серого бетона уже у входа.
	for j in 35:
		var colour:=BEAM.lerp(CHEST,rng.randf_range(.19,.62))
		wood.box(Vector3(21.337,.005,-1.709-j*.213),Vector3(7.891,.047,.206),colour)
	wood.box(Vector3(21.337,.008,-1.513),Vector3(8.021,.051,.157),BEAM)
	wood.box(Vector3(21.337,.006,-1.457),Vector3(7.918,.062,.047),BRASS)
	for z in [-2.034,-8.608]:
		for x in [17.638,25.012]:
			g.box(Vector3(x,.022,z),Vector3(.242,.047,.209),COAL)
	wood.box(Vector3(20.37,.036,-3.747),Vector3(2.074,.014,2.966),FASCIA)
	for end in [-1,1]:
		wood.box(Vector3(20.37+end*.908,.043,-3.747),Vector3(.064,.01,2.77),OCHRE)
		for i in 3:
			wood.box(Vector3(20.37,.044,-3.747+end*(1.315-i*.096)),Vector3(1.841,.012,.052),GOLD if i==1 else BRASS)
	for k in 13:
		var col:=WALL.lerp(CHEST,rng.randf_range(.1,.69))
		var y:=.142+k*.247
		wood.box(Vector3(21.67,y,-9.07),Vector3(9.,.228,.091),col)
		wood.box(Vector3(17.16,y,-12.1),Vector3(.08,.229,5.93),col)
	for x in [17.27,26.06]:
		wood.box(Vector3(x,1.7,-9.),Vector3(.19,3.4,.155),GOLD)
	g.box(Vector3(21.67,3.41,-12.1),Vector3(9.39,.24,6.37),BOTTLE)
	for x in [18.78,21.19]:
		var window:=Vector3(x,1.852,-8.99)
		wood.box(window,Vector3(1.993,1.38,.22),BEAM)
		light.box(window+Vector3.BACK*.116,Vector3(1.8,1.191,.046),GOLD)
		for s in [-1,1]:
			wood.box(window+Vector3(0.,s*.612,.164),Vector3(1.89,.083,.086),TRIM)
			g.box(window+Vector3(s*.797,0.,.152),Vector3(.171,1.186,.042),LENS)
		wood.box(window+Vector3.BACK*.147,Vector3(.08,1.186,.094),TRIM)
		wood.box(window+Vector3(0.,.24,.151),Vector3(1.85,.048,.077),TRIM)
		wood.box(window+Vector3(0.,-.674,.17),Vector3(2.07,.1,.326),BEAM)
	# Створка в жилой отсек сбоку от печки.
	var door:=Vector3(23.686,1.217,-8.981)
	wood.box(door,Vector3(1.252,2.421,.176),TRIM)
	wood.box(door+Vector3.BACK*.093,Vector3(1.113,2.369,.086),JADE)
	light.box(door+Vector3(0.,.604,.156),Vector3(.762,.668,.047),GOLD)
	for signum in [-1,1]:
		wood.box(door+Vector3(.164*signum,.604,.193),Vector3(.049,.705,.052),TEAL)
		wood.box(door+Vector3(.218*signum,-.605,.144),Vector3(.368,.825,.063),BOTTLE)
	g.rod(door+Vector3(-.368,-.122,.194),door+Vector3(-.183,-.122,.194),.056,BRASS)
	var roof:=Vector3(21.343,3.39,-5.08)
	shelter(Vector3(21.34,1.54,-5.08),Vector3(8.4,3.18,7.88))
	wood.box(roof,Vector3(8.34,.182,7.89),BEAM)
	g.box(roof+Vector3.UP*.119,Vector3(8.51,.131,7.973),JADE)
	solid(roof,Vector3(8.37,.259,7.95))
	for x in [17.51,25.15]:
		for z in [-1.61,-8.75]:
			var post:=Vector3(x,1.631,z)
			wood.box(post,Vector3(.199,3.26,.196),CHEST)
			solid(post,Vector3(.216,3.26,.216))
			g.box(Vector3(x,.23,z),Vector3(.236,.461,.23),JADE)
			g.box(Vector3(x,.45,z),Vector3(.25,.054,.25),BRASS)
			var dx:=signf(roof.x-x)
			var dz:=signf(roof.z-z)
			wood.rod(Vector3(x,2.55,z),Vector3(x+dx*.74,3.23,z),.108,BEAM)
			wood.rod(Vector3(x,2.55,z),Vector3(x,3.23,z+dz*.74),.108,BEAM)
		wood.box(Vector3(x,3.17,-5.12),Vector3(.191,.289,7.828),CHEST)
	for z in [-1.61,-4.16,-6.41,-8.75]:
		wood.box(Vector3(21.34,3.174,z),Vector3(8.226,.229,.175),CHEST)
	# Указатели различимы продольно при входе и со стороны вентиляции.
	for axis in 2:
		var loc:Vector3=[Vector3(17.109,3.163,-4.939),Vector3(21.314,3.159,-1.092)][axis]
		var yaw:float=[-PI*.5,0.][axis]
		var rot:=Basis(Vector3.UP,yaw)
		solid(loc,Vector3(4.05,.767,.211),rot)
		g.box(loc,Vector3(4.05,.767,.145),TRIM,rot)
		g.box(loc+rot.z*.079,Vector3(3.96,.689,.069),JADE,rot)
		caption("МЕДПУНКТ",loc+rot.z*.129+rot.x*.327,.302,yaw,GLINT,23.,true)
		for d in [Vector3(.179,.516,.043),Vector3(.516,.179,.043)]:
			light.box(loc+rot.z*.128-rot.x*1.54,d,GLINT,rot)
	fixture(Vector3(20.17,2.832,-3.66),.529,.29)
	bulb(Vector3(18.228,2.251,-1.516),2.021,5.668,Color("#ffc170"),true)
	_rack()
	_stove()
	_sewing()

func _rack()->void:
	# Высокие стопки в глубине, под рукой маленькие свёртки.
	var case_at:=RACK+Vector3.UP*1.058
	wood.box(case_at+Vector3.RIGHT*.32,Vector3(.059,2.104,2.458),WALL)
	for z in [-1.242,0.,1.242]:
		wood.box(case_at+Vector3.BACK*z,Vector3(.717,2.117,.065),JADE)
	for k in 5:
		var y:=.167+k*.48
		wood.box(RACK+Vector3.UP*y,Vector3(.769,.066,2.568),CHEST)
		wood.box(RACK+Vector3(-.382,y,0.),Vector3(.061,.069,2.535),BONE)
		if k==4:continue
		for j in 4:
			var at:=RACK+Vector3(-.035,y+.082,j*.612-.919)
			var col:Color=[LIME,TRIM,ZINC,PAPER][(j+k)%4]
			for i in (2 if j==k or (j==1 and k==3) else 3):
				var p:=at+Vector3(rng.randf_range(-.032,.03),i*.105,rng.randf_range(-.017,.017))
				wood.box(p,Vector3(.485,.096,.399),col)
				wood.tube(p+Vector3(-.243,0.,-.19),p+Vector3(-.243,0.,.19),.047,.047,col,7)
				if i==1:
					wood.box(p+Vector3(-.294,0.,.097),Vector3(.014,.089,.056),FASCIA)
	solid(case_at,Vector3(.718,2.113,2.548))
	point("linen","Осмотреть полку с бельём",RACK+Vector3(-.415,1.229,0.),Vector3(.244,1.709,2.445))
	caption("БЕЛЬЁ",RACK+Vector3(-.427,2.091,0.),.125,-PI*.5,BONE,10.,true)
	g.box(RACK+Vector3(-.372,2.095,0.),Vector3(.092,.208,1.478),BOTTLE)
	var pair:=G.new()
	for side in [-1,1]:
		var hand:=RACK+Vector3(-.128,1.907,-.289+.089*side)
		pair.ellipsoid(hand,Vector3(.14,.046,.069),OCHRE,7,4)
		pair.ellipsoid(hand+Vector3(-.016,.005,side*.063),Vector3(.051,.031,.029),CHEST,6,3)
		pair.box(hand-Vector3.RIGHT*.103,Vector3(.086,.08,.134),FASCIA)
	dry_pair=pair.node(shell,surface("cloth"))
	dry_pair.visible=false
	var washing:=G.new()
	solid(Vector3(24.312,2.185,-6.768),Vector3(.833,.527,2.052))
	for i in 2:
		var a:=Vector3(24.67,2.399,-5.761-i*2.013)
		g.rod(a-Vector3.UP*2.392,a+Vector3.UP*.91,.081,COAL)
		solid(a-Vector3.UP*.731,Vector3(.103,3.289,.103))
		g.rod(a-Vector3.RIGHT*.727,a+Vector3.RIGHT*.047,.06,JADE)
		g.rod(a-Vector3.RIGHT*.608,a-Vector3.UP*.452,.039,JADE)
		if i==0:
			for line in [0.,.706]:g.tube(a-Vector3.RIGHT*line,a-Vector3.RIGHT*line-Vector3.BACK*2.013,.013,.013,ROPE,6)
	# Два ряда у тёплой решётки. По паре рукавиц на каждой прищепке.
	for i in 5:
		var a:=Vector3(24.66,2.394,-5.94-i*.371)
		var d:=.39 if i%2 else .527
		var col:Color=[PAPER,LIME,BONE][i%3]
		washing.box(a-Vector3.UP*(d*.5),Vector3(.063,d,.318),col)
		washing.box(a-Vector3.UP*(d-.061),Vector3(.067,.029,.319),FASCIA)
		for j in [-1,1]:
			washing.box(a+Vector3(0.,-.017,j*.104),Vector3(.087,.091,.042),CHEST)
	for i in 6:
		var a:=Vector3(23.969,2.382,-5.933-i*.332)
		var tint:Color=[FASCIA,TEAL,OCHRE][i%3]
		washing.box(a,Vector3(.041,.107,.041),CHEST)
		for side in [-1,1]:
			var b:=a+Vector3(0.,-.172,side*.069)
			washing.rod(a,b,.012,IRON)
			washing.ellipsoid(b,Vector3(.047,.122,.056),tint,6,4)
			washing.ellipsoid(b+Vector3(-.036,.016,.045*side),Vector3(.027,.043,.037),tint,6,3)
			washing.box(b+Vector3.UP*.103,Vector3(.107,.066,.094),TRIM)
	clean=washing.node(shell,surface("cloth"))
	clean.visible=false

func _stove()->void:
	var p:=Vector3(21.54,0.,-7.75)
	solid(p+Vector3.UP*.587,Vector3(.922,1.177,.877))
	g.box(p+Vector3.UP*.067,Vector3(1.71,.075,1.498),COAL)
	for i in [-1,1]:
		for j in [-1,1]:
			g.box(p+Vector3(i*.336,.161,j*.33),Vector3(.095,.315,.092),IRON)
	g.box(p+Vector3.UP*.703,Vector3(.876,.923,.856),IRON)
	for y in [.273,.993,1.182]:
		g.box(p+Vector3.UP*y,Vector3(.932,.079,.922),COAL)
	g.box(p+Vector3(0.,.661,.448),Vector3(.746,.495,.09),RUBBER)
	light.box(p+Vector3(0.,.666,.5),Vector3(.584,.339,.014),Color("#fb8d39"))
	for i in range(-3,4):
		g.box(p+Vector3(i*.082,.663,.511),Vector3(.019,.368,.044),IRON)
	g.box(p+Vector3(.331,.64,.559),Vector3(.043,.266,.073),BRASS)
	bulb(p+Vector3(0.,.713,.811),1.87,4.68,Color("#ff9046"),true)
	g.drum(p+Vector3(.19,2.63,-.223),.117,3.073,COAL)
	g.drum(p+Vector3(.19,4.139,-.223),.215,.124,IRON)
	g.drum(p+Vector3(.19,3.841,-.223),.134,.124,ZINC)
	# Круглый эмалированный чайник и дровница.
	var pot:=p+Vector3(-.128,1.232,.119)
	g.drum(pot+Vector3.UP*.105,.138,.187,JADE,14,.118)
	g.drum(pot+Vector3.UP*.21,.122,.046,BOTTLE,12,.056)
	g.drum(pot+Vector3.UP*.244,.038,.045,BEAM)
	g.tube(pot+Vector3(.061,.074,0.),pot+Vector3(.202,.208,0.),.058,.031,JADE,8)
	for s in [-1,1]:
		g.rod(pot+Vector3(.0,.139,.11*s),pot+Vector3(.0,.303,.069*s),.013,BRASS)
	g.rod(pot+Vector3(.0,.303,-.071),pot+Vector3(.0,.303,.071),.031,BEAM)
	var logs:=p+Vector3(1.015,0.,0.)
	solid(logs+Vector3.UP*.32,Vector3(.811,.602,.74))
	for i in 3:
		for j in 4-i:
			var a:=logs+Vector3((j-(3.-i)*.5)*.177,.119+i*.151,.321+rng.randf_range(-.061,.052))
			wood.tube(a,a-Vector3.BACK*.69,.086,.092,BEAM,7)
			wood.tube(a,a+Vector3.BACK*.01,.07,.07,GOLD,7)

func _sewing()->void:
	var desk:=Vector3(19.456,0.,-6.627)
	solid(desk+Vector3.UP*.458,Vector3(1.597,.927,.844))
	wood.box(desk+Vector3.UP*.907,Vector3(1.609,.086,.853),CHEST)
	for s in [-1,1]:
		for e in [-1,1]:wood.box(desk+Vector3(.713*s,.471,.329*e),Vector3(.093,.89,.093),BEAM)
		wood.box(desk+Vector3(0.,.801,.34*s),Vector3(1.477,.19,.076),BEAM)
	for k in 4:
		var spool:=desk+Vector3(-.61+.139*k,.994,-.253)
		g.drum(spool,.035,.114,PAPER,8)
		g.drum(spool,.049,.082,[FASCIA,TEAL,BRASS,LIME][k],8)
	for i in [-1,1]:
		var mitten:=desk+Vector3(i*.119,.994,.161)
		wood.ellipsoid(mitten,Vector3(.092,.041,.161),OCHRE,9,5)
		wood.ellipsoid(mitten+Vector3(.076*i,0.,.036),Vector3(.043,.036,.074),CHEST,7,4)
		wood.box(mitten+Vector3(0.,0.,.129),Vector3(.189,.084,.093),BONE)
		g.tube(mitten+Vector3(0.,0.,.159),desk+Vector3(.0,.956,.398),.009,.009,RUBBER,5)
	for k in 2:
		var p:=desk+Vector3(.486+.153*k,.96,-.186)
		g.drum(p+Vector3.UP*.176,.058,.332,JADE if k else VERMILION)
		g.drum(p+Vector3.UP*.362,.052,.061,TRIM)
		g.drum(p+Vector3.UP*.289,.061,.019,BRASS)

func _air()->void:
	var housing:=Vector3(30.54,1.549,-3.713)
	g.box(housing,Vector3(2.237,3.094,7.218),COAL)
	solid(housing,Vector3(2.232,3.094,7.22))
	for s in [-1,1]:
		g.box(housing+Vector3(0.,1.538*s,0.),Vector3(2.304,.133,7.284),BOTTLE)
		g.box(housing+Vector3(-1.102,0.,s*3.569),Vector3(.171,3.004,.148),ZINC)
	# Трубопровод не мешает проходу. Поворот каждой ветви виден
	# над соответствующей рукояткой вплоть до коллектора.
	for i in 3:
		var col:Color=[VERMILION,OCHRE,JADE][i]
		var pipe:=Vector3(30.42,3.17,-6.27+i*.87)
		var upper:=pipe+Vector3.UP*(.83+i*.52)
		g.tube(pipe,upper,.213,.213,col,12)
		g.tube(upper,upper-Vector3.RIGHT*4.426,.213,.213,col,12)
		g.ellipsoid(upper,Vector3.ONE*.225,col,10,5)
		for j in 3:
			var band:=upper-Vector3.RIGHT*(.91+j*1.217)
			g.tube(band,band-Vector3.RIGHT*.11,.242,.242,BRASS,10)
		g.drum(pipe+Vector3.UP*.13,.261,.127,ZINC)
	g.box(Vector3(25.579,4.49,-5.382),Vector3(.991,1.784,2.52),BOTTLE)
	for s in [-1,1]:
		g.tube(Vector3(25.581,5.376,-5.382+s*.937),Vector3(25.581,11.914,-5.382+s*.937),.06,.06,COAL,6)
		g.box(Vector3(25.579,4.49,-5.382+s*1.195),Vector3(1.057,1.921,.187),ZINC)
	g.box(Vector3(24.31,4.26,-5.381),Vector3(2.56,.916,1.117),JADE)
	g.box(Vector3(23.051,3.588,-5.381),Vector3(1.216,2.135,1.212),COAL)
	solid(Vector3(23.051,2.869,-5.381),Vector3(1.269,.853,1.27))
	g.box(Vector3(23.051,2.51,-5.381),Vector3(1.269,.072,1.27),RUBBER)
	for i in 9:
		g.box(Vector3(23.051,2.492,-5.9+i*.131),Vector3(1.145,.097,.04),ZINC,Basis(Vector3.RIGHT,-.32))
	var heating:=G.new()
	for i in 5:heating.box(Vector3(23.051,2.47,-5.975+i*.262),Vector3(1.061,.026,.057),Color("#ffb35a"))
	hot=heating.node(shell,G.material(true),false)
	hot.visible=false
	_manifold()
	_grille()

func _manifold()->void:
	var base:=VALVES
	g.box(base,Vector3(.297,1.721,2.723),JADE)
	g.box(base-Vector3.RIGHT*.154,Vector3(.052,1.593,2.612),BOTTLE)
	g.box(base+Vector3(-.212,.806,0.),Vector3(.312,.144,2.872),OCHRE)
	light.box(base+Vector3(-.312,.732,0.),Vector3(.093,.048,2.631),GLINT)
	g.box(base+Vector3(.0,1.111,0.),Vector3(.214,.412,2.865),BOTTLE)
	caption("ЗАСЛОНКИ",base+Vector3(-.119,1.111,0.),.238,-PI*.5,GLINT,20.,true)
	point("vents","Проверить заслонки",base-Vector3.RIGHT*.376,Vector3(.61,1.739,2.719))
	solid(base-Vector3.RIGHT*.178,Vector3(.302,1.739,2.677))
	# Схема соответствует карточке. Две соседние заслонки связаны
	# с одним манометром, средняя влияет сразу на оба прибора.
	for i in 2:
		var gauge:=base+Vector3(-.216,.326,(i*2-1)*.573)
		for j in 2:
			var start:=base+Vector3(-.195,-.349,(i+j-1)*.87)
			g.tube(start,gauge+Vector3(.021,0.,(j*2-1)*.076),.037,.037,BRASS,8)
		_gauge(gauge,"ПОДАЧА" if i==0 else "ОТТОК")
	var wheel:=_wheel()
	for i in 3:
		var hub:=base+Vector3(-.242,-.349,(i-1)*.87)
		caption(["I","II","III"][i],hub+Vector3(.052,-.323,0.),.126,-PI*.5,PAPER,12.,true)
		g.box(hub+Vector3(.033,.041,0.),Vector3(.062,.547,.637),TEAL)
		g.tube(hub+Vector3.RIGHT*.065,hub,.218,.221,ZINC,20)
		g.tube(hub,hub-Vector3.RIGHT*.009,.197,.197,COAL,20)
		for j in 3:
			var a:=(j-1)*1.07
			var axis:=Vector3(.0,cos(a),sin(a))
			g.box(hub+axis*.206-Vector3.RIGHT*.011,Vector3(.012,.036,.012),GLINT,Basis(Vector3.RIGHT,a))
			_digit(hub+axis*.273-Vector3.RIGHT*.006,j,.033,TRIM)
		g.tube(hub,hub-Vector3.RIGHT*.098,.048,.048,IRON,9)
		wheels.append(G.instance(shell,wheel,hub-Vector3.RIGHT*.086))
	bulb(base+Vector3(-1.31,1.,.452),2.82,5.58,Color("#ffdea7"),true)

func _wheel()->ArrayMesh:
	var wheel:=G.new()
	var red:=Color("#d45335")
	for j in 16:
		var a:=Vector3.UP.rotated(Vector3.RIGHT,TAU*j/16.)
		var b:=Vector3.UP.rotated(Vector3.RIGHT,TAU*(j+1)/16.)
		for k in 6:
			var start:=TAU*k/6.
			var end:=TAU*(k+1)/6.
			var r1:=.151+cos(start)*.026
			var r2:=.151+cos(end)*.026
			var h1:=Vector3.LEFT*(sin(start)*.026)
			var h2:=Vector3.LEFT*(sin(end)*.026)
			wheel.quad(a*r1+h1,a*r2+h2,b*r2+h2,b*r1+h1,red)
		if j%4==0:wheel.rod(Vector3.ZERO,a*.151,.039,red)
	wheel.tube(Vector3.RIGHT*.029,Vector3.LEFT*.027,.059,.059,red)
	wheel.tube(Vector3.LEFT*.027,Vector3.LEFT*.037,.033,.031,BRASS,8)
	wheel.box(Vector3(-.028,.116,0.),Vector3(.011,.129,.026),GLINT)
	return wheel.finish(surface("iron"))

func _gauge(center:Vector3,label:String)->void:
	var face:=center-Vector3.RIGHT*.077
	g.tube(center+Vector3.RIGHT*.039,face+Vector3.RIGHT*.023,.311,.311,BRASS,24)
	g.tube(face+Vector3.RIGHT*.024,face+Vector3.RIGHT*.008,.297,.289,COAL,24)
	g.tube(face+Vector3.RIGHT*.008,face,.272,.27,PAPER,24)
	caption(label,face+Vector3(-.008,-.149,0.),.061,-PI*.5,BOTTLE,8.)
	for j in 21:
		var a:=(j-10)*.128
		var axis:=Vector3(.0,cos(a),sin(a))
		var major:=j%5==0
		g.box(face+axis*.231,Vector3(.009,.051 if major else .024,.009),COAL,Basis(Vector3.RIGHT,a))
		if major:_digit(face+axis*.169-Vector3.RIGHT*.006,int(j/5),.026,COAL)
	var marker:=G.new()
	marker.tri(Vector3(0.,-.052,-.014),Vector3(0.,-.052,.014),Vector3.UP*.13,LENS)
	marker.box(Vector3(0.,.223,0.),Vector3(.01,.054,.016),LENS)
	marker.tube(Vector3.RIGHT*.019,Vector3.LEFT*.013,.029,.028,COAL,9)
	marker.tube(Vector3.LEFT*.013,Vector3.LEFT*.017,.017,.017,GOLD,8)
	var pointer:=marker.node(shell,surface("iron"))
	pointer.position=face-Vector3.RIGHT*.018
	needles.append(pointer)

# Деления составлены из печатных чёрточек в общей поверхности пульта.
func _digit(at:Vector3,value:int,scale:float,ink:Color)->void:
	var line:String=["0125430","678 45","012345","0123 254","032 125"][value]
	var nodes:=[Vector3(0.,1.,-.53),Vector3(0.,1.,.53),Vector3(0.,0.,.53),
		Vector3(0.,0.,-.53),Vector3(0.,-1.,-.53),Vector3(0.,-1.,.53),
		Vector3(0.,.61,-.41),Vector3.UP,Vector3.DOWN]
	for j in range(1,line.length()):
		if line[j]==" " or line[j-1]==" ":continue
		var a:Vector3=at+nodes[int(line[j-1])]*scale
		var b:Vector3=at+nodes[int(line[j])]*scale
		var side:=(b-a).normalized().cross(Vector3.RIGHT)*scale*.133
		g.quad(a-side,b-side,b+side,a+side,ink)

func _grille()->void:
	var vent:=STREAM-Vector3.UP*.391
	g.box(vent,Vector3(.281,2.088,1.998),ZINC)
	g.box(vent-Vector3.RIGHT*.151,Vector3(.039,1.929,1.846),RUBBER)
	for i in 15:
		g.box(vent+Vector3(-.204,(i-7)*.126,0.),Vector3(.1,.043,1.825),TEAL,Basis(Vector3.BACK,.31))
	for i in 7:
		g.box(vent+Vector3(-.259,0.,(i-3)*.286),Vector3(.065,1.92,.025),ZINC)
	g.box(vent+Vector3(-.092,1.086,0.),Vector3(.519,.149,2.234),JADE)
	light.box(vent+Vector3(-.258,1.016,0.),Vector3(.121,.073,1.803),AQUA)
	point("ribbon","Проследить за лентой",vent-Vector3.RIGHT*.439,Vector3(.919,1.845,1.912))
	solid(vent-Vector3.RIGHT*.142,Vector3(.316,2.03,1.975))
	# Парные засечки рядом повторяются на среднем блоке спасателей.
	for j in [-1,1]:
		g.box(vent+Vector3(-.329,.431,.776+j*.044),Vector3(.069,.197,.041),GOLD,Basis(Vector3.RIGHT,.19))
	g.box(vent+Vector3(-.294,.441,.772),Vector3(.045,.309,.255),BOTTLE)
	var tie:=STREAM-Vector3.RIGHT*.369
	g.tube(tie,tie+Vector3.RIGHT*.126,.077,.066,BRASS)
	g.ellipsoid(tie,Vector3(.059,.057,.091),VERMILION)
	# Лента поворачивается звеньями от неподвижного узла, каждый
	# следующий отрезок продолжает нижний край предыдущего.
	for i in 6:
		var cloth:=G.new()
		cloth.box(Vector3.DOWN*.08,Vector3(.016,.17,.119),Color("#ed4a2d"))
		if i in [1,5]:cloth.box(Vector3.DOWN*.081,Vector3(.019,.046,.121),TRIM)
		var strip:=cloth.node(shell,surface("cloth"),false)
		strip.position=tie
		if i in [1,5]:
			var ink:=G.caption(strip,"ПОДАЧА 3" if i==1 else "ОТТОК 2",Vector3(-.013,-.082,.0),.015,-PI*.5,BOTTLE)
			ink.visibility_range_end=2.8
		strips.append(strip)
	bulb(vent+Vector3(-.91,.833,.87),2.15,5.186,Color("#cbe4dd"),true)
	# Электрик сверяет ленту с манометром у торца.
	var dial:=vent+Vector3(0.,.108,1.512)
	g.box(dial,Vector3(.201,.734,.669),TEAL)
	g.tube(dial,dial-Vector3.RIGHT*.131,.29,.29,BRASS,16)
	g.tube(dial-Vector3.RIGHT*.134,dial-Vector3.RIGHT*.151,.251,.251,BONE,16)
	g.rod(dial-Vector3.RIGHT*.169,dial+Vector3(-.168,.167,.118),.018,FASCIA)
	for j in range(-5,6):
		var a:=.411*j
		var at:=dial+Vector3(-.157,.206*cos(a),.206*sin(a))
		g.box(at,Vector3(.013,.029,.012),COAL,Basis(Vector3.RIGHT,a))
	g.tube(dial-Vector3.RIGHT*.17,dial-Vector3.RIGHT*.191,.029,.029,IRON,7)

func animate(t:float,s:Dictionary)->void:
	var air:=Vector3i(s.air[0],s.air[1],s.air[2]) if s.has("air") else Vector3i.ZERO
	if air!=last_air:
		last_air=air
		for i in 3:wheels[i].rotation.x=(air[i]-1)*1.07
		for i in 2:needles[i].rotation.x=(air[i]+air[i+1]-2)*.64
	var drying:bool=s.get("done",false)
	hot.visible=drying
	dry_pair.visible=drying
	clean.visible=s.get("returned",false)
	var p:=STREAM-Vector3.RIGHT*.369
	for i in strips.size():
		var strip:Node3D=strips[i]
		var theta:=t*4.3-i*.58
		var sway:=.48*sin(theta)+.157*cos(theta*.533)
		var lift:=1.314+.118*sin(theta*1.62) if drying else .234+.212*sin(theta*1.53)
		strip.position=p
		strip.rotation=Vector3(.178 if drying else sway,-.376 if drying else .0,-lift)
		p-=strip.basis.y*.159

func _hoist()->void:
	# Канат перекинут через три блока. У стоек петли с карабинами
	# и метки контрольного участка. На столе запасной барабан.
	var p:=FRAME
	solid(p+Vector3(.302,1.3,0.),Vector3(.89,2.669,4.417))
	point("ropes","Осмотреть трос на блоках",p+Vector3(-.174,1.507,0.),Vector3(.645,1.957,3.994))
	for side in [-1,1]:
		var foot:=p+Vector3(.36,0.,side*2.091)
		g.box(foot+Vector3.UP*.082,Vector3(.802,.164,.521),IRON)
		g.box(foot+Vector3.UP*1.442,Vector3(.177,2.772,.187),JADE)
		g.rod(foot+Vector3.UP*1.892,foot+Vector3(0.,2.783,-side*.871),.11,COAL)
		for j in 4:
			g.box(foot+Vector3(-.111,.216+j*.23,0.),Vector3(.049,.114,.217),GOLD,Basis(Vector3.RIGHT,.29))
	g.box(p+Vector3(.321,2.868,0.),Vector3(.368,.271,4.698),OCHRE)
	g.box(p+Vector3(.197,2.841,0.),Vector3(.298,.358,2.59),BOTTLE)
	caption("ПРОВЕРКА ТРОСА",p+Vector3(.027,2.843,0.),.167,-PI*.5,GLINT,20.,true)
	g.box(p+Vector3(.263,.855,0.),Vector3(.923,.248,4.609),JADE)
	wood.box(p+Vector3(.261,1.,0.),Vector3(.952,.117,4.662),CHEST)
	g.box(p+Vector3(.438,.38,0.),Vector3(.586,.628,4.118),COAL)
	for i in 4:
		var drawer:=p+Vector3(.139,.399,(i-1.5)*.995)
		wood.box(drawer,Vector3(.124,.557,.956),TEAL)
		g.box(drawer+Vector3(-.117,.089,0.),Vector3(.174,.067,.261),ZINC)
	# Рабочая ветвь идёт по общей касательной между соседними блоками.
	# Средний охвачен снизу, наружные сверху, хвосты уходят отвесно.
	var deflection:=asin(2.*.346/1.328)
	var prev:=Vector3.ZERO
	for i in 3:
		var wheel:=p+Vector3(.036,2.163,1.328*(i-1))
		g.box(wheel+Vector3(.322,.298,0.),Vector3(.173,.839,.176),COAL)
		g.tube(wheel+Vector3.RIGHT*.323,wheel,.154,.118,ZINC,8)
		g.tube(wheel+Vector3.RIGHT*.063,wheel-Vector3.RIGHT*.032,.316,.316,IRON,16)
		g.tube(wheel-Vector3.RIGHT*.039,wheel-Vector3.RIGHT*.085,.302,.29,OCHRE,16)
		g.tube(wheel-Vector3.RIGHT*.089,wheel-Vector3.RIGHT*.157,.106,.091,COAL,9)
		for j in 6:
			var dir:=Vector3(.0,sin(j*PI/3.),cos(j*PI/3.))
			var bolt:=wheel+dir*.212-Vector3.RIGHT*.095
			g.tube(bolt,bolt-Vector3.RIGHT*.025,.026,.026,COAL,6)
		if i==1:
			for j in [-1,1]:
				g.box(wheel+Vector3(-.111,.176,j*.039),Vector3(.034,.144,.034),RUBBER,Basis(Vector3.RIGHT,.19))
		var a:=(-PI*.5 if i==0 else -deflection)
		var b:=(PI*.5 if i==2 else deflection)
		for k in 11:
			var angle:=lerpf(a,b,k/10.)
			var cur:=wheel+Vector3(.0,.346*cos(angle)*(-1 if i==1 else 1),.346*sin(angle))
			if i or k:g.tube(prev,cur,.034,.034,ROPE,6,false)
			prev=cur
	for s in [-1,1]:
		var cord:=p+Vector3(.036,2.166,1.674*s)
		g.tube(cord,cord-Vector3.UP*.814,.034,.034,ROPE,7)
		for j in 3:g.drum(cord-Vector3.UP*(.501+j*.087),.041,.039,FASCIA if j else JADE,7)
		g.drum(cord-Vector3.UP*.788,.068,.122,COAL,8)
		var end:=cord-Vector3.UP*.935
		for i in 8:
			var a:=Vector3(0.,cos(i*PI*.25)*.112,sin(i*PI*.25)*.069)
			var b:=Vector3(0.,cos((i+1)*PI*.25)*.112,sin((i+1)*PI*.25)*.069)
			g.tube(end+a,end+b,.019,.019,ZINC if i!=3 else LENS,6,false)
	var drum:=p+Vector3(.11,1.373,.0)
	for i in 9:
		var centre:=drum+Vector3.BACK*(i-4)*.068
		g.tube(centre-Vector3.BACK*.031,centre+Vector3.BACK*.031,.253,.253,ROPE,12)
	for side in [-1,1]:
		var flange:Vector3=drum+Vector3.BACK*.319*side
		g.tube(flange,flange+Vector3.BACK*.047*side,.316,.316,JADE,14)
	var note:=drum-Vector3.RIGHT*.276
	wood.box(note,Vector3(.024,.218,.574),PAPER)
	caption("Вторую открывать\nдо упора, иначе заедает",note-Vector3.RIGHT*.018,.028,-PI*.5,BOTTLE,3.8)
	g.box(note+Vector3(-.016,.101,0.),Vector3(.021,.036,.101),IRON)
	bulb(p+Vector3(-1.589,2.61,.072),3.974,6.45,Color("#ffe3b4"),true)

func _bus()->void:
	var rot:=Basis(Vector3.UP,TURN)
	solid(BUS+Vector3.UP*1.633,Vector3(9.176,3.257,2.526),rot)
	for data in [g,light,glass,wood]:data.place(BUS,TURN)
	# Основание и пояс с загибом на нос. Боковая дверь открыта,
	# снег остался только по краям ступенек.
	g.box(Vector3(.0,.771,.0),Vector3(9.004,.747,2.359),BOTTLE)
	g.box(Vector3(.0,1.228,.0),Vector3(9.077,.609,2.445),JADE)
	g.box(Vector3(.0,1.55,.0),Vector3(9.092,.194,2.456),BONE)
	g.box(Vector3(.0,1.694,.0),Vector3(9.088,.107,2.462),FASCIA)
	g.box(Vector3(.0,1.758,.0),Vector3(9.093,.037,2.463),ZINC)
	g.box(Vector3(.0,2.941,.0),Vector3(9.083,.427,2.468),BONE)
	g.box(Vector3(.0,3.149,.0),Vector3(8.992,.201,2.389),JADE)
	g.box(Vector3(.0,3.258,.0),Vector3(8.798,.116,2.099),ZINC)
	for x in [-3.883,-1.27,1.289,3.854]:
		g.box(Vector3(x,3.323,0.),Vector3(.129,.129,2.156),COAL)
	for s in [-1,1]:
		var z:float=s*1.246
		# Видимые снаружи спинки и поручни вместо сплошных окон.
		for i in 6:
			var seat:=Vector3(-1.551+i*1.043,1.817,z*.612)
			wood.box(seat,Vector3(.176,.65,.726),WALL,Basis(Vector3.BACK,-.119))
			g.box(seat+Vector3(.015,.346,0.),Vector3(.088,.103,.778),TRIM)
		g.rod(Vector3(-4.11,2.593,z*.561),Vector3(4.099,2.593,z*.561),.046,BRASS)
		g.box(Vector3(0.,2.746,z*.967),Vector3(8.978,.107,.079),COAL)
		for j in 9:
			var x:float=-4.485+j*1.115
			var col:=BONE if j%2==0 else COAL
			g.box(Vector3(x,2.239,z*.959),Vector3(.114,1.023,.09),col)
			if j==8:continue
			if s==-1 and j==1:
				_step(x+.558)
				continue
			glass.box(Vector3(x+.557,2.225,z*.968),Vector3(1.034,.962,.024),PAPER)
			g.box(Vector3(x+.557,2.533,z*.98),Vector3(1.108,.042,.051),COAL)
			g.box(Vector3(x+.56,2.532,z*.966),Vector3(.029,.36,.069),COAL)
		g.box(Vector3(.0,3.127,z),Vector3(9.049,.058,.068),BRASS)
		g.rod(Vector3(-4.517,2.263,z*.937),Vector3(-4.651,2.177,z*1.303),.044,ZINC)
		g.box(Vector3(-4.651,2.061,z*1.303),Vector3(.104,.359,.192),BOTTLE)
		for x in [-2.156,2.936]:
			var hub:=Vector3(x,.524,z)
			g.tube(hub-Vector3.BACK*.239*s,hub+Vector3.BACK*.096*s,.527,.527,RUBBER,18)
			g.tube(hub+Vector3.BACK*.104*s,hub+Vector3.BACK*.151*s,.324,.299,ZINC,16)
			g.tube(hub+Vector3.BACK*.159*s,hub+Vector3.BACK*.194*s,.156,.148,BOTTLE,10)
			for k in 6:
				var lug:=hub+Vector3(.22*cos(k*TAU/6.),.22*sin(k*TAU/6.),s*.155)
				g.tube(lug,lug+Vector3.BACK*s*.024,.037,.037,COAL,6)
	# Раздельное ветровое стекло и поворотные щётки.
	for s in [-1,1]:
		var nose:=Vector3(-4.549,0.,s*.917)
		g.box(Vector3(4.465,2.239,s*.53),Vector3(.075,1.019,1.153),TEAL)
		g.box(Vector3(-4.506,2.251,1.122*s),Vector3(.139,1.073,.126),BONE)
		glass.box(Vector3(-4.517,2.236,.559*s),Vector3(.029,.967,1.011),PAPER)
		g.rod(nose+Vector3(-.043,1.716,-.704*s),nose+Vector3(-.043,1.917,-.021*s),.026,COAL)
		g.rod(nose+Vector3(-.036,1.858,-.458*s),nose+Vector3(-.036,1.96,.156*s),.039,COAL)
		var headlamp:=nose+Vector3(0.,1.126,0.)
		g.tube(headlamp,headlamp-Vector3.RIGHT*.099,.203,.203,ZINC,14)
		light.tube(headlamp-Vector3.RIGHT*.103,headlamp-Vector3.RIGHT*.123,.164,.149,GLINT,14)
		light.box(nose+Vector3(-.046,1.384,0.),Vector3(.086,.119,.257),OCHRE)
		light.box(nose+Vector3(-.046,2.968,.072*s),Vector3(.086,.083,.167),OCHRE)
		g.box(nose+Vector3(-.126,.583,-.397*s),Vector3(.181,.312,.106),RUBBER)
	# Сиденье водителя, приборная панель и руль слева от прохода.
	g.box(Vector3(-4.329,1.862,0.),Vector3(.341,.236,2.179),COAL)
	g.box(Vector3(-3.062,2.012,.636),Vector3(.219,.556,.641),BEAM,Basis(Vector3.BACK,-.131))
	g.box(Vector3(-3.028,2.296,.636),Vector3(.141,.187,.417),WALL)
	var steer:=Vector3(-3.957,2.058,.584)
	g.rod(steer,steer+Vector3(-.314,-.216,.0),.041,RUBBER)
	for j in 12:
		var a:=TAU*j/12.
		var b:=TAU*(j+1)/12.
		var u:=steer+Vector3(.146*cos(a),-.116*cos(a),.179*sin(a))
		var v:=steer+Vector3(.146*cos(b),-.116*cos(b),.179*sin(b))
		g.rod(u,v,.022,COAL)
		if j%4==0:g.rod(steer,u,.019,COAL)
	g.box(Vector3(-4.521,2.23,0.),Vector3(.078,1.108,.091),COAL)
	g.box(Vector3(-4.543,.687,0.),Vector3(.213,.219,2.529),ZINC)
	g.box(Vector3(-4.546,2.952,0.),Vector3(.096,.287,1.612),BOTTLE)
	g.box(Vector3(-4.557,1.188,0.),Vector3(.084,.607,1.257),RUBBER)
	for j in 5:g.box(Vector3(-4.623,.959+j*.116,0.),Vector3(.041,.032,1.203),ZINC)
	for i in 4:light.box(Vector3(-2.872+i*2.087,2.728,.0),Vector3(.641,.065,.211),GLINT)
	for data in [g,light,glass,wood]:data.place()
	caption("ДЕЖУРНЫЙ",BUS+rot*Vector3(-4.605,2.955,0.),.149,TURN-PI*.5,GLINT,22.,true)
	bulb(BUS+rot*Vector3(-4.973,1.448,-.504),2.02,6.268,Color("#ffb565"),true)
	bulb(BUS+rot*Vector3(-2.873,2.081,-1.458),1.937,4.675,Color("#ffdeae"),true)

func _step(x:float)->void:
	g.box(Vector3(x,1.523,-1.245),Vector3(1.003,2.259,.077),BOTTLE)
	g.box(Vector3(x+.463,1.642,-1.326),Vector3(.243,2.201,.087),BONE)
	for side in [-1,1]:
		g.box(Vector3(x+.492*side,1.52,-1.388),Vector3(.037,2.29,.041),GOLD)
	for i in 3:
		var step:=Vector3(x,.196+i*.21,-1.827+.208*i)
		g.box(step-Vector3.UP*(.091+i*.21)*.5,Vector3(1.088,.292+i*.21,.291),COAL)
		g.box(step-Vector3.BACK*.144,Vector3(1.093,.049,.022),BRASS)
		wood.ellipsoid(step+Vector3(.324,.087,-.044),Vector3(.173,.061,.118),SNOW,7,3)
	light.box(Vector3(x,2.654,-1.346),Vector3(.808,.056,.146),GLINT)
	solid(BUS+Basis(Vector3.UP,TURN)*Vector3(x,.35,-1.582),Vector3(1.069,.636,.715),Basis(Vector3.UP,TURN))

func _threshold()->void:
	# Сугробы у косяков. Дорожка из мокрых следов обрывается у настила.
	for s in [-1,1]:
		for i in 4:
			var p:=Vector3(14.751+i*.511,.019,s*(4.531+rng.randf_range(-.347,.347)))
			g.ellipsoid(p,Vector3(.541,.127-.016*i,.473),SNOW,7,3)
	for j in 9:
		var step:=Vector3(15.449+j*.491,.024,.295-j*.207+(j%2)*.22)
		var rot:=Basis(Vector3.UP,-1.099+(.106 if j%2 else -.147))
		g.drum(step,.065,.01,COAL,7)
		g.box(step+rot.z*.052,Vector3(.124,.014,.105),COAL,rot)
		g.box(step+rot.z*.191,Vector3(.096,.012,.098),COAL,rot)

func _shadows()->void:
	# Внутри выработки перекрытие гасит прямой свет. Пятна мягкого
	# затенения от больших неподвижных предметов объединены в одну сетку.
	var shade:=G.new()
	_patch(shade,BUS+Vector3.UP*.021,Vector2(4.541,1.291),TURN,.931)
	_patch(shade,FRAME+Vector3(.336,.021,0.),Vector2(.44,2.284),.0,.647)
	_patch(shade,Vector3(30.54,.022,-3.713),Vector2(1.116,3.636),.0,.681)
	_patch(shade,RACK+Vector3.UP*.034,Vector2(.361,1.22),.0,.386)
	_patch(shade,Vector3(19.456,.034,-6.625),Vector2(.798,.418),.0,.292)
	_patch(shade,Vector3(21.54,.035,-7.75),Vector2(.789,.727),.0,.435)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	shade.node(shell,mat,false).visibility_range_end=36.

func _patch(data:G,p:Vector3,w:Vector2,angle:float,blur:float)->void:
	var v:=[Vector3(-1.,0.,1.),Vector3(1.,0.,1.),Vector3(1.,0.,-1.),Vector3(-1.,0.,-1.)]
	var edges:=[]
	var inner:=Color(.03,.04,.05,.67)
	var outer:=Color(.03,.04,.05,.0)
	for i in 4:
		v[i]*=Vector3(w.x,.0,w.y)
		edges.append(v[i]+v[i].sign()*blur)
	data.place(p,angle)
	data.quad(v[0],v[1],v[2],v[3],inner)
	for i in 4:
		data.quad(v[i],v[(i+1)%4],edges[(i+1)%4],edges[i],inner)
		data.paint[-2]=outer
		data.paint[-1]=outer
