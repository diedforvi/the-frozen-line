extends "res://station/stops/yard.gd"
## Горка занимает свободный пролёт у крана «Грузы 02». За её верхним
## краем остаётся проход к башне, перед нижним — площадка у дороги.
const Cloth=preload("res://station/tailor.gd")
const Field=preload("res://ice/field.gd")
signal contact(id:String)
const FOOT:=Vector3(13.12,.744,-25.05)
const PITCH:=.308
const RAMP:=Basis(Vector3.BACK,PITCH)
const CART:=Vector3(12.73,0.,FOOT.z)
const DECK:=.448
const SACK_AT:=1.695
const SLIDE:=1.26
const ROLL:=.17
const OCHRE:=Color("#ce8241")
const ENAMEL:=Color("#246453")
const VERMILION:=Color("#b2402d")
const HEMP:=Color("#b78b53")
const TWINE:=Color("#ddc693")
const FROST:=Color("#afdfea")
const NIGHT:=Color("#272a29")

var chip_kg:Array=[]
var pieces:Array[MeshInstance3D]=[]
var sack:MeshInstance3D
var latch:MeshInstance3D
var rope:MeshInstance3D
var cart:MeshInstance3D
var mailbag:MeshInstance3D
var axles:Array[MeshInstance3D]=[]
var mug:MeshInstance3D
var _by_cart:=false
var _ready_to_send:=false
var _start:=-1.
var _last_chips:=-1
var _last_pose:=-1.

func build()->void:
	_loading_bay()
	_slide()
	_mail_cart()
	_parcel()
	_stove()
	# Не оставлять в воздухе мелкие детали после отсечения основного двора.
	for part in [cart,sack,latch,rope,mailbag,mug]+pieces+axles:
		part.visibility_range_end=55.
	shelter(Vector3(17.23,1.34,-23.58),Vector3(4.62,3.04,6.38))
	point("chute","Осмотреть почтовый жёлоб",Vector3(14.065,1.135,FOOT.z),Vector3(.51,.39,.825))
	var target:=point("cart","Осмотреть тележку Лиды",Vector3(12.674,.74,FOOT.z),Vector3(1.105,.73,1.105))
	# После отката ручка выступает за настил. Луч в посылку должен
	# попадать в тележку и с близкого расстояния у самого колеса.
	var handle:=CollisionShape3D.new()
	var zone:=BoxShape3D.new()
	zone.size=Vector3(.34,.376,.705)
	handle.shape=zone
	handle.position=Vector3(-.636,.083,.0)
	target.add_child(handle)
	# С верхней площадки хорошо видно груз и нижний конец жёлоба.
	crew("lida",[
		[Vector3(14.78,.474,-25.86),2.47,"idle",5.5],
		[Vector3(14.62,.474,-25.79),2.95,"work",4.2]],
		[[Vector3(14.82,.474,-25.88),2.29,"wave",3.1],
		[Vector3(14.65,.474,-25.87),2.95,"work",7.7]])
	crew("stoker",[
		[Vector3(13.06,0.,-26.97),-.16,"warm",6.4],
		[Vector3(12.61,0.,-26.45),-1.54,"watch",4.5]],
		[[Vector3(12.63,0.,-25.96),-2.85,"work",6.4],
		[Vector3(12.54,0.,-26.48),-1.55,"warm",3.3]])

