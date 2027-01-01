extends "res://station/portrait.gd"
## Жители наследуют глаза, челюсть и мимику Инея. Лицо, волосы и
## головной убор строятся один раз. Взгляд и артикуляция принадлежат
## только текущему экземпляру, включая повторное посещение двора.
const SKIN:=[Color("#d99b76"),Color("#c68564"),Color("#ac6949"),Color("#dda080"),Color("#c88763"),Color("#a56b51")]
# Тон, волосы, причёска, головной убор, цвет, ширина челюсти, нос.
const LOOK:={
	"lida":[3,"854731","коса","берет","a43835",.94,.86],
	"stoker":[1,"877261","борода","ушанка","51443a",1.17,1.31],
	"egor":[1,"704032","усы","шапка","405e51",1.13,1.16],
	"sawyer":[0,"a27243","борода","ушанка","6d3930",1.08,1.26],
	"cook":[3,"5b3727","пучок","косынка","d8ccab",1.18,.92],
	"stacker1":[4,"453129","короткая","шапка","924434",.95,1.12],
	"stacker2":[3,"a57847","щетина","кепка","674437",1.14,1.04],
	"trucker":[2,"31241f","усы","ушанка","4b463d",1.19,1.19],

	"sonya":[0,"603329","каре","пилотка","285449",.905,.916],
	"raya":[3,"936344","кудри","берет","783844",1.04,.874],
	"anton":[4,"4b2f24","бакенбарды","кепка","434647",1.11,1.11],
	"porter":[1,"543324","усы","фуражка","344653",.951,1.23],
	"granny":[3,"b9b1a2","пучок","платок","838366",.935,1.123],
	"boy":[0,"92562c","чёлка","шапка","b83e35",1.09,.704],
	"vendor":[4,"3f2a28","кудри","шапка","644056",1.14,1.04],
	"cleaner":[2,"605142","щетина","шапка","654238",1.09,1.12],

	"grisha":[0,"88705b","щетина","кепка","405857",1.09,1.27],
	"welder":[1,"32201c","коса","щиток","ae6233",.96,.97],
	"trolley":[4,"7b4a32","усы","ушанка","413731",1.17,1.12],

	"asya":[0,"8d4127","косы","каска","d59541",.942,.886],
	"marat":[2,"302420","оклад","каска","ca6833",1.18,1.138],
	"miner1":[4,"584133","щетина","каска","bc8f3a",1.16,1.21],
	"miner2":[0,"72513a","короткая","каска","b2ab89",.981,.994],
	"keeper":[1,"432721","каре","платок","85603c",1.12,1.1],
	"crane":[5,"241f1d","усы","каска","b5592b",1.06,1.16],
	"foreman":[3,"a89982","усы","каска","d0c3a1",1.21,1.23],

	"tamara":[3,"9b5231","чёлка","шапка","e0c190",.919,.972],
	"radio":[2,"2f2922","щетина","наушники","413c31",1.02,1.09],
	"tech":[1,"553527","усы","ушанка","584636",.95,1.25],
	"chef":[0,"9d805a","усы","косынка","ccc09f",1.18,.939],
	"observer":[4,"493226","каре","шапка","2c575a",.97,1.043],

	"zoya":[3,"4a3027","пучок","","4c6155",.925,1.115],
	"rescue1":[1,"643c2a","щетина","каска","c45f30",1.081,1.049],
	"rescue2":[0,"925330","усы","каска","d6c6a9",1.147,1.023],
	"electric":[4,"463528","короткая","каска","ca9f46",.978,1.23],
	"seamstress":[3,"948069","кудри","платок","965244",.93,1.13],
	"driver":[2,"33231b","борода","шапка","4f5142",1.17,1.17],

	"arkady":[4,"94836a","оклад","фуражка","304149",1.09,1.27],
	"helper":[1,"673e26","чёлка","","674833",.962,.972],
	"boatman":[0,"5c4232","борода","шапка","bb3730",1.19,1.11],
	"dock1":[4,"4b2b1f","усы","шапка","573a32",1.137,1.18],
	"dock2":[5,"272420","щетина","ушанка","645744",1.022,1.03],
}
const SPECS=["cook","raya","granny","vendor","trolley","electric","zoya","seamstress"]
const LINES=["stoker","egor","granny","grisha","foreman","arkady","seamstress","keeper","chef"]
static var portraits:={}
static var voices:={}
static var pencils:=[]
var who:String
var style:String
var cap:String
var hue:Color
var jaw_width:float
var nose:float
var writing:MeshInstance3D

