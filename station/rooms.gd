extends "res://station/builder.gd"
## Цельная обстановка двух зданий. Разделяем только то, что двигается
## или загорается. Никаких кадровых обработчиков у отдельных предметов.
const OLIVE=Color("#35483a")
const IVORY=Color("#eee1be")
const OXIDE=Color("#a84626")
const CLOTH=Color("#5c3c39")
const COPPER=Color("#bc6636")
const WALNUT=Color("#593829")
const MINT=Color("#bbe3bd")
const CHALK=Color("#ede3cd")
const INK=Color("#332c2c")
const DARK=Color("#242528")
const LEMON=Color("#ffc96c")
var in_shop:=false
var power_arm:Node3D
var input_led:MeshInstance3D
var signal_led:MeshInstance3D
var indicator:MeshInstance3D
var meter:MeshInstance3D
var coil:MeshInstance3D
var pin:MeshInstance3D
var spinner:MeshInstance3D
var machine_light:OmniLight3D
var dial:MeshInstance3D
var ready:=0.
var wire:=0.
var switch:=0.
var old_machine:=-1.
var last_day:=-1.
var order:MeshInstance3D
var sound_from:Node3D
var label:Label3D
var inlay:Node3D

func install(parent:Node3D,local,workroom:bool=false) -> void:
	in_shop=workroom
	var code:="shop" if in_shop else "desk"
	if Kit.ready(code):shell=Kit.restore(code,parent,self)
	else:
		_assemble(parent)
		Kit.record(code,shell,self,LINKS+["power_arm","input_led","signal_led","indicator","meter","coil","pin","spinner","machine_light","dial","order","sound_from","label","inlay"])
	ready=1. if local.fixed() else 0.
	wire=1. if local.lit() else 0.
	switch=1. if local.state.grid else 0.
	tick(0.,local,0.)

func _assemble(parent:Node3D) -> void:
	start(parent,"Инструментальная" if in_shop else "Дежурная часть")
	if in_shop:
		_vice()
		_shelf()
		_drill()
	else:
		_counter()
		_ledger()
		_airwaves()
		_powerbox()
		_platform()
		_heat()
		_drawers()
	finish()

func _counter() -> void:
	# Высоты рассчитаны от настила в 49 мм. Оба торца проходимы.
	var p:=Vector3(15.71,.542,.11)
	solid(p,Vector3(.874,1.016,3.83))
	wood.box(p,Vector3(.781,.976,3.722),BEAM)
	for k in 6:
		var q:=p+Vector3(-.395,-.01,(k-2.5)*.608)
		wood.box(q,Vector3(.03,.784,.583),TEAL)
		wood.box(q+Vector3.LEFT*.013,Vector3(.031,.647,.467),MOSS)
		for s in [-1,1]:
			g.box(q+Vector3(-.029,s*.342,0.),Vector3(.013,.012,.51),BRASS)
			g.box(q+Vector3(-.029,0.,s*.25),Vector3(.013,.697,.013),BRASS)
			g.drum(q+Vector3(.316,.491,s*.176),.013,.018,BRASS,8)
		for row in 3:
			var start_drawer:=q+Vector3(.804,(row-1)*.272,0.)
			wood.box(start_drawer,Vector3(.047,.256,.58),CHEST.darkened(rng.randf_range(.04,.31)))
			g.box(start_drawer+Vector3.RIGHT*.03,Vector3(.032,.096,.156),BRASS)
			g.box(start_drawer+Vector3.RIGHT*.048,Vector3(.013,.054,.101),PAPER)
			g.rod(start_drawer+Vector3(.094,-.046,-.071),start_drawer+Vector3(.094,-.046,.071),.022,IRON)
	for s in [-1,1]:
		wood.box(p+Vector3(.0,s*.462,0.),Vector3(.888,.083,3.802),TEAL)
		g.box(p+Vector3(.0,s*.417,0.),Vector3(.891,.018,3.81),BRASS)
	wood.box(p+Vector3.UP*.466,Vector3(.971,.082,3.963),WALNUT)
	g.box(p+Vector3.UP*.492,Vector3(.974,.007,3.973),BRASS)
	for k in 5:wood.box(p+Vector3((k-2.)*.184,.496,0.),Vector3(.181,.05,3.861),CHEST.darkened(.11+.056*(k%2)))
	wood.box(p+Vector3(-.447,.066,.08),Vector3(.056,.319,1.84),WALNUT)
	g.box(p+Vector3(-.489,.066,.08),Vector3(.052,.274,1.791),FASCIA)
	caption("ДЕЖУРНЫЙ ПО СТАНЦИИ",p+Vector3(-.525,.066,.08),.104,-PI*.5,TRIM)
	# Старинная настольная лампа с шарниром и тёплой светящейся щелью.
	var lamp:=Vector3(15.736,1.093,-1.401)
	g.drum(lamp,.137,.064,IRON,17,.087)
	g.drum(lamp+Vector3.UP*.031,.083,.05,BRASS,14,.038)
	var knee:=lamp+Vector3(.112,.354,-.04)
	var top:=knee+Vector3(-.154,.248,.18)
	for s in [-1,1]:
		g.rod(lamp+Vector3.FORWARD*.02*s,knee+Vector3.FORWARD*.02*s,.019,BRASS)
		g.rod(knee+Vector3.FORWARD*.02*s,top+Vector3.FORWARD*.02*s,.018,BRASS)
	for v in [knee,top]:g.ellipsoid(v,Vector3.ONE*.044,IRON,10,5)
	g.drum(top-Vector3.UP*.054,.155,.173,OLIVE,19,.045)
	g.drum(top-Vector3.UP*.146,.159,.023,BRASS,19)
	light.drum(top-Vector3.UP*.158,.141,.02,LEMON,18)
	bulb(top-Vector3.UP*.237,1.354,2.52,Color("#ffc578"),true)
	_mug(Vector3(15.722,1.068,-1.092),FASCIA)
	# Два стоп-сигнала, ожидающие выхода на линию.
	for d in [0.,.179]:
		var a:=Vector3(15.834,1.066,1.795+d)
		g.drum(a+Vector3.UP*.054,.069,.118,IRON,10)
		g.drum(a+Vector3.UP*.158,.059,.093,LENS,14)
		g.drum(a+Vector3.UP*.224,.073,.048,RUBBER,10,.041)
		g.tube(a+Vector3(.061,.191,0.),a+Vector3(0.,.326,0.),.008,.008,BRASS,7)
		g.tube(a+Vector3(-.061,.191,0.),a+Vector3(0.,.326,0.),.008,.008,BRASS,7)
	# Надпись в арке спрятана за кромкой при подходе к стойке.
	var q:=Vector3(15.711,2.631,.016)
	for s in [-1,1]:g.tube(q+Vector3(.0,.148,s*.819),q+Vector3(.0,.889,s*.819),.012,.013,BRASS,7)
	wood.box(q,Vector3(.137,.431,2.465),WALNUT)
	for s in [-1,1]:
		g.box(q+Vector3.RIGHT*s*.072,Vector3(.027,.37,2.396),TEAL)
		g.box(q+Vector3.RIGHT*s*.089,Vector3(.017,.244,2.231),MOSS)
	caption("ПОСТ    •    ИНЕЙ    01",q+Vector3.LEFT*.107,.165,-PI*.5,PAPER,14.,true)
	caption("ВЫХОД    К    ПУТЯМ",q+Vector3.RIGHT*.107,.159,PI*.5,PAPER)

