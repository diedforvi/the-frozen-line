extends "res://train/tools/tech/forms.gd"

func shard(c:Vector3,r:float,h:float,orientation:=I,purple:=false):
	var palette := [0xa7c7ff,0xb28fff,0x765ad7,0x77dedf,0x998fff,0x76a6fd] if purple else [0xbbefff,0x75dfef,0x5796e0,0x9fe5fe,0x429bd4,0x65c9f8]
	var peak := c + orientation*Vector3(-r*.219,h,r*.063)
	var foot := c - orientation.y*h*.237
	for j in 6:
		var theta := j*PI/3.0
		var d := orientation*X.rotated(Y,theta)
		var d1 := orientation*X.rotated(Y,theta+PI/3.0)
		var a := c + d*r + orientation.y*h*(.56 if j%2 else .72)
		var b := c + d1*r + orientation.y*h*(.72 if j%2 else .56)
		var e := foot+d*r*.69
		var f := foot+d1*r*.69
		tri(a,b,peak,((d+d1)*.517+orientation.y*.832).normalized(),0xe8fcff if j%2 else 0xbbf0ff)
		tri(a,e,f,(d+d1*.59).normalized(),palette[j])
		tri(a,f,b,(d*.77+d1).normalized(),palette[(j+1)%6])

func melt():
	pose(-29,19,-2)
	# Трубчатая секция, тёплые рёбра и кран с маховиком.
	soft(Vector3(-.084,-.581,0),Vector3(1.462,.191,.97),SLATE,.051)
	for i in 5:
		var y := .462-.207*i
		soft(Vector3(-.062,y,0),Vector3(1.163,.111,.813),0xb4371c,.046)
		soft(Vector3(-.057,y-.019,.181),Vector3(1.205,.078,.565),GLOW_T,.031)
	for j in 2:
		var x := -.419+j*.551
		hose([Vector3(x-.171,-.581,.43),Vector3(x-.171,.528,.43),Vector3(x-.124,.637,.385),
			Vector3(x,.679,.332),Vector3(x+.124,.636,.385),Vector3(x+.171,.536,.43),Vector3(x+.171,-.581,.43)],.067,CU,16)
		for s: float in [-1,1]:
			drum(Vector3(x+.172*s,-.443,.433),Y,.094,.13,SUN,.018,16)
	for s: float in [-1,1]:
		var x := -.064+s*.627
		soft(Vector3(x,-.018,-.115),Vector3(.229,1.077,.735),IRON,.071)
		soft(Vector3(x,.54,-.093),Vector3(.294,.179,.86),STEEL2,.049)
		soft(Vector3(x,-.498,-.107),Vector3(.283,.177,.855),STEEL2,.043)
		for i in 4:
			box(Vector3(x,-.319+i*.209,.251),Vector3(.189,.083,.061),DARK,.012)
	var valve := Vector3(.576,.338,.521)
	drum(valve-Z*.295,Z,.122,.549,SUN)
	arc(valve,Z,.349,.067,VERMILION)
	for j in 5:
		rod(valve,valve+X.rotated(Z,TAU*j/5.)*.337,.046,CHERRY)
	drum(valve,Z,.118,.165,VERMILION,.024)
	bolt(valve+Z*.088,Z,.066,HONEY)
	for x: float in [-.704,.542]:
		drum(Vector3(x,.638,-.229),Y,.124,.244,CU)
		drum(Vector3(x,.761,-.229),Y,.151,.093,SUN)
		drum(Vector3(x,.807,-.229),Y,.101,.01,DARK,.0)

