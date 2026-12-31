extends "res://works/foundry/drawing.gd"
## Независимые навесные узлы. Колбы и насос имеют собственные крепления,
## поэтому каждую покупку можно установить даже на самодельных салазках.
const INLET := Vector3(.551,.0,-.846)
const HOSE := Color("#d94127")
const ICEBLUE := Color("#64d7e7")

func construct(index:int) -> ArrayMesh:
	match index:
		1,2,3,4: _filter(index)
		5: _crystal()
		6: _pump()
	return mesh()

func _filter(count:int):
	# Две латунные гребёнки соединяют колбы с отстойником.
	var half:=.126+.106*(count-1)
	var top:=.685 if count==1 else .741
	var center:=INLET
	for s in [-1.,1.]:
		var p:=center+Vector3(s*half,.0,.0)
		var upper:=top if s<0. else .369
		var base:=p+Vector3(.0,.285,.052)
		strap(base,.052,.0,.046,NAVY)
		pipe(base,base+Vector3.UP*(upper-.288),.026,COP)
		elbow(base+Vector3.UP*.062,Vector3.UP,.022)
		pipe(base+Vector3.UP*(upper-.288),p+Vector3.UP*upper,.023,BRASS)
		elbow(p+Vector3.UP*upper,Vector3.RIGHT,.025)
		pipe(p+Vector3(.0,.33,.041),p+Vector3(.0,top-.026,.041),.014,IRON,.0,.55,7)
		pipe(p+Vector3(.0,top,.041),p+Vector3.UP*top,.017,IRON,.0,.55,7)
	for h in [.369,top]:
		var q:Vector3=center+Vector3.UP*h
		pipe(q-Vector3.RIGHT*half,q+Vector3.RIGHT*half,.027,COP,.005,.72,12)
		for j in count:
			var p:=q+Vector3(.212*(j-(count-1)*.5),.0,.0)
			strap(p,.067,.0,.064,NAVY)
			strap(p,.085,(-.031 if h>.5 else .031),.041,BRASS if j%2==0 else TIN)
	for j in count:
		var x:=.212*(j-(count-1)*.5)
		var p:=center+Vector3.RIGHT*x
		var low:=.407
		var high:=top-.039
		var hue:Color=[CYAN,WARM,Color("#6af8a9"),Color("#7fa8f8")][j]
		var first:=_v.size()
		paint(hue,.18,.09,FILTER)
		loft(p,[[low,.061,.061],[low+.026,.077,.077],[high-.026,.077,.077],[high,.061,.061]],18)
		for i in range(first,_v.size()):
			_d[i].y=clampf((_v[i].y-low)/(high-low),.0,1.)
		for s in [-1.,1.]:
			var q:=p+Vector3(s*.078,.0,.0)
			pipe(q+Vector3.UP*(low-.019),q+Vector3.UP*(high+.019),.007,TIN,.0,.71,6)
		paint(PEARL,.34,.11,0,.39)
		rod(p+Vector3(-.052,low+.046,-.057),p+Vector3(-.052,high-.029,-.057),.004,.003,.0,6)
		# Уплотнители и стравливающие клапаны. Каждая колба имеет свой
		# цвет и число насечек на головке.
		strap(p,.043,top+.035,.016,IRON)
		strap(p,.032,top+.054,.025,RED)
		for k in j+1:
			var point:=p+Vector3((k-j*.5)*.021,top-.03,-.084)
			block(point,Vector3(.011,.026,.008),IRON,.001)
	if count>=3:
		var c:=INLET+Vector3(.0,.306,-.076)
		block(c,Vector3(.515,.065,.037),NAVY,.009)
		words("ФИЛЬТР",c+Vector3.FORWARD*.023,.227,CREAM,FRONT,.35)
		for s in [-1.,1.]:
			var p:=c+Vector3(s*.211,.0,.0)
			rivet(p+Vector3.FORWARD*.018,Vector3.FORWARD,.011,BRASS)
			beam(p,p+Vector3(.0,.071,.074),Vector2(.016,.029),IRON,.002)
	if count==4:
		var p:=Vector3(.165,.486,-.879)
		pipe(p,p+Vector3.BACK*.104,.026,BRASS)
		dial(p,FRONT,.056,-.46)

