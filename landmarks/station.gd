extends "res://landmarks/model.gd"

func trolley() -> void:
	# Высокие колёса, угловые стяжки и свес складной ручки.
	for end: int in [-1,1]:
		g.tube(Vector3(-.615,.287,end*.625),Vector3(.615,.287,end*.625),.055,.055,IRON,8)
		for side: int in [-1,1]:
			wheel(Vector3(side*.585,.288,end*.625),true,.306,IRON,5)
			g.ellipsoid(Vector3(side*.585,.005,end*.625),Vector3(.109,.011,.197),Color("9fbcc9"),7,3)
			g.box(Vector3(side*.489,.799,end*.856),Vector3(.075,.73,.079),STEEL)
		g.box(Vector3(0,.775,end*.871),Vector3(.94,.28,.071),PINE)
		g.box(Vector3(0,.968,end*.871),Vector3(.977,.054,.084),CEDAR)
		g.box(Vector3(0,1.010,end*.871),Vector3(.974,.05,.093),SNOW)
		var x := end*.473
		g.box(Vector3(x,.445,0),Vector3(.09,.17,1.94),IRON)
		for y: float in [.68,.906]:
			g.box(Vector3(x,y,0),Vector3(.082,.151,1.77), CEDAR)
		g.box(Vector3(x,1.012,-.11),Vector3(.103,.07,1.54),SNOW)
		g.rod(Vector3(end*.39,.503,.91),Vector3(end*.335,1.02,1.526),.059,IRON)
	g.tube(Vector3(-.41,1.018,1.526),Vector3(.41,1.018,1.526),.063,.063,BEAM,8)
	g.box(Vector3(0,.564,0),Vector3(1.11,.106,1.92),BEAM)
	g.box(Vector3(0,.531,0),Vector3(1.13,.061,1.93),TEAL)
	crate(Vector3(.01,.986,-.383),Vector3(.79,.74,.758),PINE)
	# Свернутые почтовые мешки с пломбами.
	for j: int in 2:
		var p := Vector3(-.18 + j*.39,1.016+.09*j,.369)
		var textile := Color("d6af72") if j == 0 else Color("8ba192")
		g.ellipsoid(p,Vector3(.244,.408,.348),textile,8,5)
		g.drum(p+Vector3.UP*.394,.088,.085,BEAM,8)
		g.drum(p+Vector3.UP*.461,.05,.088,textile,7,.14)
		g.ellipsoid(p+Vector3.UP*.51,Vector3(.118,.05,.113),SNOW,7,3)
		g.box(p+Vector3(-.136,.275,.04),Vector3(.034,.12,.086),CORAL,Basis(Vector3.BACK,.36))
	g.box(Vector3(-.526,.786,0),Vector3(.045,.277,.535),SEA)
	g.box(Vector3(-.555,.779,0),Vector3(.019,.198,.348),CERAMIC)
	for s: int in [-1,1]:
		g.rod(Vector3(-.571,.757,0),Vector3(-.571,.859,s*.162),.02,RED)
	for j in 4:
		gloss.tube(Vector3(-.57,.59,-.76+.145*j),Vector3(-.563,.35+.039*j,-.74+.145*j),.029,0.,LENS,5)

func parcels() -> void:
	crate(Vector3(0,.37,-.43),Vector3(1.14,.75,.93),PINE,false)
	crate(Vector3(-.084,.317,.56),Vector3(.96,.64,.85),CEDAR)
	g.place(Vector3(.033,.759,-.411),.13)
	crate(Vector3.UP*.284,Vector3(.73,.569,.73),Color("b26b41"))
	g.place()
	g.ellipsoid(Vector3(-.44,.02,.22),Vector3(.433,.188,.973),SNOW,9,4)

