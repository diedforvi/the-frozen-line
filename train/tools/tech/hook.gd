extends "res://train/tools/tech/parts.gd"

func hook_reach():
	pose(-29,27,-16)
	# Барабан удлинителя и петля на свободном конце фала.
	var c:=Vector3(-.171,.057,.0)
	for s:float in [-1,1]:
		var f:=c+Y*.527*s
		drum(f,Y,.632,.149,SEA,.048,34)
		arc(f,Y,.591,.049,FROST if s>0 else STEEL2,0,TAU,36)
		drum(f+Y*.074*s,Y,.398,.113,IRON,.029)
		ring(f+Y*.144*s,Y,.214,.074,.101,SUN,18)
		for j in 6:
			bolt(f+Y*.076*s+X.rotated(Y,TAU*j/6.)*.493,Y*s,.043,NICKEL)
	drum(c,Y,.364,.99,STORM)
	for j in 8:
		arc(c+Y*(.404-j*.115),Y,.44,.071,FIRE if j%2 else ORANGE,0,TAU,28)
	var p:=c+Vector3(.0,-.4,.452)
	hose([p,p+Vector3(.282,.0,.057),p+Vector3(.511,.063,.029),p+Vector3(.821,.042,.0)],.064,FIRE)
	var eye:=p+Vector3(.943,.047,-.021)
	drum(eye-X*.211,X,.111,.199,STEEL2)
	arc(eye,Z,.171,.051,SUN)
	for j in 2:
		dash(c+Vector3(.744+j*.234,.148,.176),I,.181,GLOW_A)

func hook_speed():
	pose(-31,20,7)
	# Электромотор. Продольные рёбра охлаждения, клеммная коробка и вал.
	var motor:=Vector3(-.106,-.028,.0)
	drum(motor,X,.469,1.319,SEA,.084)
	for j in 14:
		var b:=Basis(X,TAU*j/14.)
		soft(motor+b.y*.456,Vector3(.943,.138,.079),LAGOON,.03,b)
	for s:float in [-1,1]:
		var end:=motor+X*.57*s
		drum(end,X,.546,.187,IRON,.051)
		drum(end+X*.081*s,X,.463,.159,SLATE,.047)
		drum(end+X*.163*s,X,.313,.126,STEEL2,.032)
		for j in 5:
			bolt(end+X*.171*s+Y.rotated(X,j*TAU/5.)*.388,X*s,.048,SUN)
		soft(motor+X*.414*s-Y*.457,Vector3(.28,.136,1.127),STORM,.043)
	drum(motor+X*.931,X,.154,.53,NICKEL,.042)
	drum(motor+X*1.164,X,.116,.112,IRON,.012)
	var box_p:=motor+Vector3(-.041,.41,.178)
	soft(box_p,Vector3(.677,.471,.613),ORANGE,.063)
	soft(box_p+Y*.218,Vector3(.742,.151,.647),SUN,.037)
	mark(box_p+Z*.313,"zap",.179,DARK)
	for i in 2:
		dash(motor+Vector3(-.221+.306*i,-.041,.577),I,.247,GLOW_A if i else COLD)

func hook_brake():
	pose(-19,18,-9)
	# Красная собачка храпового тормоза входит в зубчатый диск.
	var c:=Vector3(-.174,-.113,.011)
	soft(Vector3(.0,-.276,-.203),Vector3(1.386,.916,.371),SEA,.073)
	gear(c,.647,11,STEEL2,.132)
	var root:=Vector3(.494,.256,.274)
	var lever:=Basis(Z,.339)
	soft(root+lever.y*.27,Vector3(.207,.643,.182),SUN,.062,lever)
	soft(root+lever.y*.584,Vector3(.533,.219,.246),FIRE,.076,lever)
	contour(root,[-.061,-.133,-.209,-.036,-.311,.242,-.489,.229,-.543,.427,
		-.266,.513,-.104,.391,.036,.231,.117,.103,.117,-.134],.119,FIRE)
	pin(root+Z*.091,I,.219,SUN)
	stripes(Vector3(.449,-.477,.024),.601,.173,Basis(Z,.0),4)
	var lock_c:=c+Z*.391
	soft(lock_c,Vector3(.446,.346,.106),STORM,.043)
	arc(lock_c+Y*.21,Z,.127,.046,GLOW_B,0.,PI,12)
	drum(lock_c+Z*.074,Z,.069,.061,GLOW_B)