func _loading_bay()->void:
	# Те же три ступени и опоры остаются после расчистки горки.
	for j in 3:
		var w:=.259 if j!=2 else .93
		var h:=.158*(j+1)
		var center:=Vector3(13.73+j*.26+w*.5,h,-25.995)
		solid(center-Vector3.UP*h*.5,Vector3(w,h,1.039))
		for k in 6:
			wood.box(center+Vector3(0.,-.032,(k-2.5)*.173),Vector3(w,.064,.167),
				CHEST.darkened(.051*((k+j)%4)))
		for s:int in [-1,1]:
			var edge:=center+Vector3(0.,0.,s*.472)
			wood.box(edge-Vector3.UP*(h*.5+.03),Vector3(w,h-.06,.085),BEAM)
			g.box(edge-Vector3.UP*.044,Vector3(w,.04,.111),IRON)
			g.drum(edge,.012,.008,BRASS,6)
		g.box(center+Vector3(-w*.5+.039,.001,0.),Vector3(.073,.004,1.01),FROST)
	for s:int in [-1,1]:
		var a:=Vector3(14.266,0.,-26.51)+Vector3.RIGHT*(.838 if s>0 else 0.)
		wood.box(a+Vector3.UP*.74,Vector3(.097,1.472,.093),ENAMEL)
		g.box(a+Vector3.UP*1.49,Vector3(.117,.048,.118),BRASS)
		solid(a+Vector3.UP*.74,Vector3(.1,1.48,.1))
	wood.box(Vector3(14.684,1.387,-26.51),Vector3(.82,.071,.089),CHEST)
	# Калитка с замёрзшим висячим замком примыкает к северной стойке.
	var lock:=Vector3(13.17,1.071,-27.58)
	for i in 12:
		var p:=lock+Vector3(-.947+.224*i,-.319,0.)
		wood.box(p,Vector3(.214,1.49,.069),TEAL.lightened(.025*(i%4)))
		if i%6==0:
			wood.box(p,Vector3(.127,1.663,.155),BEAM)
			g.box(p+Vector3.UP*.852,Vector3(.147,.098,.175),SNOW)
	for i in 2:
		var p:=lock+Vector3(-.413+1.342*i,-.309,.047)
		wood.rod(p+Vector3(-.537,-.466,0.),p+Vector3(.555,.465,0.),.081,MOSS)
		for s:int in [-1,1]:
			wood.box(p+Vector3(0.,s*.481,.046),Vector3(1.172,.092,.049),CHEST)
			g.box(p+Vector3(.38*s,s*.481,.074),Vector3(.314,.054,.021),IRON)
	g.box(lock+Vector3(.062,.0,.129),Vector3(.383,.062,.032),IRON)
	g.box(lock+Vector3(.031,-.112,.181),Vector3(.12,.129,.054),BRASS)
	g.box(lock+Vector3(.031,-.11,.212),Vector3(.015,.043,.01),NIGHT)
	for side:int in [-1,1]:
		g.drum(lock+Vector3(.031+side*.043,-.021,.18),.012,.086,IRON,9)
	g.tube(lock+Vector3(-.014,.02,.18),lock+Vector3(.076,.02,.18),.012,.012,IRON,9)
	var beam:=lock+Vector3(.285,.55,0.)
	wood.box(beam,Vector3(2.94,.118,.175),BEAM)
	g.box(beam+Vector3.UP*.092,Vector3(2.978,.087,.211),SNOW)
	solid(Vector3(13.455,.829,-27.527),Vector3(2.76,1.663,.173))
	wood.box(Vector3(14.78,.832,-27.567),Vector3(.126,1.672,.151),BEAM)
	wood.box(Vector3(14.78,.679,-26.512),Vector3(.102,1.352,.097),ENAMEL)
	wood.rod(Vector3(14.78,1.14,-26.524),Vector3(14.78,1.65,-27.56),.104,BEAM)
	solid(Vector3(14.78,.808,-27.064),Vector3(.123,1.576,1.12))

