extends "res://story/reels/flat.gd"
## Книжка, телефон и два ракурса тихой кухни. Сам звонок и ввод
## останавливает режиссёр на отметке DIAL_AT. Здесь только изображение.
const Hand=preload("res://story/reels/hand.gd")
const Ink=preload("res://story/reels/ink.gd")
const COVER=Color("#75382f")
const NOTE=Vector3(-.142,.767,.529)
const MOBILE=Vector3(.107,.773,.558)
const PHONE=Vector3(.034,1.008,.579)
const SLEEVE=Color("#314153")
const INK=Color("#203542")
const SCREEN=Color("#142d3c")
const LIGHT=Color("#eaf5f3")
const MINT=Color("#6cd6ba")
const PICKUP:=Basis(R,-.726)*Basis(U,-.091)
var book:Node3D
var sheet:Node3D
var palm:Hand
var hold:Hand
var press:Hand
var phone:Node3D
var display:Node3D
var history:Node3D
var outgoing:Node3D
var indicator:Node3D
var label_at:Label3D
var data_at:Label3D
var script_lines:=PackedVector3Array()
var on_call:=false

func setup() -> void:
	kitchen()
	_book()
	_phone()
	palm=Hand.make(self,-1.,SLEEVE)
	hold=Hand.make(self,-1.,SLEEVE)
	press=Hand.make(self,1.,SLEEVE)

func _book() -> void:
	book=G.pivot(self,NOTE,H*Basis(Z,.094))
	var cover:=G.new()
	var page:=G.new()
	var marks:=G.new()
	cover.slab(Vector3(0.,0.,.0019),Vector3(.256,.171,.0038),.007,COVER,I,.0013)
	cover.face_frame(Vector3(0.,0.,.0039),.251,.168,.0006,.00066,COVER.lightened(.193))
	cover.slab(Vector3(-.002,-.074,.0026),Vector3(.008,.066,.0021),.0014,CARMINE,Basis(Z,.15))
	cover.join(book,G.CLOTH)
	for side in [-1.,1.]:
		for i in 7:
			page.slab(Vector3(side*(.063-.00037*i),.0,.0044+i*.00128),
				Vector3(.1215,.163,.00134),.003,LINEN.lightened(.015*i))
		page.slab(Vector3(.0612*side,0.,.0136),Vector3(.1177,.16,.00092),.003,Color("#f4e3bf"))
		for i in 24:
			var x:float=(.004+i*.00489)*side
			page.box(Vector3(x,0.,.01413),Vector3(.00013,.155,.00011),Color("#c6c7ae"))
		for j in 32:
			page.box(Vector3(.061*side,-.076+.00486*j,.01413),Vector3(.114,.00013,.00013),
				Color("#c4c6af"))
		page.box(Vector3(.103*side,.0,.01426),Vector3(.00026,.158,.00016),Color("#dea48c"))
	for j in 13:
		var y:=-.071+.0118*j
		marks.tube(Vector3(-.0061,y,.0141),Vector3(.0061,y-.0041,.0141),.00042,.00043,
			Color("#ac9272"),6)
	page.join(book,G.PAGE)
	var words:=[["14 февраля",.049,.082,.0114],["Иней • 171 км, пк 4",.019,.105,.0092],
		["Я нашёл её",-.014,.086,.0136]]
	for j in words.size():
		var p:=Vector3(.061,words[j][1],.0145)
		script_lines.append(book.transform*p)
		Ink.write(marks,words[j][0],p,words[j][2],words[j][3],Ink.NIB,.019-.013*j)
	marks.box(Vector3(.063,.039,.01444),Vector3(.079,.00037,.00021),Color("#61595a"),Basis(Z,.016))
	marks.box(Vector3(.021,-.054,.01442),Vector3(.024,.00039,.00014),Color("#8c8580"))
	marks.box(Vector3(.067,-.054,.01442),Vector3(.057,.00039,.00014),Color("#8c8580"))
	marks.marks(Vector3(-.063,.045,.01455),.086,.034,6,Color("#766e64"))
	marks.marks(Vector3(-.058,-.014,.01455),.085,.058,9,Color("#827363"))
	marks.join(book,G.PAGE,false)
	sheet=G.pivot(book,Vector3(0.,0.,.0148))
	var flip:=G.new()
	flip.slab(Vector3(.061,0.,0.),Vector3(.12,.159,.00037),.0029,Color("#e7d2a8"))
	for j in 30:
		flip.box(Vector3(.061,-.073+.0049*j,.00021),Vector3(.115,.00014,.00014),Color("#b1b8aa"))
	flip.marks(Vector3(.068,.032,.00029),.076,.042,8,Color("#837160"))
	flip.marks(Vector3(.067,-.038,-.00029),.08,.031,6,Color("#978c7a"))
	flip.join(sheet,G.PAGE)
	var pencil:=G.new()
	pencil.offset=Vector3(-.218,.773,.393)
	pencil.basis=H*Basis(Z,-.122)
	pencil.tube(Vector3(.0,0.,.0),Vector3(.157,0.,0.),.0048,.0048,Color("#c8863a"),6)
	pencil.tube(Vector3(.157,0.,0.),Vector3(.171,0.,0.),.0048,.0012,LINEN,6)
	pencil.tube(Vector3(.171,0.,0.),Vector3(.175,0.,0.),.0012,.0002,LEAD,7)
	pencil.tube(Vector3(.0,0.,0.),Vector3(-.014,0.,0.),.0048,.0048,G.SILVER,10)
	pencil.tube(Vector3(-.014,0.,0.),Vector3(-.024,0.,0.),.0047,.0047,CARMINE,10)
	pencil.join(self,G.WOOD)
	G.veil(self,NOTE+U*.001,.421,.265,Color(.11,.076,.057,.639),H)

