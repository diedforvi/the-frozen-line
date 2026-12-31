extends "res://works/foundry/drawing.gd"
## Семь ступеней теплообменника. Один и тот же центр топки позволяет
## ставить на салазки новую печь, сохраняя подвод воды и старый приёмник.
const TOPS := [1.277,2.284,2.499,2.714,2.87,3.019,3.132]
const WINDOWS := [.0,.0,.0,1.203,1.241,1.272,1.288]
const POINTERS := [.0,.0,1.502,1.653,1.716,1.769,1.816]

func construct(index:int) -> ArrayMesh:
	if index==0:
		_brazier()
		_kettle(false)
	else:
		_stove(index)
		_flue(index)
		if index==1:
			_kettle(true)
			_coil(.391,.925,3,.109)
		else: _pressure(index)
	return mesh()

func _brazier():
	var p:=COAL
	# Низкая чугунная жаровня на трёх ножках и кольцевом упоре.
	for j in 3:
		var a:=TAU*(j+.5)/3.+PI*.5
		var radial:=Vector3(cos(a),0.,sin(a))
		beam(p+radial*.401+Vector3.UP*.285,p+radial*.31+Vector3.UP*.403,Vector2(.046,.056),SOOT)
	paint(IRON,.58,.47,BRICK)
	loft(p,[[.339,.323,.323],[.345,.385,.385],[.37,.401,.401],[.447,.466,.466],
		[.46,.468,.468],[.46,.443,.443],[.423,.411,.411],[.371,.358,.358]],28)
	ring(p+Vector3.UP*.455,Vector3.UP,.456,.016,ZENITH)
	# Под тёмной коркой светятся отдельные раскалённые кусочки.
	var rng:=RandomNumberGenerator.new()
	rng.seed=1804
	paint(CLAY,.68,.19,LIVE,.95)
	rod(p+Vector3.UP*.401,p+Vector3.UP*.431,.389,-1.,.0,24)
	for i in 31:
		var a:=2.399963*i
		var r:=.354*sqrt((i+.5)/31.)
		var q:=p+Vector3(cos(a)*r,rng.randf_range(.425,.465),sin(a)*r)
		paint(PITCH,.89,.06,CHAR if i%4!=0 else LIVE,.0)
		bulb(q,Vector3(.054,.047,.061)*rng.randf_range(.58,1.26),Basis(Vector3.UP,a),6,4,.72)
	for j in 5:
		var a:=j*1.257-.53
		var dir:=Vector3(cos(a),.0,sin(a))
		var tangent:=dir.cross(Vector3.UP)
		var outside:=p+dir*.409+tangent*.073+Vector3.UP*.476
		var inside:=p-dir*.082+tangent*.024+Vector3.UP*(.546+.027*j)
		paint(ASH,.86,.02,CHAR)
		rod(outside,inside,.056,.048,.002,8,.95)
		paint(OAK,.74,.03,CHOP)
		rod(outside,outside+dir*.004,.049,-1.,.0,9,.95)
		paint(RED,.71,.05,LIVE)
		rod(inside-dir*.011,inside+dir*.034,.045,.028,.0,7)
	for i in 4:
		var a:=.77+TAU*i/4.
		var dir:=Vector3(cos(a),0.,sin(a))
		var foot:=p+dir*.526+Vector3.UP*.285
		var knee:=p+dir*.499+Vector3.UP*.493
		var grip:=p+dir*.366+Vector3.UP*.893
		pipe(foot-Vector3.UP*.009,foot+Vector3.UP*.019,.064,IRON,.004,.58,9)
		pipe(foot,knee,.031,SOOT)
		pipe(knee,grip,.027,SOOT)
		pipe(knee-dir*.016,knee+dir*.029,.047,IRON,.004,.59,12)
		rivet(knee+dir*.029,dir,.023,ALLOY)
		pipe(grip,grip-dir*.113,.029,IRON)
	ring(p+Vector3.UP*.829,Vector3.UP,.368,.025,SOOT)
	# Сторона, обращённая к проходу, остаётся открытой.
	var guard:=[]
	for k in 21:
		var a:float=TAU*(.286+.915*k/28.)-.954
		var q:=p+Vector3(cos(a)*.481,.646,sin(a)*.481)
		guard.append(q)
		if k%4==0: pipe(q-Vector3.UP*.247,q,.011,IRON,.0,.51,7)
	rope(guard,.014,IRON,8,.51,1)