func _slide()->void:
	# Наклон берём один раз для канала, задвижки, льда и траектории.
	var p:=FOOT+RAMP.x*1.03
	var width:=.58
	for k in 5:
		wood.box(p+RAMP*Vector3(0.,-.039,(k-2)*.116),Vector3(2.06,.078,.112),
			CHEST.lightened(.033*k),RAMP)
	for s:int in [-1,1]:
		var side:=p+RAMP.z*s*(width*.5+.013)
		wood.box(side,Vector3(2.111,.174,.059),BEAM,RAMP)
		g.box(side+RAMP.y*.09,Vector3(2.124,.016,.067),BRASS,RAMP)
		g.box(side-RAMP.y*.093,Vector3(2.124,.018,.062),IRON,RAMP)
		var q:=side+RAMP.z*s*.031
		for i in 7:
			var nail:=q+RAMP.x*(i-3)*.295
			g.tube(nail,nail+RAMP.z*s*.012,.013,.012,BRASS,7)
		for i in [0,1]:
			var a:=FOOT+RAMP*Vector3(.28+1.49*i,-.078,s*.249)
			var b:=Vector3(a.x,0.,a.z)
			wood.box((a+b)*.5,Vector3(.108,a.y,.11),ENAMEL)
			g.box(b+Vector3.UP*.074,Vector3(.138,.171,.143),IRON)
			g.box(b+Vector3.UP*.155,Vector3(.142,.022,.146),BRASS)
			g.box(a+Vector3.DOWN*.06,Vector3(.132,.073,.135),IRON)
			solid((a+b)*.5,Vector3(.118,a.y,.124))
		wood.rod(Vector3(13.387,.273,side.z),side+RAMP*Vector3(.622,-.093,0.),.065,CHEST)
		wood.rod(Vector3(14.807,.356,side.z),side+RAMP*Vector3(-.501,-.107,0.),.064,CHEST)
	solid(p-RAMP.y*.062,Vector3(2.035,.13,.643),RAMP)
	solid(p+Vector3.DOWN*.509,Vector3(1.594,.71,.522),RAMP)
	var board:=Vector3(14.109,.515,-24.667)
	wood.box(board+Vector3(0.,0.,-.056),Vector3(1.529,.139,.093),BEAM)
	for s:int in [-1,1]:
		g.box(board+Vector3(.711*s,0.,-.052),Vector3(.072,.154,.118),IRON)
	wood.box(board,Vector3(1.125,.284,.034),TEAL)
	for s:int in [-1,1]:
		g.box(board+Vector3(0.,s*.122,.019),Vector3(1.09,.009,.009),GOLD)
		g.tube(board+Vector3(.516*s,0.,.016),board+Vector3(.516*s,0.,.025),.018,.018,BRASS,7)
	caption("ПОЧТОВАЯ ГОРКА",board+Vector3.BACK*.024,.083,0.,PAPER,12.,true)
	var lever:=G.new()
	lever.tube(Vector3.FORWARD*.375,Vector3.BACK*.375,.027,.027,IRON,12)
	lever.box(Vector3.UP*.071,Vector3(.042,.137,.494),VERMILION)
	for s:int in [-1,1]:
		lever.box(Vector3(.0,.072,.337*s),Vector3(.033,.152,.04),BRASS)
		lever.drum(Vector3(.0,.155,.337*s),.029,.089,ENAMEL,11)
	lever.box(Vector3.UP*.106,Vector3(.044,.018,.486),GOLD)
	latch=G.instance(shell,lever.finish(surface("iron")),FOOT+RAMP*Vector3(1.496,.018,0.))
	latch.name="Откидной упор"
	var cord:=Cloth.new()
	cord.half_ring(Vector3.ZERO,Vector2(.029,.031),0.,PI,.009,HEMP)
	for s:int in [-1,1]:
		cord.cord([Vector3(.029*s,.0,0.),Vector3(.016*s,-.056,0.),
			Vector3(.011*s,-.115,.019),Vector3(.052*s,-.268,.021)],.009,HEMP)
	cord.drum(Vector3(.0,-.074,.008),.027,.023,TWINE,10)
	cord.tube(Vector3(-.072,-.27,.022),Vector3(.072,-.27,.022),.019,.019,VERMILION)
	for s:int in [-1,1]:
		cord.tube(Vector3(.044*s,-.27,.022),Vector3(.058*s,-.27,.022),.022,.022,GOLD)
	rope=G.instance(shell,cord.finish(surface("cloth")),latch.position+Vector3.BACK*.368)
	rope.name="Шнур упора"
	# После первого удара нижняя кромка остаётся, как и говорит Лида.
	_rime(1.073,[Vector2(-.079,0.),Vector2(.079,0.),Vector2(.059,.066),
		Vector2(-.023,.124),Vector2(-.061,.101),Vector2(-.077,.041)])
	_rime(.9,[Vector2(-.076,0.),Vector2(.076,0.),Vector2(.074,.042),
		Vector2(.027,.131),Vector2(-.043,.089),Vector2(-.072,.048)])

