extends "res://story/reels/stage.gd"
## Киноархив. Коробки на столе те же, что за стеклом. Никаких
## накопленных перемещений, можно листать главы в обоих направлениях.
const Hand=preload("res://story/reels/hand.gd")
const Ink=preload("res://story/reels/ink.gd")
const TIN:=Color("#7e9997")
const INK:=Color("#243346")
const SLEEVE:=Color("#303e4d")
const HANDLE:=Vector3(.749,.0,.056)
const HINGE:=Vector3(-.394,1.346,-.065)
const FIFTH:=Vector3(-.028,.771,.49)
const ORIGIN:=Vector3(-.229,1.397,-.222)
var stocks:Array[Node3D]=[]
var stamps:Array[Label3D]=[]
var place:Array[Vector3]=[]
var twist:Array[float]=[]
var glass:Node3D
var cabinet:Node3D
var desktop:Node3D
var card:Node3D
var pull:Hand
var palm:Hand
var open:Hand
var left:Hand
var right:Hand
var note:Node3D
var turns:=[]
var band:Node3D
var ribbon:Array[Node3D]=[]

func setup() -> void:
	light_room(Color("#a4bfcd"),.34,LEAD,.903)
	_woodwork()
	_archive()
	_visiting_card()
	_packet()
	G.spot(self,Vector3(.841,1.982,.685),Vector3(.007,1.21,.016),AMBER,3.697,3.58,44.)
	G.spot(self,Vector3(-.849,1.962,.866),Vector3(-.084,1.152,.044),BLUE,2.32,3.17,42.)
	G.omni(self,Vector3(.538,1.31,.298),Color("#ffce9d"),.134,1.178)
	G.omni(self,Vector3(-.368,1.062,.689),BLUE,.089,.784)

func _woodwork() -> void:
	cabinet=G.pivot(self)
	desktop=G.pivot(self)
	glass=G.pivot(cabinet,HINGE)
	var frame:=G.new()
	var shelf:=G.new()
	var brass:=G.new()
	var pane:=G.new()
	var back:=G.new()
	var steel:=G.new()
	var color:=Color("#77452f")
	back.box(Vector3(0.,1.62,-.666),Vector3(3.21,3.26,.14),Color("#81928e"))
	back.join(self,G.STONE)
	frame.box(Vector3(0.,1.365,-.427),Vector3(1.67,1.22,.056),WALNUT.darkened(.31))
	for side in [-1.,1.]:
		var post:=Vector3(side*.431,1.37,-.237)
		frame.box(post,Vector3(.077,1.26,.353),color)
		frame.box(post+Z*.168,Vector3(.097,1.186,.041),color.lightened(.139))
		for y in [1.121,1.618]:
			frame.box(Vector3(side*.428,y,-.066),Vector3(.111,.032,.066),WALNUT.darkened(.146))
		for j in 3:
			frame.box(post+Vector3((j-1)*.025,0.,.193),Vector3(.008,1.13,.011),WALNUT.darkened(.27))
	for y in [.839,1.108,1.599,1.89]:
		shelf.box(Vector3(0.,y,-.235),Vector3(1.553,.036,.346),WALNUT)
		shelf.box(Vector3(0.,y,-.068),Vector3(1.58,.017,.024),color.lightened(.097))
		shelf.box(Vector3(0.,y-.023,-.082),Vector3(1.59,.012,.014),color.darkened(.27))
	for j in 3:
		shelf.slab(Vector3(-.245+.245*j,.965,-.12),Vector3(.235,.196,.041),.018,color,I,.01)
		shelf.face_frame(Vector3(-.245+.245*j,.965,-.096),.203,.163,.012,.007,WALNUT)
		brass.disc(Vector3(-.245+.245*j,.965,-.081),.021,.028,G.BRASS)
	for j in 12:
		var y:=rng.randf_range(.123,.22)
		var x:=.477+j*.025
		var tint:=WALNUT.lerp(LEAD,rng.randf())
		frame.slab(Vector3(x,1.126+y*.5,-.227),Vector3(.024,y,.173),.0017,tint)
		for a in [1.142,1.155,1.112+y]:
			brass.box(Vector3(x,a,-.139),Vector3(.019,.003,.003),G.BRASS)
	frame.join(cabinet,G.UPRIGHT)
	shelf.join(cabinet,G.WOOD)
	brass.join(cabinet,G.STEEL)
	pane.face_frame(Vector3(.381,0.,0.),.762,.467,.031,.024,color)
	pane.face_frame(Vector3(.381,0.,0.),.723,.433,.026,.008,WALNUT.darkened(.38))
	pane.join(glass,G.WOOD)
	for y in [-.142,.142]:
		steel.drum(Vector3(.009,y,.021),.009,.069,G.BRASS,24)
		steel.box(Vector3(.017,y,.017),Vector3(.034,.051,.003),G.BRASS)
	for y in [-.062,.062]:
		steel.disc(Vector3(.749,y,.035),.011,.041,G.BRASS)
	steel.tube(HANDLE-U*.065,HANDLE+U*.065,.008,.008,G.BRASS,24)
	steel.join(glass,G.STEEL)
	G.veil(glass,Vector3(.381,0.,.0),.748,.451,Color(.73,.88,.95,.46),I,2)
	G.veil(glass,Vector3(.311,.084,.004),.42,.022,Color(.66,.81,.94,.33),Basis(Z,.145),1)
	var table:=G.new()
	table.box(Vector3(0.,.731,.518),Vector3(2.94,.08,1.21),Color("#754731"))
	for j in 8:
		table.box(Vector3(0.,.77,-.079+j*.169),Vector3(2.94,.0014,.002),WALNUT.darkened(.277))
	table.join(self,G.WOOD)
	var folio:=G.new()
	folio.slab(Vector3(.187,.778,.446),Vector3(.262,.298,.012),.007,Color("#4c5c61"),H*Basis(Z,-.3),.002)
	folio.slab(Vector3(-.227,.779,.457),Vector3(.221,.307,.014),.006,Color("#8c643e"),H*Basis(Z,.151),.002)
	folio.join(desktop,G.CLOTH)

