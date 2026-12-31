extends "res://works/foundry/drawing.gd"
## Четыре опорные рамы. На деревянной ещё видны старые капли эмали,
## концы полозьев продеты в стальные обоймы. Ось червячного привода
## и высота фланцев сохраняются при переходе к металлическому основанию.

func construct(grade:int) -> ArrayMesh:
	if grade<2: _sled(grade)
	else: _bed(grade)
	_plate(grade)
	return mesh()

func _sled(grade:int):
	for side in [-1,1]:
		var x:float=.854*side
		var profile := PackedVector2Array([Vector2(-.959,.239),Vector2(-.923,.239),Vector2(-.864,.16),
			Vector2(-.812,.14),Vector2(.887,.14),Vector2(.91,.093),Vector2(.86,.011),
			Vector2(-.756,.011),Vector2(-.838,.04),Vector2(-.926,.12),Vector2(-.959,.19)])
		paint(ASH,.67,.0,WOOD+2)
		plate(Vector3(x,.0,.0),profile,.145,.013,LEFT)
		paint(IRON,.44,.69,4)
		plate(Vector3(x,.0,.0),PackedVector2Array([Vector2(-.971,.235),Vector2(-.958,.235),
			Vector2(-.949,.167),Vector2(-.914,.114),Vector2(-.838,.045),Vector2(-.736,.014),
			Vector2(.865,.014),Vector2(.877,.004),Vector2(-.759,.002),Vector2(-.846,.032),
			Vector2(-.927,.104),Vector2(-.969,.179)]),.162,.004,LEFT)
		for z in [-.604,.567]:
			timber(Vector3(x,.137,z),Vector3(.158,.099,.311),FIR)
			block(Vector3(x,.109,z),Vector3(.174,.121,.091),ZENITH,.009,Basis.IDENTITY,.64)
			rivet(Vector3(x+.089*side,.112,z),Vector3.RIGHT*side,.020)
		for z in [-.669,.0,.638]:
			timber(Vector3(x,.177,z),Vector3(.218,.06,.265),ASH)
		ring(Vector3(x,.17,-.918),Vector3.RIGHT,.043,.012,IRON,17)
	for j in 9:
		var pos:=Vector3(.0,.225,(j-4)*.188)
		timber(pos,Vector3(2.239+.033*cos(j*4.),.08,.182),OAK.lerp(FIR,(j%4)/3.))
		for s in [-1.,1.]: rivet(pos+Vector3(.89*s,.04,.031),Vector3.UP,.014)
	for s in [-1.,1.]:
		timber(Vector3(.0,.204,s*.847),Vector3(2.281,.127,.063),FIR)
		for j in [-1.,1.]:
			var p:=Vector3(j*1.115,.21,s*.858)
			block(p,Vector3(.135,.137,.063),IRON,.013)
			rivet(p+Vector3(-j*.025,.0,s*.035),Vector3.BACK*s,.022,TIN)
			block(Vector3(j*1.159,.209,s*.748),Vector3(.046,.124,.234),IRON,.01)
			rivet(Vector3(j*1.185,.209,s*.696),Vector3.RIGHT*j,.017,ALLOY)
		snow_on(Vector3(.573,.265,s*.835),.769,.091,154)
	# Накладка под огнём защищает доски от углей.
	block(COAL+Vector3.UP*.268,Vector3(1.151,.019,1.207),IRON,.006,Basis.IDENTITY,.68)
	for s in [-1.,1.]:
		for j in [-1.,1.]:
			rivet(COAL+Vector3(s*.506,.276,j*.546),Vector3.UP,.018,TIN)
	if grade==1:
		for s in [-1.,1.]:
			block(Vector3(.0,.196,s*.881),Vector3(2.155,.054,.021),TEAL,.006)
			for j in [-1.,1.]:
				block(Vector3(.836*j,.196,.895*s),Vector3(.186,.073,.028),RED,.007)
				block(Vector3(.836*j,.196,.912*s),Vector3(.116,.033,.011),PEARL,.002)
	# Спереди буксировочный канат. На морозе он держит форму петли.
	for j in [-1.,1.]:
		ring(Vector3(.326*j,.201,-.905),Vector3.RIGHT,.039,.011,IRON,14)
	rope([Vector3(-.337,.199,-.929),Vector3(-.258,.128,-.953),Vector3(-.031,.076,-.953),
		Vector3(.24,.129,-.951),Vector3(.34,.211,-.919)],.015,CUT,8,.0,5)

