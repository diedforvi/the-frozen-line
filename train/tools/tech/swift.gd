extends "res://train/tools/tech/parts.gd"

func swift_speed():
	pose(-37,21,13)
	# Осевой вентилятор во входном кольце. Обтекатели продолжаются за ступицей.
	var c:=Vector3(-.077,.0,.27)
	cyl(c-Z*.597,-Z,.629,1.187,SEA,32,.41)
	drum(c-Z*.876,Z,.509,.209,STORM)
	drum(c-Z*.977,Z,.479,.106,SUN)
	for j in 6:
		var b:=Basis(Z,j*TAU/6.)
		soft(c+b*Vector3(0,.528,-.523),Vector3(.158,.129,.774),COLD,.049,b*Basis(X,-.19))
	hub(c,I,.736,SEA,GLOW_D,9)
	drum(c+Z*.263,Z,.208,.182,SUN,.049)
	orb(c+Z*.369,Vector3(.164,.164,.174),NICKEL)
	arc(c+Z*.151,Z,.713,.049,COLD,0,TAU,42)
	for j in 3:
		soft(c+Vector3(.493,-.294+j*.276,-1.34+.111*j),Vector3(.077,.085,.581-.112*j),GLOW_A,.038)

func swift_range():
	pose(-23,15,-9)
	var c:=Vector3(0,-.619,.0)
	soft(c,Vector3(.981,.359,.846),STORM,.084)
	soft(c+Y*.099,Vector3(1.039,.176,.867),SEA,.054)
	soft(c+Y*.179,Vector3(.889,.114,.751),COLD,.029)
	for j in 4:
		soft(c+Vector3(-.261+j*.169,-.062,.442),Vector3(.088,.098,.047),ACID if j<3 else GLOW_B,.021)
	disc(c+Y*.27,Basis(X,-PI*.5),.338,.171,IRON)
	drum(c+Y*.473,Y,.134,.483,ORANGE)
	for j in 4:
		drum(c+Y*(.366+.074*j),Y,.18,.039,SUN)
	drum(c+Y*.743,Y,.071,.694,NICKEL)
	var tip:=Y*.461
	orb(tip,Vector3.ONE*.157,GLOW_A)
	orb(tip+Vector3(-.013,.071,.139),Vector3.ONE*.038,GLOW_I)

	for s:float in [-1,1]:
		var b:=Basis(Z,-PI*.5*s)
		waves(tip,b,.366,SEA,1)
		waves(tip,b,.573,GLOW_A,1)
		waves(tip,b,.782,COLD,1)

func swift_extra():
	pose(-24,22,-5)
	_drone(Vector3(.313,.362,-.381),.755,ORANGE)
	_drone(Vector3(-.177,-.401,.326),1.,SEA)
	dash(Vector3(-.812,.419,.247),Basis(Z,.494),.166,GLOW_A)
	dash(Vector3(-.579,.561,.247),Basis(Z,.494),.166,GLOW_A)

func _drone(c:Vector3,r:float,col:int):
	soft(c,Vector3(.806,.63,.694)*r,COLD,.209*r)
	soft(c+Y*.111*r,Vector3(.116,.451,.721)*r,col,.055*r)
	soft(c-Y*.207*r,Vector3(.903,.176,.776)*r,ORANGE,.063*r)
	facebot(c+Z*.363*r,I,.681*r)
	for s:float in [-1,1]:
		var p:=c+Vector3(.652*s,.061,.0)*r
		drum(p,Y,.362*r,.161*r,col,.046*r)
		drum(p+Y*.086*r,Y,.289*r,.036*r,DARK,.011*r)
		for j in 3:
			var b:=Basis(Y,j*TAU/3.)
			soft(p+b*Vector3(.0,.111,.138)*r,Vector3(.083,.053,.249)*r,IRON,.024*r,b)
		drum(p+Y*.129*r,Y,.081*r,.064*r,SUN,.019*r)
		soft(c+Vector3(.247*s,-.319,.024)*r,Vector3(.081,.201,.431)*r,DARK,.027*r)

func swift_lift():
	pose(-24,18,-6)
	var c:=Vector3(.0,-.111,.0)
	# Капсула в мягких ложементах. Лёд виден со всех сторон между стойками.
	drum(c-Y*.52,Y,.569,.183,IRON,.064,32)
	drum(c-Y*.422,Y,.529,.099,SEA,.039,32)
	drum(c-Y*.573,Y,.601,.062,GLOW_D,.027,32)
	for k in 4:
		var b:=Basis(Y,(k+.5)*PI*.5)
		soft(c+b.z*.474,Vector3(.089,1.118,.096),NICKEL,.042,b)
	shard(c+Vector3(.0,-.259,.0),.43,.79)
	shard(c+Vector3(.277,-.247,.099),.219,.481,Basis(Z,-.362),true)
	for i in 2:
		var p:=c+Y*(.34+.142*i)
		drum(p,Y,.564-.053*i,.156,SEA if i==0 else COLD,.047,28)
	drum(c+Y*.574,Y,.269,.229,STORM)
	arc(c+Y*.778,Z,.19,.063,SUN,0,TAU,24)
	for s:float in [-1,1]:
		var b:=Basis(Z,PI*.5)
		mark(c+X*.746*s+Y*.022,"arrow",.299,GLOW_A,b)
		soft(c+X*.746*s-Y*.387,Vector3(.076,.097,.077),GLOW_D,.029)