func _phone() -> void:
	phone=G.pivot(self)
	var frame:=G.new()
	var case:=G.new()
	var front:=G.new()
	var graphite:=Color("#1a242e")
	frame.slab(Vector3.ZERO,Vector3(.078,.156,.01),.009,G.IRON,I,.0024,9)
	case.slab(Vector3(0.,0.,-.0034),Vector3(.0782,.1562,.0087),.0095,graphite,I,.0024,9)
	case.slab(Vector3(0.,0.,.004),Vector3(.0756,.1528,.0046),.009,Color("#080f19"),I,.0017,9)
	frame.slab(Vector3(0.,.0714,.00647),Vector3(.021,.0012,.00041),.0006,G.SILVER)
	frame.disc(Vector3(.018,.0714,.00645),.0014,.00057,BLUE_WARE)
	frame.disc(Vector3(.018,.0714,.00677),.00081,.00021,graphite)
	for j in 2:
		frame.slab(Vector3(-.0392,.027-.014*j,.00043),Vector3(.0018,.011,.0022),.00036,G.SILVER)
	frame.slab(Vector3(.0392,.017,.00043),Vector3(.00178,.015,.0021),.00036,G.SILVER)
	frame.join(phone,G.STEEL)
	case.join(phone,G.CERAMIC)
	display=G.pivot(phone,Z*.00667)
	display.name="Экран"
	front.slab(Vector3.ZERO,Vector3(.069,.129,.00048),.004,SCREEN)
	front.slab(Vector3(0.,.033,.00032),Vector3(.061,.00032,.00014),.00016,Color("#436373"))
	front.slab(Vector3(0.,-.06,.00035),Vector3(.02,.00068,.00021),.00034,Color("#7894a2"))
	for i in 4:
		front.box(Vector3(.023+.0016*i,.059,.00039),Vector3(.00092,.00073+.00056*i,.00027),MINT)
	front.join(display,G.LIT,false)
	G.type(display,"Иней.",Vector3(0.,.047,.00071),.05,.0093,LIGHT,I,1,true)
	G.type(display,"Узловая связь",Vector3(0.,.038,.00071),.062,.0051,LIGHT,I,1,true)
	history=G.pivot(display)
	outgoing=G.pivot(display)
	G.type(history,"Последний разговор",Vector3(0.,.022,.00071),.056,.0037,MINT,I,0,true)
	label_at=G.type(history,"16 февраля, 21:08",Vector3(0.,.011,.00071),.061,.00481,LIGHT,I,1,true)
	data_at=G.type(history,"46 мин",Vector3(.0,-.006,.00071),.055,.0092,LIGHT,I,1,true)
	G.type(outgoing,"Вызов",Vector3(0.,.007,.00071),.055,.0068,MINT,I,1,true)
	for j in 2:
		var parent:=history if j==0 else outgoing
		var b:=G.new()
		var green:=Color("#138964")
		b.disc(Vector3(0.,-.035,.00043),.0133,.00028,green if j==0 else CARMINE,42)
		b.offset=Vector3(.0,-.035,.00091)
		b.basis=Basis(Z,.801 if j==0 else PI)
		b.cord([Vector3(-.0068,.0023,.0),Vector3(-.004,-.0017,.0),Vector3(.0,-.0031,.0),
			Vector3(.004,-.0017,.0),Vector3(.0068,.0023,.0)],.001091,LIGHT,10)
		for s in [-1.,1.]:
			b.slab(Vector3(.0057*s,.002,.0),Vector3(.0048,.0034,.00049),.00081,LIGHT,Basis(Z,1.09*s))
		b.join(parent,G.LIT,false)
	indicator=G.pivot(outgoing)
	var status_led:=G.new()
	status_led.disc(Vector3.ZERO,.00171,.00027,MINT)
	status_led.join(indicator,G.LIT,false)
	G.veil(phone,Vector3(0.,.0,.008),.071,.144,Color(.454,.686,.856,.109),I,2)