func fit(body:Node3D,id:String)->void:
	var head:Node3D=body.head
	var p=body.portrait
	who=id
	var spec:Array=LOOK[id]
	timur=p.timur
	skin=SKIN[spec[0]]
	shade=skin.lerp(Color("#602f24"),.48)
	lips=skin.lerp(Color("#7d342c") if timur else Color("#902d2c"),.68)
	hair=Color(spec[1])
	brows=hair.darkened(.29)
	style=spec[2]
	cap=spec[3]
	hue=Color(spec[4])
	jaw_width=spec[5]
	nose=spec[6]
	# В готовых сценах Инея шапка отдельная. Лицо и глаза уже на
	# нужных узлах, на них останутся индивидуальные параметры шейдера.
	for child in head.get_children():
		if child is MeshInstance3D and child!=p.face and child!=p.smile and not child in p.eyes:
			child.hide()
	var tone:=int(spec[0])*2+int(timur)
	if not voices.has(tone):
		var eye:=T.new()
		eye.round_part(Vector3.ZERO,CORNEA,skin.lerp(shade,.051),27,14)
		voices[tone]=[eye.finish(_material(1)),_mouth()]
	if not portraits.has(id):
		rng.seed=id.hash()
		var sewing:=T.new()
		_cover(sewing)
		portraits[id]=[_shape(),sewing.finish(T.cloth())]
	p.face.mesh=portraits[id][0]
	p.face.visibility_range_end=55.
	p.smile.mesh=voices[tone][1]
	for eye in p.eyes:eye.mesh=voices[tone][0]
	if not cap.is_empty():
		# В упакованном костяке есть старые служебные имена вида
		# @MeshInstance3D@857. Новый узел не должен занять адрес глаза.
		var top:=MeshInstance3D.new()
		top.name="Головной убор"
		top.mesh=portraits[id][1]
		top.visibility_range_end=55.
		head.add_child(top)
	var breadth:=1.066+.318*(jaw_width-1.)
	head.scale=Vector3(breadth,1.045+.171*(nose-1.),1.073+.121*(nose-1.))
	if id=="boy":head.scale=Vector3(1.283,1.196,1.277)
	if id=="zoya":
		writing=MeshInstance3D.new()
		writing.name="Карандаш"
		head.add_child(writing)
		writing.visibility_range_end=18.
		exchange_pencil(false)

func exchange_pencil(returned:bool)->void:
	if not writing:return
	if pencils.is_empty():
		for small in [false,true]:
			var d:=T.new()
			var ink:=Color("#256368") if small else Color("#de943e")
			var end:=Vector3(.158,.159,.124) if small else Vector3(.195,.183,.124)
			var dir:=Vector3(.822,.567,.0).normalized()
			d.tube(end-dir*(.132 if small else .212),end,.008,.008,ink,6)
			d.tube(end,end+dir*.012,.0085,.0085,BRASS,8)
			d.tube(end+dir*.012,end+dir*.021,.008,.008,Color("#bf5942"),8)
			if small:
				for k in 3:
					var mark:=end-dir*(.013+.018*k)+Vector3.BACK*.008
					for j in 3:d.box(mark,Vector3(.003,.01,.002),PALE,Basis(Vector3.BACK,PI*j/3.))
			pencils.append(d.finish(T.cloth()))
	writing.mesh=pencils[int(returned)]

