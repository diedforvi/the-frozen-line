extends "res://train/tools/relics/museum.gd"

func punch():
	pose(-18,24,28)
	# Стальной компостер с бакелитовыми накладками. Билет зажат между губками.
	for side:float in [-1,1]:
		var begin:=Vector3(-.211,.064*side,.0)
		var end:=Vector3(.442,.237*side,0)
		beam(begin,end,.211,.207,NICKEL,.037)
		var p := Vector3(.772,.315*side,.014)
		var b:=Basis(Z,.237*side)
		soft(p,Vector3(.992,.243,.337),LACQUER if side>0 else WINE,.106,b)
		soft(p+Z*.137,Vector3(.826,.137,.095),0xb14b2a,.03,b)
		for j in 5:
			box(p+Z*.191+b.x*(.092*j-.161),Vector3(.023,.126,.024),HAZEL,.008,b)
		for s:float in [-1,1]:
			bolt(p+Z*.193+b.x*.328*s,Z,.034,GOLDEN)
		beam(Vector3(-.278,.071*side,.0),Vector3(-.537,.174*side,.0),.259,.217,STEEL2,.035)
		soft(Vector3(-.713,.211*side,0),Vector3(.574,.173,.398),NICKEL,.066)
		box(Vector3(-.889,.144*side,0),Vector3(.183,.088,.339),SLATE,.012)
	var stud:=Vector3(-.233,0,.027)
	drum(stud,Z,.242,.337,IRON,.038)
	drum(stud+Z*.116,Z,.193,.223,GOLDEN,.043)
	drum(stud+Z*.208,Z,.131,.083,DEEP_TEAL,.026)
	star(stud+Z*.254,.106,GOLD_LIGHT)
	drum(Vector3(-.843,.099,0),Y,.051,.172,CU,.017)
	arc(Vector3(.192,.014,-.029),Z,.139,.028,GOLDEN,-1.439,1.479,19)
	var b:=Basis(X,-PI*.5)*Basis(Z,-.349)
	var q:=Vector3(-1.051,.002,.259)
	box(q,Vector3(.62,.753,.029),PARCHMENT,.012,b)
	border(q+b.z*.017,.551,.687,.021,LACQUER,b)
	foil(q+b*Vector3(0,.177,.019),.474,.173,VERMILION,b)
	stamp(q+b*Vector3(0,-.116,.019),"07",.196,DEEP_TEAL,.392,b,true)
	for j in 3:
		drum(q+b*Vector3(-.133+.128*j,.169,.022),b.z,.039,.006,HAZEL,.002,12)

func ticket():
	pose(8,15,12)
	# Перфорация с правой стороны, контрольный отрывной корешок.
	var col:=0xf3cb8a
	var outline:=[-1.159,.516,-1.099,.58,1.124,.58,1.194,.509,1.194,.111,1.119,.061,1.102,0,
		1.117,-.061,1.194,-.121,1.194,-.517,1.132,-.58,-1.099,-.58,-1.159,-.516,-1.159,-.117,
		-1.091,-.058,-1.079,0,-1.091,.058,-1.159,.117]
	contour(O,outline,.067,col)
	var p:=Z*.036
	border(p,2.123,1.051,.021,HAZEL)
	var main:=p-X*.234
	border(main,1.568,.947,.013,LACQUER)
	foil(main+Y*.326+Z*.002,1.53,.237,LACQUER)
	stamp(main+Y*.326+Z*.005,"ПОЛЯРНАЯ СТРЕЛА",.114,PORCELAIN,1.449,I,true)
	stamp(main+Y*.129,"ПЕРВЫЙ  РЕЙС",.066,HAZEL,1.261)
	stamp(main-Y*.017,"ИНЕЙ  —  ЗАРЕЧЬЕ",.115,DEEP_TEAL,1.411,I,true)
	for a:float in [-1,1]:
		foil(main+Vector3(.548*a,.121,0),.282,.011,HAZEL)
		star(main+Vector3(.628*a,-.328,.017),.078,LACQUER)
	foil(main-Y*.146,1.403,.017,HAZEL)
	stamp(main-Y*.261,"БИЛЕТ  № 0001",.083,HAZEL,1.019,I,true)
	stamp(main-Y*.381,"СЕВЕРНАЯ МАГИСТРАЛЬ",.063,HAZEL,1.012)
	var stub:=Vector3(.811,0,.039)
	foil(stub,.402,.96,DEEP_TEAL)
	stamp(stub+Y*.34+Z*.006,"ПОЕЗД",.063,PORCELAIN,.316)
	stamp(stub+Y*.11+Z*.006,"07",.221,GOLD_LIGHT,.344,I,true)
	crest(stub-Y*.166+Z*.01,.074)
	stamp(stub-Y*.386+Z*.006,"1 КЛ.",.071,PORCELAIN,.279)
	for i in 12:
		cyl(Vector3(.576,.505-i*.092,.041),Z,.018,.013,HAZEL,8)
	for s:float in [-1,1]:
		for i in 5:
			cyl(Vector3(-1.102,(.174+.071*i)*s,.041),Z,.026,.004,0x684327,10)
	for h:float in [-.42,.006,.42]:
		foil(main+Vector3(-.709,h,.002),.038,.017,GOLDEN)

