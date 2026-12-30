extends "res://train/tools/tech/parts.gd"

func line_span():
	pose(-29,21,5)
	# Промежуточные опоры и ферма длинной ленты.
	_lane(Y*.336,I,1.971,.726,ORANGE)
	for s:float in [-1,1]:
		var foot:=Vector3(.699*s,-.613,.0)
		soft(foot,Vector3(.437,.159,.901),SLATE,.043)
		soft(foot+Y*.133,Vector3(.301,.166,.723),SUN,.037)
		for v:float in [-1,1]:
			var p:=foot+Z*.263*v+Y*.176
			beam(p,p+Y*.681-X*.139*s,.133,.141,STEEL2,.034)
			beam(p,p+Y*.681-X*.398*s,.069,.079,SEA,.021)
		stripes(foot+Y*.129+Z*.364,.256,.113,I,3)
	soft(Vector3(.0,-.076,.0),Vector3(1.301,.116,.549),STORM,.021)
	for s:float in [-1,1]:
		mark(Vector3(.423*s,.711,.0),"arrow",.299,GLOW_A,Basis(Z,PI if s<0 else 0.))

func _lane(c:Vector3,b:Basis,w:float,d:float,col:int):
	soft(c,Vector3(w,.199,d),STORM,.046,b)
	for s:float in [-1,1]:
		var p:=c+b.z*(d*.5*s)
		soft(p,Vector3(w,.213,.086),col,.031,b)
		for k:float in [-1,1]:
			var edge:=p+b.x*((w*.5-.101)*k)
			drum(edge,b.z,.124,.139,SLATE,.021)
			bolt(edge+b.z*.081*s,b.z*s,.057,NICKEL)
	var n:=maxi(3,roundi(w/.167))
	for j in n:
		var p:=c+b.x*(w*((j+.5)/n-.5))+b.y*.114
		drum(p,b.z,w*.43/n,d*.943,NICKEL,.014,14)

func line_buffer():
	pose(-28,17,-4)
	# Стеллаж с высоким приёмным бункером. Полки показывают прирост ёмкости.
	var base:=Y*-.741
	soft(base,Vector3(1.374,.199,1.094),SLATE,.046)
	for s:float in [-1,1]:
		for t:float in [-1,1]:
			soft(Vector3(.561*s,-.116,.434*t),Vector3(.137,1.311,.123),STEEL2,.031)
	for j in 3:
		var p:=base+Y*(.266+j*.361)
		soft(p,Vector3(1.087,.281,.884),[OCEAN,SEA,STORM][j],.053)
		soft(p+Y*.124,Vector3(1.304,.083,1.05),ORANGE,.031)
		soft(p+Z*.483,Vector3(.434,.081,.099),DARK,.023)
		soft(p+Z*.541,Vector3(.289,.054,.047),GLOW_A,.02)
	var lid:=Y*.489
	cyl(lid,Y,.617,.321,SEA,8,.761)
	ring(lid+Y*.147,Y,.784,.074,.139,SUN,8)
	drum(lid+Y*.147,Y,.699,.019,DARK,.006)
	for j in 3:
		shard(lid+Vector3((j-1)*.349,.187,.047),.291,.412 if j==1 else .234,Basis(Z,(1-j)*.311),j==2)
	stripes(lid+Z*.673,.541,.134,I,4)

func line_pulse():
	pose(-36,29,12)
	# Контактные ролики с магнитными муфтами.
	for j in 3:
		var p:=Vector3(.0,(j-1)*.427,.0)
		drum(p,X,.192,1.286,NICKEL,.043)
		for h:float in [-.344,.346]:
			drum(p+X*h,X,.206,.084,SEA,.024)
			drum(p+X*h+X*.063,X,.209,.037,GLOW_A,.012)
		for s:float in [-1,1]:
			drum(p+X*.613*s,X,.229,.197,IRON,.04)
			drum(p+X*.721*s,X,.171,.089,SUN,.024)
			bolt(p+X*.776*s,X*s,.094,SLATE)
	for s:float in [-1,1]:
		soft(X*.57*s-Z*.211,Vector3(.171,1.22,.171),DARK,.046)
	for j in 2:
		dash(Vector3(-.211+.339*j,.011,.304),I,.331,STORM)
		dash(Vector3(-.211+.339*j,.011,.323),I,.277,GLOW_B)