func hook_magnet():
	pose(-24,20,-21)
	# Две полюсные накладки на U-образном якоре. Снизу плавающая ответная планка.
	var c:=Y*.129
	arc(c,Z,.408,.197,VERMILION,0.,PI,30)
	for s:float in [-1,1]:
		var leg:=c+X*.411*s
		soft(leg-Y*.093,Vector3(.386,.341,.391),VERMILION,.117)
		soft(leg-Y*.356,Vector3(.401,.263,.421),NICKEL,.047)
		soft(leg-Y*.218,Vector3(.411,.109,.431),SUN,.029)
		mark(leg+Vector3(.019*s,-.674,.01),"zap",.141,GLOW_A)
	var cable:=c+Y*.594
	drum(cable,Y,.161,.253,SLATE)
	arc(cable+Y*.211,Z,.147,.059,SUN)
	soft(c-Y*.963,Vector3(1.394,.203,.503),IRON,.063)
	stripes(c+Vector3(.0,-.969,.253),1.146,.119,I,6)

func hook_suspend():
	pose(-29,21,-4)
	var seat:=Vector3(.0,-.441,.106)
	soft(seat,Vector3(1.079,.246,.977),SLATE,.09)
	soft(seat+Y*.133,Vector3(.991,.197,.904),ORANGE,.073)
	var back:=seat+Vector3(.0,.463,-.436)
	soft(back,Vector3(.986,.896,.261),STORM,.101,Basis(X,-.116))
	soft(back+Z*.129,Vector3(.863,.751,.173),SEA,.074,Basis(X,-.116))
	for s:float in [-1,1]:
		var bar:=seat+Vector3(s*.493,.331,.0)
		soft(bar,Vector3(.133,.118,.91),NICKEL,.038)
		rod(bar+Z*.312,bar+Z*.312-Y*.321,.046,IRON)
		hose([bar+Z*.361-Y*.354,bar+Vector3(.0,.141,.373),
			Vector3(.196*s,.832,.032),bar+Vector3(.0,.143,-.377),bar-Z*.377-Y*.329],.031,HONEY)
		beam(back+Vector3(.273*s,.353,.197),seat+Vector3(.084*s,.281,.114),.096,.051,DARK,.019)
		pin(bar+Z*.438,I,.094,SEA)
	soft(seat+Vector3(.0,.27,.112),Vector3(.251,.171,.096),FIRE,.031)
	drum(Vector3(.0,.847,.031),X,.069,.551,STORM)
	arc(Vector3(.0,.97,.031),Z,.127,.047,GOLD)
	stripes(seat+Vector3(.0,.0,.491),.79,.139)

func hook_hammer():
	pose(-29,19,-28)
	var c:=Y*.337
	soft(c,Vector3(.883,.824,.733),ORANGE,.119)
	soft(c+Y*.329,Vector3(.946,.17,.786),STORM,.054)
	drum(c+Y*.478,Y,.249,.157,NICKEL)
	arc(c+Y*.701,Z,.179,.063,SUN,0,TAU,22)
	for s:float in [-1,1]:
		soft(c+X*.421*s,Vector3(.133,.634,.679),IRON,.049)
		soft(c+X*.461*s,Vector3(.139,.531,.343),SEA,.034)
	vent(c+Z*.37,I,.492,.317,3,NICKEL)
	drum(c-Y*.472,Y,.419,.253,SLATE)
	drum(c-Y*.588,Y,.351,.141,SUN)
	for j in 3:
		drum(c-Y*(.677+.089*j),Y,.331-j*.031,.083,IRON if j!=1 else STEEL2,.019)
	drum(c-Y*.941,Y,.153,.351,NICKEL)
	cyl(c-Y*1.214,-Y,.154,.262,STEEL2,7,.011)
	for s:float in [-1,1]:
		dash(c+Vector3(.486*s,-.808,.08),Basis(Z,-PI*.5),.173,GLOW_B)
		mark(c+Vector3(.29*s,-1.277,.026),"spark",.096,GLOW_D)