func letter():
	pose(-16,12,-7)
	var p:=Vector3(0,-.233,0)
	soft(p,Vector3(1.952,1.073,.107),PARCHMENT,.037)
	contour(p-Z*.028,[-.962,.481,-.064,1.20,.072,1.20,.954,.481],.051,0xd18d56)
	var b:=Basis(Z,.246)
	var page:=Vector3(-.043,.31,.069)
	box(page,Vector3(1.416,1.142,.022),PORCELAIN,.009,b)
	border(page+b.z*.014,1.363,1.07,.008,0xbca16e,b)
	stamp(page+b*Vector3(-.221,.394,.021),"МАЯК",.109,DEEP_TEAL,.668,b,true)
	paper_notes(page+b*Vector3(-.212,.233,.021),.8,4,.098,0x825c43,b)
	var t:=page+b*Vector3(.433,.153,.022)
	foil(t,.419,.618,FROST,b)
	foil(t-b.y*.261+b.z*.002,.419,.112,OCEAN,b)
	relief(t+b.z*.006,[-.128,-.24,-.064,.161,.06,.161,.129,-.24],1.,PORCELAIN,b,.004)
	for j in 2:
		foil(t+b*Vector3(0,-.134+j*.165,.009),.198-j*.049,.072,LACQUER,b)
	foil(t+b*Vector3(0,.16,.012),.144,.091,GOLDEN,b)
	relief(t+b.z*.016,[-.116,.212,0,.284,.117,.212],1.,LACQUER,b,.004)
	var top:=p+Z*.117
	contour(top,[-.972,.476,-.801,.489,.0,.074,.873,.489,.969,.473,.969,-.509,-.971,-.511],.041,ALMOND)
	for s:float in [-1,1]:
		line2(top+Z*.025,Vector2(.94*s,-.467),Vector2(.181*s,.129),.021,0xbd8656)
		for i in 7:
			foil(top+Vector3(.903*s,-.397+.13*i,.027),.074,.089,LACQUER if i%2 else MARINE,Basis(Z,-.231))
	var seal:=p+Vector3(0,.029,.141)
	drum(seal,Z,.237,.066,LACQUER,.038,24)
	drum(seal+Z*.047,Z,.196,.073,CHERRY,.026,24)
	ring(seal+Z*.08,Z,.155,.018,.023,WINE,24)
	star(seal+Z*.097,.13,GOLD_LIGHT)
	stamp(top+Vector3(0,-.378,.031),"ПОЛЯРНАЯ   ПОЧТА",.077,LACQUER,.898,I,true)
	for j in 3:
		foil(top+Vector3(-.516,-.011-.041*j,.031),.327,.013,0xb58767)