# Перед объединением в общую поверхность меняются только нижняя
# часть лица и нос. Вокруг губ и роговицы опорные точки сохранены.
func _profile(d:T)->void:
	for i in d.verts.size():
		var p:Vector3=d.verts[i]
		var jaw:=1.-smoothstep(.013,.072,p.y)
		p.x*=1.+jaw*smoothstep(.021,.052,absf(p.x))*(jaw_width-1.)
		if p.z<-.088 and p.y>.04 and absf(p.x)<.023:
			p.z=-.088+(p.z+.088)*nose
			p.x*=1.+(nose-1.)*.64
		d.verts[i]=p
	d.round_part(Vector3(.0,.12,.048),Vector3(.084,.092,.064),hair,15,9)
	var long:=style in ["каре","кудри","коса","косы"]
	if long:d.round_part(Vector3(.0,.068,.071),Vector3(.091,.099,.063),hair,15,9)
	for s in [-1,1]:
		var radius:=.024 if long else .015
		d.round_part(Vector3(s*.078,.11,.015),Vector3(radius,.085 if long else .054,.059),hair,12,8)
		if style=="бакенбарды" or style in ["борода","оклад"]:
			d.round_part(Vector3(s*.074,.064,-.024),Vector3(.014,.047,.021),hair,12,7)
		if style=="кудри":
			for i in 8:
				var p:=Vector3(s*(.087+.007*sin(i*7.)),.038+.014*i,-.023+.048*cos(i*3.4))
				d.round_part(p,Vector3(.023,.026,.032),hair.lightened(.043*(i%3)),9,6)
		if style in ["каре","пучок","коса","косы"]:
			for i in 6:
				var p:=Vector3(s*(.075+.002*i),.139,-.043+.016*i)
				var length:=.08 if style=="пучок" else .155
				var end:=p+Vector3(s*.006,-length+.014*sin(i),.048+.007*i)
				var center:=p.lerp(end,.6)+Vector3(.014*s,.0,-.024)
				_lock(d,p,center,end,.013,hair.lightened(.023*(i%3)))
		if long and cap!="платок":
			d.round_part(Vector3(.09*s,.038,-.012),Vector3(.005,.007,.005),BRASS,8,5)
		if who in LINES:
			for i in 3:
				var a:=Vector3(.049*s,.078-.004*i,-.071)
				d.tube(a,a+Vector3(.014*s,.003*i-.003,.009),.00084,.00029,skin.lerp(shade,.41),5)
		if who in ["lida","boy","sonya","tamara","helper"]:
			for i in 12:
				var x:=rng.randf_range(.017,.048)
				var p:=Vector3(s*x,rng.randf_range(.056,.076),-.09+.017*pow(x/.051,2.4))
				d.round_part(p,Vector3.ONE*rng.randf_range(.0007,.00155),skin.lerp(brows,.47),6,4)
	if style in ["пучок","косы","коса"]:
		d.round_part(Vector3(.0,.095,.104),Vector3(.079,.067,.068),hair,13,8)
		for j in 5:
			d.round_part(Vector3(.0,.057+.014*j,.136),Vector3(.07,.018,.036),hair.lightened(j*.017),10,6)
	if style in ["коса","косы"]:
		for s in ([-1,1] if style=="косы" else [1]):
			for j in 12:
				var x:=.098+.009*cos(j*PI)
				var p:=Vector3(x*s,.045-.012*j,.075-.008*j)
				d.round_part(p,Vector3(.017,.023,.021),hair.lightened(.068*(j%2)),8,5,Basis(Vector3.BACK,.5*s*(-1. if j%2==0 else 1.)))
			d.round_part(Vector3(.093*s,-.089,-.014),Vector3(.021,.014,.025),hue)
	if style in ["чёлка","каре","пучок","кудри"] or cap.is_empty():
		_fringe(d)
	if style in ["борода","оклад","щетина","усы"]:_whiskers(d)
	if who in SPECS:_spectacles(d)
	if who=="egor":d.tube(Vector3(.1,.078,.079),Vector3(.105,.116,-.073),.006,.006,Color("#df9a39"),6)