func _mug(p:Vector3,c:Color) -> void:
	g.drum(p+Vector3.UP*.067,.057,.134,c,17,.062)
	g.drum(p+Vector3.UP*.132,.065,.01,IVORY,17)
	g.drum(p+Vector3.UP*.138,.058,.004,WALNUT.darkened(.32),17)
	for t in 9:
		var a:=t*PI/9.
		var b:=(t+1)*PI/9.
		g.tube(p+Vector3(sin(a)*.047+.055,.072+.046*cos(a),0.),p+Vector3(sin(b)*.047+.055,.072+.046*cos(b),0.),.009,.009,c,6)

func _ledger() -> void:
	var p:Vector3=Course.NODES.log+Vector3.UP*.019
	var rot:=Basis(Vector3.UP,-.13)
	wood.box(p,Vector3(.431,.051,.656),Color("#61382d"),rot)
	for s in [-1,1]:
		var q:=p+rot*Vector3(0.,.024,.151*s)
		g.box(q,Vector3(.384,.026,.29),PAPER,rot)
		for k in 10:g.box(q+rot*Vector3((k-4.5)*.032,.014,0.),Vector3(.002,.001,.256),GREY,rot)
		for k in range(-1,2):g.box(q+rot*Vector3(0.,.014,k*.083),Vector3(.342,.001,.002),GREY,rot)
		for k in 8:
			for m in 3:
				var entry:=q+rot*Vector3((k-3.49)*.032,.016,-.095+.019*m)
				g.box(entry,Vector3(.004,.002,rng.randf_range(.009,.027)),FASCIA if k==1 else INK,rot*Basis(Vector3.UP,.27))
	var pencil:=p+rot*Vector3(-.003,.049,.24)
	for j in 2:
		var h:=pencil+rot*Vector3(.0,0.,j*.032)
		g.tube(h+rot.x*.094,h-rot.x*(.051+.047*j),.008,.008,FASCIA if j==0 else Color("#385272"),7)
		g.tube(h+rot.x*.095,h+rot.x*.114,.008,.009,BRASS,7)
		if j==0:
			g.tube(h-rot.x*.051,h-rot.x*.07,.008,.001,TRIM,7)
			g.tube(h-rot.x*.068,h-rot.x*.074,.002,.001,INK,7)
	var stamp:=p+Vector3(-.011,-.003,.51)
	g.box(stamp,Vector3(.13,.049,.105),RUBBER)
	wood.drum(stamp+Vector3.UP*.066,.017,.089,CHEST,11,.026)
	wood.ellipsoid(stamp+Vector3.UP*.12,Vector3(.041,.032,.041),BEAM,10,6)
	var stampmark:=G.new()
	var center:=p+rot*Vector3(-.106,.045,.099)
	stampmark.drum(center,.04,.004,FASCIA,18)
	stampmark.drum(center+Vector3.UP*.002,.034,.004,PAPER,18)
	stampmark.box(center+Vector3.UP*.005,Vector3(.014,.004,.066),FASCIA,rot)
	order=stampmark.node(shell,surface("iron"),false)
	item("log",Vector3(.595,.198,.84),Vector3(.023,.051,.042))
	caption("ЖУРНАЛ",p+Vector3(-.421,-.186,-.036),.077,-PI*.5,GOLD,8.,true)

