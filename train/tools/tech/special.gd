extends "res://train/tools/tech/plant.gd"

func steel():
	pose(-33,23,21)
	# Сменная стальная кромка с двухступенчатым спуском.
	var plate := [-1.,.352,.868,.352,1.,.221,1.,-.321,.908,-.42,-.903,-.42,-1.,-.313]
	contour(O,plate,.237,IRON)
	soft(Vector3(-.052,.286,-.017),Vector3(1.953,.288,.379),SLATE,.072)
	box(Vector3(-.051,.307,.176),Vector3(1.819,.117,.07),VERMILION,.024)
	var slope := Basis(X,-.414)
	box(Vector3(0,-.091,.164),Vector3(1.964,.496,.098),STEEL2,.032,slope)
	box(Vector3(0,-.342,.209),Vector3(1.938,.157,.082),NICKEL,.026,Basis(X,.443))
	box(Vector3(0,-.405,.196),Vector3(1.933,.052,.096),BRIGHT,.016,Basis(X,.491))
	for j in 4:
		var x := -.718+.458*j
		bolt(Vector3(x,.044,.171),slope.z,.103,SUN)
	for s: float in [-1,1]:
		var p := Vector3(.614*s,.547,-.084)
		soft(p,Vector3(.34,.436,.229),SLATE2,.071)
		drum(p+Z*.13,Z,.109,.055,IRON,.019,20)
		drum(p+Z*.173,Z,.061,.041,DARK,.019,16)
	mark(Vector3(.586,-.272,.285),"spark",.206,GLOW_I)
	mark(Vector3(.807,-.19,.259),"spark",.091,GLOW_D)

func filter():
	pose(-22,13,9)
	# Кристаллический фильтр в оправе из латуни.
	drum(Vector3(0,-.661,0),Y,.636,.249,SLATE,.047)
	drum(Vector3(0,-.743,0),Y,.592,.142,SUN,.046)
	drum(Vector3(0,-.496,0),Y,.672,.093,HONEY,.023)
	drum(Vector3(0,-.378,0),Y,.512,.242,INDIGO,.055)
	shard(Vector3(-.067,-.254,0),.467,1.173,Basis(Y,.547),true)
	shard(Vector3(.219,-.306,.152),.264,.851,Basis(Z,-.436))
	shard(Vector3(-.304,-.368,.185),.218,.773,Basis(Z,.289)*Basis(Y,.117))
	for s: float in [-1,1]:
		var x := .584*s
		hose([Vector3(x,-.471,-.006),Vector3(x,.197,-.017),Vector3(.53*s,.51,-.059),Vector3(.42*s,.699,-.092)],.065,SUN)
		drum(Vector3(x,-.301,-.009),Y,.097,.237,STEEL2,.019,16)
		drum(Vector3(.417*s,.697,-.083),Y,.071,.148,IRON,.027)
	drum(Y*.734,Y,.481,.141,SUN,.047)
	drum(Y*.866,Y,.379,.164,SLATE,.033)
	drum(Y*.957,Y,.228,.095,NICKEL,.029)
	drum(Y*.999,Y,.136,.021,MARINE,.01)
	for x:float in [-.283,0.,.283]:
		var v := Vector3(x,-.658,sqrt(.638*.638-x*x))
		drum(v,Vector3(x,0.,v.z),.067,.041,GLOW_A,.023,12)
	mark(Vector3(.232,.173,.455),"spark",.19,GLOW_I)

func sonar():
	pose(18,16,-7)
	soft(Vector3(0,-.115,-.15),Vector3(1.448,.659,.717),SLATE,.109)
	soft(Vector3(0,-.377,-.071),Vector3(1.423,.236,.834),LAGOON,.074)
	for i in 3:
		soft(Vector3(0,-.021+i*.114,-.106),Vector3(.672,.056,.787),STEEL2,.018)
	for s: float in [-1,1]:
		var n := Vector3(s*.326,.093,1.).normalized()
		var p := Vector3(.428*s,.016,.047)
		drum(p,n,.368,.447,IRON,.048)
		cyl(p+n*.214,n,.33,.278,ORANGE,28,.413)
		drum(p+n*.377,n,.444,.133,SUN,.029,32)
		drum(p+n*.422,n,.399,.103,DARK,.044)
		ring(p+n*.467,n,.342,.094,.035,MARINE,30)
		drum(p+n*.487,n,.217,.078,LAGOON,.037)
		orb(p+n*.521,Vector3(.113,.111,.063),GLOW_A,Basis(Y,.31*s))
	for j in 2:
		arc(Vector3(0,.153,-.031),Z,.469+j*.224,.067 if j==0 else .058,SKY if j==0 else GLOW_D,.856,2.284,17)
	drum(Vector3(0,.417,-.022),Z,.098,.159,STEEL2,.026,16)