func _beard(d:T)->void:
	_profile(d)

func _locks(d)->void:
	_profile(d)

func _eyebrow(d:T,s:int)->void:
	var start:=d.verts.size()
	super._eyebrow(d,s)
	var tilt:=.0039*sin(who.hash()*.001)
	if who in ["grisha","arkady"]:tilt=.0047
	for i in range(start,d.verts.size()):
		var p:Vector3=d.verts[i]
		p.y+=tilt*clampf((absf(p.x)-.03)/.023,-1.,1.)+.0011*s
		d.verts[i]=p

static func _lock(d:T,a:Vector3,m:Vector3,b:Vector3,r:float,tone:Color)->void:
	var u:=m.lerp(b,.55)+Vector3(0.,0.,-.003)
	d.loft([[b.y,.0007,.0007,b.z,b.x],[u.y,.63*r,.53*r,u.z,u.x],
		[m.y,r,r*.79,m.z,m.x],[a.y,r*.81,r*.61,a.z,a.x]],tone,8)

func _fringe(d:T)->void:
	if cap.is_empty():
		d.round_part(Vector3(.0,.177,.009),Vector3(.094,.063,.109),hair,21,11)
	var part:=-1 if who in ["zoya","helper","raya","tamara"] else 1
	for i in 9:
		var x:float=part*(.051-.012*i)
		var y:=.147-.009*cos(.97*i)
		var z:float=-.077+.015*pow(absf(x)/.054,2.)
		var root:=Vector3(x-part*.018,.177,z+.019)
		var center:=Vector3(x,y,z-.012)
		var end:=Vector3(x+part*(.018-.007*sin(i)),.113+.01*cos(i*1.16)+(0. if cap.is_empty() else .008),z-.018)
		_lock(d,root,center,end,.018,hair.lightened(.016*(i%5)))
	if who=="sonya":
		for k in 4:
			var p:=Vector3(-.064-k*.004,.128,-.062+.006*k)
			var mid:=p+Vector3(-.006,-.045,.0)
			_lock(d,p,mid,mid+Vector3(.006,-.029,.005),.006,hair.lightened(.03*k))

func _whiskers(d:T)->void:
	if style!="усы":
		var first:=d.verts.size()
		if style=="щетина":hair=hair.lerp(skin,.246)
		super._beard(d)
		var depth:=.58 if style=="щетина" else (1.45 if style=="борода" else .945)
		for i in range(first,d.verts.size()):
			var p:Vector3=d.verts[i]
			if p.y<.02:p.y=.02+(p.y-.02)*depth
			d.verts[i]=p
		if who=="sawyer":
			for j in 11:
				var x:=.057*sin(2.29*j)
				var y:=-.009+.021*cos(1.307*j)
				var z:=-.099+.024*pow(x/.057,2.)
				d.box(Vector3(x,y,z),Vector3(.004,.008,.003),Color("#e4c389"),Basis(Vector3.BACK,j*1.71))
		return
	# Усы сходят к волоску на концах. Линия губ остаётся подвижной.
	var wide:=who in ["egor","chef","foreman"]
	var span:=.054 if wide else .045
	var high:=.01 if who in ["egor","foreman"] else .0
	for i in 39:
		var u:float=(i-19.)/19.
		var k:=absf(u)
		var dip:=exp(-u*u*133.)
		var p:=Vector3(span*u,.041-.018*pow(k,2.1)+high*pow(k,6.)-.001*dip,-.094+.017*u*u)
		var r:float=(.0088-.0078*pow(k,5.)-.0024*dip)*(1. if wide else .855)
		for j in 10:
			var a:=TAU*j/10.
			var n:=Vector3(u*(.625*sin(a)-.57*cos(a)),sin(a),cos(a))
			d._put(p+Vector3(.0,r*n.y,r*n.z),n,hair.lerp(brows,.34-.28*sin(a)))
		if i>0:
			var last:=d.verts.size()-10
			d._bridge(last,last-10,10)