func _airwaves() -> void:
	var p:Vector3=Course.NODES.radio
	g.box(p,Vector3(.356,.487,.787),IRON)
	g.box(p+Vector3.LEFT*.184,Vector3(.038,.432,.737),CHEST)
	g.box(p+Vector3(-.208,0.,-.151),Vector3(.024,.364,.378),RUBBER)
	for k in 13:
		var q:=p+Vector3(-.224,(k-6)*.026,-.151)
		g.box(q,Vector3(.015,.011,.351),BRASS)
	g.box(p+Vector3(-.208,.081,.192),Vector3(.026,.154,.242),TRIM)
	for k in 16:
		g.box(p+Vector3(-.222,.116-.004*(k%4),.192+.013*(k-7.5)),Vector3(.006,.022+.009*(k%4),.004),DARK)
	for s in [-1,1]:
		var a:=p+Vector3(-.209,-.094,.181+s*.074)
		g.tube(a,a+Vector3.LEFT*.057,.058,.054,IRON,13)
		g.tube(a+Vector3.LEFT*.058,a+Vector3.LEFT*.065,.028,.026,BRASS,11)
		g.box(a+Vector3(-.064,.023,-.01),Vector3(.012,.036,.009),TRIM,Basis(Vector3.RIGHT,s*.74))
	for k in 3:
		var a:=p+Vector3(.091,.221+.24*k,.219+.033*k)
		g.tube(a,a+Vector3(0.,.259,.033),.009-k*.002,.009-k*.002,GREY)
	g.ellipsoid(p+Vector3(.091,.956,.318),Vector3.ONE*.017,OXIDE)
	var m:=G.new()
	m.box(Vector3.ZERO,Vector3(.009,.113,.008),FASCIA)
	dial=G.instance(shell,m.finish(),p+Vector3(-.23,.081,.192))
	sound_from=G.instance(shell,_diode(LEMON),p+Vector3(-.232,-.014,.29),false)
	item("radio",Vector3(.526,.534,.86),Vector3.LEFT*.029)
	caption("ОЛЬХОВАЯ",p+Vector3(-.479,-.421,.03),.078,-PI*.5,GOLD,8.,true)

func _diode(tone:Color) -> ArrayMesh:
	var data:=G.new()
	data.ellipsoid(Vector3.ZERO,Vector3(.022,.031,.033),tone,10,5)
	return data.finish(G.material(true))