func _archive() -> void:
	# Высота одной жестянки 33,8 мм. 3 стопки по 9.
	var base:=G.new()
	base.drum(Vector3(0.,.0158,0.),.092,.0296,TIN,54)
	base.drum(Vector3(0.,.0292,0.),.096,.0089,TIN.lightened(.1),54)
	base.loop(Vector3(0.,.002,0.),.09,.00165,G.SILVER,H,52)
	base.loop(Vector3(0.,.0248,0.),.095,.0015,G.SILVER,H,52)
	base.loop(Vector3(0.,.032,0.),.094,.00143,TIN.lightened(.229),H,52)
	base.drum(Vector3(0.,.0334,0.),.077,.0008,TIN.darkened(.096),52)
	for j in 2:
		base.loop(Vector3(0.,.03323,0.),.069+.008*j,.00089,TIN.lightened(.12),H,48)
	base.slab(Vector3(0.,.014,.09),Vector3(.088,.022,.012),.003,G.BRASS,I,.001)
	base.slab(Vector3(0.,.014,.096),Vector3(.082,.019,.001),.002,PAPER)
	for k in [-1.,1.]:
		base.disc(Vector3(.041*k,.014,.0968),.00157,.00073,G.COPPER,12)
	var disk:=base.finish(G.pigment(G.STEEL))
	var seal:=G.new()
	seal.slab(Vector3(0.,.0346,0.),Vector3(.129,.057,.0007),.0028,PAPER,H)
	seal.face_frame(Vector3(0.,.0351,0.),.12,.048,.00027,.00064,CARMINE,H)
	seal.box(Vector3(.044,.0351,0.),Vector3(.00067,.00028,.048),CARMINE)
	seal.box(Vector3(-.007,.0351,-.002),Vector3(.104,.00028,.00043),CARMINE)
	seal.marks(Vector3(-.001,.03521,-.013),.083,.011,3,LINEN,H)
	var paper:=seal.finish(G.pigment(G.PAGE))
	for j in 27:
		var coord:=ORIGIN+Vector3((j/9)*.224,-(j%9)*.0339,0.)
		var tin:=G.pivot(self,coord)
		stocks.append(tin)
		place.append(coord)
		twist.append(rng.randf_range(-.114,.114))
		G.instance(tin,disk)
		var stamp:=G.type(tin,"14.02.%d"%(2015+j),Vector3(0.,.014,.09677),.072,.0098,INK,I,1)
		stamps.append(stamp)
		if j%9==0 or j<=4:
			G.instance(tin,paper)
			G.type(tin,"14 февраля %d"%(2015+j),Vector3(-.009,.03544,.009),.092,.0085,INK,H,1)
			G.type(tin,"%02d"%(j+1),Vector3(.052,.03544,0.),.013,.0085,CARMINE,H,1)
	pull=Hand.make(cabinet,1.,SLEEVE)
	palm=Hand.make(cabinet,-1.,SLEEVE)
	open=Hand.make(cabinet,-1.,SLEEVE)