func watch():
	pose(-16,13,-13)
	var c:=Vector3(-.131,-.037,0)
	drum(c,Z,.747,.349,GOLDEN,.102,52)
	arc(c+Z*.13,Z,.679,.069,GOLD_LIGHT,0,TAU,54)
	drum(c+Z*.17,Z,.642,.053,WINE,.021,48)
	drum(c+Z*.198,Z,.606,.037,PORCELAIN,.014,56)
	var dial:=c+Z*.221
	radial(dial,.578,60,HAZEL,.011,.029)
	radial(dial,.581,12,HAZEL,.023,.042)
	ring(dial,Z,.414,.008,.003,GOLDEN,48)
	var numerals:=["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"]
	for i in 12:
		var v:=Y.rotated(Z,-i*TAU/12)
		stamp(dial+v*.47,numerals[i],.091,DARK,.121)
	stamp(dial+Y*.277,"СТРЕЛА",.044,LACQUER,.311)
	var micro:=dial-Y*.259
	ring(micro,Z,.117,.009,.012,PATINA,32)
	radial(micro,.091,10,PATINA,.009,.022)
	rod(micro,micro+Vector3(.052,-.066,.018),.009,LACQUER)
	for j in 2:
		var b:=Basis(Z,1.362 if j==0 else -.733)
		var h:=.316 if j==0 else .412
		relief(dial+Z*(.017+j*.018),[-.063,-.143,-.067,.421,-.114,.606,0,1,.114,.606,.067,.421,.063,-.143],
			h,DEEP_TEAL,b)
	drum(dial+Z*.061,Z,.063,.071,GOLDEN,.021,14)
	drum(c+Y*.738,Y,.103,.154,GOLDEN)
	arc(c+Y*.941,Z,.164,.039,GOLD_LIGHT,0,TAU,26)
	drum(c+Y*.816,Y,.144,.097,PATINA)
	for i in 16:
		drum(c+Y*.818+X.rotated(Y,TAU*i/16.)*.14,Y,.014,.078,GOLD_LIGHT,.006,6)
	var links:=[]
	for i in 17:
		var t:=float(i)/16.
		links.append(c+Vector3(.164+.867*t+.174*sin(t*PI),.976+.076*sin(t*TAU)-1.21*pow(t,1.58),.002))
	for i in 9:
		var theta:=i*.451
		links.append(c+Vector3(1.034+.199*(1.-cos(theta)),-.239-.268*sin(theta),.009))
	link_chain(links,.065,GOLD_LIGHT)