func _rime(offset:float,outline:Array)->void:
	# Поперечные сечения сдвинуты друг относительно друга без масштабирования.
	# Площадь сохраняется даже на изломе гребня. Два скола разделены трещиной.
	var ice:=G.new()
	var ridge:=[Vector3(-.019,0.,-.252),Vector3(.012,0.,-.213),
		Vector3(-.017,0.,-.178),Vector3(.018,0.,-.063),Vector3(-.036,0.,.021),
		Vector3(-.02,0.,.069),Vector3(.031,0.,.174),Vector3(-.009,0.,.252)]
	var palette:=[TEAL,Color("#4fafd4"),FROST,SNOW,Color("#82c7df"),Color("#5ca8be")]
	var area:=.0
	for i in outline.size():
		var u:Vector2=outline[i]
		var v:Vector2=outline[(i+1)%outline.size()]
		area+=u.cross(v)*.5
		var a:=Vector3(u.x,u.y,0.)
		var b:=Vector3(v.x,v.y,0.)
		for j in range(1,ridge.size()):
			var start_pt:Vector3=ridge[j-1]
			var end_pt:Vector3=ridge[j]
			var tone:Color=palette[i].darkened(.065*((i+j)%3))
			ice.tri(a+end_pt,a+start_pt,b+start_pt,tone)
			ice.tri(a+end_pt,b+start_pt,b+end_pt,tone.lerp(FROST,.37))
		var pivot:=Vector3.UP*.049
		ice.tri(pivot+ridge[-1],a+ridge[-1],b+ridge[-1],FROST.darkened((i%3)*.102))
		ice.tri(pivot+ridge[0],b+ridge[0],a+ridge[0],FROST.darkened((i%2)*.088))
	chip_kg.append(absf(area)*(ridge[-1].z-ridge[0].z)*Field.DENSITY)
	var block:=G.instance(shell,ice.finish(surface("iron")),FOOT+RAMP.x*offset)
	block.basis=RAMP
	block.name="Наледь %d"%chip_kg.size()
	pieces.append(block)