func line_hub():
	pose(-24,43,5)
	# Приёмный конец и три исходящих направления вокруг поворотного узла.
	for j in 4:
		var b:=Basis(Y,PI*.5*j)
		_lane(b.z*.767,b*Basis(Y,PI*.5),.937,.636,SEA if j==0 else ORANGE)
		var icon:=b*Basis(X,-PI*.5)*Basis(Z,PI*.5 if j==0 else -PI*.5)
		mark(b*Vector3(.0,.223,.856),"arrow",.349,STORM,icon)
		mark(b*Vector3(.0,.249,.856),"arrow",.278,GLOW_A if j==0 else GLOW_B,icon)
	drum(O,Y,.576,.481,SLATE,.073)
	drum(Y*.176,Y,.504,.231,SEA,.036)
	drum(Y*.279,Y,.411,.126,SUN,.031)
	arc(Y*.336,Y,.324,.039,STEEL2,0,TAU,32)
	bolt(Y*.371,Y,.206,IRON)

func line_furnace():
	pose(-24,17,-4)
	var base:=Vector3(.0,-.619,.0)
	soft(base,Vector3(1.711,.23,.932),SLATE,.059)
	for s:float in [-1,1]:
		var f:=Vector3(.429*s,-.013,.0)
		drum(f,Y,.364,.988,CU,.063,30)
		drum(f+Y*.406,Y,.39,.166,FIRE)
		orb(f+Y*.471,Vector3(.328,.206,.328),ORANGE)
		for y:float in [-.226,.267]:
			drum(f+Y*y,Y,.393,.083,STEEL2)
		drum(f+Y*.637,Y,.166,.223,IRON)
		drum(f+Y*.744,Y,.183,.076,SUN)
		steam(f+Y*.754,I,.761 if s<0 else .533)
		var grate:=f+Vector3(.0,-.03,.356)
		soft(grate,Vector3(.49,.313,.126),STORM,.063)
		for j in 3:
			soft(grate+Vector3(-.133+.133*j,.0,.063),Vector3(.077,.218,.048),GLOW_B if j==1 else GLOW_T,.021)
		drum(f+Vector3(.0,-.311,.296),Z,.161,.247,IRON)
		drum(f+Vector3(.0,-.311,.423),Z,.121,.043,ALMOND)
		rod(f+Vector3(.0,-.311,.449),f+Vector3(.046,-.25,.449),.017,BLAZE)
	hose([Vector3(-.126,.297,.183),Vector3(.0,.197,.229),Vector3(.121,.297,.183)],.082,NICKEL)

func line_pump():
	pose(-31,18,4)
	var c:=Vector3(-.127,-.119,-.033)
	soft(c-Y*.453,Vector3(1.267,.183,.966),SLATE,.051)
	drum(c,Z,.481,1.08,SEA,.091,36)
	for j in 4:
		drum(c+Z*(-.394+.141*j),Z,.514,.074,STORM,.023)
	drum(c+Z*.46,Z,.536,.209,SUN,.044)
	drum(c+Z*.58,Z,.409,.117,OCEAN,.038)
	mark(c+Z*.661,"drop",.25,GLOW_A)
	for j in 8:
		bolt(c+Z*.561+Y.rotated(Z,j*TAU/8.)*.473,Z,.034,SLATE)
	var valve:=c+Y*.462
	drum(valve,Y,.186,.33,IRON)
	drum(valve+Y*.138,Y,.241,.124,ORANGE)
	var path:=[valve+Y*.173,valve+Y*.393,valve+Vector3(.091,.523,.0),
		valve+Vector3(.27,.581,.0),valve+Vector3(.644,.581,.0),valve+Vector3(.813,.491,.0),
		valve+Vector3(.944,.297,.0),valve+Vector3(.949,-.377,.0),valve+Vector3(.951,-.597,.139),
		valve+Vector3(.963,-.628,.376)]
	hose(path,.113,0x2d86c6,14)
	for i in 4:
		drum(valve+Vector3(.951,.221-.176*i,.0),Y,.129,.054,SKY)
	var port:=path[-1] as Vector3
	drum(port,Z,.183,.249,NICKEL)
	drum(port+Z*.079,Z,.207,.112,ORANGE)
	drum(port+Z*.159,Z,.154,.117,IRON)
	drum(port+Z*.211,Z,.101,.031,DARK)