func tank():
	pose(-28,22)
	# Бункер со скошенными стенками и разновеликими глыбами.
	var tilt := .186
	for s: float in [-1,1]:
		soft(Vector3(0,.044,.48*s),Vector3(1.183,.968,.163),MARINE,.063,Basis(X,tilt*s))
		soft(Vector3(.633*s,.052,0),Vector3(.154,.958,.885),LAGOON,.065,Basis(Z,-tilt*s))
		for q:float in [-1,1]:
			soft(Vector3(.64*s,.057,.469*q),Vector3(.234,1.026,.251),SLATE,.035,Basis(Z,-tilt*s)*Basis(X,tilt*q))
			soft(Vector3(.467*s,-.533,.36*q),Vector3(.177,.306,.214),IRON,.026)
		soft(Vector3(.684*s,.023,.226),Vector3(.097,.954,.132),STEEL2,.018,Basis(Z,-tilt*s))
	soft(Vector3(0,-.418,0),Vector3(1.281,.199,.991),SLATE,.059)
	soft(Vector3(0,-.57,.026),Vector3(.794,.191,.754),ORANGE,.036)
	for s: float in [-1,1]:
		soft(Vector3(.748*s,.566,0),Vector3(.168,.155,1.336),HONEY,.048)
		soft(Vector3(0,.566,.573*s),Vector3(1.607,.158,.172),SUN,.043)
		bolt(Vector3(.696*s,.554,.662),Z,.042)
	var sign_b := Basis(X,tilt)
	var p := Vector3(0,.036,.574)
	soft(p,Vector3(.749,.646,.082),DARK,.037,sign_b)
	mark(p+sign_b.z*.054,"ice",.277,FROST,sign_b)
	for s: float in [-1,1]:
		soft(Vector3(s*.503,.048,.563),Vector3(.076,.803,.081),STEEL2,.023,sign_b)
		bolt(Vector3(.492*s,-.228,.561),Z,.037)
		bolt(Vector3(.492*s,.33,.673),Z,.037)
	soft(Vector3(0,.237,0),Vector3(1.236,.497,.902),SKY,.07)
	shard(Vector3(-.305,.387,-.176),.296,.671,Basis(Z,.371))
	shard(Vector3(.267,.354,-.178),.331,.576,Basis(Z,-.181))
	shard(Vector3(.344,.434,.227),.271,.404,Basis(Z,-.466))
	shard(Vector3(-.244,.368,.173),.339,.488,Basis(Z,-.1))
	shard(Vector3(.019,.449,.272),.242,.421,Basis(Z,.177)*Basis(Y,-.935))

func water_filter():
	pose(-24,17,6)
	# Два сменных патрона на общей магистрали.
	soft(Vector3(0,.513,0),Vector3(1.413,.242,.639),STEEL2,.091)
	soft(Vector3(0,.526,0),Vector3(1.489,.131,.677),NICKEL,.043)
	for s: float in [-1,1]:
		var p := X*.347*s
		drum(p-Y*.091,Y,.266,1.037,0x168dd5 if s<0 else ALMOND,.094)
		for j in 9:
			var a := (j-4)*.43
			drum(p + Vector3(.261*sin(a),-.111,.261*cos(a)),Y,.019,.744,SKY if s<0 else 0xe9a947,.008,8)
		for y: float in [-.582,.37]:
			drum(p+Y*y,Y,.306,.137,MARINE if s<0 else CU,.029)
			drum(p+Y*(y+.047),Y,.311,.078,LAGOON if s<0 else HONEY,.03)
		drum(p+Y*.666,Y,.197,.173,SUN,.027)
		drum(p+Y*.783,Y,.144,.146,BRASS,.021)
		drum(Vector3(.774*s,.51,0),X,.164,.25,SUN,.038)
		cyl(Vector3(.899*s,.51,0),X,.103,.015,DARK,12)
	var droplet := Vector3(0,-.195,.402)
	mark(droplet,"drop",.493,MARINE)
	mark(droplet+Z*.021,"drop",.438,GLOW_A)
	orb(droplet+Vector3(-.126,-.094,.036),Vector3(.062,.127,.027),BRIGHT,Basis(Z,-.229),12)

