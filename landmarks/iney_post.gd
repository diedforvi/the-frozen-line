extends "res://landmarks/iney_stock.gd"
## Три непохожие грузовые площадки. Все посылки рассчитаны на осмотр
## со стороны пути. У штабеля, тележки и навеса отдельные габариты.

const OPEN_TIME:=.677
const ANGLE:=-1.751
const PITCH:=.219
const HINGE:=Vector3(.71,PITCH,0.)
var lids:Array[MeshInstance3D]=[]
var elapsed:=0.
var seal:=0
var cloth=G.new()

func install(parent:Node3D,state:Dictionary) -> void:
	seal=state.seal
	var pieces:=recall(parent,"mail")
	if not pieces.is_empty():
		lids.assign(pieces)
	else:
		_depot(parent)
		remember("mail",lids)
	elapsed=OPEN_TIME if state.part else 0.
	tick(0.,state,0.)

func _depot(parent:Node3D) -> void:
	start(parent,"Почтовый двор")
	# Раздельные границы для трёх групп. На мобильном рендерере соседняя
	# постройка больше не отбирает у груза лимит источников света.
	for n in 3:
		match n:
			0: _trolley(Course.NODES.box0)
			1: _stack(Course.NODES.box1)
			2: _lean_to(Course.NODES.box2)
		_parcel(Course.NODES["box%d"%n],n)
		finish()
		shadows()
		var textured:=G.instance(shell,cloth.finish(surface("cloth")))
		textured.visibility_range_end=38.
		cloth=G.new()
		g=G.new()
		wood=G.new()
		light=G.new()

func tick(dt:float,state:Dictionary,dark:float) -> void:
	if state.part and elapsed<OPEN_TIME:
		elapsed=minf(elapsed+dt,OPEN_TIME)
	lids[seal].rotation.z=ANGLE*smoothstep(.017,OPEN_TIME,elapsed)
	for lamp in lamps:
		lamp[0].light_energy=lamp[1]*(.146+.954*dark)