func _visiting_card() -> void:
	card=G.pivot(self)
	var b:=G.new()
	b.slab(Vector3(0.,0.,0.),Vector3(.09,.053,.00112),.0016,Color("#e9d5af"))
	b.box(Vector3(-.042,0.,.00061),Vector3(.0056,.052,.00009),INK)
	b.box(Vector3(-.0365,0.,.00062),Vector3(.00082,.052,.0001),CARMINE)
	b.box(Vector3(.004,-.007,.000615),Vector3(.069,.00046,.00011),G.IRON)
	for j in 57:
		var x:=rng.randf_range(-.041,.044)
		var y:float=signf(sin(1.21+j))*.0258
		b.tri(Vector3(x,y,.00061),Vector3(x+.0013,y,.00061),
			Vector3(x+.00084,y*rng.randf_range(.89,.99),.00061),LINEN.darkened(.086))
	# Мелкая отогнутая кромка под буртиком крышки.
	b.box(Vector3(-.007,.02614,-.0031),Vector3(.059,.00065,.0071),LINEN)
	b.join(card,G.PAGE)
	G.type(card,"Илья Серов",Vector3(.0034,.0112,.00082),.068,.0079,INK,I,1)
	G.type(card,"Следственная группа",Vector3(.0034,.0005,.00082),.066,.00436,INK)
	G.type(card,"+7  (•••)  •••  ••  •8",Vector3(.004,-.0157,.00081),.065,.0049,INK,I,1)

func _leaf(x:float,y:float,words:String,w:float,heading:float) -> void:
	# Сгибы идут чуть в стороне от середины. Край большого
	# прямоугольника остаётся свободен для пальцев при развороте.
	var at:=Vector3(x,y,.0)*.5
	var half:=at.abs()
	var turn:=G.pivot(note)
	turns.append(turn)
	var leaf:=G.pivot(turn)
	var paper:=G.new()
	var tone:=Color("#f4dfb4") if at.y>0. else Color("#edd6a8")
	paper.box(at,Vector3(absf(x),absf(y),.00039),tone)
	paper.box(at+U*((half.y-.0003)*signf(y)),Vector3(absf(x),.0006,.00045),tone.darkened(.191))
	paper.box(at+R*((half.x-.00021)*signf(x)),Vector3(.00037,absf(y),.00044),tone.darkened(.19))
	paper.box(at-U*((half.y-.00044)*signf(y)),Vector3(absf(x),.0009,.00045),tone.darkened(.097))
	paper.box(at-R*((half.x-.00047)*signf(x)),Vector3(.00093,absf(y),.00046),tone.darkened(.071))
	paper.join(leaf,G.PAGE)
	var line:=G.new()
	Ink.write(line,words,Vector3(signf(at.x)*(.003+w*.5),.0165*signf(at.y),.00037),w,.0134,Ink.NIB,heading)
	line.join(leaf,G.PAGE,false)

func _packet() -> void:
	note=G.pivot(desktop)
	_leaf(.101,.071,"можно с конца.",.079,.023)
	_leaf(-.077,.071,"Илья, эту",.055,.019)
	_leaf(.101,-.045,"секунд восемь.",.079,-.027)
	_leaf(-.077,-.045,"Там всего",.055,.011)
	band=G.pivot(desktop)
	var rubber:=G.new()
	rubber.box(Vector3(.0,.0,.0),Vector3(1.,.006,.0016),Color("#aa6636"))
	rubber.box(Vector3(.0,-.0017,.00091),Vector3(1.,.0009,.00028),Color("#e6bc7e"))
	var strip:=rubber.finish(G.pigment(G.PAINT))
	for i in 7:ribbon.append(G.instance(band,strip))
	left=Hand.make(desktop,-1.,SLEEVE)
	right=Hand.make(desktop,1.,SLEEVE)