func fence() -> void:
	for i in range(-1,2):
		var z := 2.85*i
		g.box(Vector3(0,.72,z),Vector3(.182,1.58,.175),BEAM)
		g.box(Vector3(0,1.41,z),Vector3(.209,.093,.194),RED)
		g.ellipsoid(Vector3(0,1.499,z),Vector3(.199,.143,.206),SNOW,7,3)
	for i: int in [-1,1]:
		for y: float in [.48,1.1]:
			g.box(Vector3(-.061,y,i*1.425), Vector3(.125,.176,2.88), PINE)
			g.box(Vector3(-.067,y+.132,i*1.425), Vector3(.173,.109,2.915),SNOW)
			for z: float in [.117,2.707]:
				g.box(Vector3(-.128,y,i*z),Vector3(.029,.053,.054),STEEL)
		g.rod(Vector3(.051,.388,i*.08),Vector3(.051,1.14,i*2.79),.092,CEDAR,.117)
	g.ellipsoid(Vector3(-.209,.011,-1.34),Vector3(.53,.288,1.463),SNOW,8,4)

func water_tower() -> void:
	# Четыре расходящиеся опоры и сквозное перекрестное раскрепление.
	for face in 4:
		g.place(Vector3.ZERO, PI*.5*face)
		g.box(Vector3(1.91,.261,1.91),Vector3(.69,.61,.69),STEEL)
		g.rod(Vector3(1.91,.5,1.91),Vector3(1.354,6.99,1.354),.318,BEAM)
		for level in 2:
			var bottom := .68 + 3.04*level
			var w := 1.86-.26*level
			for s: int in [-1,1]:
				g.rod(Vector3(w*s,bottom,w),Vector3((-w+.25)*s,bottom+3.03,w-.25),.151,PINE)
			g.box(Vector3(0,bottom,w),Vector3(w*2.+.19,.17,.22),BEAM)
			g.box(Vector3(w,bottom,w),Vector3(.41,.285,.406),IRON)
	g.place()
	g.drum(Vector3.UP*3.48,.243,7.22,IRON,10)
	for h: float in [1.124,3.8,6.44]:
		g.drum(Vector3.UP*h,.314,.156,STEEL,10)
	g.drum(Vector3.UP*6.86,2.612,.42,BEAM,16)
	g.drum(Vector3.UP*7.13,2.92,.17,STEEL,16)
	g.drum(Vector3.UP*7.254,2.93,.12,SNOW,16)
	g.drum(Vector3.UP*8.944,2.3,3.34,PINE,20)
	for i in 20:
		var a := TAU*i/20.
		var r := Vector3(cos(a),0,sin(a))
		var q := Vector3(cos(a+TAU/20),0,sin(a+TAU/20))
		var p := (r+q)*1.153
		g.box(p+Vector3.UP*8.924, Vector3(.088,3.34,.69), CEDAR.darkened((i%3)*.035), Basis(Vector3.UP,-a-PI/20))
		if i%2 == 0:
			g.box(r*2.798+Vector3.UP*7.638, Vector3(.066,1.08,.067), IRON)
		g.rod(r*2.81+Vector3.UP*8.105,q*2.81+Vector3.UP*8.105,.056,IRON)
	for y: float in [7.417,8.201,9.78,10.43]:
		g.drum(Vector3.UP*y,2.356,.142,IRON,20)
	g.drum(Vector3.UP*8.989,2.359,1.22,CORAL,20)
	g.drum(Vector3.UP*10.66,2.72,.221,SEA,20)
	g.drum(Vector3.UP*11.309,2.798,1.19,SNOW,20,.43)
	g.drum(Vector3.UP*11.98,.462,.268,IRON,12)
	g.drum(Vector3.UP*12.181,.383,.18,SNOW,12,.14)
	g.drum(Vector3.UP*12.629,.061,.9,IRON,8)
	g.ellipsoid(Vector3.UP*13.141,Vector3.ONE*.157,GOLD,8,4)
	sparkle(Vector3(-2.39,8.992,0),1.29)
	sparkle(Vector3(0,8.992,2.39),1.29,false)
	for s: int in [-1,1]:
		g.rod(Vector3(-.61,.14,s*.263+1.137),Vector3(-.61,7.32,s*.263+1.137),.063,IRON)
	for i in 19:
		g.rod(Vector3(-.61,.416+i*.36,.87),Vector3(-.61,.416+i*.36,1.402),.042,EDGE)
	g.tube(Vector3(0,4.417,0),Vector3(-2.68,4.417,0),.202,.202,IRON,8)
	g.tube(Vector3(-2.68,4.417,0),Vector3(-2.68,3.628,0),.205,.162,IRON,8)
	g.drum(Vector3(-2.68,3.692,0),.23,.116,GOLD,8)
	g.box(Vector3(-1.409,4.611,0),Vector3(2.69,.097,.241),SNOW)
	g.rod(Vector3(-1.54,6.69,0),Vector3(-2.59,4.42,0),.073,STEEL)
	for j in 4:
		gloss.tube(Vector3(-2.566-j*.081,3.643,.05),Vector3(-2.583-j*.081,3.28-j*.077,.044),.064,0.,LENS,6)