func _parcel(p:Vector3,n:int) -> void:
	var coat:Color=[Color("a5683f"),Color("855537"),Color("a97545")][n]
	var tone:=coat.lightened(.137)
	var center:=p+Vector3(.377,-.017,0.)
	wood.box(center-PIN*.212,Vector3(.655,.052,.846),BEAM)
	for i in 4:
		var offset:=Vector3(0.,-.177+.113*i,0.)
		var paint:=coat.lerp(tone,rng.randf_range(.047,.97))
		for s:int in [-1,1]:
			wood.box(center+offset+Vector3(.313*s,0.,0.),Vector3(.038,.11,.843),paint)
			wood.box(center+offset+Vector3(0.,0.,.403*s),Vector3(.592,.11,.037),paint.darkened(.07))
	for s:int in [-1,1]:
		for t:int in [-1,1]:
			var q:=center+Vector3(s*.326,.003,t*.35)
			g.box(q,Vector3(.036,.468,.096),FOREST)
			g.box(q+Vector3(-s*.036,0.,t*.072),Vector3(.098,.468,.034),FOREST)
			for y in [-.186,.003,.195]:
				g.tube(q+Vector3(s*.018,y,0.),q+Vector3(s*.024,y,0.),.012,.012,BRASS,6)
		var bar:=center+Vector3(0.,.039,.436*s)
		g.box(bar,Vector3(.269,.101,.027),IRON)
		g.box(bar+Vector3(0,.01,.031*s),Vector3(.199,.043,.039),BRASS)
		g.box(center+Vector3(.33,.22,s*.269),Vector3(.069,.076,.114),BRASS)
		g.box(center+Vector3(-.337,.0,s*.307),Vector3(.019,.459,.018),TWINE)
	g.box(center+Vector3(-.343,.138,0.),Vector3(.014,.019,.814),TWINE)
	g.box(center+Vector3(-.343,-.12,0.),Vector3(.014,.019,.814),TWINE)
	g.box(center+Vector3(-.348,.0,-.157),Vector3(.019,.462,.022),LEATHER)
	label_mark(p,n)
	# За откинутой крышкой видны вощёная прокладка и гнездо катушки.
	wood.box(center+PIN*.097,Vector3(.578,.087,.758),Color("aa8e5e"))
	g.drum(center+PIN*.143,.209,.017,WOOL,20)
	g.drum(center+PIN*.154,.19,.015,BEAM,20)
	g.drum(center+PIN*.169,.049,.038,LEATHER,10)
	for t:int in [-1,1]:
		cloth.box(center+Vector3(.0,.166,.296*t),Vector3(.565,.013,.207),
			Color("c0a475"),Basis(Vector3.RIGHT,t*-.28))
		cloth.box(center+Vector3(.212*t,.158,0.),Vector3(.133,.012,.417),
			Color("c7a972"),Basis(Vector3.BACK,t*.54))
	var cover=G.new()
	for i in 6:
		cover.box(Vector3(-.334,.022,-.354+i*.142),Vector3(.696,.046,.139),
			coat.lerp(tone,rng.randf_range(.047,.97)))
	for t:int in [-1,1]:
		cover.box(Vector3(-.334,.057,.345*t),Vector3(.704,.027,.093),FOREST)
		cover.box(Vector3(-.334,-.019,.31*t),Vector3(.569,.041,.069),tone)
		cover.box(Vector3(-.339,.053,.29*t),Vector3(.686,.018,.02),TWINE)
		cover.tube(Vector3(0.,0.,t*.287),Vector3(0.,0.,t*.223),.034,.034,GOLD,10)
		for x in [-.046,-.615]:
			cover.drum(Vector3(x,.073,t*.345),.011,.011,GOLD,6)
	cover.box(Vector3(-.341,.057,-.157),Vector3(.71,.026,.027),LEATHER)
	cover.box(Vector3(-.699,.008,-.157),Vector3(.021,.116,.048),BRASS)
	cover.box(Vector3(-.696,-.047,-.157),Vector3(.033,.023,.058),VERMILION)
	cover.box(Vector3(-.369,-.005,0.),Vector3(.37,.017,.441),Color("dcbb8c"))
	# На внутренней стороне крышки выжжен знак электротехнического груза.
	var at:=Vector3(-.364,-.016,0.)
	var a:=at+Vector3(-.138,0.,.061)
	var b:=at+Vector3(.023,0.,-.096)
	var c:=at+Vector3(.004,0.,-.01)
	var d:=at+Vector3(.148,0.,-.065)
	var e:=at+Vector3(-.021,0.,.089)
	var f:=at+Vector3(-.003,0.,.009)
	cover.tri(a,b,f,LEATHER)
	cover.tri(d,e,c,LEATHER)
	cover.quad(f,b,c,e,LEATHER)
	var lid:=G.instance(shell,cover.finish(surface("wood")),p+HINGE)
	lid.name="Крышка "+Course.TAGS[n]
	lid.visibility_range_end=56.
	lids.append(lid)
	solid(center,Vector3(.649,.507,.837))
	item("box%d"%n,Vector3(.398,.555,.868))

func _bundle(p:Vector3,w:Vector3,tone:Color,turn:float=0.) -> void:
	var rot:=Basis(PIN,turn)
	cloth.box(p,w,tone,rot)
	for t:int in [-1,1]:
		cloth.box(p+rot*Vector3(0.,0.,t*w.z*.279),Vector3(w.x+.012,w.y+.013,.014),TWINE,rot)
	cloth.box(p-PIN*w.y*.039,Vector3(w.x+.009,.012,w.z+.014),TWINE,rot)
	cloth.box(p+rot*Vector3(-w.x*.504,w.y*.121,.014),Vector3(.008,w.y*.315,w.z*.362),LINEN,rot)
	cloth.box(p+rot*Vector3(w.x*.038,w.y*.51,-.014),Vector3(w.x*.475,.008,w.z*.35),PAPER,rot)