func _take(u:float,motion:bool) -> void:
	# Сначала закрываем пальцы на латунной скобе. Вторая рука
	# входит в проём, когда свободный край створки ушёл влево.
	var swing:=.9*smoothstep(.067,.234,u)+.1*smoothstep(.121,.321,u)
	var catch:=smoothstep(.007,.062,u)
	var loosen:=smoothstep(.22,.269,u)
	glass.basis=Basis(U,-1.815*swing)
	open.visible=u<.32
	var knob:=glass.transform*(HANDLE-U*.004)
	var ease:=1.-catch+loosen
	var orient:=glass.basis*Basis(U,.12-.167*swing)*Basis(-U,-Z,R)
	# Освободить сначала концы пальцев за скобой. Вытянуть их
	# в сторону вдоль стекла и лишь после этого отвести кисть.
	var retreat:=smoothstep(.59,1.,ease)
	var approach:=Vector3(.089*retreat,-.147*retreat,-.079*smoothstep(.229,.703,ease)+.046*retreat)
	open.wrap(knob+orient*approach,orient,.008,1.-smoothstep(.0,.317,ease),retreat)
	open.elbow(Vector3(.056-.736*swing,.996,.539))
	# Первый короткий сдвиг освобождает край. После подхвата под дно
	# можно снять банку со стопки и подвести под неё вторую ладонь.
	var slide:=smoothstep(.252,.316,u)
	var lift:=smoothstep(.302,.365,u)
	var take:=smoothstep(.312,.619,u)
	var settle:=smoothstep(.582,1.,u)
	var tin:=stocks[0]
	tin.position=ORIGIN+Vector3(.126*take,.041*lift-.136*take,.086*slide+.42*take)
	tin.basis=Basis(U,.179*take)*Basis(R,-.063*take+.041*settle)*Basis(Z,-.067*take+.042*settle)
	card.position=tin.transform*Vector3(-.009,.0001,.0988)
	card.basis=tin.basis*Basis(Z,-.046)*Basis(R,-.041)
	var reach:=1.-smoothstep(.142,.241,u)
	var pressure:=smoothstep(.203,.251,u)
	var tuck:=smoothstep(.279,.327,u)
	pull.visible=u>.115
	pull.rim(tin.transform,Vector3(.878,.0,.479),
		Vector3(.663*reach,.05*(1.-pressure)-.138*reach,.484*reach),tuck,pressure)
	pull.elbow(Vector3(.191+.16*take,1.197,.35+.252*take))
	palm.visible=u>.273
	var support:=smoothstep(.342,.463,u)
	var slip:=1.-smoothstep(.277,.422,u)
	palm.rim(tin.transform,Vector3(-.91,.0,.415),
		Vector3(-.028-.192*slip,-.031*(1.-support),.311*slip)+R*.028*support,
		smoothstep(.407,.464,u),support)
	palm.elbow(Vector3(-.569,1.067,.646))
	if not motion:
		# В статичном варианте надо видеть и правый край дверцы,
		# и карточку на всём пути от верхней полки.
		if u<.483:
			frame(Vector3(.097,1.467,.907),Vector3(.007,1.341,-.092),32.2,.64)
		else:
			frame(Vector3(-.046,1.341,.712),Vector3(-.119,1.323,.321),25.7,.608)
	elif u<.483:
		var d:=smoothstep(.0,.479,u)
		frame(Vector3(.113-.196*d,1.482-.06*d,.921-.25*d),
			Vector3(.021-.167*d,1.312+.063*d,-.134+.104*d).lerp(card.position,smoothstep(.351,.491,u)*.69),29.98-4.1*d,.64)
	else:
		var d:=smoothstep(.483,.841,u)
		frame(Vector3(-.037-.013*d,1.403-.069*d,.765-.126*d),
			Vector3(-.112+.008*d,1.357-.054*d,.327+.049*d).lerp(card.position,.88),23.1-1.64*d,.608)

func _elastic(z:float,tension:float,away:float) -> Vector3:
	# Семь отрезков замыкаются под банкой и скользят по ободу.
	var half:=sqrt(maxf(.00041,.097*.097-z*z))
	var front:=smoothstep(.096,.117,z)
	var a:=Vector3(-half,.039,z)
	var b:=Vector3(half,.039,z)
	var lift:=.014+.019*tension
	var p:=a+Vector3(-.039,lift,.0)
	var low:=.00057
	var points:=[p,a,b,b-U*.039,Vector3(half*.73,low,z),Vector3(-half,low,z),p-U*(.036+lift)]
	var release:=[Vector3(-.14,.005,.135),Vector3(-.099,.003,.121),Vector3(-.034,.003,.114),Vector3(-.011,.003,.127),
		Vector3(-.034,.003,.135),Vector3(-.087,.003,.147),Vector3(-.126,.003,.148)]
	for i in points.size():
		var vertex:Vector3=points[i]
		var final:Vector3=release[i]
		var at:=vertex.lerp(final,front)
		if i<3:at.y+=.014*sin(PI*away)
		points[i]=at
	band.position=FIFTH
	for i in ribbon.size():
		var from:Vector3=points[i]
		var to:Vector3=points[(i+1)%points.size()]
		var x:=(to-from).normalized()
		var z_axis:=x.cross(-Z).normalized()
		ribbon[i].basis=Basis(to-from,z_axis.cross(x),z_axis)
		ribbon[i].position=.5*(from+to)
	return FIFTH+points[0].lerp(points[1],.181)