func _mail_cart()->void:
	var body:=Cloth.new()
	for j in 8:
		body.box(Vector3((j-3.5)*.136,DECK-.041,0.),Vector3(.132,.082,.847),
			CHEST.lightened(.025*(j%3)))
	for s:int in [-1,1]:
		var sill:=Vector3(.0,.323,s*.318)
		body.box(sill,Vector3(1.136,.119,.084),BEAM)
		var side:=Vector3(.0,.503,s*.423)
		body.box(side,Vector3(1.123,.207,.066),VERMILION)
		body.box(side+Vector3.UP*.096,Vector3(1.14,.026,.076),OCHRE)
		for j in [-1,0,1]:
			var p:=side+Vector3(.48*j,-.038,.036*s)
			body.box(p,Vector3(.066,.265,.022),IRON)
			for k:int in [-1,1]:
				var pin:=p+Vector3(0.,.091*k,.012*s)
				body.tube(pin,pin+Vector3.BACK*s*.014,.012,.014,GOLD,7)
		# Вощёная бирка на бечёвке с лицевой стороны тележки.
		var tag:=side+Vector3(-.263,.043,s*.048)
		body.box(tag,Vector3(.219,.145,.009),PAPER,Basis(Vector3.BACK,-.119*s))
		body.box(tag+Vector3(-.016,.005,s*.008),Vector3(.109,.015,.006),BEAM)
		body.box(tag+Vector3(-.041,-.021,s*.008),Vector3(.079,.008,.006),BEAM)
		body.tube(tag+Vector3(.038,-.029,.008*s),tag+Vector3(.038,-.029,.012*s),.022,.023,VERMILION)
		body.tube(tag+Vector3(-.074,.042,0.),tag+Vector3(-.1,.089,-s*.079),.006,.006,HEMP,5)
		var handle:=Vector3(-.603,.966,.39*s)
		body.tube(Vector3(-.433,.348,.403*s),handle,.024,.021,IRON,9)
		body.tube(handle,handle-Vector3.BACK*.056*s,.033,.033,BRASS)
		body.tube(handle-Vector3.BACK*.056*s,handle-Vector3.BACK*.317*s,.026,.026,BEAM)
		_mitten(body,handle+Vector3(.0,-.055,-.146*s),s)
	body.box(Vector3(-.509,.541,0.),Vector3(.05,.228,.814),VERMILION)
	body.tube(Vector3(-.603,.966,-.137),Vector3(-.603,.966,.137),.026,.026,IRON)
	cart=G.instance(shell,body.finish(surface("cloth")),CART)
	cart.name="Тележка с варежками"
	# Небольшие отправления подвешены к ручке. На настиле отдельно лежит
	# первый рабочий мешок, который не зависит от получения посылок.
	var paper:=Cloth.new()
	paper.box(Vector3.ZERO,Vector3(.117,.181,.254),OCHRE)
	paper.box(Vector3(.0,.004,.0),Vector3(.122,.023,.261),TWINE)
	paper.box(Vector3(.0,.0,.0),Vector3(.124,.185,.021),TWINE)
	paper.box(Vector3(-.061,.048,-.061),Vector3(.009,.051,.081),PAPER)
	paper.tube(Vector3(-.063,.002,.0),Vector3(-.074,.002,.0),.026,.028,LENS,10)
	paper.cord([Vector3(-.052,.085,.0),Vector3(-.033,.162,.0),
		Vector3(.0,.169,.0),Vector3(.047,.154,.0),Vector3(.058,.085,.0)],.008,TWINE)
	mailbag=G.instance(cart,paper.finish(surface("cloth")),Vector3(-.608,.824,.0))
	mailbag.name="Посылка между рукавицами"
	mailbag.visible=false
	for x in [-.347,.347]:
		var axle:=G.new()
		axle.tube(Vector3.FORWARD*.474,Vector3.BACK*.474,.036,.036,IRON,10)
		for s:int in [-1,1]:
			var p:=Vector3(.0,.0,.436*s)
			for k in 18:
				var turn:=Basis(Vector3.BACK,TAU*k/18.)
				axle.box(p+turn.y*.185,Vector3(.069,.025,.053),RUBBER,turn)
				axle.box(p+turn.y*.163,Vector3(.061,.026,.051),IRON,turn)
				if k%3==0:axle.rod(p,p+turn.y*.152,.023,ENAMEL)
			axle.tube(p-Vector3.BACK*.048,p+Vector3.BACK*.048,.054,.054,BRASS,10)
			axle.tube(p-Vector3.BACK*.054,p+Vector3.BACK*.054,.029,.029,IRON,6)
		axles.append(G.instance(cart,axle.finish(surface("iron")),Vector3(x,.198,0.)))
	# Ограничители в снегу не дают колёсам выйти на дорогу даже при
	# загрузке. Игрок всё время видит доступной одну и ту же площадку.
	for s:int in [-1,1]:
		var rail:=CART+Vector3(-.151,0.,s*.439)
		g.box(rail,Vector3(1.272,.013,.121),STONE)
		wood.box(rail+Vector3(-.569,.041,.0),Vector3(.131,.091,.149),BEAM)
	solid(CART+Vector3(-.084,.298,0.),Vector3(1.24,.606,.944))