func _diary(u:float,motion:bool) -> void:
	var turn:=smoothstep(.007,.188,u)
	var d:=smoothstep(.018,.83,u) if motion else .758
	sheet.basis=Basis(U,-PI*turn)
	# Сцепление указательного пальца и края страницы до вертикали.
	# Дальше лист переваливается и ложится на придерживающую руку.
	var lead:=book.transform*sheet.transform*Vector3(.121,-.053,.0)
	var release:=smoothstep(.099,.181,u)
	press.visible=u<.196
	press.press(lead+book.basis*Vector3(.00568+.0061*turn+.381*release,-.013*release,.004-.0058*turn+.016*release),
		book.basis*Basis(Z,1.118)*Basis(U,PI)*Basis(R,.365+.195*turn),.849)
	press.elbow(book.transform*Vector3(.364,-.269,.107))
	# Освободить место для падающего листка и прижать только после
	# того, как он лёг. Левый палец не проходит сквозь страницу.
	var pull:=smoothstep(.057,.133,u)
	var catch:=smoothstep(.179,.277,u)
	palm.press(book.transform*Vector3(-.088-.061*pull+.082*catch,-.056-.007*turn,
		.0202-.00065*turn+.008*(pull-catch)),book.basis*Basis(Z,-.696)*Basis(U,PI)*Basis(R,.35),turn)
	var center:=book.transform*Vector3(.043+.012*d,.013,.014)
	frame(center+Vector3(.049-.034*d,.392-.041*d,.142-.036*d),
		center,28.-4.048*d,.746,2.24)