func auto():
	pose(26,16,-3)
	# Водовоз на трёх осях.
	soft(Vector3(.028,-.221,0),Vector3(2.261,.219,.87),SLATE,.051)
	soft(Vector3(-.752,.0,0),Vector3(.772,.386,.942),VERMILION,.075)
	soft(Vector3(-.739,.322,0),Vector3(.732,.499,.934),CHERRY,.085)
	soft(Vector3(-.997,.361,0),Vector3(.348,.351,.816),MARINE,.079)
	soft(Vector3(-.785,.361,0),Vector3(.462,.277,.967),FROST,.041)
	soft(Vector3(-.752,.585,0),Vector3(.777,.131,.983),ORANGE,.055)
	soft(Vector3(-1.074,.039,0),Vector3(.306,.336,1.007),ORANGE,.069)
	box(Vector3(-1.223,-.027,0),Vector3(.041,.177,.68),SLATE,.019)
	box(Vector3(-1.238,-.172,0),Vector3(.101,.119,1.028),STEEL2,.024)
	for s: float in [-1,1]:
		drum(Vector3(-1.224,.035,.382*s),X,.081,.069,GLOW_B,.014,16)
		soft(Vector3(.271,-.155,s*.461),Vector3(1.587,.103,.116),HONEY,.026)
		soft(Vector3(-.679,.041,s*.472),Vector3(.131,.048,.033),DARK,.014)
	var barrel := Vector3(.371,.236,0)
	drum(barrel,X,.429,1.423,LAGOON,.144,32)
	drum(barrel+Y*.426,Y,.264,.098,STEEL2,.022)
	drum(barrel+Y*.509,Y,.22,.115,MARINE,.037)
	for s: float in [-1,1]:
		drum(barrel+X*.413*s,X,.441,.093,NICKEL,.014)
	for x: float in [-.788,.139,.773]:
		for s: float in [-1,1]:
			var p := Vector3(x,-.367,.418*s)
			drum(p,Z,.269,.251,DARK,.045,20)
			drum(p+Z*.117*s,Z,.171,.058,STEEL2,.019,16)
			drum(p+Z*.156*s,Z,.103,.046,SUN,.014,12)
	mark(barrel+Z*.428,"drop",.28,BRIGHT)
	mark(barrel+Z*.447,"drop",.192,OCEAN)

func cargo():
	pose(-31,23,-2)
	# Рама со съёмной обрешёткой и лентами для строповки.
	soft(O,Vector3(1.43,1.165,1.172),0x6a3628,.065)
	for i in 4:
		var y := .357-i*.247
		box(Vector3(0,y,.581),Vector3(1.364,.237,.081),0xcf7140 if i%2 else 0xeb9252,.013)
		box(Vector3(.708,y,0),Vector3(.081,.221,1.078),0xda8449 if i%2 else 0xe49151,.012)
	for i in 5:
		box(Vector3(-.489+i*.244,.576,0),Vector3(.23,.067,1.046),0xf1a458,.014)
	for s: float in [-1,1]:
		for q: float in [-1,1]:
			box(Vector3(.699*s,0,.58*q),Vector3(.148,1.281,.173),SLATE,.029)
			box(Vector3(.707*s,.505*q,0),Vector3(.126,.179,1.131),STEEL2,.018)
			box(Vector3(0,.543*s,.57*q),Vector3(1.409,.158,.152),IRON,.029)
			for k:float in [-1,1]:
				box(Vector3(.683*s,.553*k,.573*q),Vector3(.23,.219,.212),NICKEL,.034)
				bolt(Vector3(.683*s,.553*k,.686*q),Z*q,.049)
		var x := s*.372
		box(Vector3(x,.637,0),Vector3(.116,.059,1.297),LAGOON,.017)
		box(Vector3(x,0,.653),Vector3(.113,1.26,.051),MARINE,.014)
		soft(Vector3(x,-.067,.686),Vector3(.213,.231,.079),SUN,.024)
		box(Vector3(x,-.064,.724),Vector3(.124,.116,.057),DARK,.011)
		box(Vector3(x,-.064,.749),Vector3(.163,.035,.033),HONEY,.009)
		box(Vector3(x,-.685,0),Vector3(.239,.178,1.3),SLATE,.021)
	box(Vector3(0,0,.641),Vector3(.482,.644,.058),ALMOND,.029)
	for s: float in [-1,1]:
		mark(Vector3(.115*s,.039,.672),"arrow",.135,NAVY,Basis(Z,PI/2))
	box(Vector3(0,-.176,.681),Vector3(.327,.053,.019),NAVY)

func gear(c:Vector3,r:float,count:int,col:int,offset:float=0.):
	drum(c,Z,r*.889,.296,col,.047,32)
	for i in count:
		var b := Basis(Z,TAU*i/count+offset)
		box(c+b.y*r*.929,Vector3(r*PI/count,r*.273,.314),col,.027,b)
	drum(c+Z*.152,Z,r*.673,.039,SLATE,.012)
	drum(c+Z*.174,Z,r*.516,.082,col,.024)
	bolt(c+Z*.224,Z,r*.294,IRON)
	for i in 6:
		var v := X.rotated(Z,TAU*i/6+offset)
		cyl(c+v*r*.648+Z*.178,Z,r*.098,.032,DARK,12)