func _kettle(stove:bool):
	var p:=COAL
	var top:=1.383 if stove else 1.274
	var bottom:=.839 if stove else .831
	var r:=.354 if stove else .441
	paint(TIN if stove else ZENITH,.46,.59,BRICK)
	loft(p,[[bottom-.012,r*.596,r*.596],[bottom+.009,r*.731,r*.731],
		[bottom+.057,r*.84,r*.84],[bottom+.111,r*.903,r*.903],
		[top-.079,r*.98,r*.98],[top-.047,r,r],[top-.019,r,r],
		[top-.019,r-.017,r-.017],[top-.05,r-.017,r-.017],[top-.181,r-.038,r-.038],
		[bottom+.117,r*.791,r*.791]],36)
	ring(p+Vector3.UP*(top-.019),Vector3.UP,r,.019,TIN,36)
	paint(ZENITH,.38,.72,ZINC_PLATE)
	rod(p+Vector3.UP*(top-.119),p+Vector3.UP*(top-.077),r*.995,-1.,.004,36)
	paint(CYAN,.14,.08,FLUID)
	rod(p+Vector3.UP*(top-.093),p+Vector3.UP*(top-.071),r-.037,-1.,.0,35)
	for j in 15:
		var dir:=Vector3(cos(j*TAU/15),.0,sin(j*TAU/15))
		rivet(p+dir*(r*.997)+Vector3.UP*(top-.096),dir,.011,IRON)
	for s in [-1.,1.]:
		var grip:=p+Vector3(s*(r-.006),top-.085,.0)
		var a:=Vector3(s*.078,.025,.0)
		rope([grip+Vector3.FORWARD*.091,grip+a+Vector3.FORWARD*.093,
			grip+a+Vector3.BACK*.093,grip+Vector3.BACK*.091],.012,IRON,8)
		pipe(grip+a-Vector3.BACK*.071,grip+a+Vector3.BACK*.071,.02,ASH,.004,.02,9)
	for side in [-1.,1.]:
		var q:=p+Vector3(.0,top-.08,(r+.015)*side)
		if not stove:
			var face:Basis=FRONT if side<.0 else Basis.IDENTITY
			block(q,Vector3(.278,.127,.039),TEAL,.014)
			words("ВОДА",q+face.z*.023,.209,CREAM,face,.11)
	if not stove:
		# Вмятина закрыта латунной заплатой с шестью заклёпками.
		var d:=Vector3(-.793,.0,-.609)
		var t:=d.cross(Vector3.UP)
		var tab:=Basis(-t,Vector3.UP,d)
		tab=Basis(d,-.112)*tab
		var c:=p+d*.414+Vector3.UP*1.084
		block(c,Vector3(.171,.094,.018),BRONZE,.008,tab,.63)
		for i in 3:
			for j in [-1.,1.]: rivet(c+tab*Vector3((i-1)*.063,.032*j,.011),d,.006,ZENITH)
		var ladle:=p+Vector3(.278,1.247,-.297)
		pipe(ladle,ladle+Vector3(.069,-.322,-.108),.012,COP,.002,.68,8)
		var lip:=ladle+Vector3(.069,-.345,-.116)
		paint(RED,.38,.28,4)
		bulb(lip,Vector3(.079,.071,.047),Basis(Vector3.RIGHT,.15),14,7)
		paint(PEARL,.41,.26)
		bulb(lip+Vector3.FORWARD*.013,Vector3(.069,.067,.042),Basis(Vector3.RIGHT,.15),14,6)
		ring(ladle+Vector3.UP*.014,Vector3.RIGHT,.032,.008,IRON,12)
	# Сливная трубка к нижней мерной ёмкости.
	var q:=p+Vector3(.256,bottom+.108,-.038)
	rope([q,q+Vector3(.197,.0,.031),q+Vector3(.267,-.042,.031),
		Vector3(.112,.542,-.028),Vector3(.155,.291,.104)],.027,COP,10)
	strap(Vector3(.155,.0,.104),.059,.282,.052,IRON)
	elbow(q+Vector3(.222,-.01,.031),Vector3.RIGHT,.031)