func _powerbox() -> void:
	var p:Vector3=Course.NODES.board
	for s in [-1,1]:
		var duct:=p+Vector3(s*.23,.414,-.062)
		g.tube(duct,duct+Vector3.UP*1.382,.031,.031,IRON)
		for y in [.21,.791,1.176]:g.drum(duct+Vector3.UP*y,.041,.046,BRASS,8)
	wood.box(p+Vector3.FORWARD*.06,Vector3(1.115,1.46,.125),WALNUT)
	g.box(p,Vector3(.989,1.317,.173),TEAL)
	g.box(p+Vector3.BACK*.081,Vector3(.898,1.219,.067),OLIVE)
	for s in [-1,1]:
		for t in [-1,1]:g.tube(p+Vector3(s*.411,t*.564,.11),p+Vector3(s*.411,t*.564,.138),.019,.019,BRASS,6)
		var xx:float=s*.207
		var b:=p+Vector3(xx,-.168,.166)
		# Фарфоровые изоляторы.
		for j in 3:
			var a:=b+Vector3((j-1)*.059,.167,.0)
			g.tube(a-Vector3.BACK*.06,a+Vector3.BACK*.042,.026,.028,IVORY,10)
			g.tube(a,a+Vector3.BACK*.063,.017,.017,BRASS,8)
			g.rod(a+Vector3.BACK*.052,a+Vector3(.017,.118,-.029),.016,OXIDE)
		var lamp:=p+Vector3(xx,-.42,.151)
		g.tube(lamp+Vector3.FORWARD*.05,lamp+Vector3.BACK*.026,.057,.063,BRASS,12)
		if s<0:input_led=G.instance(shell,_diode(Color("#9affbb")),lamp+Vector3.BACK*.041,false)
		else:signal_led=G.instance(shell,_diode(LEMON),lamp+Vector3.BACK*.041,false)
	var dial_at:=p+Vector3(.0,.32,.135)
	g.tube(dial_at,dial_at+Vector3.BACK*.039,.188,.188,DARK,22)
	g.tube(dial_at+Vector3.BACK*.04,dial_at+Vector3.BACK*.046,.164,.164,IVORY,24)
	for j in 13:
		var rot:=Basis(Vector3.BACK,(j-6)*.17)
		g.box(dial_at+rot*Vector3(0.,.132,.05),Vector3(.007,.023 if j%3!=0 else .03,.009),INK,rot)
	caption("В",dial_at+Vector3(0.,-.068,.054),.064,0.,INK,8.)
	var needle:=G.new()
	needle.box(Vector3(.0,.077,.0),Vector3(.009,.151,.009),OXIDE)
	meter=G.instance(shell,needle.finish(),dial_at+Vector3(.0,-.021,.067))
	var lever:=G.new()
	for s in [-1,1]:
		lever.rod(Vector3(s*.124,0.,0.),Vector3(s*.124,.247,.0),.032,BRASS)
		g.tube(p+Vector3(s*.128,-.154,.093),p+Vector3(s*.128,-.154,.218),.042,.042,IRON,9)
	lever.tube(Vector3(-.211,.245,0.),Vector3(.211,.245,0.),.048,.048,OXIDE,14)
	power_arm=G.instance(shell,lever.finish(),p+Vector3(0.,-.154,.21))
	caption("ВХОД       ЗАЛ",p+Vector3(.0,-.543,.118),.076,0.,TRIM,8.,true)
	g.box(p+Vector3(0.,.96,-.059),Vector3(1.644,.322,.07),FASCIA)
	caption("ПИТАНИЕ   •   001",p+Vector3(.0,.951,-.014),.141,0.,IVORY,14.,true)
	item("board",Vector3(1.08,1.473,.572),Vector3.BACK*.197)
	solid(p+Vector3.DOWN*.421,Vector3(.993,1.976,.256))

func _platform() -> void:
	# Скамья, забытые вещи и таблица двух путей.
	var p:=Vector3(14.98,.518,4.432)
	for j in 6:
		wood.box(p+Vector3(0.,0.,(j-2.5)*.094),Vector3(3.43,.063,.089),CHEST.darkened(rng.randf_range(.04,.21)))
		wood.box(p+Vector3(.0,.22+.095*j,.243+.009*j),Vector3(3.43,.089,.064),CHEST.darkened(rng.randf_range(.03,.24)),Basis(Vector3.RIGHT,.095))
	for k in 4:
		var q:=p+Vector3((k-1.5)*1.045,0.,0.)
		for s in [-1,1]:
			g.rod(q+Vector3(.0,-.451,s*.236),q+Vector3(.0,.202,s*.222),.046,TEAL)
			g.box(q+Vector3(.0,-.45,s*.236),Vector3(.113,.054,.099),IRON)
		g.rod(q+Vector3(.0,-.1,.222),q+Vector3(.0,.741,.302),.052,TEAL)
		wood.box(q+Vector3(.0,.209,.0),Vector3(.08,.062,.61),WALNUT)
		g.box(q+Vector3(0.,-.071,0.),Vector3(.083,.103,.524),TEAL)
	solid(p,Vector3(3.385,.923,.634))
	for j in 2:
		var a:=p+Vector3(-1.111 if j==0 else .03,.263,-.015)
		var rot:=Basis(Vector3.UP,-.069+.114*j)
		wood.box(a,Vector3(.632,.432,.317),FASCIA if j else BEAM,rot)
		g.box(a,Vector3(.64,.448,.026),WALNUT,rot)
		for s in [-1,1]:
			g.box(a+rot.x*.202*s,Vector3(.04,.453,.325),BRASS if j==0 else CHEST,rot)
			g.box(a+rot*Vector3(.131*s,.196,-.07),Vector3(.069,.063,.064),GOLD,rot)
			g.box(a+rot*Vector3(.099*s,.249,.0),Vector3(.018,.074,.028),DARK,rot)
		g.box(a+Vector3.UP*.268,Vector3(.214,.031,.032),DARK,rot)
		g.box(a+rot*Vector3(-.091,.022,-.164),Vector3(.141,.08,.008),PAPER,rot*Basis(Vector3.BACK,.2))
	var tab:=Vector3(16.518,2.067,4.815)
	wood.box(tab,Vector3(2.712,1.338,.109),WALNUT)
	g.box(tab+Vector3.FORWARD*.053,Vector3(2.607,1.229,.042),OLIVE)
	g.box(tab+Vector3(.0,.405,-.081),Vector3(2.561,.337,.021),FASCIA)
	caption("ОТПРАВЛЕНИЕ",tab+Vector3(.0,.401,-.094),.177,PI,CHALK,10.)
	for row in 3:
		var a:=tab+Vector3(0.,.099-.271*row,-.089)
		g.box(a+Vector3(0.,-.117,.0),Vector3(2.44,.012,.006),GREY)
		caption(["07:40    ОЛЬХОВАЯ","12:20    ПОСЁЛОК","20:15    СЕВЕРНАЯ"][row],a+Vector3(.307,0.,-.015),.129,PI,CHALK,9.)
		caption("—  —",a+Vector3(-.911,.0,-.015),.144,PI,GOLD,9.)
	# Билеты в карманах. Вчерашние даты оставили на виду.
	for k in 4:
		var q:=Vector3(16.89+.125*k,1.369,4.842)
		for j in 4:g.box(q+Vector3(.0,.038*j,-.015*j),Vector3(.112,.127,.014),PAPER if j%2==0 else GOLD)
		wood.box(q+Vector3(.0,.007,-.077),Vector3(.124,.087,.042),WALNUT)
	var exit:=Vector3(12.725,2.887,.85)
	g.box(exit,Vector3(.057,.288,1.47),TEAL)
	caption("К  ПОЕЗДУ",exit+Vector3.RIGHT*.041,.156,PI*.5,TRIM,11.,true)