func speed():
	pose(-26,18,-8)
	soft(Vector3(-.046,.029,-.186),Vector3(1.246,.679,.526),MARINE,.119,Basis(Z,-.492))
	drum(Vector3(-.314,.184,-.213),Z,.521,.654,SLATE,.076)
	drum(Vector3(.481,-.191,-.166),Z,.393,.539,MARINE,.071)
	for i in 3:
		soft(Vector3(-.641,-.146-i*.16,-.091),Vector3(.968-i*.131,.094,.141),LAGOON,.043)
	gear(Vector3(-.287,.165,.072),.633,10,SUN)
	gear(Vector3(.554,-.261,.102),.367,7,NICKEL,.456)
	for i in 2:
		contour(Vector3(.352+.227*i,.418,.023),[-.135,.231,.019,.231,.197,0,.021,-.233,-.139,-.233,.041,0],.139,
			VERMILION if i==0 else ORANGE)

func line():
	pose(32,23,-9)
	soft(Vector3(0,-.094,0),Vector3(1.58,.351,.931),SLATE,.12)
	for s: float in [-1,1]:
		drum(Vector3(.73*s,-.087,0),Z,.264,1.05,IRON,.051,24)
		drum(Vector3(.73*s,-.087,.523),Z,.206,.067,ORANGE,.017)
		bolt(Vector3(.73*s,-.087,.558),Z,.108)
		soft(Vector3(.624*s,-.423,0),Vector3(.156,.341,.931),IRON,.041)
		soft(Vector3(.624*s,-.572,0),Vector3(.31,.11,1.047),DARK,.03)
		soft(Vector3(0,-.081,.519*s),Vector3(1.443,.229,.102),SUN,.042)
	for i in 10:
		var x := i*.159-.715
		box(Vector3(x,.169,0),Vector3(.133,.093,1.032),SLATE2,.016)
		box(Vector3(x,.227,0),Vector3(.085,.035,1.033),NICKEL,.013)
	for j in 7:
		box(Vector3((j-3)*.131,-.081,.57),Vector3(.06,.18,.018),DARK,.0,Basis(Z,-.377))
	shard(Vector3(-.42,.25,-.144),.287,.457,Basis(Z,.331))
	shard(Vector3(.121,.237,-.096),.374,.662,Basis(Z,-.119)*Basis(Y,.713))
	shard(Vector3(.45,.259,.114),.243,.386,Basis(Z,-.323))

func robot():
	pose(-22,19,3)
	# Шарнирный привод механической клешни.
	drum(Vector3(-.12,-.708,0),Y,.604,.181,SLATE,.043)
	drum(Vector3(-.12,-.593,0),Y,.514,.237,SUN,.058)
	drum(Vector3(-.12,-.452,0),Y,.394,.153,MARINE,.037)
	var joints := [Vector3(-.117,-.351,0),Vector3(.443,.416,.013),Vector3(-.506,.73,.027)]
	for i in 2:
		var a: Vector3 = joints[i]
		var b: Vector3 = joints[i+1]
		beam(a,b,.369,.309,ORANGE,.047)
		beam(a+Z*.146,b+Z*.146,.071,.219,CHERRY,.022)
		rod(a+Z*.189,b+Z*.189,.073,STEEL2,12)
	for i in 3:
		var c: Vector3 = joints[i]
		var r := .296-i*.036
		drum(c,Z,r,.519,SLATE,.063)
		drum(c+Z*.263,Z,r*.789,.087,SUN,.022)
		bolt(c+Z*.316,Z,r*.478,STEEL2)
	hose([joints[0]+Vector3(.105,0,-.176),Vector3(.562,-.139,-.204),Vector3(.735,.224,-.232),
		Vector3(.655,.565,-.236),Vector3(.397,.774,-.225),joints[2]+Y*.112],.057,MARINE)
	var wrist: Vector3 = joints[2]-Y*.179
	drum(wrist,Y,.152,.398,IRON,.024)
	drum(wrist-Y*.16,Y,.241,.15,LAGOON,.043)
	for s: float in [-1,1]:
		var start := wrist+Vector3(.137*s,-.244,.026)
		var elbow := start+Vector3(.151*s,-.203,0)
		var end := elbow+Vector3(-.082*s,-.186,0)
		beam(start,elbow,.139,.128,STEEL2,.023)
		beam(elbow,end,.156,.148,NICKEL,.027)
		soft(end,Vector3(.165,.173,.172),DARK,.026)
		bolt(start+Z*.081,Z,.061,ORANGE)