func _coil(r:float,start:float,turns:int,pitch:float):
	var points:=[]
	for j in range(28*turns+1):
		var f:=j/28.
		var t:=f*TAU+.67
		points.append(COAL+Vector3(r*cos(t),start+f*pitch,r*sin(t)))
	paint(COP,.31,.73,4)
	path(points,.028,9,Vector3.UP,1.,1,1.,false)
	var end:Vector3=points.back()
	rope([end,end+Vector3(-.092,.0,.123),Vector3(-.184,end.y+.045,.375),
		Vector3(.011,end.y+.028,.407),Vector3(.056,end.y-.157,.414),
		Vector3(.056,.297,.414)],.031,BRONZE,10)
	elbow(Vector3(.056,.64,.414),Vector3.UP,.034)
	strap(Vector3(.056,.0,.414),.059,.294,.063,NAVY)
	pipe(points.front(),COAL+Vector3(.0,start,.0),.027,BRASS)

func _stove(level:int):
	var p:=COAL
	var iron:=NAVY if level>1 else IRON
	var shell:=CLAY if level==1 else GREEN
	for s in [-1.,1.]:
		for z in [-.364,.364]:
			var q:=p+Vector3(s*.341,.0,z)
			pipe(q+Vector3.UP*.272,q+Vector3.UP*.422,.082,iron,.006,.42,10)
			pipe(q+Vector3.UP*.27,q+Vector3.UP*.324,.096,IRON,.008,.69,10)
	block(p+Vector3.UP*.374,Vector3(.961,.103,.974),iron,.037)
	block(p+Vector3.UP*.612,Vector3(.934,.452,.898),shell,.067)
	block(p+Vector3.UP*.829,Vector3(.944,.065,.947),iron,.012)
	# Накладная чугунная дверца с прорезными прутками. Языки пламени
	# видны между ними и отражаются в выдвижном ящике для золы.
	var door:=Vector3(-.54,.593,-.708)
	block(door+Vector3.BACK*.057,Vector3(.872,.465,.215),IRON,.037,Basis.IDENTITY,.57)
	var trim:=BRONZE if level<3 else SAFETY
	frame_box(door+Vector3.FORWARD*.057,Vector3(.806,.395,.035),PITCH,.038,FRONT,trim)
	paint(CLAY,.64,.06,LIVE)
	box(door+Vector3.FORWARD*.083,Vector3(.642,.302,.017),.012)
	for s in [-1.,1.]:
		var rail:=door+Vector3(.347*s,.0,-.112)
		block(rail,Vector3(.058,.339,.082),NAVY,.009)
		for t in [-1.,1.]:
			screw(rail+Vector3(.0,t*.117,-.048),Vector3.FORWARD,.016)
		block(door+Vector3(.0,.159*s,-.114),Vector3(.716,.038,.079),iron,.007,Basis.IDENTITY,.67)
		var hinge:=door+Vector3(.431,.124*s,-.083)
		block(hinge,Vector3(.088,.094,.109),iron,.015)
		pipe(hinge-Vector3.UP*.065,hinge+Vector3.UP*.065,.028,BRASS,.002,.68,8)
	for j in range(-3,4):
		var k:=door+Vector3(j*.088,.0,-.139)
		paint(IRON,.48,.68,4)
		box(k,Vector3(.024,.306,.036),.005,Basis.IDENTITY,1)
	var catch:=door+Vector3(-.375,.0,-.162)
	pipe(catch+Vector3.BACK*.069,catch,.036,TIN)
	pipe(catch,catch+Vector3(-.101,-.071,-.059),.015,BRASS)
	var grip:=catch+Vector3(-.101,-.081,-.059)
	pipe(grip+Vector3.UP*.032,grip-Vector3.UP*.057,.028,ASH if level<3 else RED,.008,.27,10)
	block(door+Vector3(.0,-.219,-.101),Vector3(.729,.081,.242),ZENITH,.015,Basis.IDENTITY,.74)
	block(door+Vector3(.0,-.224,-.224),Vector3(.281,.054,.037),IRON,.009)
	# У первых двух печей боковая заслонка. Далее воздушную тягу
	# создаёт отдельный вентилятор под решёткой.
	if level<=2:
		vent(Vector3(-1.009,.579,-.17),Vector2(.567,.261),LEFT,5,ZENITH)
		pipe(Vector3(-1.04,.512,.133),Vector3(-1.04,.667,.133),.013,BRASS)
		rivet(Vector3(-1.048,.631,.133),Vector3.LEFT,.029,RED)
		for h in [.455,.726]: rivet(Vector3(-1.013,h,-.477),Vector3.LEFT,.018,TIN)
	else:
		rotor(Vector3(-1.066,.55,-.17),LEFT,.165,GOLD,AIR)
		for z in [-.449,.102]:
			vent(Vector3(-1.009,.579,z),Vector2(.142,.278),LEFT,5,TEAL)
	if level>3:
		for s in [-1.,1.]:
			var q:=p+Vector3(.42*s,.612,-.427)
			block(q,Vector3(.089,.49,.108),SAFETY,.021)
			rivet(q+Vector3.LEFT*.047,Vector3.LEFT,.021,TIN)
		hazard(Vector3(-.54,.83,-.653),Vector2(.688,.066),FRONT,.017,10,GOLD)