func _spectacles(d:T)->void:
	var dark:=who in ["vendor","raya","trolley","electric"]
	var ink:=INK if dark else BRASS
	var thick:=.0026 if dark else .0018
	var radius:=Vector2(.025,.0181 if who in ["zoya","granny","electric"] else .022)
	var y:=.08 if who in ["granny","seamstress"] else .089
	for s in [-1,1]:
		var at:=Vector3(.034*s,y,-.096)
		d.half_ring(at,radius,.0,TAU,thick,ink,22,.17*s)
		d.rod(at+Vector3(s*.024,.004,.004),Vector3(.084*s,.088,-.005),.004,ink)
		d.rod(Vector3(.084*s,.088,-.005),Vector3(.082*s,.077,.022),.004,ink)
	d.half_ring(Vector3(.0,y,-.102),Vector2(.009,.005),.0,PI,thick,ink,8)

func _cover(d:T)->void:
	match cap:
		"каска","щиток":_helmet(d)
		"фуражка","кепка","пилотка":_cap(d)
		"ушанка","наушники":_fur_cap(d)
		"берет":
			d.loft([[.131,.102,.117,.012],[.149,.119,.13,.01],[.174,.134,.139,.014,.005],
				[.202,.122,.132,.011,.022],[.224,.09,.106,.007,.024],[.244,.031,.059,.004,.024]],hue,23,.0021)
			d.loft([[.131,.103,.119,.013],[.145,.112,.127,.013]],hue.darkened(.31),21)
			d.round_part(Vector3(.024,.244,.004),Vector3(.014,.011,.012),hue)
			_badge(d,Vector3(.056,.172,-.113),hue)
		"шапка":_knit(d)
		"платок","косынка":
			d.loft([[.13,.103,.119,.012],[.15,.114,.13,.011],[.195,.104,.125,.012],
				[.227,.061,.089,.02],[.237,.027,.059,.019]],hue,21,.003)
			d.loft([[.129,.105,.123,.011],[.149,.116,.135,.011]],hue.lightened(.16),21,.001)
			if cap=="платок":
				for s in [-1,1]:
					d.round_part(Vector3(.087*s,.051,.035),Vector3(.041,.122,.092),hue,12,7)
					var a:=Vector3(s*.103,.103,-.041)
					var b:=Vector3(s*.067,-.051,-.071)
					d.tube(a,b,.022,.032,hue,10)
					for i in 5:d.round_part(a.lerp(b,i/5.)+Vector3.FORWARD*.023,Vector3.ONE*.006,PALE,6,4)
				d.round_part(Vector3(.0,-.049,-.089),Vector3(.071,.037,.021),hue,12,6)
			else:
				for s in [-1,1]:
					d.round_part(Vector3(s*.048,.105,.125),Vector3(.064,.039,.037),hue,10,6,Basis(Vector3.BACK,.51*s))
			for i in 9:
				var a:float=-1.38+i*.347
				d.round_part(Vector3(.113*sin(a),.141,.01-.134*cos(a)),Vector3.ONE*.004,FOREST,6,4)