func tea():
	pose(-16,23,-4)
	# Чай с лимоном. Мерцание стекла на верхней кромке и отражение в ложке.
	var tea_col:=0xbc4e14
	drum(O+Y*.018,Y,.525,1.412,tea_col,.034,14)
	drum(O+Y*.716,Y,.515,.033,0x842817,.01,48)
	ring(Y*.751,Y,.539,.017,.067,0xccdecd,48)
	arc(Y*.787,Y,.536,.019,BRIGHT,0.,TAU,48)
	arc(Y*.734,Y,.484,.009,0xf79a37,-.46,1.88)
	arc(Y*.729,Y,.431,.009,0xffbc53,2.,2.8)
	for i in 12:
		var b:=Basis(Y,TAU*i/12.)
		var h:=.527
		foil(b.z*h+Y*.521,.019,.313,0xff9951,b)
		if i%3==1:
			foil(b.z*h+b.x*.061+Y*.548,.061,.274,0xf2be85,b)
			foil(b.z*h+b.x*.103+Y*.567,.012,.318,0xfff0ce,b)
		if i%3==0:
			foil(b.z*h+Y*.651,.086,.051,0xffcd86,b)
	var slice_p:=Vector3(.171,.751,.094)
	var top:=Basis(X,-1.47)
	drum(slice_p,top.z,.248,.082,ORANGE,.025)
	drum(slice_p+top.z*.031,top.z,.226,.029,ALMOND,.008)
	for j in 8:
		var a:=top*Basis(Z,.7854*j)
		relief(slice_p+top.z*.046,[-.009,.033,-.061,.174,-.049,.193,.038,.193,.064,.175,.008,.033],1.,
			0xffb92c if j%2==0 else 0xffd743,a,.005)
	var spoon:=Vector3(-.292,.722,.047)
	var dir:=Vector3(-.339,.924,-.17).normalized()
	var ornament:=Basis(Z,.354)*Basis(X,-.129)
	rod(spoon-dir*.247,spoon+dir*.591,.031,NICKEL,14)
	orb(spoon+dir*.551,Vector3(.078,.149,.033),NICKEL,ornament)
	leaf(spoon+dir*.551+ornament.z*.037,.214,.097,GOLD_LIGHT,ornament)
	# Подстаканник. Цветная эмаль между серебряными лентами.
	lathe(O,Y,[-.792,0.,-.792,.613,-.771,.653,-.718,.657,-.673,.623,-.614,.558,
		-.55,.563,-.55,.59,-.517,.59,-.51,0.],NICKEL,48)
	arc(Y*-.718,Y,.646,.022,GOLDEN,0,TAU,48)
	drum(Y*-.161,Y,.552,.771,DEEP_TEAL,.019,48)
	for y in [-.541,-.447,.188,.243]:
		arc(Y*y,Y,.561,.023,NICKEL,0,TAU,42)
	for i in 20:
		var b:=Basis(Y,i*TAU/20.)
		var p:=b.z*.561
		arc(p+Y*.229,b.z,.086,.021,NICKEL,.09,3.051,11)
		drum(p+Y*.238,b.z,.046,.017,GOLDEN,.007,12)
		rod(p-Y*.409,p-Y*.223,.031,STEEL2)
		for s:float in [-1,1]:
			leaf(p-Y*.137,.497,.104,NICKEL,b*Basis(Z,.321*s))
		orb(p-Y*.117,Vector3(.047,.063,.029),GOLDEN,b,10)
	var c:=Vector3(.0,-.078,.53)
	drum(c,Z,.369,.113,GOLDEN,.037)
	arc(c+Z*.046,Z,.332,.036,NICKEL)
	drum(c+Z*.067,Z,.308,.038,0x1b4c83)
	mark(c+Z*.096,"ice",.26,BRIGHT)
	orb(c+Z*.119,Vector3(.063,.063,.026),GOLD_LIGHT)
	# Полированная скоба.
	var points:=[Vector3(.503,.194,.0),Vector3(.643,.283,.0),Vector3(.794,.281,.0),
		Vector3(.926,.228,.0),Vector3(.988,.113,.0),Vector3(.98,.017,.0),Vector3(.941,-.114,.0),
		Vector3(.733,-.461,.0),Vector3(.664,-.521,.0),Vector3(.559,-.502,.0)]
	hose(points,.053,NICKEL,16)
	arc(Vector3(.748,.308,.0),Z,.138,.029,GOLDEN,.322,3.142,14)
	for i in [0,9]:
		drum(points[i],X,.098,.134,GOLD_LIGHT)