func _flue(level:int):
	var y:float=TOPS[level]
	var r:=.074+level*.0096
	var p:=DUCT
	var entry:=Vector3(-.91,.735,.076)
	# Сужение у колена переходит в высокую составную трубу. Каждая
	# секция замкнута фланцем, а у поздних есть керамическая рубашка.
	rope([entry,entry+Vector3(-.043,.0,.203),p+Vector3.UP*.834,
		p+Vector3.UP*1.058],r,IRON,13,.64,4)
	pipe(p+Vector3.UP*.919,p+Vector3.UP*(y-.068),r,NAVY,.005,.55,20)
	for i in 3:
		var c:float=lerpf(.998,y-.257,i*.5)
		strap(p,r+.019,c,.046,ZENITH)
		strap(p,r+.023,c-.022,.009,SOOT)
	if level>1:
		var end:float=y-.412
		pipe(p+Vector3.UP*1.034,p+Vector3.UP*end,r+.013,RED if level<4 else SAFETY,.008,.33,19)
		strap(p,r+.014,1.229,.157,CREAM,.34)
		strap(p,r+.02,end-.014,.055,IRON)
		if level>=4:
			# Перфорированный кожух по краю горячей секции.
			for j in 9:
				var a:=TAU*j/9.
				var outward:=Vector3(cos(a),0.,sin(a))
				var q:=p+outward*(r+.033)
				pipe(q+Vector3.UP*1.162,q+Vector3.UP*1.998,.011,TIN,.0,.63,6)
			for h in [1.166,1.528,1.994]:
				ring(p+Vector3.UP*h,Vector3.UP,r+.033,.012,IRON,18)
			var width:=r+.018
			for i in 2:
				strap(p,width,end-.138-i*.209,.089,PEARL,.41)
	# Грибок искрогасителя, тёмный раструб и скобы под крышкой.
	paint(ZENITH,.42,.71,4)
	loft(p,[[y-.223,r,r],[y-.162,r*1.239,r*1.239],[y-.121,r*1.27,r*1.27],
		[y-.116,r*1.052,r*1.052],[y-.135,r*1.015,r*1.015]],20)
	strap(p,r*1.091,y-.131,.023,PITCH)
	for i in 4:
		var arm:=p+Vector3(cos(TAU*i/4.),.0,sin(TAU*i/4.))*r
		pipe(arm+Vector3.UP*(y-.13),arm+Vector3.UP*(y-.039),.009,IRON,.0,.59,6)
	paint(IRON,.39,.61,4)
	loft(p,[[y-.063,r*1.49,r*1.49],[y-.045,r*1.49,r*1.49],
		[y-.007,r*.465,r*.465],[y,r*.21,r*.21]],20)
	if level>2:
		ring(p+Vector3.UP*(y-.049),Vector3.UP,r*1.46,.009,GOLD,20)
		strap(p,r+.009,y-.332,.115,SAFETY,.28)
		strap(p,r+.014,y-.319,.049,CREAM,.29)