func _knit(d:T)->void:
	var fold:=hue.darkened(.17)
	var band:=Color("#d4c190") if who!="boy" else Color("#f0c749")
	d.loft([[.129,.1,.116,.008],[.173,.106,.122,.009],[.217,.092,.108,.014],
		[.241,.065,.081,.017],[.255,.021,.029,.024]],hue,21,.002)
	d.loft([[.119,.101,.111,.01],[.126,.111,.127,.01],[.169,.114,.129,.01],
		[.174,.107,.122,.01]],fold,24,.001)
	for i in 24:
		var a:=TAU*i/24.
		var at:=Vector3(.113*sin(a),.127,.01+.128*cos(a))
		d.tube(at,at+Vector3(.002,.04,.0),.0025,.002,hue,5,false)
	if who in ["boy","stacker1","observer"]:
		d.loft([[.182,.113,.126,.011],[.195,.109,.122,.011]],band,22)
		d.round_part(Vector3(.01,.264,.015),Vector3(.044,.045,.043),band,12,7)
		for j in 8:
			var a:=PI*j/4.
			d.round_part(Vector3(.01+.036*sin(a),.271,.015+.036*cos(a)),Vector3.ONE*.02,band.darkened(.05*(j%3)),7,5)
	if who=="tamara":
		for s in [-1,1]:
			var rot:=Basis(Vector3.UP,-s*.31)
			var p:=Vector3(.044*s,.17,-.119)
			d.round_part(p,Vector3(.044,.034,.019),INK,14,7,rot)
			d.round_part(p-rot.z*.011,Vector3(.038,.03,.014),Color("#536569"),14,7,rot)
			d.half_ring(p-rot.z*.025,Vector2(.036,.028),.84,1.29,.0026,PALE,7,s*.32)
			d.rod(p+Vector3(s*.029,.0,.013),Vector3(.119*s,.16,.019),.019,WOOL)
		d.rod(Vector3(-.023,.168,-.127),Vector3(.023,.168,-.127),.01,WOOL)
	if who in ["egor","driver"]:
		d.box(Vector3(.035,.145,-.113),Vector3(.044,.026,.008),BRASS,Basis(Vector3.UP,-.31))
		d.box(Vector3(.034,.145,-.117),Vector3(.033,.014,.007),WOOL,Basis(Vector3.UP,-.31))

func _helmet(d:T)->void:
	d.loft([[.121,.105,.128,.004],[.149,.111,.124,.004],[.193,.104,.118,.007],
		[.233,.073,.088,.012],[.25,.04,.046,.012]],hue,21,.002)
	d.loft([[.118,.113,.133,-.008],[.124,.118,.138,-.008],[.135,.109,.124,.001]],
		hue.darkened(.1),24)
	d.loft([[.147,.115,.126],[.163,.113,.126]],INK,21,.0004)
	for s in [-1,1]:
		var p:=Vector3(.035*s,.207,.008)
		d.round_part(p,Vector3(.023,.051,.108),hue,10,7)
		d.round_part(Vector3(.096*s,.083,.012),Vector3(.027,.059,.058),WOOL,12,7)
	if cap=="щиток":
		d.box(Vector3(.0,.243,-.064),Vector3(.254,.034,.221),INK,Basis(Vector3.RIGHT,.32))
		d.box(Vector3(.0,.268,-.13),Vector3(.168,.057,.086),Color("#384440"),Basis(Vector3.RIGHT,.32))
		d.box(Vector3(.0,.299,-.135),Vector3(.144,.009,.056),Color("#223130"),Basis(Vector3.RIGHT,.32))
		for s in [-1,1]:d.rod(Vector3(.111*s,.14,.012),Vector3(.124*s,.25,-.011),.023,INK)
	else:
		var p:=Vector3(.0,.163,-.124)
		d.box(p,Vector3(.064,.042,.033),INK)
		d.tube(p,p+Vector3.FORWARD*.024,.024,.021,BRASS,13)
		d.tube(p+Vector3.FORWARD*.024,p+Vector3.FORWARD*.026,.016,.016,PALE,13)