func _crate(p:Vector3,w:Vector3,tone:Color) -> void:
	wood.box(p,w-Vector3(.048,.014,.053),tone)
	for s:int in [-1,1]:
		var shoulder:=w.z*.5-.061
		wood.box(p+SIDE*s*shoulder,Vector3(w.x,w.y,.106),BEAM.lerp(tone,.529))
		wood.box(p+Vector3(0.,s*(w.y*.5-.043),0.),Vector3(w.x-.004,.078,w.z),BEAM.lerp(tone,.47))
		g.box(p+Vector3(-w.x*.5+.011,0.,s*shoulder),Vector3(.027,w.y*.961,.037),GREY)
		for t:int in [-1,1]:
			face(p+Vector3(-w.x*.5,s*(w.y*.5-.048),t*shoulder),.013,.009,ZINC,6)
	wood.rod(p+Vector3(-w.x*.5+.017,-w.y*.5+.062,-w.z*.5+.083),
		p+Vector3(-w.x*.5+.017,w.y*.5-.062,w.z*.5-.083),.03,BEAM.lerp(tone,.73),.081)
	solid(p,w)

func _sack(p:Vector3,r:float,h:float,tilt:float,tone:Color) -> void:
	var profile:=[.523,.936,1.,.865,.627,.259,.346]
	var height:=[.0,.092,.328,.724,.857,.926,1.]
	var last:Array[Vector3]=[]
	for k in 21:
		var a:=TAU*k/20.
		var next:Array[Vector3]=[]
		for j in 7:
			var wav:=1.+.108*cos(a*5.+j*.263)+.048*sin(3.*a-.519*j)+(.109 if j>=4 else .035)*sin(a*8.+.21*j)
			var radius:float=profile[j]*r*wav
			next.append(p+Vector3(cos(a)*radius,h*height[j],sin(a)*radius*.84+height[j]*tilt))
			if k and j:
				var fold:float=.061*cos(a*5.+j*.284)+.064*j/6.-.126*(1.-height[j])
				cloth.quad(last[j-1],last[j],next[j],next[j-1],tone.lightened(fold))
		if k:
			cloth.tri(p+Vector3(0.,h*.91,tilt),next[6],last[6],tone.darkened(.56))
		if k==8:
			for j in range(1,6):
				cloth.tube(next[j-1],next[j],.004,.004,LEATHER,5,false)
			cloth.rod(next[4]+FRONT*.007,next[4]+Vector3(-.036,-h*.23,.04),.084,LINEN,.009)
		last=next
	cloth.drum(p+Vector3(0.,h*.925,tilt*.927),r*.301,.034,LEATHER)
	cloth.drum(p+Vector3(0.,h*.926,tilt*.927),r*.316,.012,TWINE)

func _wheel(p:Vector3) -> void:
	var q:=p+FRONT*.046
	var last:=SIDE
	for j in range(1,21):
		var a:=TAU*j/20.
		var next:=Vector3(0.,sin(a),cos(a))
		var pt:=p+(next+last)*.137
		var axis:=Basis(Vector3.RIGHT,-a+TAU/40.)
		g.box(pt,Vector3(.078,.088,.048),IRON,axis)
		g.box(pt+(next+last)*.012,Vector3(.09,.096,.018),RUBBER,axis)
		if j%2==0:
			g.rod(p+next*.047,p+next*.266,.026,FASCIA)
		last=next
	g.tube(p+Vector3.RIGHT*.042,q,.071,.071,BRASS,12)
	face(q,.046,.023,IRON,9)
	face(q+FRONT*.024,.026,.008,GOLD,6)

