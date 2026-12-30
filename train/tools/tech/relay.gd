extends "res://train/tools/tech/parts.gd"

func relay_link():
	pose(-18,20,-7)
	var base:=Vector3(.0,-.741,.0)
	drum(base,Y,.493,.211,SLATE)
	drum(base+Y*.114,Y,.437,.137,INDIGO)
	for s:float in [-1,1]:
		var root:=base+X*.229*s
		rod(root,Vector3(.057*s,.531,0),.074,STEEL2)
		for i in 2:
			rod(Vector3(.226*s*(1.-.236*i),-.579+.244*i,.0),Vector3(-.171*s*(1.-.241*i),-.314+.266*i,.0),.037,MAGENTA)
		var b:=Basis(Y,s*.481)
		var panel:=Vector3(s*.341,.286,.0)
		soft(panel,Vector3(.306,.926,.194),INDIGO,.064,b)
		soft(panel+b.z*.084,Vector3(.259,.841,.108),COLD,.041,b)
		for j in 3:
			soft(panel+b*Vector3(.0,.214*(j-1),.141),Vector3(.188,.099,.042),HYACINTH,.021,b)
		rod(panel-b.x*.111*s,panel-X*.307*s,.083,IRON)
		waves(panel,Basis(Z,-s*PI*.5),.397,GLOW_C,2)
	drum(Y*.383,Y,.107,.764,SLATE)
	orb(Y*.826,Vector3.ONE*.137,GLOW_A)
	orb(Vector3(-.023,.898,.11),Vector3.ONE*.037,GLOW_I)

func relay_seek():
	pose(-29,13,9)
	var c:=Vector3(.0,.011,.0)
	drum(c-Y*.594,Y,.529,.233,STORM)
	drum(c-Y*.471,Y,.46,.181,HYACINTH)
	for s:float in [-1,1]:
		var p:=Vector3(.227*s,-.253,.0)
		soft(p,Vector3(.093,.409,.351),STEEL2,.041,Basis(Z,-s*.174))
		pin(p+Z*.193,I,.116,SUN)
	var b:=Basis(X,-.958)*Basis(Y,-.34)
	cyl(c,b.z,.224,.378,INDIGO,38,.731)
	arc(c+b.z*.183,b.z,.683,.064,NICKEL,0,TAU,42)
	disc(c+b.z*.199,b,.651,.044,0x1e1852)
	for j in 3:
		ring(c+b.z*.224,b.z,.201+.193*j,.021,.027,HYACINTH,32)
		var radial:=b*X.rotated(Z,TAU*j/3.)
		rod(c+b.z*.219+radial*.491,c+b.z*.816,.029,STEEL2)
		orb(c+b.z*.269+radial*.313,Vector3.ONE*.051,GLOW_A,I,12)
	drum(c+b.z*.782,b.z,.102,.218,SLATE)
	orb(c+b.z*.893,Vector3.ONE*.119,GLOW_A)
	waves(c+b.z*.929,b,.216,GLOW_C,2)

func relay_return():
	pose(-25,22,-3)
	var c:=Y*-.187
	soft(c-Y*.423,Vector3(1.639,.189,1.289),SLATE,.053)
	soft(c-Y*.331,Vector3(1.496,.104,1.161),INDIGO,.042)
	soft(c,Vector3(1.339,.826,.931),VIOLET,.064)
	soft(c+Z*.462,Vector3(1.026,.659,.057),DARK,.023)
	for s:float in [-1,1]:
		soft(c+Vector3(.591*s,.0,.483),Vector3(.143,.813,.206),NICKEL,.042)
		soft(c+Vector3(.591*s,.007,.589),Vector3(.061,.571,.037),GLOW_A,.017)
		var b:=Basis(Z,-s*.359)
		soft(c+Vector3(.373*s,.537,.0),Vector3(.87,.211,1.17),HYACINTH,.066,b)
		soft(c+Vector3(.373*s,.533,.583),Vector3(.867,.101,.073),INDIGO,.034,b)
	var bot:=c+Vector3(0,-.067,.49)
	soft(bot,Vector3(.591,.46,.256),ALMOND,.097)
	facebot(bot+Z*.126,I,.514,GLOW_C)
	var hook:=Vector3(.017,.803,.223)
	arc(hook,Z,.318,.053,ACID,-.411,PI+.143,23)
	mark(hook+Vector3(-.314,-.071,.0),"arrow",.158,ACID,Basis(Z,-PI*.5))
	stripes(c+Vector3(.0,-.434,.648),.903,.113)

func relay_pack():
	pose(-31,19,-6)
	var base:=Y*-.611
	soft(base,Vector3(1.356,.193,1.256),SLATE,.071)
	soft(base+Y*.075,Vector3(1.361,.137,1.274),INDIGO,.049)
	soft(base+Y*.866,Vector3(1.301,.143,1.181),HYACINTH,.046)
	for s:float in [-1,1]:
		for t:float in [-1,1]:
			var p:=base+Vector3(.563*s,.0,.519*t)
			soft(p+Y*.47,Vector3(.146,.976,.123),NICKEL,.043)
			rod(p+Y*.926,Vector3(.089*s,.739,.063*t),.041,SUN)
			rod(p+Y*.079,base+Vector3(.552*s,.839,-.503*t),.052,SLATE)
	for j in 3:
		var b:=Basis(Z,.304*(j-1))
		shard(base+Vector3((j-1)*.349,.221,.067),.296,.569 if j==1 else .486,b,j==0)
	for j in 3:
		soft(base+Vector3((j-1)*.287,.489,.529),Vector3(.073,.791,.076),STORM,.031)
	stripes(base+Vector3(.0,.0,.636),.93,.129)
	drum(Y*.736,Y,.187,.134,IRON)
	arc(Y*.883,Z,.143,.057,SUN)