func _read(u:float,motion:bool) -> void:
	var tension:=smoothstep(.097,.169,u)
	var slip:=smoothstep(.149,.238,u)
	var lift:=.67*smoothstep(.146,.234,u)+.33*smoothstep(.178,.29,u)
	var parent_fold:=1.-smoothstep(.204,.333,u)
	var child_fold:=1.-smoothstep(.291,.434,u)
	var spread:=1.-child_fold
	var drape:=sin(PI*smoothstep(.204,.434,u))
	var rest:=smoothstep(.445,.769,u)
	card.position=FIFTH+Vector3(-.162,.018,.081)
	card.basis=H*Basis(Z,-.264)
	# Натянутый участок следует хорде банки. Соскочив, резинка
	# сокращается и остаётся на краю стола.
	var belt:=-.022+.039*tension+.101*slip
	var free:=smoothstep(.172,.238,u)
	var rubber:=_elastic(belt,tension,free)
	note.position=FIFTH+Vector3(.033-.052*lift-.006*spread,
		.037+.082*lift-.007*rest,-.004*parent_fold-.018*lift)
	note.basis=H*Basis(R,.074*lift+.06*drape)*Basis(Z,.086*parent_fold-.041*spread+.014*rest)
	for j in 4:
		var p:Node3D=turns[j]
		var along:=child_fold if j%2==1 else 0.
		var across:=parent_fold if j>=2 else 0.
		p.basis=Basis(R,-PI*across)*Basis(U,PI*along)
		p.position=Z*(.00143*across+.00051*along*(1.-2.*across))
	# Сгиб остаётся зажат справа. Свободный угол идёт за левой
	# рукой через оба сгиба, затем пальцы скользят к полям.
	var reach:=1.-smoothstep(.009,.122,u)
	var settle:=smoothstep(.372,.516,u)
	var edge:=note.transform*Vector3(.09+.146*reach,.0585-.094*settle-.077*reach,.053*reach*reach)
	var support:=.236*smoothstep(.237,.351,u)+.764*settle
	right.edge(edge,note.basis,1.481-.491*settle,support,1.-reach)
	right.elbow(FIFTH+Vector3(.344,.138-.184*right.basis.y.y,.274))
	var turn:Transform3D=note.transform*turns[3].transform
	var corner:=turn*Vector3(-.011-.0575*spread,-.037,.0)
	var catch:=smoothstep(.134,.216,u)
	var transfer:=sin(catch*PI)
	var grasp:=rubber.lerp(corner,catch)+Vector3(-.063,.073*transfer,.0)*transfer
	var follow:=.318*smoothstep(.259,.335,u)+.682*smoothstep(.357,.461,u)
	var aim:=1.561-1.54*smoothstep(.262,.337,u)-.88*smoothstep(.361,.451,u)
	var start:=H*Basis(Z,-1.638)
	var rot:=start.slerp(turn.basis*Basis(Z,aim),catch)
	left.edge(grasp,rot,.0,follow,1.-transfer)
	left.elbow(FIFTH+Vector3(-.304,maxf(.079,.15-.17*left.basis.y.y),.279))
	var focus:=smoothstep(.035,.452,u) if motion else .79
	var hold:=smoothstep(.469,1.,u) if motion else .4
	var center:=FIFTH+Vector3(.004,.045+.072*focus,-.014-.01*focus)
	frame(center+Vector3(.114-.101*focus,.47-.068*hold,.184-.063*focus),
		center,32.-6.31*focus-1.6*hold,.746)

func pose(shot:String,u:float,motion:bool) -> void:
	var table:=shot=="boxes"
	cabinet.visible=not table
	desktop.visible=table
	for j in stocks.size():
		var tin:=stocks[j]
		tin.visible=not table or j<5
		if not table:
			tin.position=place[j]
			tin.basis=Basis(U,twist[j])
			stamps[j].visible=u<.483 or j==0
		elif j<5:
			stamps[j].visible=true
			var x:float=[-.25,.285,.275,-.251,0.][j]
			var z:float=[-.107,-.117,.091,.156,.0][j]
			tin.position=FIFTH+Vector3(x,.015 if j<4 else 0.,z)
			tin.basis=Basis(U,.39*sin(2.31*j) if j<4 else 0.)
	if table:_read(u,motion)
	else:_take(u,motion)