func _trolley(at:Vector3) -> void:
	var p:=Vector3(at.x+.504,0.,at.z)
	var deck:=p+PIN*.624
	seat(p,1.249,1.954,.247)
	for i in 12:
		var step:=Vector3(0.,-.031,-1.023+.186*i)
		wood.box(deck+step,Vector3(1.235,.06,.182),CHEST.lightened(rng.randf_range(-.117,.027)))
	solid(p+PIN*.317,Vector3(1.229,.632,2.214))
	for s:int in [-1,1]:
		var sill:=p+Vector3(s*.602,.534,0.)
		wood.box(sill,Vector3(.089,.174,2.269),FASCIA)
		g.box(sill-PIN*.079,Vector3(.095,.023,2.263),GREY)
		g.box(sill+PIN*.079,Vector3(.095,.012,2.267),BRASS)
		g.box(p+Vector3(0,.545,s*1.117),Vector3(1.252,.15,.062),IRON)
		var axle:=p+Vector3(0.,.284,s*.686)
		g.tube(axle+FRONT*.63,axle-FRONT*.63,.037,.037,IRON,8)
		for t:int in [-1,1]:
			var bar:=axle+Vector3(.441*t,.038,0.)
			g.box(bar,Vector3(.084,.086,.317),IRON)
			for j in [-1,1]:
				g.rod(bar,bar+Vector3(0.,.127,j*.318),.065,IRON,.029)
			_wheel(axle+Vector3(.681*t,0.,0.))
			var track:=axle+Vector3(.681*t,-.284,0.)
			seat(track,.211,.416,.447)
			g.ellipsoid(track+SIDE*(s*.064),Vector3(.076,.049,.15),WAKE,7,3)
			var rib:=p+Vector3(t*.579,.566,s*1.063)
			wood.box(rib+PIN*.221,Vector3(.062,.622,.073),FASCIA)
			g.box(rib+PIN*.521,Vector3(.075,.067,.083),BRASS)
			g.box(rib+PIN*.559,Vector3(.079,.029,.087),SNOW)
			g.box(rib+Vector3(t*.055,.104,0.),Vector3(.039,.402,.102),IRON)
		g.box(p+Vector3(.549,.866,-1.039*s),Vector3(.063,.236,.064),IRON)
		for j in 2:
			wood.box(p+Vector3(.58,.737+.16*j,0.),Vector3(.044,.144,2.133),FASCIA)
			wood.box(p+Vector3(0.,.741+.16*j,1.08*s),Vector3(1.196,.139,.043),FASCIA)
		var grip:=p+Vector3(s*.442,.964,1.789)
		g.rod(p+Vector3(s*.437,.517,.978),grip,.052,IRON)
		g.tube(grip-SIDE*.024,grip+SIDE*.263,.036,.041,LEATHER,10)
		g.tube(grip+SIDE*.265,grip+SIDE*.289,.041,.039,GOLD,9)
		solid(p+Vector3(s*.439,.746,1.542),Vector3(.063,.059,1.043),Basis(Vector3.RIGHT,-.463))
	g.box(p+Vector3(0.,.499,0.),Vector3(.136,.082,2.189),IRON)
	solid(p+Vector3(.542,.837,0.),Vector3(.102,.414,2.185))
	plate(p+Vector3(-.669,.538,0.),.627,.174,FASCIA,GOLD)
	caption("ПОЧТА",p+Vector3(-.675,.548,0.),.106,-PI*.5,TRIM,15.)
	_crate(deck+Vector3(-.029,.23,0.),Vector3(.911,.461,.997),Color("ad794c"))
	for s:int in [-1,1]:
		seat(deck+Vector3(-.237,0.,s*.784),.341,.315,.409)
		_sack(deck+Vector3(-.238,0.,s*.784),.274,.752 if s>0 else .569,-.069*s,WOOL.lightened(.107*s))
		_bundle(deck+Vector3(.243,.147,s*.799),Vector3(.382,.294,.443),CHEST.lightened(.217),.062*s)
		_bundle(deck+Vector3(.257,.415,s*.806),Vector3(.33,.245,.37),PATINA.lightened(.089),-.137*s)
		solid(deck+Vector3(-.068,.269,s*.783),Vector3(.851,.537,.481))
	var rod:=p+Vector3(.516,0.,.943)
	g.drum(rod+PIN*1.538,.022,1.649,IRON,8)
	g.drum(rod+PIN*2.347,.045,.089,BRASS,10)
	deck_lamp(rod+Vector3(-1.333,2.088,0.),1.333,3.8)