func cutter():
	pose(-38,23,18)
	# Зубчатая кассета двухвенечного ротора.
	drum(O,Z,.532,.841,SLATE,.087)
	for i in 2:
		var c:=Z*(.312-i*.614)
		drum(c,Z,.576,.294,ORANGE,.065)
		for j in 8:
			var b := Basis(Z,TAU*j/8.+i*.366)
			var p := c+b.y*.628
			box(p,Vector3(.274,.262,.312),CU,.036,b*Basis(Z,.351))
			box(p+b.y*.132,Vector3(.269,.114,.321),NICKEL,.016,b*Basis(Z,.351))
			box(p+b*Vector3(.088,.185,0),Vector3(.105,.078,.319),HONEY,.019,b*Basis(Z,.351))
			bolt(p+Z*.163,Z,.043)
		drum(c+Z*.137,Z,.483,.06,CHERRY,.026)
	drum(O,Z,.368,1.141,IRON,.046)
	drum(Z*.557,Z,.271,.131,STEEL2,.034)
	drum(Z*.617,Z,.213,.072,DARK,.028)
	cyl(Z*.652,Z,.16,.045,SUN,6)
	cyl(Z*.681,Z,.084,.013,SLATE,6)

func survey():
	pose(-25,22,-9)
	# Сканер с защитными уголками и отметками последнего фрагмента.
	soft(Vector3(0,-.564,-.139),Vector3(.569,.982,.516),DARK,.127,Basis(X,-.253))
	soft(Vector3(0,-.876,-.081),Vector3(.66,.244,.594),HYACINTH,.074)
	for i in 3:
		soft(Vector3(0,-.467-i*.121,.043),Vector3(.519,.069,.271),SLATE2,.031)
	soft(Vector3(0,.184,-.099),Vector3(1.166,.915,.731),SLATE,.138)
	soft(Vector3(0,.201,.081),Vector3(1.234,.853,.608),INDIGO,.099)
	var screen := Vector3(0,.199,.388)
	soft(screen,Vector3(1.041,.742,.096),SLATE,.045)
	soft(screen+Z*.044,Vector3(.944,.681,.056),0x11373d,.027)
	for s: float in [-1,1]:
		soft(Vector3(s*.537,.303,-.323),Vector3(.219,.627,.771),HYACINTH,.066)
		drum(Vector3(s*.542,.606,-.234),Y,.088,.137,SUN,.026)
		for q:float in [-1,1]:
			box(screen+Vector3(s*.357,q*.168,.092),Vector3(.036,.137,.034),GLOW_B,.007)
			box(screen+Vector3(s*.305,q*.227,.092),Vector3(.139,.033,.031),GLOW_B,.007)
	contour(screen+Z*.099,[-.229,.042,-.13,.205,.117,.216,.223,.053,.141,-.197,-.156,-.194],.042,SKY)
	tri(screen+Vector3(-.224,.049,.137),screen+Vector3(-.128,.208,.137),screen+Vector3(.113,.214,.137),Z,GLOW_D)
	tri(screen+Vector3(-.224,.049,.137),screen+Vector3(-.153,-.19,.137),screen+Vector3(.115,.211,.137),Z,FROST)
	box(screen+Z*.161,Vector3(.86,.033,.041),GLOW_A,.012)
	for i in 3:
		drum(Vector3(-.173+i*.178,.631,-.057),Y,.061,.062,GLOW_A if i==0 else IRON,.019,12)

func post():
	pose(-27,16,3)
	# Крытый почтовый ящик, латунная рукоятка и письмо с сургучом.
	var c := Vector3(0,.301,-.052)
	drum(c,X,.433,1.426,CHERRY,.067,42)
	soft(Vector3(0,-.157,-.063),Vector3(1.438,1.026,.851),VERMILION,.103)
	soft(Vector3(0,-.63,-.063),Vector3(1.54,.169,.947),CHERRY,.053)
	soft(Vector3(0,.353,.331),Vector3(1.291,.233,.233),CHERRY,.067)
	soft(Vector3(0,.307,.426),Vector3(1.102,.128,.145),DARK,.052)
	var m := Vector3(0,-.014,.582)
	var b := Basis(X,-.268)
	soft(m,Vector3(.996,.682,.065),ALMOND,.026,b)
	for s:float in [-1,1]:
		rod(m+b*Vector3(s*.463,.292,.04),m+b*Vector3(0,-.077,.04),.019,CU)
		rod(m+b*Vector3(s*.471,-.296,.036),m+b*Vector3(.137*s,.016,.036),.009,0xc28454)
		soft(Vector3(s*.389,-.728,-.016),Vector3(.168,.24,.698),IRON,.036)
	drum(m+b*Vector3(0,-.078,.047),b.z,.124,.091,VERMILION,.021,16)
	mark(m+b*Vector3(0,-.074,.095),"spark",.071,HONEY,b)
	soft(Vector3(.751,.278,.047),Vector3(.066,.79,.132),SUN,.021)
	soft(Vector3(.755,.661,.174),Vector3(.116,.219,.432),HONEY,.031)
	bolt(Vector3(.806,-.073,.046),X,.105)