func swift_grab():
	pose(-18,20,-7)
	var p:=Y*.471
	drum(p+Y*.213,Y,.213,.354,IRON,.034)
	drum(p+Y*.384,Y,.333,.113,NICKEL,.037)
	soft(p,Vector3(1.194,.461,.784),SEA,.119)
	soft(p+Y*.102,Vector3(1.213,.137,.794),COLD,.041)
	soft(p-Z*.063,Vector3(.444,.621,.784),STORM,.073)
	facebot(p+Z*.427,I,.573)
	for s:float in [-1,1]:
		var root:=p+X*.413*s
		var knee:=root+Vector3(.29*s,-.464,.0)
		var jaw:=knee+Vector3(-.119*s,-.522,.0)
		beam(root,knee,.349,.193,SUN,.044)
		beam(knee,jaw,.391,.181,STEEL2,.032)
		pin(root+Z*.374,I,.188,ORANGE)
		pin(knee+Z*.18,I,.174,SEA)
		soft(jaw-X*.116*s,Vector3(.411,.191,.422),SLATE,.051,Basis(Z,-.358*s))
		soft(jaw+Vector3(-.134*s,.081,.0),Vector3(.286,.061,.356),GLOW_A,.023,Basis(Z,-.358*s))
		mark(Y*-.219+X*.278*s,"arrow",.17,GLOW_B,Basis(Z,PI if s>0 else 0.))

func swift_early():
	pose(-22,13,9)
	# Индикатор заполнения и три сегмента предупреждения.
	var c:=Y*-.116
	soft(c,Vector3(1.679,1.079,.633),SEA,.151)
	soft(c+Z*.191,Vector3(1.603,1.014,.497),COLD,.107)
	soft(c+Z*.36,Vector3(1.49,.861,.329),DARK,.127)
	var f:=c+Z*.534
	for i in 12:
		var b:=Basis(Z,(5.5-i)*.202)
		var tone:=GLOW_A if i<6 else (GLOW_B if i<9 else GLOW_T)
		soft(f-Y*.279+b.y*.602,Vector3(.088,.171,.057),tone,.021,b)
	var needle:=Basis(Z,-.529)
	contour(f-Y*.279+Z*.079,[-.061,-.044,-.039,.306,.0,.553,.039,.306,.061,-.044],.039,VERMILION,needle)
	pin(f-Y*.279+Z*.114,I,.149,SUN)
	for s:float in [-1,1]:
		soft(c+Vector3(s*.61,-.58,.0),Vector3(.239,.189,.469),SLATE,.04)
	var siren:=Vector3(.451,.466,.0)
	drum(siren,Y,.208,.136,IRON)
	soft(siren+Y*.169,Vector3(.286,.354,.289),FIRE,.114)
	soft(siren+Y*.178+Z*.117,Vector3(.13,.229,.071),GLOW_T,.031)
	for i in 3:
		var b:=Basis(Z,(i-1)*.924)
		soft(siren+Y*.213+b.y*.309,Vector3(.063,.151,.067),GLOW_B,.028,b)

func swift_sort():
	pose(-11,24,-3)
	# Сходящиеся направляющие полозья распределяют два вида льда.
	soft(Vector3(.0,-.353,-.084),Vector3(.592,.838,.671),SLATE,.091)
	soft(Vector3(.0,.057,-.084),Vector3(.682,.157,.721),SEA,.043)
	for s:float in [-1,1]:
		var p:=Vector3(s*.621,-.521,.029)
		var col:=OCEAN if s<0 else INDIGO
		soft(p,Vector3(.694,.566,.787),col,.064)
		soft(p+Y*.219,Vector3(.737,.151,.833),SKY if s<0 else HYACINTH,.031)
		soft(p+Y*.29,Vector3(.607,.049,.671),DARK,.02)
		shard(p+Y*.316,.216,.329,Basis(Z,-.286*s),s>0)
		mark(p+Z*.411,"ice",.188,COLD)
		var b:=Basis(Z,-s*.57)
		var q:=Vector3(.382*s,.416,-.074)
		soft(q,Vector3(.627,.341,.226),ORANGE,.051,b)
		mark(q+Z*.129,"arrow",.244,COLD,b*Basis(Z,PI if s<0 else 0.))
	var c:=Vector3(.0,.588,.07)
	drum(c,Z,.239,.199,SUN)
	bolt(c+Z*.097,Z,.116,IRON)

func swift_dock():
	pose(-24,43,4)
	# Отдельные направляющие для безопасной посадки на заснеженную площадку.
	soft(O,Vector3(1.581,.332,1.55),STORM,.094)
	soft(Y*.136,Vector3(1.649,.193,1.601),SEA,.069)
	soft(Y*.233,Vector3(1.443,.089,1.419),SLATE,.042)
	ring(Y*.288,Y,.623,.059,.034,GLOW_A,36)
	for s:float in [-1,1]:
		soft(Vector3(.201*s,.302,.0),Vector3(.147,.044,.669),COLD,.017)
		for d:float in [-1,1]:
			var foot:=Vector3(.716*s,.0,.669*d)
			soft(foot,Vector3(.298,.469,.293),ORANGE,.05)
			drum(foot+Y*.236,Y,.129,.124,IRON)
			orb(foot+Y*.321,Vector3(.109,.096,.109),GLOW_B)
	soft(Y*.302,Vector3(.391,.044,.137),COLD,.017)
	stripes(Vector3(.0,.021,.792),.822,.151)
	var mast:=Vector3(-.526,.437,-.623)
	drum(mast,Y,.049,.661,NICKEL)
	drum(mast+Y*.297,Y,.084,.173,GLOW_T)
	mark(Vector3(.031,.908,-.451),"arrow",.294,GLOW_A,Basis(Z,-PI*.5))