func _pressure(level:int):
	var p:=COAL
	var r:float=[.0,.0,.364,.396,.411,.421,.434][level]
	var neck:float=POINTERS[level]-.098
	var crown:=neck+.287
	var hue:Color=[IRON,TIN,TEAL,RED,SAFETY,TEAL,ENAMEL][level]
	paint(hue,.418,.32,4)
	loft(p,[[.83,r*.82,r*.82],[.86,r*.963,r*.963],[.898,r,r],[neck,r,r],
		[neck+.074,r*.978,r*.978],[neck+.141,r*.894,r*.894],
		[neck+.197,r*.752,r*.752],[neck+.247,r*.531,r*.531],
		[crown,r*.216,r*.216]],30)
	strap(p,r+.028,.882,.072,NAVY)
	strap(p,r+.035,.904,.019,BRASS)
	strap(p,r+.024,neck,.063,NAVY)
	strap(p,r+.026,neck-.024,.017,TIN)
	for i in 16:
		var d:=Vector3(cos(TAU*i/16.),.0,sin(TAU*i/16.))
		rivet(p+d*(r+.024)+Vector3.UP*(neck+.006),d,.013,TIN)
	_coil(r+.047,.975,mini(5,level+1),.101+.003*level)
	# Первая шкала остаётся на всех последующих котлах. Поворот
	# стрелки связан с тягой той же станции, что питает топку.
	var axis:=Vector3(-.54,POINTERS[level],-.598 if level==2 else -.672)
	pipe(axis+Vector3.BACK*.328,axis+Vector3.BACK*.046,.086,IRON,.006,.61)
	elbow(axis+Vector3.BACK*.119,Vector3.FORWARD,.092,BRASS)
	_gauge(axis,.143 if level<4 else .159)
	if level==2:
		var badge:=Vector3(-.54,1.155,-.601)
		frame_box(badge,Vector3(.339,.202,.064),GREEN,.017,FRONT,BRASS)
		words("ВОДА",badge+Vector3.FORWARD*.044,.234,PEARL)
		for s in [-1.,1.]:
			rivet(badge+Vector3(.149*s,.0,-.045),Vector3.FORWARD,.009,TIN)
		pipe(p+Vector3.UP*(crown-.013),p+Vector3.UP*(crown+.061),.071,BRASS)
		wheel(p+Vector3.UP*(crown+.079),CEILING,.119,RED)
	else:
		_window(level)
		# Гребёнки собирают витки по обе стороны смотрового окна.
		for s in [-1.,1.]:
			var radial:=Vector3(s*.664,.0,-.748)
			var strip:=p+radial*(r+.048)
			var finish:float=1.415 if level==3 else 1.552
			pipe(strip+Vector3.UP*.976,strip+Vector3.UP*finish,.043,BRONZE,.005,.67,11)
			for h in [1.035,finish-.042]:
				elbow(strip+Vector3.UP*h,Vector3.UP,.043,BRASS)
				rivet(strip+Vector3.UP*h+radial*.06,radial,.017,IRON)
		_top_drive(crown,level)
	if level<5:
		var x:float=-1.071
		for h in [.933,neck]:
			pipe(Vector3(-.866,h,-.17),Vector3(x-.041,h,-.17),.042,COP)
			elbow(Vector3(x,h,-.17),Vector3.RIGHT,.045)
		water_scale(Vector3(x,(.933+neck)*.5,-.17),LEFT,neck-.983,.047)
		pipe(Vector3(x,neck,-.17),Vector3(x-.072,neck,-.17),.03,COP)
		wheel(Vector3(x-.073,neck,-.17),LEFT,.093,RED)
	else:
		_cylinders(level,neck)
	# Отвод пара находится над холодным приёмником за спиной жаровни.
	rope([p+Vector3(.0,neck,.261),p+Vector3(.0,neck+.064,.445),
		Vector3(-.863,neck+.091,.327),DUCT+Vector3.UP*(neck+.227)],.037,BRASS,10)

func _window(level:int):
	var p:=Vector3(-.54,WINDOWS[level],-.744)
	pipe(p+Vector3.BACK*.319,p,.272,CLAY,.012,.34,28)
	pipe(p+Vector3.BACK*.048,p+Vector3.FORWARD*.021,.294,IRON,.009,.61,32)
	pipe(p+Vector3.FORWARD*.019,p+Vector3.FORWARD*.044,.273,TIN,.006,.71,30)
	ring(p+Vector3.FORWARD*.045,Vector3.FORWARD,.224,.017,BRASS,29)
	paint(CYAN,.18,.13,GAUGE)
	rod(p+Vector3.FORWARD*.044,p+Vector3.FORWARD*.049,.21,-1.,.0,30)
	stud_ring(p+Vector3.FORWARD*.044,FRONT,.255,12,.013)
	for i in 5:
		var span:=.039 if i%2==0 else .024
		var end:=p+Vector3(-.179+absf(i-2)*.018,(i-2)*.054,-.053)
		pipe(end,end+Vector3.RIGHT*span,.004,PEARL,.0,.31,6)
	paint(FOAM,.164,.1,0,.68)
	path([p+Vector3(.027,.164,-.055),p+Vector3(.093,.131,-.055),
		p+Vector3(.132,.073,-.055)],[.005,.014,.006],8,Vector3.BACK,1.,3)
	var hinge:=p+Vector3(.292,.0,-.026)
	block(hinge,Vector3(.086,.142,.069),NAVY,.015)
	pipe(hinge-Vector3.UP*.098,hinge+Vector3.UP*.098,.029,ALLOY)
	var catch:=p+Vector3(-.294,.0,-.036)
	block(catch,Vector3(.089,.131,.068),BRASS,.011)
	pipe(catch,catch+Vector3.FORWARD*.073,.026,IRON)
	wheel(catch+Vector3.FORWARD*.079,FRONT,.09 if level>=4 else .06,RED)