func _heat() -> void:
	var p:=Vector3(18.621,.737,1.505)
	var fire:=Color("#e47131")
	solid(p,Vector3(.968,1.46,1.087))
	g.box(p+Vector3.DOWN*.657,Vector3(1.381,.046,1.273),STONE)
	g.drum(p+Vector3.UP*1.578,.111,2.284,IRON,13)
	for s in [-1,1]:
		for t in [-1,1]:
			var q:=p+Vector3(.302*s,-.484,.297*t)
			g.tube(q-Vector3.UP*.162,q+Vector3.UP*.09,.065,.044,IRON,8)
	for i in 12:
		var y:float=(i-5)*.084
		if i<4 or i>8:
			for j in 3:
				wood.box(p+Vector3(0.,y,(j-1)*.321),Vector3(.833,.081,.318),OXIDE.darkened(rng.randf_range(.15,.43)))
		else:
			wood.box(p+Vector3(.2,y,.0),Vector3(.438,.081,.941),OXIDE.darkened(.24))
			for s in [-1,1]:
				wood.box(p+Vector3(-.2,y,s*.357),Vector3(.401,.081,.219),OXIDE.darkened(.35))
	g.box(p+Vector3(.0,.572,.0),Vector3(.906,.088,1.006),IRON)
	g.box(p+Vector3(-.398,.086,0.),Vector3(.098,.528,.603),DARK)
	g.box(p+Vector3(-.453,.086,.0),Vector3(.021,.349,.468),WALNUT)
	for j in 9:
		var a:=p+Vector3(-.47,-.047,.048*(j-4))
		light.ellipsoid(a+Vector3.UP*.044,Vector3(.016,rng.randf_range(.041,.107),.041),fire.lerp(LEMON,rng.randf()),8,4)
		g.box(a+Vector3(-.019,.107,.0),Vector3(.013,.351,.012),IRON)
	for s in [-1,1]:
		g.box(p+Vector3(-.481,.086+s*.179,.0),Vector3(.048,.038,.534),BRASS)
		g.box(p+Vector3(-.478,.086,.253*s),Vector3(.042,.386,.034),BRASS)
	for j in 5:g.drum(p+Vector3.UP*(.794+j*.549),.124,.045,BRASS,15)
	bulb(p+Vector3.LEFT*.573,.973,2.235,Color("#ff813b"),true)
	# Чайник на плите.
	var a:=p+Vector3(-.146,.741,.207)
	g.ellipsoid(a,Vector3(.172,.159,.171),TEAL,14,7)
	g.drum(a+Vector3.UP*.101,.109,.059,BRASS,12,.052)
	g.ellipsoid(a+Vector3.UP*.157,Vector3.ONE*.036,IRON,10,5)
	g.tube(a+Vector3(.001,.014,.101),a+Vector3(-.05,.158,.281),.059,.024,TEAL,12)
	for k in 11:
		var t:=PI*k/11.
		var e:=t+PI/11.
		var b:=a+Vector3(0.,.26*sin(t),.155*cos(t))
		g.tube(b,a+Vector3(0.,.26*sin(e),.155*cos(e)),.017,.017,IRON,7)
	# Дровница с неповторяющимися торцами.
	var rack:=Vector3(19.329,.41,3.407)
	solid(rack,Vector3(.762,.863,1.317))
	for s in [-1,1]:
		g.box(rack+Vector3(.0,.0,.602*s),Vector3(.726,.758,.06),IRON)
	for k in 6:
		for j in 4:
			var q:=rack+Vector3(0.,-.25+.17*j,(k-2.5)*.188)
			var r:=rng.randf_range(.071,.109)
			var end:=q+Vector3.LEFT*rng.randf_range(.367,.426)
			wood.tube(q+Vector3.RIGHT*.288,end,r,r*.973,WALNUT,9)
			wood.tube(end,end+Vector3.LEFT*.006,r*.83,r*.82,CHEST,9)
			wood.tube(end+Vector3.LEFT*.006,end+Vector3.LEFT*.01,r*.48,r*.45,BRASS,9)