func _mitten(body:Cloth,p:Vector3,s:int)->void:
	var tint:=VERMILION if s>0 else ENAMEL
	# Разная пряжа и одинаковая белая кайма на отвороте.
	body.cord([p+Vector3(.024,.004,.0),p+Vector3(.03,.07,.0),p+Vector3(.0,.088,.0),
		p+Vector3(-.03,.07,.0),p+Vector3(-.04,-.011,.0)],.008,TWINE)
	var palm:=p+Vector3(-.055,-.138,.0)
	body.round_part(palm,Vector3(.047,.105,.067),tint,12,8)
	body.round_part(palm+Vector3(-.031,.02,.062*s),Vector3(.031,.057,.032),tint,10,6,Basis(Vector3.RIGHT,-s*.526))
	body.box(palm+Vector3.UP*.103,Vector3(.076,.064,.109),tint)
	for y in [.081,.104]:
		body.box(palm+Vector3.UP*y,Vector3(.078,.01,.111),PAPER)
	for j in 2:
		body.box(palm+Vector3(-.047,.0,.0),Vector3(.004,.072,.011),PAPER,Basis(Vector3.RIGHT,.78 if j==0 else -.78))

func _parcel()->void:
	var bag:=Cloth.new()
	bag.loft([[0.,.127,.138],[.037,.174,.179],[.153,.191,.187],
		[.282,.162,.151,.007,.015],[.352,.083,.086,.011,.019],
		[.388,.042,.054,.019,.027],[.447,.094,.084,.013,.036]],HEMP,20,.011,.86)
	bag.drum(Vector3(.026,.387,.019),.064,.026,BEAM)
	bag.drum(Vector3(.026,.392,.019),.068,.011,TWINE)
	bag.cord([Vector3(.032,.383,.082),Vector3(.055,.327,.137),Vector3(.042,.291,.172)],.006,TWINE)
	bag.box(Vector3(.028,.247,.189),Vector3(.112,.129,.012),PAPER,Basis(Vector3.BACK,-.165))
	bag.tube(Vector3(.035,.282,.191),Vector3(.035,.282,.199),.024,.024,VERMILION,9)
	bag.box(Vector3(.022,.231,.197),Vector3(.073,.008,.006),BEAM)
	sack=G.instance(shell,bag.finish(surface("cloth")))
	sack.name="Мешок на спуске"

func _stove()->void:
	var p:=Vector3(13.415,.511,-26.41)
	g.drum(p,.209,.678,IRON,16)
	for h in [-.318,.283,.335]:
		g.drum(p+Vector3.UP*h,.229,.041,NIGHT,16)
	for s:int in [-1,1]:
		for t:int in [-1,1]:
			g.box(p+Vector3(.132*s,-.418,.128*t),Vector3(.048,.205,.046),IRON)
	g.box(p+Vector3(-.195,-.036,0.),Vector3(.097,.284,.295),NIGHT)
	for i in 4:
		light.box(p+Vector3(-.247,-.038,(i-1.5)*.059),Vector3(.009,.128,.029),Color("#ffb954"))
	g.tube(p+Vector3(-.275,.076,-.084),p+Vector3(-.275,.076,.084),.014,.014,BRASS,8)
	var pipe:=p+Vector3(.093,.357,-.103)
	g.drum(pipe+Vector3.UP*.993,.071,1.987,NIGHT,12)
	for h in [.024,.787,1.368,1.89]:
		g.drum(pipe+Vector3.UP*h,.079,.048,IRON,12)
	g.drum(pipe+Vector3.UP*2.013,.126,.127,IRON,11)
	g.drum(pipe+Vector3.UP*2.085,.173,.066,TEAL,12,.045)
	# Первая пара уже подсохла на перекладине возле печки.
	var rack:=Vector3(13.822,1.452,-26.763)
	g.rod(Vector3(13.828,1.454,-27.562),rack+Vector3.BACK*.209,.035,IRON)
	g.rod(Vector3(13.828,1.082,-27.562),rack+Vector3.FORWARD*.207,.028,IRON)
	var spare:=Cloth.new()
	for s:int in [-1,1]:
		_mitten(spare,rack+Vector3(-.011,-.051,.109*s),s)
	var gloves:=spare.node(shell,surface("cloth"))
	gloves.visibility_range_end=34.
	solid(p+Vector3.UP*.685,Vector3(.453,2.382,.43))
	bulb(p+Vector3.LEFT*.372,1.21,2.74,Color("#ffa45b"),true)
	# Тёплая лампа над рукавицами видна ещё с тропы от водомера.
	wood.rod(Vector3(15.279,2.78,-26.391),Vector3(13.216,2.78,-25.647),.069,BEAM)
	wood.rod(Vector3(15.24,2.371,-26.363),Vector3(14.364,2.779,-26.06),.067,BEAM)
	fixture(Vector3(13.327,2.52,-25.687),.258,.159,true)
	var cup:=Cloth.new()
	cup.drum(Vector3.UP*.066,.054,.132,PAPER,14,.062)
	cup.drum(Vector3.UP*.133,.064,.008,TEAL,14)
	cup.drum(Vector3.UP*.139,.056,.003,BEAM,14)
	cup.half_ring(Vector3(-.052,.07,0.),Vector2(.041,.045),PI*.5,PI,.01,PAPER,12)
	mug=G.instance(shell,cup.finish(surface("iron")))
	mug.name="Кружка истопника"
	mug.position=Vector3(13.334,.868,-26.376)