func _stack(p:Vector3) -> void:
	var foot:=Vector3(p.x+.603,0.,p.z)
	seat(foot+Vector3.RIGHT*.61,2.053,1.056,.354)
	for i in 5:
		wood.box(foot+Vector3(.249*i-.49,.129,0.),Vector3(.24,.054,1.164),CHEST)
	for s:int in [-1,1]:
		wood.box(foot+Vector3(0.,.051,s*.496),Vector3(1.214,.111,.123),BEAM)
	solid(foot+PIN*.071,Vector3(1.231,.168,1.182))
	_crate(foot+PIN*.337,Vector3(1.157,.361,1.106),Color("785439"))
	_crate(foot+Vector3(-.104,.713,.029),Vector3(.896,.39,.977),Color("aa764c"))
	var spare:=foot+Vector3(1.214,0.,.077)
	_crate(spare+PIN*.269,Vector3(1.03,.589,1.059),Color("836449"))
	_sack(spare+Vector3(.02,.569,-.221),.351,.931,-.013,Color("9e7a5a"))
	_bundle(spare+Vector3(-.04,.749,.257),Vector3(.627,.35,.386),Color("ae7749"),-.062)
	_bundle(spare+Vector3(-.038,1.061,.252),Vector3(.52,.272,.357),Color("be9560"),.086)
	solid(spare+PIN*.934,Vector3(.658,.776,.857))
	# Запасной фонарь висит над торцом штабеля. Он не выступает в
	# коридор между вокзалом и мастерской.
	var post:=foot+Vector3(.559,0.,-.431)
	wood.box(post+PIN*1.15,Vector3(.075,2.31,.075),BEAM)
	g.box(post+PIN*2.317,Vector3(.102,.093,.099),IRON)
	deck_lamp(post+Vector3(-1.679,2.058,0.),1.679,3.615)
	solid(post+PIN*1.133,Vector3(.091,2.289,.091))