func _bed(grade:int):
	for s in [-1.,1.]:
		var x:float=.887*s
		block(Vector3(x,.06,.0),Vector3(.341,.121,1.867),IRON,.032,Basis.IDENTITY,.71)
		block(Vector3(x,.12,.0),Vector3(.281,.058,1.844),TIN,.013,Basis.IDENTITY,.72)
		for z in [-.845,.845]:
			block(Vector3(x,.123,z),Vector3(.318,.083,.162),RED,.017)
			block(Vector3(x,.139,z*1.094),Vector3(.219,.034,.017),PEARL,.003)
	block(Vector3(.0,.179,.0),Vector3(2.335,.133,1.782),NAVY,.039)
	block(Vector3(.0,.235,.0),Vector3(2.369,.063,1.807),TEAL,.026)
	block(Vector3(.0,.26,.0),Vector3(2.289,.011,1.741),ZENITH,.003,Basis.IDENTITY,.58)
	for face in [FRONT,Basis.IDENTITY]:
		var p:Vector3=face.z*.907+Vector3.UP*.184
		if grade==3: hazard(p,Vector2(1.432,.102),face,.023,12,GOLD)
		else: block(p,Vector3(1.64,.038,.019),GOLD,.005,face)
		for j in [-1.,1.]:
			var c:Vector3=p+face.x*j*.952
			block(c,Vector3(.345,.117,.037),SAFETY,.013,face)
			for side in [-1.,1.]: screw(c+face.x*side*.108+face.z*.021,face.z,.016)
	for side in [LEFT,RIGHT]:
		for z in [-.769,-.324,.212,.733]:
			var p:Vector3=side.z*1.17+side.x*z+Vector3.UP*.188
			screw(p,side.z,.016)

static func board(grade:int) -> AABB:
	var center:=Vector3([.238,.073,.202,.198][grade],[1.737,1.842,2.079,2.347][grade],
		[.594,.570,.558,.329][grade])
	var dims:=Vector3([1.621,1.712,1.878,1.934][grade],[.348,.373,.404,.458][grade],.18)
	return AABB(center-dims*.5,dims)