func mail(available:bool)->void:
	if mailbag.visible!=available:mailbag.visible=available

func animate(t:float,s:Dictionary)->void:
	if _last_chips!=s.chips:
		_last_chips=s.chips
		for i in pieces.size():pieces[i].visible=i>=_last_chips
	if _by_cart!=s.returned:
		_by_cart=s.returned
		mug.position=Vector3(12.294,.011,-25.731) if _by_cart else Vector3(13.334,.868,-26.376)
	var pose:=.0
	if not s.done:
		_ready_to_send=true
	elif _ready_to_send:
		_ready_to_send=false
		_start=t
	elif _start<0.:
		# Загрузка после ремонта сразу показывает выгруженный мешок.
		pose=3.
	else:
		pose=clampf(t-_start,0.,3.)
	if pose!=_last_pose:
		_delivery(pose)
		_last_pose=pose

func _delivery(t:float)->void:
	# Упор освобождает брезент, затем мешок скользит с ускорением.
	# У края сохраняется скорость схода, при ударе откатывается тележка.
	latch.basis=RAMP*Basis(Vector3.BACK,smoothstep(.04,.275,t)*1.57)
	var pull:=maxf(0.,t-.04)
	rope.rotation.z=-.49*sin(6.1*pull)*exp(-1.6*pull)*(1.-smoothstep(2.5,3.,t))
	var u:=clampf((t-.285)/SLIDE,0.,1.)
	var velocity:=-RAMP.x*(2.*SACK_AT/SLIDE)
	var flight:=(velocity.y+sqrt(velocity.y*velocity.y+2.*9.81*(FOOT.y-DECK)))/9.81
	# Никаких таймеров поверх паузы. У тележки звук совпадает с
	# деформацией мешка. В готовой горке из сохранения нет движения.
	if _start>=.0:
		if _last_pose<.077 and t>=.077:contact.emit("yard_hook")
		if _last_pose<.285 and t>=.285:contact.emit("yard_slide")
		var landing:=.285+SLIDE+flight-.044
		if _last_pose<landing and t>=landing:contact.emit("yard_sack")
	var drop:=clampf(t-.285-SLIDE,0.,flight)
	var impact:=maxf(.0,t-.285-SLIDE-flight)
	var roll:=ROLL*(1.-pow(1.-minf(impact/.437,1.),2.))
	cart.position=CART-Vector3.RIGHT*roll
	for axle in axles:axle.rotation.z=roll/.198
	var p:=FOOT+RAMP.x*SACK_AT*(1.-u*u)+velocity*drop-Vector3.UP*4.905*drop*drop
	var squash:=sin(27.*impact)*exp(-9.4*impact)
	sack.position=p+Vector3(-roll,.017*absf(squash),0.)
	sack.basis=Basis(Vector3.BACK,PITCH*(1.-drop/flight)+squash*.198).scaled_local(
		Vector3(1.+squash*.117,1.-squash*.228,1.+squash*.076))
