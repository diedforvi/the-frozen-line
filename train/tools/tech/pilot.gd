extends "res://train/tools/tech/parts.gd"

func pilot_brake():
	pose(-29,21,-4)
	# Вентилируемый диск с красным суппортом и местами для крепления.
	drum(O,Z,.778,.307,IRON,.024,48)
	drum(Z*.127,Z,.798,.146,NICKEL,.031,48)
	ring(Z*.196,Z,.739,.011,.029,STEEL2,46)
	ring(Z*.196,Z,.531,.017,.024,IRON,46)
	for j in 17:
		var b:=Basis(Z,j*TAU/17.)
		for k in 2:
			var p:=b*Y.rotated(Z,.083*k)*(.591+.093*k)+Z*.202
			drum(p,Z,.03,.021,SLATE,.006,10)
	drum(Z*.19,Z,.445,.203,SLATE)
	drum(Z*.221,Z,.357,.199,STEEL2)
	drum(Z*.331,Z,.142,.03,DARK)
	for j in 6:
		bolt(Z*.332+Y.rotated(Z,j*TAU/6.)*.243,Z,.049,IRON)
	var b:=Basis(Z,-.773)
	for j in 4:
		var a:=b*Basis(Z,(j-1.5)*.229)
		soft(a.y*.674,Vector3(.34,.359,.541),FIRE,.087,a)
	soft(b*Vector3(.0,.684,.254),Vector3(.664,.269,.171),BLAZE,.059,b)
	for j in 3:
		soft(b*Vector3((j-1)*.141,.674,.337),Vector3(.047,.149,.034),SUN,.017,b*Basis(Z,-.241))

func pilot_cruise():
	pose(-32,22,-4)
	var c:=Vector3(.0,-.268,.0)
	soft(c-Y*.216,Vector3(1.462,.374,.941),STORM,.073)
	soft(c-Y*.014,Vector3(1.496,.197,.971),SEA,.044)
	# Латунный сектор с несколькими положениями фиксатора.
	for s:float in [-1,1]:
		var f:=c+Z*.261*s
		drum(f,Z,.581,.204,SLATE,.047)
		arc(f+Z*.036*s,Z,.559,.062,SUN,.056,3.04,27)
		for j in 9:
			var b:=Basis(Z,(j-4)*.337)
			soft(f+b*Vector3(.0,.443,.116*s),Vector3(.041,.114,.044),GLOW_A if j<5 else GLOW_T,.015,b)
	var lever:=Basis(Z,-.464)
	soft(c+lever*Vector3(.0,.572,.421),Vector3(.169,1.173,.126),STEEL2,.046,lever)
	pin(c+Z*.487,I,.241,SUN)
	var top:=c+lever*Vector3(.0,1.028,.187)
	drum(top,Z,.144,.826,ORANGE)
	for s:float in [-1,1]:
		drum(top+Z*.371*s,Z,.167,.167,FIRE,.053)
	for i in 4:
		drum(top+Z*(.109*i-.127),Z,.149,.071,LEATHER)
	for j in 2:
		dash(Vector3(-.496+j*.192,.549,.184),I,.148,ACID)

func pilot_track():
	pose(-29,18,0)
	# Замкнутая гусеница с поперечными башмаками и четырьмя катками.
	var joints:=[Vector2(-.52,-.193),Vector2(.522,-.193),Vector2(.239,.227),Vector2(-.239,.227)]
	var path:=[Vector2(-.496,-.513),Vector2(.497,-.513),Vector2(.722,-.441),Vector2(.866,-.292),
		Vector2(.883,-.114),Vector2(.801,.056),Vector2(.453,.434),Vector2(.291,.529),
		Vector2(-.291,.529),Vector2(-.453,.434),Vector2(-.801,.056),Vector2(-.883,-.114),
		Vector2(-.866,-.292),Vector2(-.722,-.441)]
	for i in path.size():
		var p:Vector2=path[i-1]
		var q:Vector2=path[i]
		var a:=Vector3(p.x,p.y,.0)
		var d:=Vector3(q.x,q.y,.0)
		var count:=maxi(1,roundi(p.distance_to(q)/.176))
		var b:=Basis(Z,(q-p).angle())
		soft(a.lerp(d,.5),Vector3(a.distance_to(d)+.037,.14,.601),DARK,.023,b)
		for j in count:
			var foot:=a.lerp(d,(j+.5)/count)-b.y*.079
			soft(foot,Vector3(p.distance_to(q)*.683/count,.114,.631),SLATE,.023,b)
			soft(foot-b.y*.053,Vector3(p.distance_to(q)*.424/count,.067,.66),STEEL2,.013,b)
	soft(O,Vector3(1.137,.489,.279),INDIGO,.076)
	for j in 4:
		var p:Vector2=joints[j]
		var r:=.279 if j<2 else .218
		drum(Vector3(p.x,p.y,.0),Z,r,.471,IRON,.037,26)
		pin(Vector3(p.x,p.y,.221),I,r*.956,ORANGE if j<2 else SEA)