func _drawers() -> void:
	var origin:=Vector3(13.487,1.388,-4.315)
	var p:=Vector3.ZERO
	wood.place(origin,PI*.5)
	g.place(origin,PI*.5)
	wood.box(p,Vector3(.644,2.612,1.222),WALNUT)
	solid(origin,Vector3(.686,2.703,1.243),Basis(Vector3.UP,PI*.5))
	for row in 8:
		for k in 3:
			var q:=p+Vector3(-.351,(row-3.5)*.309,(k-1)*.379)
			wood.box(q,Vector3(.061,.281,.354),CHEST.darkened(rng.randf_range(.05,.46)))
			g.box(q+Vector3.LEFT*.042,Vector3(.016,.099,.156),BRASS)
			g.box(q+Vector3.LEFT*.05,Vector3(.018,.069,.118),PAPER)
			g.box(q+Vector3(-.071,-.059,.0),Vector3(.028,.023,.163),IRON)
	g.place()
	wood.place()
	# Тетради и светлая полоса пустой полки под будущую почту.
	var wh:=Vector3(17.814,.765,-4.31)
	solid(wh,Vector3(2.774,.889,.621))
	wood.box(wh-Vector3.UP*.28,Vector3(2.704,.889,.621),BEAM)
	wood.box(wh+Vector3.UP*.189,Vector3(2.816,.093,.704),CHEST)
	for k in 4:
		var u:=wh+Vector3(-.98+k*.641,.24,.0)
		var total:=rng.randi_range(1,6)
		for j in total:
			var q:=u+Vector3(0.,.043+.064*j,0.)
			var rot:=Basis(Vector3.UP,rng.randf_range(-.044,.092))
			wood.box(q,Vector3(.411,.062,.36),[WALL,MOSS,TEAL,WALNUT][(k+j)%4],rot)
			g.box(q+rot*Vector3(0.,0.,.178),Vector3(.311,.042,.016),TRIM,rot)
	# Связка папок, часы смены и два пустых крючка.
	for s in [-1,1]:
		var x:=Vector3(16.224+.124*s,1.545,-4.614)
		g.box(x,Vector3(.183,.226,.083),BEAM)
		g.tube(x,x+Vector3.BACK*.154,.017,.021,BRASS)
		g.drum(x+Vector3.BACK*.154,.029,.094,BRASS,9)
		if s<0:g.box(x+Vector3(.0,-.126,.1),Vector3(.141,.146,.016),IVORY)

func _vice() -> void:
	# Фрезы слева, место катушки и тиски в центре, привод справа.
	var p:=Vector3(17.476,.534,-13.037)
	wood.box(p+Vector3.UP*.428,Vector3(4.366,.122,.928),WALNUT)
	solid(p,Vector3(4.369,1.028,.944))
	for s in [-1,1]:
		for t in [-1,1]:
			var a:=p+Vector3(s*2.091,-.04,.337*t)
			g.box(a,Vector3(.105,.901,.105),TEAL)
			g.box(a-Vector3.UP*.39,Vector3(.193,.099,.179),RUBBER)
		g.box(p+Vector3(0.,.394,s*.452),Vector3(4.33,.092,.057),IRON)
	for k in 4:
		wood.box(p+Vector3(.0,.487,(k-1.5)*.222),Vector3(4.338,.065,.218),CHEST.darkened(.28+rng.randf_range(.0,.15)))
	g.box(p+Vector3(.0,.523,.0),Vector3(2.37,.021,.87),IRON)
	for col in range(5):
		for n in 3:
			var a:=p+Vector3((col-2)*.793,(n-1)*.239-.027,.294)
			g.box(a,Vector3(.748,.231,.291),MOSS if col%2 else TEAL)
			g.box(a+Vector3.BACK*.157,Vector3(.326,.064,.043),IRON)
			g.box(a+Vector3(.0,.026,.188),Vector3(.242,.018,.036),BRASS)
	var c:=p+Vector3(.425,.593,.156)
	g.drum(c,.179,.136,OLIVE,12)
	g.box(c+Vector3.UP*.121,Vector3(.458,.174,.179),TEAL)
	g.tube(c+Vector3(-.236,.138,.0),c+Vector3(.339,.138,.0),.044,.044,GREY,10)
	for s in [-1,1]:
		var q:=c+Vector3(.104*s,.215,0.)
		g.box(q,Vector3(.074,.236,.241),TEAL)
		g.box(q+Vector3.UP*.116,Vector3(.093,.049,.248),GREY)
	var shaft:=c+Vector3(.311,.151,.0)
	for h in [-1,1]:
		var tip:=shaft+Vector3(0.,.195*h,-.05*h)
		g.tube(shaft,tip,.012,.012,IRON,9)
		g.ellipsoid(tip,Vector3.ONE*.024,GREY)
	var base:=Course.Plan.BENCH+Vector3(-.081,-.074,.042)
	g.box(base,Vector3(.569,.066,.327),WALNUT)
	var winding:=G.new()
	for side in [-1,1]:
		var z:=base+Vector3(side*.181,.148,.0)
		g.box(z,Vector3(.062,.239,.179),IRON)
		g.drum(z+Vector3.UP*.112,.027,.097,BRASS,8)
		winding.tube(z,z+Vector3.RIGHT*.031*side,.112,.112,DARK,22)
	for j in 23:
		var q:=base+Vector3((j-11)*.014,.158,.0)
		winding.tube(q-Vector3.RIGHT*.007,q+Vector3.RIGHT*.007,.095,.094,COPPER if j%2==0 else BRASS,17)
	coil=winding.node(shell,surface("iron"))
	g.box(p+Vector3(-.05,.226,.487),Vector3(1.476,.205,.03),FASCIA)
	label=caption("РЕЛЕ    •    24 В",p+Vector3(-.05,.221,.507),.109,0.,IVORY,8.,true)
	use(shell,"bench",Course.Plan.BENCH+Vector3(.039,.021,.109),Vector3(1.977,.651,.802))
	_mug(p+Vector3(-1.87,.523,.104),TEAL)