func relay_team():
	pose(-16,17,-4)
	_unit(Vector3(-.653,.318,-.234),.877,INDIGO,GLOW_C)
	_unit(Vector3(.485,.431,-.234),.944,ORANGE,GLOW_B)
	_unit(Vector3(.0,-.294,.456),1.121,SEA,GLOW_A)

func _unit(c:Vector3,r:float,col:int,light:int):
	soft(c,Vector3(.774,.677,.671)*r,col,r*.16)
	soft(c+Y*.213*r,Vector3(.817,.214,.697)*r,COLD,.08*r)
	soft(c-Y*.286*r,Vector3(.837,.169,.746)*r,DARK,.056*r)
	facebot(c+Z*.329*r,I,.714*r,light)
	rod(c+Y*.257*r,c+Vector3(.113,.486,.0)*r,.037*r,IRON)
	orb(c+Vector3(.113,.486,.0)*r,Vector3.ONE*.083*r,light)
	for s:float in [-1,1]:
		var f:=c+Vector3(.299*s,-.319,.072)*r
		drum(f,X,.189*r,.251*r,DARK,.031*r,18)
		drum(f+X*.119*r*s,X,.121*r,.077*r,col,.023*r,18)
		drum(c+X*.382*s*r,X,.133*r,.169*r,IRON,.029*r,16)

func relay_shuttle():
	pose(-31,19,11)
	# Курьер с подхватом ящика снизу и парой маршевых сопел.
	var c:=Vector3(.147,.226,.0)
	soft(c,Vector3(1.151,.589,.843),HYACINTH,.194)
	soft(c+Y*.121,Vector3(1.213,.26,.896),COLD,.111)
	facebot(c+Vector3(.564,-.014,.0),Basis(Y,PI*.5),.69,GLOW_C)
	for s:float in [-1,1]:
		var tail:=c+Vector3(-.392,.023,.386*s)
		drum(tail,X,.192,.611,INDIGO,.047)
		drum(tail-X*.264,X,.197,.167,IRON,.026)
		drum(tail-X*.349,X,.131,.121,GLOW_C)
		cyl(tail-X*.554,-X,.127,.357,GLOW_A,18,.033)
	for j in 2:
		dash(c+Vector3(-.056+j*.209,.007,.471),I,.169,SUN)
	var cargo:=c-Y*.557
	soft(cargo,Vector3(.869,.602,.682),0xce8744,.066)
	soft(cargo+Y*.235,Vector3(.921,.173,.704),SUN,.042)
	for s:float in [-1,1]:
		soft(cargo+X*.286*s,Vector3(.109,.658,.747),STORM,.031)
		soft(cargo+Vector3(.281*s,.017,.383),Vector3(.137,.14,.061),NICKEL,.014)
	mark(cargo+Z*.356,"ice",.188,ALMOND)
	for j in 2:
		soft(c+Vector3(-.887,-.36-j*.166,.067),Vector3(.693-.25*j,.05,.083),GLOW_D,.024)

func relay_roof():
	pose(-14,28,-4)
	# Паукообразные захваты. На концах лап видны ледовые зубья.
	var c:=Y*.133
	drum(c,Y,.436,.326,SLATE,.066)
	orb(c+Y*.117,Vector3(.401,.293,.407),INDIGO,I,24)
	facebot(c+Z*.351,I,.591,GLOW_C)
	for s:float in [-1,1]:
		for i in 4:
			var root:=c+Vector3(.261*s,.0,.156*(i-1.5))
			var knee:=c+Vector3((.683+.099*(i%2))*s,.237,.457*(i-1.5))
			var foot:=c+Vector3((.827+.071*(i%2))*s,-.56,.543*(i-1.5))
			beam(root,knee,.108,.146,HYACINTH,.036)
			beam(knee,foot,.148,.142,STEEL2,.032)
			orb(knee,Vector3.ONE*.136,SLATE)
			drum(knee+Z*.087,Z,.096,.103,SUN)
			soft(foot,Vector3(.226,.176,.261),INDIGO,.047)
			for k in 2:
				cyl(foot-Y*.134+Z*((k-.5)*.107),-Y,.064,.186,NICKEL,6,.007)
	orb(c+Y*.401,Vector3(.127,.096,.128),GLOW_C)

func relay_skip():
	pose(-17,18,-6)
	var c:=Vector3(.0,-.096,.0)
	drum(c,Z,.84,.511,SLATE,.088,44)
	drum(c+Z*.156,Z,.826,.291,HYACINTH,.071,44)
	drum(c+Z*.293,Z,.754,.168,NICKEL,.056,42)
	drum(c+Z*.351,Z,.681,.083,STORM,.031,46)
	var f:=c+Z*.402
	for i in 16:
		var b:=Basis(Z,i*TAU/16.)
		soft(f+b.y*.584,Vector3(.033,.137 if i%4==0 else .069,.041),GLOW_C if i%4==0 else NICKEL,.012,b)
	var b:=Basis(Z,-.614)
	contour(f+Z*.044,[-.319,-.349,.0,.528,.319,-.349,.0,-.206],.091,ALMOND,b)
	contour(f+Z*.101,[-.234,-.263,.0,.442,.234,-.263,.0,-.14],.079,GLOW_A,b)
	soft(c+Y*.82,Vector3(.343,.196,.254),IRON,.049)
	drum(c+Y*.934,Y,.197,.133,INDIGO)
	for s:float in [-1,1]:
		drum(c+X*.819*s,X,.189,.144,SUN,.046)
		soft(c+X*.89*s,Vector3(.103,.273,.241),STEEL2,.051)