func _crystal():
	var p:=Vector3(1.061,.0,-.752)
	# Пружинная защёлка, медная спираль вокруг кристаллического стержня
	# и маленький отвод к коллектору под настилом.
	strap(p,.092,.296,.063,IRON)
	pipe(p+Vector3.UP*.307,p+Vector3.UP*.875,.046,TIN)
	for h in [.361,.696,.852]:
		elbow(p+Vector3.UP*h,Vector3.UP,.046,BRASS)
	rope([p+Vector3.UP*.794,p+Vector3(.0,.739,.064),
		p+Vector3(.0,.685,.186),p+Vector3(-.064,.286,.249)],.019,COP,8)
	strap(p,.113,.877,.052,NAVY)
	strap(p,.105,.904,.022,BRASS)
	paint(Color("#8964ef"),.215,.17,GLASS)
	loft(p,[[.903,.031,.031],[.959,.081,.081],[1.127,.074,.074],[1.208,.013,.013]],6)
	paint(CYAN,.186,.08,GLASS)
	loft(p,[[.935,.092,.092],[.959,.094,.094],[.99,.081,.081]],6)
	for i in 3:
		var a:=TAU*i/3.+.54
		var q:=p+Vector3(cos(a)*.1,.0,sin(a)*.1)
		pipe(q+Vector3.UP*.89,q+Vector3.UP*1.217,.007,TIN,.0,.65,6)
		pipe(q+Vector3.UP*1.217,p+Vector3.UP*1.239,.011,BRASS,.0,.63,7)
	strap(p,.046,1.235,.035,NAVY)
	lamp(p+Vector3.UP*1.26,CEILING,.023,Color("#b686ef"),GLASS,.8)

func _pump():
	# Отдельный привод у заднего борта. От рукояти шланг проходит
	# над катушкой через крюк и возвращается к водосборнику.
	var panel:=Vector3(-.479,.181,-.933)
	frame_box(panel,Vector3(.644,.124,.036),GREEN,.012,FRONT,TIN)
	words("ВОДОВОЗ",panel+Vector3(.054,.0,-.024),.363,PEARL,FRONT,.483)
	for s in [-1.,1.]: rivet(panel+Vector3(s*.296,.0,-.022),Vector3.FORWARD,.011,BRASS)
	for j in 3:
		var p:=panel+Vector3(-.163-.043*j,.0,-.027)
		paint(CYAN,.31,.16,ARROW,j/3.)
		for s in [-1.,1.]:
			rod(p,p+Vector3(.023,s*.025,.0),.007,-1.,.0,6)
	var feet:=Vector3(-.583,.32,.619)
	block(feet,Vector3(.915,.098,.509),NAVY,.021)
	block(feet+Vector3.UP*.044,Vector3(.913,.042,.493),SAFETY,.011)
	for x in [-.971,-.279]:
		rivet(Vector3(x,.395,.793),Vector3.UP,.021,ALLOY)
	var center:=Vector3(-.597,.541,.653)
	block(center,Vector3(.796,.331,.369),TEAL,.048)
	block(center+Vector3.BACK*.169,Vector3(.661,.211,.047),GREEN,.017)
	words("ВОДОВОЗ",center+Vector3(.045,.018,.197),.437,CREAM,Basis.IDENTITY,.34)
	drop(center+Vector3(-.241,.025,.201),.066,Basis.IDENTITY,CYAN)
	for s in [-1.,1.]:
		var p:=center+Vector3(.339*s,.0,.0)
		block(p,Vector3(.087,.356,.395),IRON,.016,Basis.IDENTITY,.61)
		pipe(p+Vector3.BACK*.2,p+Vector3.BACK*.218,.029,TIN)
	_flywheel()
	var valve:=Vector3(-.269,.0,.594)
	strap(valve,.069,.695,.058,IRON)
	strap(valve,.054,.775,.152,BRASS)
	var first:=_v.size()
	strap(valve,.033,.914,.307,TIN)
	strap(valve,.061,.941,.054,RED)
	mark(first,PUMP)
	strap(valve,.075,1.077,.129,NAVY)
	strap(valve,.078,1.129,.041,BRASS)
	pipe(valve+Vector3.UP*1.103,Vector3(-.522,1.103,.776),.031,COP)
	rope([valve+Vector3.UP*.733,Vector3(-.151,.733,.569),
		Vector3(-.064,.663,.529),Vector3(-.014,.343,.509)],.031,BRONZE,9)
	strap(Vector3(-.014,.0,.509),.052,.314,.087,IRON)
	var spool:=Vector3(-.506,1.207,.835)
	pipe(spool+Vector3.FORWARD*.225,spool+Vector3.BACK*.064,.106,NAVY,.013,.61,18)
	pipe(spool+Vector3.FORWARD*.053,spool+Vector3.FORWARD*.026,.293,NAVY,.009,.54,25)
	for s in [-1.,1.]:
		var top:=spool+Vector3(s*.124,.0,-.082)
		beam(top,top+Vector3(.0,-.553,-.022),Vector2(.062,.066),IRON)
	var cord:=[spool+Vector3(.0,-.055,-.091)]
	for i in 90:
		var theta:=TAU*i/32.+2.414
		var r:=.116+.0692*i/32.
		cord.append(spool+Vector3(cos(theta)*r,sin(theta)*r,.01))
	for i in 12:
		var t:=1.016-.16*i
		var r:=.323+i*.0061
		cord.append(spool+Vector3(cos(t)*r,sin(t)*r,.015))
	cord.append(spool+Vector3(.219,-.386,.014))
	cord.append(spool+Vector3(.201,-.49,-.007))
	cord.append(spool+Vector3(.196,-.533,-.049))
	rope(cord,.034,HOSE,9,.137,1)
	for i in 4:
		var d:=Vector3(cos(i*PI*.5+.802),sin(i*PI*.5+.802),.0)
		var q:=spool+Vector3.BACK*.056
		beam(q,q+d*.289,Vector2(.047,.046),NAVY)
		rivet(q+d*.244+Vector3.BACK*.025,Vector3.BACK,.013,TIN)
	ring(spool+Vector3.BACK*.06,Vector3.BACK,.291,.022,IRON,30)
	pipe(spool+Vector3.BACK*.054,spool+Vector3.BACK*.085,.084,BRASS)
	rivet(spool+Vector3.BACK*.087,Vector3.BACK,.042,IRON)
	var hose:=[spool+Vector3(-.136,.129,-.086),Vector3(-.803,1.537,.761),
		Vector3(-1.061,1.491,.769),Vector3(-1.138,1.146,.739),
		Vector3(-1.145,.953,.542),Vector3(-1.146,.981,.29),
		Vector3(-1.143,1.182,.203)]
	rope(hose,.038,HOSE,10,.093,5)
	for i in [3,5]: elbow(hose[i],(hose[i+1]-hose[i-1]).normalized(),.034,TIN)
	_nozzle()