func _plate(grade:int):
	var spec:=board(grade)
	var h:=spec.size.y
	var w:=spec.size.x
	var front:=spec.get_center()
	var x:=front.x
	var y:=front.y
	var z:=front.z
	var icy:Color=FOAM
	# В верхней раме пролёт и высота опор совпадают с монтажом каскада.
	for sx in [-.584,.988]:
		if grade<2:
			timber(Vector3(sx,(y+.27)*.5,.631),Vector3(.081,y-.23,.074),FIR)
			for top in [.32,y-.28]:
				block(Vector3(sx,top,.626),Vector3(.097,.107,.095),ZENITH,.006)
				rivet(Vector3(sx,top,.577))
		else:
			pipe(Vector3(sx,.261,.643),Vector3(sx,y-.204,.643),.046,NAVY,.003,.6,12)
			pipe(Vector3(sx,.26,.643),Vector3(sx,.534,.643),.069,ALLOY,.008,.69,13)
			elbow(Vector3(sx,1.62,.643),Vector3.UP,.049,BRASS)
			beam(Vector3(sx,y-.198,.643),Vector3(sx,y-.174,z),Vector2(.053,.081),NAVY)
			beam(Vector3(sx,y-.56,.643),Vector3(sx,y-.214,z),Vector2(.051,.059),ZENITH)
	if grade<2:
		# Доски неодинаковой длины, на обороте скобяные поперечины.
		timber(Vector3(.203,y-.194,.63),Vector3(1.686,.057,.091),ASH)
		timber(front+Vector3(.017,.097,.0),Vector3(w+.056,h*.54,.079),OAK)
		timber(front-Vector3(.012,.091,.0),Vector3(w+.011,h*.54,.077),FIR)
		for face in [FRONT,Basis.IDENTITY]:
			var surface:Vector3=front+face.z*.049
			block(surface,Vector3(w-.022,h-.026,.023),GREEN,.012,face,.11,.68)
			words("ПЛАВИЛЬНЯ",surface+face.z*.016+face.x*.126,w-.383,PEARL,face,.296)
			drop(surface+face.z*.014-face.x*(w*.5-.164),.109,face,SKY)
			for sign_x in [-1.,1.]:
				var stud:Vector3=surface+face.x*(w*.5-.035)*sign_x
				for sign_y in [-1.,1.]:
					rivet(stud+face.y*(h*.33)*sign_y+face.z*.012,face.z,.011,TIN)
		timber(front+Vector3.UP*(.5*h+.022),Vector3(w+.094,.042,.152),ASH)
		snow_on(front+Vector3.UP*(.5*h+.049),w+.08,.176,71)
		# Медная петля подвешивает фонарь на выносе вывески.
		var s:=1. if grade==1 else -1.
		var light:=Vector3(x+s*(w*.5+.132),y-.188,z-.085)
		rope([front+Vector3(w*.39*s,.129,-.015),light+Vector3(.0,.327,.0),
			light+Vector3(.0,.282,.0),light+Vector3(.0,.192,.0)],.013,IRON,8)
		lamp_glass(light,1.15)
	else:
		block(front,Vector3(w,h,.151),NAVY,.039)
		for face in [FRONT,Basis.IDENTITY]:
			var p:Vector3=front+face.z*.078
			frame_box(p,Vector3(w-.053,h-.038,.02),GREEN,.019,face,GOLD)
			words("ПЛАВИЛЬНЯ",p+face.z*.022+face.x*.149,w-.485,CREAM,face,.624)
			drop(p+face.z*.024-face.x*(w*.5-.211),.132,face,CYAN)
			for s in [-1.,1.]:
				for j in [-1.,1.]:
					screw(p+face.z*.016+face.x*(w*.5-.068)*s+face.y*(h*.5-.065)*j,face.z,.012)
		var lid:=front+Vector3.UP*(h*.5+.019)
		block(lid,Vector3(w+.058,.047,.273),SAFETY,.014)
		block(lid+Vector3.UP*.03,Vector3(w+.018,.052,.247),icy,.016,Basis.IDENTITY,.0,.79)
		snow_on(lid+Vector3.UP*.046,w-.011,.174,91)
		for j in [-1.,1.]:
			var p:=front+Vector3(j*.67,h*.5+.052,-.059)
			pipe(p,p+Vector3.UP*.061,.073,NAVY,.006)
			paint(GOLD,.27,.11,9,1.7)
			rod(p+Vector3.UP*.059,p+Vector3.UP*.171,.058,.048,.009,14)
			pipe(p+Vector3.UP*.17,p+Vector3.UP*.184,.054,IRON,.003)
	if grade==3:
		pipe(Vector3(.09,.269,.79),Vector3(.09,1.544,.79),.042,COP,.005)
		for h0 in [.651,1.45]: elbow(Vector3(.09,h0,.79),Vector3.UP,.043)
		strap(Vector3(.09,.0,.79),.069,.309,.085,NAVY)
		wheel(Vector3(.09,1.545,.79),CEILING,.081,RED)