func _shelf() -> void:
	var p:=Vector3(17.421,1.982,-13.471)
	wood.box(p,Vector3(4.128,1.454,.132),BEAM)
	for k in 20:
		var q:=p+Vector3((k-9.5)*.198,.0,.057)
		wood.box(q,Vector3(.191,1.349,.056),CHEST.darkened(rng.randf_range(.06,.27)))
		for j in 8:g.box(q+Vector3(.0,(j-3.5)*.161,.031),Vector3(.017,.017,.007),WALNUT)
	for k in 6:
		var start:=p+Vector3(-1.782+.166*k,.397,.129)
		var end:=start+Vector3(.03,-.302-.074*k,.0)
		g.rod(start,end,.039+.006*k,GREY,.022)
		g.tube(start,start+Vector3.BACK*.031,.059,.059,GREY)
		g.tube(start+Vector3.BACK*.031,start+Vector3.BACK*.034,.04,.04,WALNUT)
		g.tube(start+Vector3.UP*.021-Vector3.BACK*.051,start+Vector3.UP*.021+Vector3.BACK*.057,.011,.011,DARK)
		for s in [-1,1]:
			var q:=end+Vector3(s*(.031+k*.003),-.018,0.)
			g.rod(end,q,.029,GREY,.024)
			g.rod(q,q+Vector3(s*.009,-.062,.0),.029,GREY,.024)
	for k in 6:
		var start:=p+Vector3(.539+.187*k,.459,.164)
		var tip:=start+Vector3(.0,-.478+(k%3)*.039,0.)
		wood.tube(start,tip,.01,.024,CHEST,9)
		g.tube(start+Vector3(-.083,.0,.0),start+Vector3(.112,.0,.0),.052,.042,IRON,6)
		g.box(start+Vector3(.0,-.112,-.05),Vector3(.117,.042,.118),BRASS)
		g.tube(tip+Vector3.UP*.131,tip,.024,.021,OXIDE if k%2 else MOSS)
	var wiring:=p+Vector3(-.217,.1,.111)
	g.box(wiring,Vector3(.888,.69,.012),TRIM)
	caption("СХЕМА    МС–24",wiring+Vector3(0.,.229,.016),.081,0.,OXIDE,7.)
	for s in [-1,1]:
		for t in [-1,1]:
			var q:=wiring+Vector3(.224*s,.102*t-.049,.018)
			g.ellipsoid(q,Vector3(.021,.021,.009),FASCIA)
		g.box(wiring+Vector3(.223*s,-.049,.016),Vector3(.009,.226,.007),IRON)
		g.box(wiring+Vector3(.0,-.049+s*.102,.019),Vector3(.433,.009,.006),IRON)
		g.box(wiring+Vector3(.0,-.049+s*.102,.022),Vector3(.11,.057,.006),TEAL)
	var q:=Vector3(19.742,1.279,-11.728)
	wood.box(q,Vector3(.625,2.411,1.643),BEAM)
	solid(q,Vector3(.668,2.45,1.696))
	for j in 4:
		for i in 3:
			var a:=q+Vector3(-.296,(j-1.5)*.57,(i-1)*.517)
			wood.box(a,Vector3(.095,.523,.49),TEAL if j<2 else MOSS)
			g.box(a+Vector3.LEFT*.06,Vector3(.025,.092,.183),BRASS)
			g.box(a+Vector3.LEFT*.075,Vector3(.014,.061,.142),PAPER)
			g.rod(a+Vector3(-.092,-.069,-.119),a+Vector3(-.092,-.069,.119),.031,DARK)
	# На южной стене остаются личные вещи механика.
	var rack:=Vector3(15.743,.757,-8.023)
	wood.box(rack-Vector3.UP*.313,Vector3(1.944,.791,.565),BEAM)
	wood.box(rack+Vector3.UP*.115,Vector3(2.08,.099,.612),CHEST)
	solid(rack-Vector3.UP*.212,Vector3(1.943,1.001,.626))
	_mug(rack+Vector3(.625,.17,-.014),TRIM)
	for k in 5:
		var a:=rack+Vector3(-.696+.223*k,.201,.0)
		g.drum(a+Vector3.UP*.132,.099,.29,[OLIVE,BRASS,TEAL][k%3],14)
		g.drum(a+Vector3.UP*.28,.103,.023,GREY,14)
		g.drum(a+Vector3.UP*.172,.101,.078,TRIM,14)
	caption("ПРОВЕРЬ ЗАЖИМ",Vector3(15.484,1.941,-7.722),.161,PI,WALNUT,10.)