func chess():
	pose(23,45,-4)
	# Доска раскрыта. Материалы фигур — кость и морёный граб.
	for s:float in [-1,1]:
		var p:=X*.523*s
		soft(p-Y*.038,Vector3(1.047,.212,2.091),0x642e24,.024)
		soft(p+Y*.064,Vector3(1.037,.09,2.091),RED_OAK,.028)
		box(p+Y*.11,Vector3(.927,.013,1.852),DARK)
		for dir:float in [-1,1]:
			soft(p+Vector3(.47*s,-.028,.961*dir),Vector3(.126,.218,.193),GOLDEN,.018)
			soft(p+Vector3(.399*s,-.028,1.008*dir),Vector3(.231,.214,.09),GOLDEN,.012)
			bolt(p+Vector3(.371*s,-.01,1.058*dir),Z*dir,.027,PATINA)
			soft(p+Z*1.042*dir+Y*.022,Vector3(.214,.121,.046),GOLD_LIGHT,.018)
			orb(p+Z*1.069*dir+Y*.022,Vector3(.048,.031,.013),PATINA)
		for k in 6:
			foil(p+Vector3(.038*(k%3),-.04-k*.013,1.046),.661-k*.097,.004,0x8c3d21)
	for i in 8:
		for j in 8:
			var p:=Vector3((i-3.5)*.229,.126,(j-3.5)*.229)
			box(p,Vector3(.229,.019,.229),0x4a2421 if (i+j)%2 else 0xfad491,.001)
	for f:float in [-.773,.782]:
		drum(Vector3(.0,-.04,f),Z,.058,.344,PATINA)
		for j in 3:
			drum(Vector3(0,-.04,f+.107*(j-1)),Z,.067,.088,GOLDEN)
	var b:=Basis(X,-PI*.5)
	border(Y*.119,1.889,1.889,.013,GOLD_LIGHT,b)
	for j in 8:
		stamp(Vector3(-.805+.229*j,.122,.976),"ABCDEFGH"[j],.05,PARCHMENT,.061,b)
		stamp(Vector3(-.976,.122,.805-.229*j),str(1+j),.051,PARCHMENT,.061,b)
	_piece(4,5,true,2)
	_piece(2,6,true,0)
	_piece(3,3,true,0)
	_piece(7,6,true,1)
	_piece(1,2,false,1)
	_piece(4,1,false,2)
	_piece(6,2,false,0)
	_piece(2,1,false,0)

func _piece(file:int,row:int,bone:bool,kind:int):
	var p:=Vector3((file-3.5)*.229,.136,(row-3.5)*.229)
	var col:=PORCELAIN if bone else 0x182338
	var stem:float=[.192,.234,.318][kind]
	lathe(p,Y,[0.,0.,0.,.081,.013,.099,.037,.099,.066,.071,.074,.073,
		.079,.066,.109,.054,stem-.013,.038,stem,.069,stem+.022,.074,stem+.039,.048,stem+.043,0.],col,22)
	arc(p+Y*.055,Y,.081,.009,GOLDEN,0.,TAU,16)
	if kind==0:
		orb(p+Y*(stem+.092),Vector3.ONE*.064,col,I,16)
	elif kind==1:
		var crown:=p+Y*stem
		drum(crown+Y*.041,Y,.087,.063,col,.009,20)
		for j in 5:
			var q:=Basis(Y,j*TAU/5.)
			soft(crown+q.z*.057+Y*.088,Vector3(.041,.045,.054),col,.006,q)
	else:
		var crown:=p+Y*(stem+.029)
		cyl(crown+Y*.042,Y,.043,.09,col,18,.084)
		arc(crown+Y*.089,Y,.078,.012,GOLDEN,0,TAU,18)
		orb(crown+Y*.113,Vector3(.052,.064,.052),col)
		rod(crown+Y*.142,crown+Y*.216,.014,GOLD_LIGHT)
		rod(crown+Y*.187-X*.04,crown+Y*.187+X*.04,.013,GOLD_LIGHT)