func pilot_scan():
	pose(-31,19,-9)
	# Двухосевая оптическая турель с синей линзой и прицельными скобами.
	var c:=Y*.054
	drum(c-Y*.617,Y,.511,.241,STORM)
	drum(c-Y*.454,Y,.429,.186,SEA)
	for s:float in [-1,1]:
		var plate:=c+Vector3(.492*s,-.119,-.053)
		soft(plate,Vector3(.196,.729,.377),SUN,.047,Basis(Z,-s*.187))
		drum(c+X*.527*s,X,.179,.257,IRON)
		bolt(c+X*.679*s,X*s,.123,NICKEL)
	orb(c,Vector3(.523,.579,.531),COLD,I,26)
	drum(c+Z*.313,Z,.471,.436,SLATE,.071)
	drum(c+Z*.547,Z,.397,.149,SEA)
	jewel(c+Z*.616,I,.314,OCEAN)
	orb(c+Z*.806,Vector3(.129,.129,.093),GLOW_D)
	for sx:float in [-1,1]:
		for sy:float in [-1,1]:
			var p:=c+Vector3(.363*sx,.367*sy,.647)
			rod(p,p-X*.131*sx,.029,ACID)
			rod(p,p-Y*.131*sy,.029,ACID)

func pilot_roof():
	pose(-29,21,-4)
	var car:=Vector3(.0,-.309,.0)
	soft(car,Vector3(.91,.823,1.389),BLAZE,.117)
	soft(car+Y*.321,Vector3(.959,.264,1.451),NICKEL,.09)
	soft(car-Y*.351,Vector3(.949,.201,1.426),DARK,.043)
	soft(car+Z*.693,Vector3(.721,.377,.053),ALMOND,.026)
	for s:float in [-1,1]:
		soft(car+Vector3(.176*s,.031,.729),Vector3(.267,.214,.047),STORM,.023)
		drum(car+Vector3(.266*s,-.263,.717),Z,.079,.087,SUN)
		for j in 3:
			soft(car+Vector3(.457*s,.0,-.412+.407*j),Vector3(.069,.26,.267),STORM,.021)
		var bar:=X*.698*s
		soft(bar-Y*.078,Vector3(.186,1.391,.26),ORANGE,.031)
		beam(bar+Y*.56,Vector3(.429*s,.814,.0),.269,.189,ORANGE,.041)
		pin(bar+Vector3(.0,.526,.134),I,.134,IRON)
		soft(bar-Y*.683,Vector3(.316,.199,.891),IRON,.036)
	soft(Y*.809,Vector3(1.026,.181,.254),ORANGE,.034)
	soft(Y*.627,Vector3(.431,.306,.351),SLATE,.051)
	soft(Y*.454,Vector3(.927,.14,.326),SEA,.036)
	stripes(Vector3(.0,.623,.181),.314,.14,I,3)
	for j in 4:
		cyl(Vector3((j-1.5)*.216,.336,.0),-Y,.084,.173,GLOW_A,6,.026)