func _flywheel():
	var c:=Vector3(-1.087,.54,.677)
	pipe(c+Vector3.RIGHT*.147,c,.054,TIN)
	pipe(c+Vector3.RIGHT*.062,c+Vector3.RIGHT*.055,.191,GREEN)
	var start:=_v.size()
	ring(c,Vector3.LEFT,.181,.036,ENAMEL,26)
	for j in 6:
		var b:=LEFT*Basis(Vector3.BACK,TAU*j/6.)
		paint(TIN if j==0 else NAVY,.43,.475,4)
		box(c+b.x*.091,Vector3(.171,.034,.049),.006,b,1)
		rivet(c+b.x*.174+Vector3.LEFT*.032,Vector3.LEFT,.013,TIN)
	pipe(c+Vector3.RIGHT*.016,c+Vector3.LEFT*.059,.061,BRASS)
	rivet(c+Vector3.LEFT*.058,Vector3.LEFT,.033,IRON)
	mark(start,BEAM)
	ring(c+Vector3.LEFT*.057,Vector3.LEFT,.228,.013,IRON,21)
	for s in [-1.,1.]:
		var q:=c+Vector3(.0,.0,s*.197)
		beam(q+Vector3.LEFT*.057-Vector3.UP*.108,q+Vector3.RIGHT*.134-Vector3.UP*.108,Vector2(.023,.026),NAVY,.004)

func _nozzle():
	var p:=Vector3(-1.141,.0,.202)
	strap(p,.05,1.196,.057,BRASS)
	strap(p,.045,1.31,.191,SAFETY)
	strap(p,.052,1.429,.043,IRON)
	rope([p+Vector3.UP*1.445,p+Vector3(.0,1.54,.0),
		p+Vector3(.0,1.616,-.046),p+Vector3(.0,1.657,-.159)],.022,TIN,10)
	pipe(p+Vector3(.0,1.644,-.151),p+Vector3(.0,1.655,-.204),.029,BRASS)
	rope([p+Vector3.UP*1.245,p+Vector3(.0,1.229,-.11),
		p+Vector3(.0,1.401,-.112),p+Vector3.UP*1.41],.012,NAVY,7,.35,3)
	pipe(p+Vector3(.0,1.263,-.064),p+Vector3(.0,1.39,-.086),.008,IRON,.0,.63,6)
	rope([p+Vector3.UP*1.267,Vector3(-1.142,1.31,.545),
		Vector3(-1.094,1.272,.72),Vector3(-.84,.694,.741)],.019,NAVY,7,.41,2)