func _dial(t:float,motion:bool) -> void:
	var ready:=smoothstep(0.,.722,t)
	var reach:=smoothstep(1.919,Sequence.DIAL_AT,t)
	var tap:=Sequence.DIAL_AT+.134
	var press_in:=smoothstep(Sequence.DIAL_AT,tap,t)
	var release:=smoothstep(tap+.042,tap+.598,t)
	var leave:=smoothstep(4.274,5.334,t)
	on_call=t>=tap
	history.visible=not on_call
	outgoing.visible=on_call
	indicator.position=Vector3(.0055*(floori(t*4.)%3-1),-.006,.00087)
	var raise:=1.-ready
	var recoil:=sin(PI*smoothstep(tap-.016,tap+.231,t))
	phone.position=PHONE+Vector3(.019*raise-.313*leave,-.089*raise+.197*leave,.016*raise+.137*leave)
	phone.position-=PICKUP.z*.00251*recoil
	phone.basis=PICKUP*Basis(R,-.196*raise+.131*leave)*Basis(Z,-.064+.021*sin(t*1.41)-.441*leave)*Basis(U,-.96*leave)
	hold.cradle(phone.transform,recoil)
	hold.elbow(phone.transform*Vector3(-.273,-.194,-.068))
	var finger:=Vector3(.063-.028*reach-.034*press_in+.155*release,
		-.143+.087*reach+.021*press_in-.067*release,.095-.062*reach-.0216*press_in+.137*release)
	press.press(phone.transform*finger,phone.basis*Basis(Z,.794)*Basis(U,PI)*Basis(R,.449),press_in,.856)
	press.elbow(phone.transform*Vector3(.298,-.23,.12))
	press.visible=t<4.066
	var d:=smoothstep(.0,Sequence.DIAL_AT,t) if motion else .83
	frame(PHONE+PICKUP.z*(.434-.039*d)+Vector3(.023*(1.-d),.0,.0),
		PHONE-PICKUP.y*(.003*d),28.3-2.53*d,.632,3.019)

func _wire(t:float,motion:bool) -> void:
	if t<8.188:
		# Взгляд над столом. Как только в трубке отвечают, в центре снова стул.
		var a:=smoothstep(.014,6.859,t) if motion else .669
		var b:=smoothstep(4.47,8.188,t) if motion else .46
		frame(Vector3(.391-.152*a,1.316+.039*b,1.459-.119*b),
			Vector3(-.046-.184*a,.941+.136*a,-.09-.24*a),47.-2.1*b,.836,1.862)
	else:
		var a:=smoothstep(8.188,15.75,t) if motion else .431
		frame(Vector3(-.391+.031*a,1.229+.067*a,1.356-.117*a),
			Vector3(.081+.198*a,1.139+.069*a,-.356-.094*a),42.-1.65*a,.697,2.26)

func _quiet(t:float,motion:bool) -> void:
	var a:=smoothstep(.019,6.026,t) if motion else .627
	var b:=smoothstep(6.521,11.353,t) if motion else .767
	# Слышен звон за сотни километров. После последней реплики объектив
	# задерживается на совершенно неподвижной ложке в этой кухне.
	var point:=TEA+Vector3(.024,.094,-.008)
	frame(point+Vector3(-.298+.147*a+.041*b,.153-.069*a-.039*b,.633-.109*a-.084*b),
		point+Vector3(-.072*(1.-a),.047*(1.-a),-.091*(1.-a)),33.-2.75*a-3.77*b,.51,3.26)

func pose(shot:String,u:float,motion:bool) -> void:
	var t:float=u*Sequence.TIME[shot]
	snow.set_shader_parameter("seconds",t+float({"note":0.,"dial":4.4,"wire":9.6,"quiet":25.35}[shot]))
	palm.visible=shot=="note"
	hold.visible=shot=="dial"
	press.visible=shot=="dial"
	phone.visible=shot in ["note","dial"]
	display.visible=shot=="dial"
	on_call=false
	sheet.basis=Basis(U,-PI)
	match shot:
		"note":
			phone.position=MOBILE
			phone.basis=H*Basis(Z,-.19)
			_diary(u,motion)
		"dial":_dial(t,motion)
		"wire":_wire(t,motion)
		"quiet":_quiet(t,motion)