func winch():
	pose(-28,17,5)
	# Трос, щеки катушки, редуктор и карабин.
	var c := Y*.349
	drum(c,X,.316,1.558,IRON,.062)
	for j in 10:
		var p := c+X*(j-4.5)*.084
		drum(p,X,.416,.091,STEEL2 if j%2 else NICKEL,.043,28)
	for s:float in [-1,1]:
		var p := c+X*.529*s
		drum(p,X,.562,.169,MARINE,.047)
		drum(p+X*.06*s,X,.543,.089,GLOW_A,.036)
		drum(p+X*.098*s,X,.483,.149,LAGOON,.04)
		drum(p+X*.204*s,X,.379,.124,SLATE,.041)
		cyl(p+X*.298*s,X,.266,.093,SUN,8)
		bolt(p+X*.348*s,X*s,.161,NICKEL)
		soft(p+Vector3(.056*s,-.446,.021),Vector3(.191,.33,.554),DARK,.041)
	soft(Vector3(0,-.211,-.074),Vector3(1.536,.151,.702),MARINE,.042)
	soft(Vector3(0,-.169,.336),Vector3(1.039,.256,.269),SLATE,.066)
	for s:float in [-1,1]:
		drum(Vector3(.397*s,-.176,.475),Z,.069,.073,GLOW_C,.02,16)
	drum(Vector3(0,-.168,.449),X,.097,.567,SUN,.021)
	hose([Vector3(-.094,.599,.298),Vector3(-.094,.482,.389),Vector3(-.094,.347,.419),
		Vector3(-.094,.091,.487),Vector3(-.094,-.196,.548),Vector3(-.094,-.346,.566)],.043,IRON)
	for i in 6:
		var t:=float(i)/6.
		var twist := Vector3(-.094,.293-.534*t,.471+.12*t)
		rod(twist+Vector3(-.029,.026,0),twist+Vector3(.029,-.021,0),.014,NICKEL,7)
	drum(Vector3(-.095,-.374,.573),Y,.113,.237,IRON,.027)
	drum(Vector3(-.094,-.392,.572),Y,.123,.082,GLOW_A,.018)
	var hook := Vector3(-.151,-.771,.589)
	hose([hook+Vector3(.059,.357,0),hook+Vector3(.058,.271,0),hook+Vector3(.142,.217,0),
		hook+Vector3(.237,.12,0),hook+Vector3(.274,.024,0),hook+Vector3(.264,-.099,0),
		hook+Vector3(.222,-.166,0),hook+Vector3(.121,-.241,0),hook+Vector3(.043,-.27,0),
		hook+Vector3(-.082,-.259,0),hook+Vector3(-.185,-.211,0),hook+Vector3(-.266,-.104,0),
		hook+Vector3(-.302,.023,0),hook+Vector3(-.285,.132,0)],.084,SUN,14)
	rod(hook+Vector3(-.297,.113,0),hook+Vector3(.05,.241,0),.027,STEEL2)
	drum(hook+Vector3(.028,.256,.004),Z,.064,.173,CU,.017)
	bolt(hook+Vector3(.028,.256,.104),Z,.036,NICKEL)
	mark(Vector3(.664,.783,.171),"spark",.167,GLOW_I)
	mark(Vector3(-.453,-.41,.551),"spark",.106,GLOW_A)