func drill():
	pose(-23,17,4)
	# Георадар с кольцами дальности и мишенями.
	soft(O,Vector3(1.462,1.289,.646),0x293853,.166)
	soft(Z*.109,Vector3(1.51,1.269,.487),MARINE,.151)
	drum(Z*.274,Z,.666,.277,IRON,.072,48)
	drum(Z*.38,Z,.609,.098,NICKEL,.035,48)
	drum(Z*.411,Z,.552,.086,0x053935,.029,48)
	for s:float in [-1,1]:
		soft(Vector3(s*.752,-.014,.0),Vector3(.123,.824,.432),ORANGE,.043)
		soft(Vector3(s*.414,-.651,-.072),Vector3(.271,.169,.488),DARK,.043)
	var c:=Z*.465
	for i in 3:
		arc(c,Z,.153+i*.169,.011,0x5cae74)
	for p in [X,Y]:
		rod(c-p*.502,c+p*.502,.009,0x77bc8d)
	contour(c+Z*.005,[0,0,-.039,.474,.161,.449,.285,.381,.385,.272],.004,0x2ccc78)
	rod(c+Z*.021,c+Vector3(.388,.271,.021),.021,GLOW_A)
	for v in [Vector3(-.311,.121,.025),Vector3(.128,.311,.023),Vector3(.227,-.254,.026)]:
		drum(c+v,Z,.051,.035,GLOW_B,.013,12)
	hose([Vector3(-.45,.531,0),Vector3(-.388,.747,0),Vector3(-.257,.788,0),
		Vector3(.291,.788,0),Vector3(.404,.741,0),Vector3(.452,.544,0)],.067,IRON)
	drum(Vector3(.538,.645,.075),Y,.091,.207,SUN)
	rod(Vector3(.538,.687,.077),Vector3(.613,1.031,.066),.041,STEEL2)
	orb(Vector3(.613,1.031,.066),Vector3.ONE*.083,VERMILION)

func transfer():
	pose(-26,19,9)
	# Гибкий шланг с полосатой втулкой быстрого соединения.
	var path: Array = []
	for i in 121:
		var t:=TAU*2.35*i/120.+.47
		path.append(Vector3(.642*cos(t),.586*sin(t),-.367+i*.0057))
	hose(path,.157,SLATE2,14)
	for i in range(2,119,3):
		drum(path[i],path[i+1]-path[i-1],.169,.065,DARK,.017,12)
	for s:float in [-1,1]:
		soft(Vector3(.637*s,.053,-.017),Vector3(.334,.209,1.029),LAGOON,.048)
		soft(Vector3(.636*s,.053,.483),Vector3(.274,.215,.084),MARINE,.022)
		bolt(Vector3(.639*s,.053,.527),Z,.061,SUN)
	var stem: Vector3 = path[-1]
	var facing:=Vector3(.918,-.19,.401).normalized()
	hose([stem,stem+Vector3(-.12,-.206,.031),stem+Vector3(-.124,-.423,.109),stem+Vector3(.019,-.543,.18),
		stem+Vector3(.329,-.567,.257)],.161,SLATE2,14)
	var c:=stem+Vector3(.388,-.57,.283)
	drum(c,facing,.259,.297,ORANGE,.026)
	drum(c+facing*.162,facing,.216,.134,SUN,.022)
	drum(c+facing*.268,facing,.181,.207,STEEL2,.027)
	drum(c+facing*.383,facing,.224,.103,NICKEL,.021)
	drum(c+facing*.434,facing,.146,.014,DARK,.0)
	for a:float in [-1,1]:
		soft(c+Vector3(.003,a*.243,.029),Vector3(.183,.114,.223),VERMILION,.034)