func whistle():
	pose(-29,28,-19)
	# Медная улитка со сплющенным мундштуком и плетёным витым шнуром.
	var p:=Vector3(-.311,.116,0)
	drum(p,Z,.469,.611,CU,.063,48)
	soft(p+Vector3(.677,.297,0),Vector3(1.233,.272,.537),CU,.052)
	var tip:=p+Vector3(1.242,.297,0)
	soft(tip,Vector3(.157,.261,.554),PATINA,.053)
	soft(tip+X*.051,Vector3(.083,.303,.579),GOLDEN,.031)
	soft(tip+X*.101,Vector3(.037,.129,.421),DARK,.017)
	soft(tip+X*.122,Vector3(.013,.079,.356),BLACK,.005)
	var cut:=p+Vector3(.357,.438,.0)
	soft(cut,Vector3(.359,.027,.41),WINE,.012)
	soft(cut+Y*.018,Vector3(.241,.019,.386),BLACK,.008)
	soft(cut-X*.128+Y*.019,Vector3(.103,.023,.404),GOLDEN,.007,Basis(Z,-.277))
	for s:float in [-1,1]:
		var f:=p+Z*.3*s
		arc(f,Z,.417,.036,GOLDEN,0,TAU,48)
		drum(f+Z*.013*s,Z,.342,.064,PATINA,.016,42)
		drum(f+Z*.033*s,Z,.314,.048,CU,.017,42)
		ring(f+Z*.056*s,Z,.275,.011,.014,GOLD_LIGHT,42)
		for j in 3:
			bolt(f+Z*.038*s+Y.rotated(Z,TAU*j/3.)*.375,Z*s,.028,GOLD_LIGHT)
	crest(p+Vector3(0,.106,.363),.084,GOLD_LIGHT,WINE)
	stamp(p+Vector3(0,-.093,.361),"07",.127,WINE,.229,I,true)
	stamp(p+Vector3(.829,.295,.277),"СЕВЕР",.106,HAZEL,.501,I,true)
	soft(p-X*.462,Vector3(.124,.24,.192),PATINA,.032)
	arc(p-X*.586,Z,.127,.038,GOLD_LIGHT)
	arc(p-X*.719,X,.106,.032,GOLDEN)
	var pts:=[]
	for i in 47:
		var t:=float(i)/46.
		var a:=PI*t
		pts.append(Vector3(-1.138+.934*pow(sin(a),2.6)-.437*sin(2*a),
			-.139-.861*sin(a)*sin(a)-.196*sin(2*a),.033+.061*cos(a)))
	for j in 2:
		var plait := []
		for i in pts.size():
			var tangent:Vector3=(pts[mini(i+1,pts.size()-1)]-pts[maxi(0,i-1)]).normalized()
			plait.append(pts[i]+Z.rotated(tangent,j*PI+1.141*i)*.022)
		hose(plait,.033,LACQUER if j else VERMILION)
	hose([pts[46],Vector3(-1.123,-.023,-.082),Vector3(-1.053,.112,-.099),Vector3(-1.041,.124,.091),pts[0]],.044,LACQUER)
	drum(Vector3(-1.138,-.141,.017),Y,.126,.184,GOLDEN,.024)
	for y in [-.102,-.184]:
		arc(Vector3(-1.138,y,.017),Y,.126,.011,PATINA)