func semaphore(restored := false) -> void:
	g.box(Vector3(0,.256,0),Vector3(.68,.551,.69),STEEL)
	g.drum(Vector3.UP*2.854,.134,5.55,IRON,8,.078)
	g.drum(Vector3.UP*5.617,.125,.11,SNOW,8,.074)
	for j in 4:
		g.drum(Vector3.UP*(.83+j*.47),.143-j*.005,.451,CORAL if j%2 else CERAMIC,8)
	for s: int in [-1,1]:
		g.rod(Vector3(.339,.584,s*.18),Vector3(.295,5.181,s*.18),.044,STEEL)
		for y in [1.,3.,5.]:
			g.rod(Vector3(0,y,0),Vector3(.31,y,s*.18),.042,EDGE)
	for j in 12:
		g.rod(Vector3(.329,.719+j*.37,-.185),Vector3(.329,.719+j*.37,.185),.041,STEEL)
	if not restored:
		g.place(Vector3(0,4.856,0))
		g.basis = Basis(Vector3.BACK,-.287)
		semaphore_arm()
		g.place()
	g.box(Vector3(-.199,4.082,0),Vector3(.503,1.08,.302),IRON)
	for j in 2:
		var p := Vector3(-.199,3.831+j*.475,0)
		g.tube(p-Vector3.BACK*.239,p+Vector3.BACK*.239,.206,.206,STEEL,12)
		for sign: int in [-1,1]:
			var edge := p + Vector3.BACK * sign * .244
			if (j==0)==restored:
				lit.tube(edge,edge+Vector3.BACK*sign*.027,.158,.158,
					Color("64ff9c") if restored else Color("ff4121"),12)
			else:
				gloss.tube(edge,edge+Vector3.BACK*sign*.027,.158,.158,JADE if j==0 else RED.darkened(.73),12)
			g.box(p + Vector3(0,.213,.31*sign),Vector3(.459,.049,.317),IRON)
	g.box(Vector3(-.198,4.662,.017),Vector3(.561,.11,.46),SNOW)
	g.box(Vector3(.12,.878,-.517),Vector3(.546,1.552,.572),SEA)
	g.box(Vector3(.12,1.696,-.518),Vector3(.629,.176,.64),SNOW)
	for j in 4:
		g.box(Vector3(-.161,1.103-.087*j,-.517),Vector3(.068,.041,.32),STEEL)

func semaphore_arm() -> void:
	g.box(Vector3(-.834,0,.146),Vector3(2.423,.38,.119),CERAMIC)
	g.box(Vector3(-.834,0,.146),Vector3(2.361,.298,.128),CORAL)
	g.box(Vector3(-1.69,0,.146),Vector3(.224,.304,.139),SNOW)
	g.box(Vector3(-.824,.203,.146),Vector3(2.398,.065,.152),SNOW)
	g.tube(Vector3(-2.034,0,.064),Vector3(-2.034,0,.214),.261,.261,CERAMIC,12)
	g.tube(Vector3(-2.034,0,.054),Vector3(-2.034,0,.223),.202,.202,CORAL,12)