func _fur_cap(d:T)->void:
	d.loft([[.118,.101,.11,.01],[.151,.11,.118,.01],[.204,.108,.116,.011],
		[.237,.07,.092,.017],[.245,.039,.063,.017]],hue,21,.002)
	if cap=="наушники":
		d.loft([[.121,.103,.119],[.143,.112,.121]],GREY,21)
		d.half_ring(Vector3(.0,.106,.005),Vector2(.122,.146),0.,PI,.013,INK,17)
		for s in [-1,1]:
			var p:=Vector3(.104*s,.083,.009)
			d.round_part(p,Vector3(.037,.069,.061),INK,12,7)
			d.round_part(p+Vector3(.017*s,.0,.0),Vector3(.03,.047,.043),FOREST,10,6)
		d.cord([Vector3(.122,.073,.011),Vector3(.119,.047,-.082),Vector3(.024,.033,-.124)],.004,INK)
		d.round_part(Vector3(.025,.034,-.121),Vector3(.024,.012,.012),INK)
		return
	var fur:=hue.lerp(LINT,.42)
	d.round_part(Vector3(.0,.165,-.095),Vector3(.107,.048,.042),fur,16,8)
	for s in [-1,1]:
		var p:=Vector3(.091*s,.09,.019)
		d.round_part(p,Vector3(.035,.1,.086),hue,14,7)
		for i in 11:
			var a:=PI*i/10.
			d.round_part(p+Vector3(s*.004,-.091*sin(a),.072*cos(a)),Vector3(.022,.025,.02),fur.darkened(.051*(i%3)),8,5)
		d.tube(p-Vector3.UP*.091,p+Vector3(.012*s,-.155,.0),.003,.003,INK,6)
	if who=="sawyer":
		for i in 13:
			var x:=sin(i*1.21)*.089
			d.box(Vector3(x,.159+.02*cos(i),-.138+.021*pow(x/.089,2.)),Vector3(.003,.008,.002),Color("#cfad79"),Basis(Vector3.BACK,2.2*i))

func _cap(d:T)->void:
	if cap=="пилотка":
		d.loft([[.142,.1,.108,.006],[.173,.104,.124,.004],
			[.228,.069,.105,.004,.013],[.25,.032,.066,.009,.014]],hue,19,.001)
		d.loft([[.142,.103,.119,.004],[.146,.107,.121,.004]],BRASS,21)
		d.loft([[.154,.108,.125,.006],[.173,.107,.13,.006]],RUST,21)
		_badge(d,Vector3(.038,.169,-.116),FOREST)
		return
	var large:=cap=="фуражка"
	var brim:=INK if large else hue.darkened(.147)
	var crown:=.132 if large else .116
	d.loft([[.123,.103,.117,.008],[.16,.104,.121,.006],[.178,crown,.144,-.006],
		[.207,crown-.006,.138,-.006],[.226,.086,.102,.004],[.236,.042,.047,.008]],hue,22,.0016)
	d.loft([[.126,.105,.12,.006],[.157,.107,.122,.006]],brim,21,.001)
	d.round_part(Vector3(.0,.131,-.109),Vector3(.103,.009,.076),brim,21,6,Basis(Vector3.RIGHT,-.119))
	if large:
		d.loft([[.151,.108,.124,.006],[.159,.109,.125,.006]],BRASS,22)
		_badge(d,Vector3(.0,.191,-.15),FOREST)
	else:
		d.drum(Vector3(.0,.237,.0),.014,.009,brim,10)
		for s in [-1,1]:
			d.rod(Vector3(.0,.237,.0),Vector3(.081*s,.213,.043),.003,INK)
		if who=="grisha":
			for i in 6:
				d.round_part(Vector3(.067+.019*cos(i),.169+.036*sin(i),-.117),Vector3(.003,.005,.006),Color("#cdbf9e"),6,4)

static func _badge(d:T,p:Vector3,tone:Color)->void:
	d.round_part(p,Vector3(.019,.019,.009),BRASS,12,6)
	d.round_part(p+Vector3.FORWARD*.005,Vector3(.015,.015,.008),tone.darkened(.36),12,6)
	d.box(p+Vector3.FORWARD*.014,Vector3(.013,.013,.002),PALE,Basis(Vector3.BACK,.784))