func _gauge(c:Vector3,r:float):
	pipe(c+Vector3.BACK*.074,c,r,NAVY,.008,.51,28)
	ring(c,Vector3.FORWARD,.92*r,.083*r,BRASS,27)
	paint(CREAM,.53,.06,0,.38)
	rod(c,c+Vector3.FORWARD*.007,.852*r,-1.,.0,28)
	for i in 17:
		var t:float=(i/16.-.5)*4.669
		var d:=Vector3(sin(t),cos(t),.0)
		var q:=c+Vector3.FORWARD*.009
		pipe(q+d*r*(.51 if i%2==0 else .658),q+d*r*.763,.004,RED if i>=13 else NAVY,.0,.18,6)
	words("МПа",c+Vector3(.0,-r*.417,-.011),r*.526,IRON,FRONT,.0)
	var start:=_v.size()
	var needle:=c+Vector3.FORWARD*.017
	paint(RED,.42,.31,4)
	rod(needle-Vector3.UP*r*.238,needle+Vector3.UP*r*.744,.012,.003,.0,7)
	mark(start,DIAL)
	pipe(needle+Vector3.BACK*.006,needle+Vector3.FORWARD*.012,r*.123,NAVY,.002,.63,10)

func _top_drive(top:float,level:int):
	var p:=COAL+Vector3.UP*top
	strap(p,.151,-.017,.055,NAVY)
	strap(p,.117,.012,.031,BRASS)
	if level<4:
		wheel(p+Vector3.UP*.053,CEILING,.129,RED)
		pipe(p,p+Vector3.UP*.056,.038,TIN)
		return
	var y:=.049 if level==4 else .072
	if level>=5:
		for j in 4:
			var a:=TAU*j/4.
			var d:=Vector3(cos(a),.0,sin(a))
			pipe(p+d*.147-Vector3.UP*.067,p+d*.147+Vector3.UP*y,.014,IRON,.0,.59,7)
			rivet(p+d*.147+Vector3.UP*y,Vector3.UP,.022,BRASS)
	rotor(p+Vector3.UP*y,CEILING,.139 if level==4 else .182,SAFETY if level<6 else TEAL,BLADE,7)
	if level==6:
		var pipe_in:=p+Vector3(.294,-.127,.0)
		rope([pipe_in,pipe_in+Vector3(.108,.07,.0),pipe_in+Vector3(.144,.059,.251),
			Vector3(.0,1.42,.235)],.032,BRASS,11)
		elbow(pipe_in+Vector3(.104,.063,.0),Vector3.UP,.035)

func _cylinders(level:int,neck:float):
	for s in [-1.,1.]:
		var p:=Vector3(-1.05,.0,-.17+s*.227)
		for h in [.884,neck]:
			pipe(p+Vector3(.283,h,.0),p+Vector3.UP*h,.055,COP)
			strap(p,.102,h,.074,IRON)
		var col:=SAFETY if level==5 else TEAL
		pipe(p+Vector3.UP*.895,p+Vector3.UP*1.232,.091,col,.004,.38,16)
		strap(p,.096,1.219,.036,BRASS)
		pipe(p+Vector3.UP*(neck-.102),p+Vector3.UP*neck,.086,NAVY,.004,.47,15)
		var start:=_v.size()
		pipe(p+Vector3.UP*1.163,p+Vector3.UP*(neck-.022),.041,TIN,.005,.74,12)
		strap(p,.064,(1.22+neck-.078)*.5,.071,BRASS)
		mark(start,SHAFT)
		for i in 4:
			strap(p,.097,1.005+i*.041,.016,NAVY)
	var c:=Vector3(-1.123,1.094,-.17)
	pipe(c+Vector3.RIGHT*.221,c,.041,BRASS)
	wheel(c+Vector3.LEFT*.013,LEFT,.091,RED)
	if level==6:
		var q:=Vector3(-1.124,1.57,-.17)
		pipe(q+Vector3.RIGHT*.225,q,.064,IRON)
		dial(q,LEFT,.11,.73)