func geyser():
	pose(-27,19,-3)
	# Теплообменник с пароотводом на двухцилиндровом двигателе.
	soft(Vector3(0,-.406,0),Vector3(1.341,.723,.963),IRON,.107)
	soft(Vector3(0,-.622,-.056),Vector3(1.57,.196,.927),SLATE,.051)
	for s:float in [-1,1]:
		var b := Basis(Z,-.41*s)
		var c := Vector3(.394*s,.048,.002)
		soft(c,Vector3(.528,.706,.72),DARK,.086,b)
		for j in 4:
			box(c+b.y*(j*.112-.113),Vector3(.621,.065,.771),HONEY if j%2 else STEEL2,.024,b)
		soft(c+b.y*.355,Vector3(.633,.197,.747),ORANGE,.047,b)
		soft(c+b.y*.427,Vector3(.586,.089,.641),SUN,.043,b)
		var pipe_base := c+b.y*.489
		drum(pipe_base,b.y,.191,.179,IRON,.025)
		drum(pipe_base+b.y*.096,b.y,.211,.062,GLOW_B,.02)
		hose([c+Vector3(.047*s,.008,.365),c+Vector3(.268*s,-.119,.431),
			c+Vector3(.271*s,-.493,.442),c+Vector3(.169*s,-.602,.401)],.069,CU,14)
		var height := 1.0 if s<0 else .84
		var steam := pipe_base + b.y*.135
		hose([steam,steam+Vector3(.059*s,.098*height,0),steam+Vector3(.071*s,.159*height,0),
			steam+Vector3(-.038*s,.244*height,0),steam+Vector3(-.083*s,.337*height,0)],.073,0xbce7fc)
		orb(steam+Vector3(-.064*s,.314*height,.028),Vector3(.143,.132,.147),0xc7effe)
		orb(steam+Vector3(.069*s,.419*height,-.046),Vector3(.154,.161,.163),0xe6fcff)
		orb(steam+Vector3(-.082*s,.547*height,-.051),Vector3(.111,.107,.108),0xf3ffff)
	var hub := Vector3(0,-.291,.483)
	drum(hub,Z,.447,.229,SLATE,.056)
	arc(hub+Z*.114,Z,.374,.043,GLOW_B)
	for i in 7:
		var b := Basis(Z,i*TAU/7.)
		soft(hub+Z*.116+b.y*.204,Vector3(.141,.221,.112),SUN,.031,b*Basis(Z,.563))
	drum(hub+Z*.164,Z,.153,.11,INDIGO,.032)
	drum(hub+Z*.221,Z,.096,.053,GLOW_A,.023)
	mark(Vector3(-.604,.293,.516),"spark",.131,GLOW_I)
	mark(Vector3(.753,-.284,.561),"spark",.089,GLOW_B)

func relay():
	pose(-18,10,0)
	# Мачта с четырьмя опорами и парой излучающих колец.
	soft(Vector3(0,-.846,0),Vector3(1.048,.221,.898),SLATE,.064)
	soft(Vector3(0,-.753,0),Vector3(.921,.119,.799),INDIGO,.029)
	for s:float in [-1,1]:
		for d:float in [-1,1]:
			var a:=Vector3(s*.344,-.822,d*.261)
			var b:=Vector3(s*.058,.516,d*.048)
			rod(a,b,.067,STEEL2)
			drum(a+Y*.083,Y,.107,.177,SUN,.024,12)
		for i in 3:
			var t:=float(i)/3.
			var u:=float(i+1)/3.
			rod(Vector3(s*lerpf(.321,.086,t),-.654+t*1.148,lerpf(.243,.081,t)),
				Vector3(-s*lerpf(.321,.086,u),-.654+u*1.148,lerpf(.243,.081,u)),.046,HYACINTH)
	for i in 3:
		var y:= -.538+i*.346
		drum(Vector3(0,y,-.066),Y,.198-i*.034,.103,GLOW_A if i==1 else INDIGO,.032,20)
	var c:=Y*.513
	drum(c-Y*.174,Y,.219,.186,SLATE,.046)
	drum(c-Y*.11,Y,.243,.073,GLOW_B,.021)
	orb(c+Y*.049,Vector3.ONE*.225,INDIGO)
	orb(c+Vector3(0,.057,.118),Vector3.ONE*.168,GLOW_C)
	orb(c+Vector3(-.045,.123,.25),Vector3(.042,.051,.035),GLOW_I)
	for i in 2:
		var r := .45+i*.263
		var spread := .777
		for a:float in [0,PI]:
			arc(c+Y*.066,Z,r,.072 if i else .069,HYACINTH if i else GLOW_C,a-spread,a+spread,22)
			arc(c+Y*.066+Z*.054,Z,r,.027,GLOW_C if i else GLOW_I,a-spread,a+spread,22)
	mark(Vector3(-.428,-.266,.176),"spark",.132,GLOW_C)
	mark(Vector3(.352,.152,.142),"spark",.091,GLOW_D)