func pilot_blade():
	pose(-23,21,17)
	drum(O,X,.194,1.896,SLATE)
	for s:float in [-1,1]:
		drum(X*.787*s,X,.446,.113,IRON,.034)
		drum(X*.866*s,X,.281,.111,SEA)
		bolt(X*.94*s,X*s,.143,NICKEL)
		soft(X*.853*s-Y*.197,Vector3(.106,.691,.147),STORM,.036)
	# Раскрытая двойная спираль на валу. Обе половины гонят стружку в центр.
	for s:float in [-1,1]:
		var edge:=[]
		for j in 59:
			var u:=float(j)/59.
			var v:=float(j+1)/59.
			var p:=X*(.023+.709*u)*s
			var q:=X*(.023+.709*v)*s
			var a:=Y.rotated(X,u*TAU*1.654+.321)
			var b:=Y.rotated(X,v*TAU*1.654+.321)
			var n:=s*X+a.cross(X)*.142
			_paint(ORANGE).quad(p+a*.191,p+a*.526,q+b*.526,q+b*.191,n)
			_paint(FIRE).quad(p+a*.191-X*.067*s,p+a*.526-X*.067*s,q+b*.526-X*.067*s,q+b*.191-X*.067*s,-n)
			_paint(CU).quad(p+a*.526,p+a*.526-X*.067*s,q+b*.526-X*.067*s,q+b*.526,a)
			edge.append(p+a*.536)
		hose(edge,.027,HONEY,8)
	soft(-Y*.437-Z*.085,Vector3(1.79,.16,.749),SLATE,.043)
	stripes(Vector3(.0,-.469,.298),.974,.1)
	shard(Vector3(-.406,-.481,.372),.227,.319,Basis(Z,-.403))
	shard(Vector3(.291,-.531,.392),.251,.26,Basis(Z,.67))

func pilot_lamp():
	pose(-36,18,8)
	var p:=Vector3(.0,.084,.0)
	var base:=Y*-.583
	soft(base,Vector3(.996,.209,.762),IRON,.057)
	drum(base+Y*.107,Y,.349,.16,SLATE)
	for s:float in [-1,1]:
		var q:=base+X*.433*s
		beam(q,p+X*.597*s,.227,.157,STEEL2,.032)
		drum(p+X*.574*s,X,.184,.302,IRON)
		bolt(p+X*.731*s,X*s,.123,SUN)
	drum(p,Z,.539,.747,ORANGE,.066)
	for i in 4:
		drum(p-Z*(.181+i*.071),Z,.561-i*.038,.061,SLATE,.027)
	drum(p+Z*.289,Z,.609,.167,STORM)
	drum(p+Z*.389,Z,.551,.137,NICKEL)
	drum(p+Z*.48,Z,.487,.093,HONEY)
	orb(p+Z*.519,Vector3(.421,.421,.084),GLOW_B,I,32)
	mark(p+Z*.616,"spark",.296,GLOW_I)
	for i in 3:
		var b:=Basis(Z,.671+i*.781)
		soft(p+b*Vector3(.0,.636,.657),Vector3(.057,.234,.067),GLOW_B,.027,b)

func pilot_snow():
	pose(-28,18,-7)
	var base:=Vector3(.0,.0,-.241)
	for s:float in [-1,1]:
		beam(base+Vector3(.221*s,-.119,-.436),base+Vector3(.647*s,.076,.421),.137,.171,IRON,.034)
		drum(base+Vector3(.239*s,.0,-.487),X,.164,.297,DARK)
		bolt(base+Vector3(.39*s,.0,-.487),X*s,.073,NICKEL)
	soft(base-Z*.412,Vector3(.916,.459,.331),STORM,.041)
	# Три секции с лёгкой кривизной. Наружная кромка подрезает нижний слой.
	for i in 9:
		var y:=-.401+.104*i
		var p:=Vector3(.0,y,.166+.47*y*y)
		var b:=Basis(X,atan(.94*y))
		soft(p,Vector3(1.87,.142,.159),FIRE if i<8 else ORANGE,.032,b)
	soft(Vector3(.0,-.511,.316),Vector3(1.988,.201,.177),NICKEL,.046,Basis(X,-.392))
	for i in 7:
		bolt(Vector3(-.796+i*.266,-.476,.399),Z,.037,SLATE)
	stripes(Vector3(.0,.401,.347),1.724,.144,I,10)
	for s:float in [-1,1]:
		var p:=Vector3(.871*s,.0,.221)
		soft(p,Vector3(.114,1.01,.229),SLATE,.034)
		rod(p+Y*.365,p+Y*.776,.031,SUN)
		soft(p+Y*.761,Vector3(.123,.14,.126),GLOW_T,.044)
		mark(Vector3(.383*s,-.061,.312),"arrow",.263,ALMOND,Basis(Z,PI if s<0 else 0.))
	for i in 3:
		shard(Vector3(-.661+.263*i,-.609,.513),.173,.244+.097*sin(i*2.),Basis(Z,i*.46))