func line_remote():
	pose(-26,12,-19)
	var c:=Y*-.121
	soft(c,Vector3(.953,1.496,.514),STORM,.129)
	soft(c+Z*.151,Vector3(.871,1.403,.351),ORANGE,.091)
	soft(c+X*.394,Vector3(.219,1.167,.484),SLATE,.063)
	var f:=c+Z*.341
	soft(f+Y*.302,Vector3(.687,.536,.09),DARK,.043)
	soft(f+Y*.302+Z*.043,Vector3(.589,.427,.051),0x004a72,.019)
	var nodes:=[Vector3(-.194,.216,.091),Vector3(.0,.349,.091),Vector3(.181,.271,.091)]
	for i in 3:
		if i:
			rod(f+nodes[i-1],f+nodes[i],.023,GLOW_A)
		drum(f+nodes[i],Z,.049,.043,GLOW_B if i==1 else GLOW_A,.019)
	for j in 3:
		var p:=f+Vector3(-.266+.266*j,-.461,.0)
		drum(p,Z,.109,.137,SLATE)
		drum(p+Z*.076,Z,.081,.099,[SEA,FIRE,SUN][j])
	var stick:=f+Vector3(-.122,-.169,.0)
	drum(stick,Z,.177,.149,IRON)
	orb(stick+Vector3(.053,.081,.144),Vector3.ONE*.121,DARK)
	jewel(f+Vector3(.216,-.149,.021),I,.073,ACID)
	var stem:=c+Vector3(.19,.807,.0)
	drum(stem,Y,.114,.174,IRON)
	drum(stem+Y*.151,Y,.047,.31,NICKEL)
	orb(stem+Y*.306,Vector3.ONE*.089,FIRE)
	waves(stem+Y*.307,Basis(Z,-.487),.201,GLOW_A,2)

func line_vault():
	pose(-29,21,-4)
	# Станционная цистерна с люком наверху и наружной лестницей.
	var c:=Vector3(-.061,.077,.0)
	soft(c-Y*.738,Vector3(1.549,.177,1.171),SLATE,.063)
	drum(c,Y,.669,1.173,0x2d8abb,.119,42)
	orb(c+Y*.482,Vector3(.66,.286,.66),NICKEL,I,36)
	drum(c+Y*.758,Y,.287,.143,STORM)
	drum(c+Y*.839,Y,.317,.103,SUN)
	for s:float in [-1,1]:
		drum(c+Y*.427*s,Y,.697,.123,NICKEL)
		drum(c+Y*.279*s,Y,.679,.069,SEA)
		soft(c+Vector3(.421*s,-.583,.0),Vector3(.207,.254,.701),STORM,.037)
		var p:=c+Vector3(.706,.0,.253*s)
		hose([p-Y*.539,p+Y*.569,p+Vector3(-.069,.731,.0),p+Vector3(-.174,.73,0)],.044,SUN)
	for i in 6:
		drum(c+Vector3(.711,-.449+.201*i,.0),Z,.033,.534,HONEY,.011,10)
	var port:=c+Vector3(-.412,-.526,.547)
	drum(port,Z,.136,.273,IRON)
	drum(port+Z*.154,Z,.183,.109,SUN)
	drum(port+Z*.217,Z,.103,.057,DARK)
	mark(c+Z*.678,"drop",.289,ALMOND)
	mark(c+Z*.693,"drop",.214,GLOW_A)