func hook_step():
	pose(-36,27,-4)
	# Съёмные скобы с площадками и двумя рейками крепления.
	for s:float in [-1,1]:
		var c:=Vector3(.446*s,.0,-.183)
		soft(c,Vector3(.178,1.738,.218),SLATE,.054)
		for y:float in [-.717,.724]:
			soft(c+Y*y,Vector3(.264,.179,.236),ORANGE,.046)
			bolt(c+Z*.129+Y*y,Z,.058,NICKEL)
	for j in 3:
		var y:=-.564+.515*j
		hose([Vector3(-.442,y,-.211),Vector3(-.454,y,.167),Vector3(-.367,y,.302),
			Vector3(.376,y,.302),Vector3(.466,y,.211),Vector3(.443,y,-.211)],.074,NICKEL)
		soft(Vector3(.0,y,.287),Vector3(.676,.146,.299),SEA,.037)
		for i in 5:
			soft(Vector3(-.251+.126*i,y+.071,.288),Vector3(.036,.039,.249),DARK,.012)
		stripes(Vector3(.0,y,.441),.573,.109,I,4)
	for j in 2:
		dash(Vector3(.911,j*.28-.177,.041),Basis(Z,PI*.5),.226,GLOW_A)

func hook_sling():
	pose(-13,15,19)
	# Стальная муфта карабина и двойная лента на петле.
	var c:=Vector3(-.173,.347,.103)
	var points:=[Vector3(.399,.216,0),Vector3(.396,.299,0),Vector3(.366,.388,0),
		Vector3(.293,.461,0),Vector3(.179,.499,0),Vector3(-.081,.513,0),
		Vector3(-.24,.473,0),Vector3(-.342,.349,0),Vector3(-.374,.237,0),
		Vector3(-.366,-.182,0),Vector3(-.31,-.337,0),Vector3(-.192,-.426,0),
		Vector3(-.037,-.481,0),Vector3(.067,-.461,0),Vector3(.144,-.387,0),
		Vector3(.209,-.26,0)]
	var clipped:=[]
	for p:Vector3 in points:
		clipped.append(c+p)
	hose(clipped,.098,ORANGE,16)
	var segment:Vector3=clipped[0]-clipped[-1]
	rod(clipped[0],clipped[-1],.083,STEEL2,18)
	drum(clipped[0].lerp(clipped[-1],.43),segment,.134,.287,IRON,.029)
	for j in 3:
		drum(clipped[0].lerp(clipped[-1],.274+j*.153),segment,.141,.041,NICKEL,.009)
	bolt(clipped[-1]+Z*.098,Z,.056,DARK)
	var strap:=c+Vector3(.0,-.476,.0)
	var loop:=[]
	for i in 29:
		var t:=float(i)/28.
		loop.append(strap+Vector3(.194*sin(t*TAU)+.677*pow(sin(t*PI),2),-.264+.245*sin(t*TAU)-.592*pow(sin(t*PI),2),.062))
	hose(loop,.092,LAGOON,14)
	hose([strap+Vector3(.014,-.247,.0),strap+Vector3(-.056,-.149,.124),strap+Vector3(-.084,-.021,.151),
		strap+Vector3(-.067,.132,.093),strap+Vector3(.031,.153,-.014),
		strap+Vector3(.041,.059,-.119),strap+Vector3(.086,-.197,-.107)],.067,SEA,12)
	soft(strap+Vector3(.016,-.234,.004),Vector3(.357,.211,.366),STORM,.041,Basis(Z,.396))
	stripes(strap+Vector3(.013,-.229,.191),.283,.126,Basis(Z,.396),3)