func fox():
	pose(-7,13,2)
	# Лиса с фарфоровым нагрудником и кобальтовой веточкой у основания.
	var red:=0xf47126
	var ochre:=0xe95a1c
	var dark:=0x34263a
	drum(Vector3(.015,-.765,.028),Y,.731,.128,GOLDEN,.044,44)
	drum(Vector3(.015,-.709,.028),Y,.717,.106,0x235589,.042,44)
	drum(Vector3(.015,-.663,.028),Y,.689,.055,PORCELAIN,.023,44)
	var tail:=[Vector3(.184,-.453,-.039),Vector3(.451,-.511,-.035),Vector3(.634,-.468,-.085),
		Vector3(.761,-.343,-.123),Vector3(.857,-.142,-.164),Vector3(.886,.033,-.161),Vector3(.901,.186,-.158)]
	taper(tail,[.061,.168,.201,.234,.19,.175,.119],ochre,24)
	taper([Vector3(.853,.014,-.167),Vector3(.901,.109,-.158),Vector3(.883,.216,-.129),Vector3(.83,.358,-.099),
		Vector3(.784,.421,-.062),Vector3(.722,.478,-.047)],[.115,.17,.148,.085,.043,.005],PORCELAIN,24)
	var base:=Vector3(-.147,-.251,.037)
	orb(base,Vector3(.46,.456,.34),ochre,I,34)
	orb(base+Y*.183,Vector3(.367,.529,.344),red,I,32)
	for sign_x:float in [-1,1]:
		var f:=base+X*.17*sign_x
		orb(f+Vector3(.18*sign_x,-.159,.061),Vector3(.183,.246,.239),red,I,24)
		orb(f+Vector3(.009*sign_x,-.109,.306),Vector3(.111,.299,.113),ochre,Basis(Z,-.071*sign_x),22)
		orb(f+Vector3(.03*sign_x,-.294,.328),Vector3(.112,.118,.125),dark,I,22)
		orb(f+Vector3(.029*sign_x,-.345,.393),Vector3(.122,.071,.153),PORCELAIN,I,22)
		for i in 2:
			orb(f+Vector3(.071*sign_x-.068*sign_x*i,-.336,.516),Vector3(.008,.028,.021),GOLDEN)
	orb(base+Vector3(0,.204,.273),Vector3(.251,.366,.139),PORCELAIN,I,26)
	var head:=Vector3(-.141,.494,.129)
	var b:=Basis(Z,.124)*Basis(Y,-.097)*Basis(X,-.068)
	orb(head,Vector3(.544,.399,.382),red,b,40)
	for s:float in [-1,1]:
		var ear:=head+b*Vector3(.304*s,.19,.01)
		var be:=b*Basis(Z,-.351*s)
		# Уши выполнены как плавные конусы с мягкими носиками.
		lathe(ear,be.y,[-.052,.019,-.041,.213,.008,.222,.111,.193,.227,.157,.333,.101,
			.406,.064,.439,.032,.448,.008,.45,0.],red,22)
		var tip:=ear+be.y*.343
		lathe(tip,be.y,[-.081,.144,.003,.101,.079,.059,.11,.031,.12,0.],dark,20)
		var inset:=ear+be*Vector3(0,.142,.159)
		orb(inset,Vector3(.103,.192,.042),0xffbd8c,be*Basis(X,-.421),22)
		orb(inset+be.z*.018,Vector3(.059,.127,.041),0x914232,be*Basis(X,-.421),20)
		var cheek:=head+b*Vector3(.244*s,-.133,.239)
		var bc:=b*Basis(Z,.352*s)*Basis(Y,.288*s)
		orb(cheek,Vector3(.311,.132,.124),PORCELAIN,bc,28)
		orb(cheek+bc.x*.063*s-bc.y*.071,Vector3(.192,.071,.105),PORCELAIN,bc,24)
		var eye:=head+b*Vector3(.202*s,.024,.352)
		orb(eye,Vector3(.039,.065,.028),dark,b*Basis(Y,s*.284),20)
		orb(eye+b*Vector3(-.007,.019,.024),Vector3.ONE*.014,GLOW_I,I,12)
		orb(eye+b*Vector3(.022*s,.09,-.022),Vector3(.064,.017,.024),PORCELAIN,b*Basis(Z,.238*s),18)
		orb(cheek+b*Vector3(.084*s,.031,.112),Vector3(.049,.021,.009),0xff9975,bc,14)
	orb(head+b*Vector3(0,-.189,.294),Vector3(.164,.126,.19),PORCELAIN,b,26)
	orb(head+b*Vector3(0,-.119,.32),Vector3(.121,.112,.156),red,b,24)
	orb(head+b*Vector3(0,-.145,.471),Vector3(.082,.053,.054),dark,b,24)
	orb(head+b*Vector3(-.018,-.133,.516),Vector3(.026,.012,.008),BRIGHT,b)
	arc(base+Y*.355,Y,.339,.032,0x235589,0.,TAU,32)
	var collar:=base+Vector3(.0,.285,.427)
	drum(collar,Z,.109,.04,GOLD_LIGHT)
	drum(collar+Z*.019,Z,.087,.031,0x145987)
	star(collar+Z*.037,.067,PORCELAIN)
	for j in 5:
		var b2:=Basis(Y,(j-2.)*.38)
		orb(Vector3(.015,-.716,.028)+b2.z*.716,Vector3(.051,.031,.008),GOLDEN,b2,12)