func _drill() -> void:
	# Вал точильного станка правее тисков. Полосы на диске позволяют
	# увидеть вращение в обычном ракурсе от двери.
	var p:=Vector3(18.918,1.429,-13.018)
	g.box(p+Vector3.DOWN*.299,Vector3(.61,.092,.43),TEAL)
	g.drum(p+Vector3.DOWN*.212,.166,.149,IRON)
	g.tube(p+Vector3.LEFT*.207,p+Vector3.RIGHT*.213,.159,.156,TEAL,16)
	for k in 8:
		var a:=p+Vector3.RIGHT*(k-3.5)*.038
		g.tube(a-Vector3.RIGHT*.009,a+Vector3.RIGHT*.009,.179,.179,OLIVE,16)
	g.tube(p+Vector3.LEFT*.422,p+Vector3.RIGHT*.401,.041,.041,BRASS,12)
	var disk:=G.new()
	for side in [-1,1]:
		var a:=Vector3(side*.333,.0,.0)
		disk.tube(a-Vector3.RIGHT*.046,a+Vector3.RIGHT*.046,.187,.187,STONE,24)
		disk.tube(a-Vector3.RIGHT*.052,a+Vector3.RIGHT*.052,.071,.071,BRASS,16)
		for j in 3:
			var b:=Basis(Vector3.RIGHT,TAU*j/3.)
			disk.box(a+b*Vector3(0.,.123,.0),Vector3(.093,.099,.028),TEAL,b)
		g.box(p+a+Vector3(.0,-.127,.211),Vector3(.147,.028,.147),GREY)
		g.rod(p+a+Vector3(.0,-.127,.203),p+Vector3(0.,-.288,.154),.037,IRON)
	spinner=G.instance(shell,disk.finish(surface("iron")),p)
	machine_light=bulb(p+Vector3(-.68,.754,.182),1.28,3.257,Color("#ffdd9e"))
	var lamp:=p+Vector3(.0,.631,.11)
	g.drum(lamp,.198,.117,TEAL,14,.075)
	g.tube(lamp,lamp+Vector3(.0,.187,-.444),.022,.022,IRON)
	indicator=G.instance(shell,_diode(LEMON),lamp-Vector3.UP*.067,false)
	var shine:=G.new()
	shine.drum(Vector3.ZERO,.164,.038,GLINT,14)
	active_mesh(shine).position=lamp-Vector3.UP*.077

func tick(dt:float,local,dark:float) -> void:
	var s:Dictionary=local.state
	var active:bool=local.fixed()
	var time:float=local.run.d.elapsed
	if in_shop:
		ready=move_toward(ready,1. if active else 0.,dt*.84)
		indicator.visible=ready>.682
		spinner.rotation.x=fposmod(spinner.rotation.x+dt*ready*9.728,TAU)
		coil.visible=s.coil
	else:
		var radio_flash:float=time-s.ring
		var on:=radio_flash>=0. and radio_flash<3.12
		sound_from.visible=on and sin(time*19.)>-.33
		dial.position.z=Course.NODES.radio.z+.207+(.057*sin(time*12.1) if on else 0.)
		wire=move_toward(wire,1. if local.lit() else 0.,dt*1.871)
		switch=move_toward(switch,1. if s.grid else 0.,dt*3.926)
		power_arm.rotation.x=lerpf(2.845,.271,smoothstep(0.,1.,switch))
		meter.rotation.z=lerpf(.922,-.789,wire)
		input_led.visible=wire>.349
		signal_led.visible=switch>.52
		order.visible=s.signed
		ready=switch
	if absf(old_machine-ready)>.012 or absf(last_day-dark)>.031:
		power(ready,dark)
		if in_shop:label.text="ПРАВКА КРОМКИ" if active else "РЕЛЕ    •    24 В"
		old_machine=ready
		last_day=dark