func _lean_to(at:Vector3) -> void:
	var p:=Vector3(at.x+1.06,0.,at.z-1.339)
	seat(p,3.271,4.228,.113)
	# Крытый перевалочный пункт. Проход спереди между стойками
	# остаётся свободным для осмотра меток на грузе.
	for s:int in [-1,1]:
		for i in [-1,0,1]:
			var foot:=p+Vector3(s*1.953,0.,i*2.822)
			seat(foot,.394,.477,.359)
			g.box(foot+PIN*.13,Vector3(.326,.328,.315),STONE)
			g.box(foot+PIN*.317,Vector3(.257,.061,.266),IRON)
			wood.box(foot+PIN*1.634,Vector3(.169,2.664,.178),FOREST)
			solid(foot+PIN*1.437,Vector3(.213,2.962,.228))
			for y in [.427,2.389,2.841]:
				g.box(foot+PIN*y,Vector3(.192,.091,.204),IRON)
				face(foot+Vector3(-.097,y,0.),.019,.012,BRASS,6)
			for t in [-1,1]:
				if absi(t+i)>1:continue
				wood.rod(foot+PIN*2.077,foot+Vector3(.0,2.891,t*.747),.09,FOREST,.126)
			wood.rod(foot+PIN*2.221,foot+Vector3(-s*.716,2.897,0.),.128,FOREST,.125)
		wood.box(p+Vector3(s*1.953,2.936,0.),Vector3(.231,.211,6.53),FASCIA)
		wood.box(p+Vector3(s*2.35,2.921,0.),Vector3(.13,.239,6.674),FOREST)
		wood.box(p+Vector3(s*2.421,2.941,0.),Vector3(.019,.051,6.709),TRIM)
		var rot:=Basis(Vector3.BACK,-s*.328)
		wood.box(p+Vector3(s*1.176,3.396,0.),Vector3(2.511,.086,6.715),BEAM,rot)
		g.box(p+Vector3(s*1.186,3.463,0.),Vector3(2.52,.059,6.739),PATINA,rot)
		g.box(p+Vector3(s*1.204,3.546,0.),Vector3(2.524,.134,6.784),SNOW,rot)
		for j in 17:
			var spot:=p+Vector3(2.442*s,3.113,-3.195+j*.4)
			g.ellipsoid(spot,Vector3(.094,.087,.338),SNOW,7,3)
			if rng.randf()<.52:
				g.tube(spot-PIN*.04,spot-PIN*rng.randf_range(.143,.379),.023,.0,WAKE,7)
	for i in range(-4,5):
		var a:=p+SIDE*(.774*i)
		wood.box(a+PIN*2.991,Vector3(4.843,.137,.126),FOREST)
		wood.box(a+PIN*3.351,Vector3(.112,.578,.092),BEAM)
		for s:int in [-1,1]:
			wood.rod(a+PIN*3.748,a+Vector3(s*2.438,2.903,0.),.126,BEAM,.141)
	wood.box(p+PIN*3.697,Vector3(.179,.169,6.742),BEAM)
	for i in 15:
		var y:=.284+i*.168
		wood.box(p+Vector3(2.063,y,0.),Vector3(.067,.153,5.742),CHEST.darkened(rng.randf_range(.11,.25)))
		if i<4:
			wood.box(p+Vector3(.432,y,-2.841),Vector3(2.952,.153,.066),CHEST.darkened(.19))
	solid(p+Vector3(2.046,1.365,0.),Vector3(.106,2.647,5.719))
	solid(p+Vector3(.449,.411,-2.844),Vector3(2.916,.819,.071))
	for t:int in [-1,1]:
		wood.rod(p+Vector3(1.94,.298,t*2.719),p+Vector3(1.94,2.618,.031*t),.122,BEAM,.139)
	var sign_at:=p+Vector3(-2.457,2.816,1.362)
	plate(sign_at,1.958,.428,FOREST,TRIM)
	caption("ГРУЗЫ   02",sign_at+Vector3(-.011,.011,0.),.232,-PI*.5,TRIM,32.)
	# Полиспаст и связка крюка над второй партией груза.
	var hoist:=p+Vector3(-.267,2.771,-1.546)
	g.box(hoist,Vector3(.303,.357,.239),FASCIA)
	face(hoist+FRONT*.155,.134,.027,IRON,14)
	face(hoist+FRONT*.184,.073,.028,BRASS,12)
	for t:int in [-1,1]:
		g.drum(hoist+Vector3(0.,-.412,t*.085),.012,.636,GREY,6)
	g.box(hoist-PIN*.729,Vector3(.157,.173,.221),IRON)
	face(hoist+Vector3(-.078,-.731,0.),.057,.029,BRASS)
	var prev:=hoist-PIN*.806
	for i in 9:
		var a:=TAU*i/12.
		var q:=hoist+Vector3(.0,-.939+.088*cos(a),.081*sin(a))
		g.tube(prev,q,.026,.004 if i==8 else .025,IRON,7)
		prev=q
	var foot:=Vector3(at.x+.569,0.,at.z)
	seat(foot,1.249,1.187,.326)
	_crate(foot+PIN*.232,Vector3(1.323,.525,1.268),Color("815737"))
	_crate(foot+Vector3(-.127,.686,.043),Vector3(.979,.388,1.097),Color("a8764b"))
	_crate(foot+Vector3(1.563,.409,.143),Vector3(.944,.875,1.439),Color("896347"))
	var away:=p+Vector3(-.169,0.,-1.591)
	seat(away,1.326,1.515,.346)
	_crate(away+PIN*.381,Vector3(1.492,.818,1.745),Color("825035"))
	_bundle(away+Vector3(-.057,.98,-.31),Vector3(.866,.382,.619),Color("b49868"),-.055)
	_bundle(away+Vector3(-.169,.974,.309),Vector3(.676,.364,.48),Color("896543"),.14)
	_bundle(away+Vector3(.456,1.,.317),Vector3(.375,.42,.593),Color("b5824a"),-.1)
	solid(away+PIN*.978,Vector3(.997,.368,1.175))
	for i in 3:
		var sack:=p+Vector3(1.252,0.,-.649+i*.559)
		_sack(sack,.317,rng.randf_range(.637,.896),.048,WOOL.darkened(i*.131))
	solid(p+Vector3(1.261,.365,.071),Vector3(.551,.751,1.788))
	g.box(p+Vector3(-1.916,2.825,.69),Vector3(.087,.174,.65),BEAM)
	deck_lamp(p+Vector3(-1.916,2.524,.971),.242,4.521)
	bulb(at+Vector3(-.658,.695,.439),1.107,3.117,Color("ffe5b1"),true)
