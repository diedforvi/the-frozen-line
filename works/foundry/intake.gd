extends "res://works/foundry/drawing.gd"
## Приём льда и накопители воды. Первая тара собрана из почтового ящика,
## старого бидона и ведра. За ящиком лежит связка берёзовых поленьев.
const LIPS := [1.094,1.303,1.424,1.551,1.646,1.755,1.864]
const FLOORS := [.492,.631,.768,.923,.954,1.051,1.132]

func construct(index:int) -> ArrayMesh:
	if index==0: _mailcrate()
	else: _hopper(index)
	_ice(index)
	return mesh()

func _mailcrate():
	var crate:=Vector3(.699,.0,.074)
	# Доски выдвинуты вперёд и скошены к приёмному краю.
	for j in 4:
		var h:=.371+j*.192
		var hue:=OAK.lerp(FIR,(j%3)*.385)
		var x:float=.831+.003*cos(j)
		timber(crate+Vector3(.0,h,-.416),Vector3(x,.183,.068),hue)
		timber(crate+Vector3(.0,h,.391),Vector3(x,.183,.063),hue)
		for s in [-1.,1.]:
			timber(crate+Vector3(s*.372,h,.0),Vector3(.069,.184,.814),hue)
		for s in [-1.,1.]:
			rivet(crate+Vector3(.348*s,h,-.466))
	timber(crate+Vector3.UP*.309,Vector3(.81,.074,.874),ASH)
	for s in [-1.,1.]:
		for towards in [-1.,1.]:
			var p:=crate+Vector3(s*.369,.66,.438*towards-.011)
			block(p,Vector3(.101,.793,.026),ZENITH,.007,Basis.IDENTITY,.69)
			block(p+Vector3(s*.045,.0,-towards*.067),Vector3(.024,.789,.158),ZENITH,.008,Basis.IDENTITY,.61)
			for j in 4:
				var q:=p+Vector3(.0,-.294+j*.192,.0)
				rivet(q+Vector3(.0,.0,towards*.016),Vector3.BACK*towards)
				rivet(q+Vector3(s*.056,.0,-towards*.119),Vector3.RIGHT*s)
		var x:float=.398*s
		timber(crate+Vector3(x,1.073,.0),Vector3(.073,.073,.841),FIR)
		timber(crate+Vector3(.0,1.074,s*.423-.016),Vector3(.852,.073,.082),ASH)
	snow_on(crate+Vector3(.0,1.112,.41),.778,.098,27)
	snow_on(crate+Vector3(.314,1.111,-.441),.156,.098,78)
	var plaque:=crate+Vector3(.0,.866,-.474)
	block(plaque,Vector3(.565,.244,.034),TEAL,.017)
	words("ЛЁД",plaque+Vector3(-.06,.0,-.02),.272,PEARL,FRONT,.24)
	snowflake(plaque+Vector3(.164,.0,-.024),.069)
	for s in [-1.,1.]:
		rivet(plaque+Vector3(.25*s,.0,-.021),Vector3.FORWARD,.012,TIN)
	plate_light(crate+Vector3(.0,.655,-.462),.018)
	ice_strip(crate+Vector3(.0,.597,-.459),.353)
	# Бидон стоит в отдельной колодке на левом краю ящика.
	_can(Vector3(.16,.0,-.561),.188,.584)
	_cup(Vector3(.922,.0,-.546))
	_birch()

func _can(p:Vector3,r:float,h:float):
	var top:=h+DECK
	paint(TIN,.36,.67,ZINC_PLATE)
	loft(p,[[DECK+.017,.92*r,.92*r],[DECK+.036,r,r],[top-.172,r,r],
		[top-.124,r*.949,r*.949],[top-.085,r*.611,r*.611],[top-.017,r*.611,r*.611]],23)
	strap(p,r*1.034,DECK+.021,.042,IRON)
	strap(p,r*1.015,top-.197,.056,TEAL,.28)
	strap(p,r*.73,top-.027,.039,ZENITH)
	strap(p,r*.79,top+.001,.021,TIN)
	pipe(p+Vector3.UP*top,p+Vector3.UP*(top+.036),.033,IRON)
	var grip:=p+Vector3.UP*(top-.164)
	for s in [-1.,1.]:
		var k:=grip+Vector3(r*s,.0,.0)
		var d:Vector3=Vector3.RIGHT*s
		pipe(k-d*.02,k+d*.024,.029,IRON,.003,.61,10)
		rivet(k+d*.021,d,.016,ALLOY)
	var handle:=[]
	for k in 13:
		var t:=PI*k/12.
		handle.append(grip+Vector3(cos(t)*(r+.014),sin(t)*.289,.08*sin(t)))
	rope(handle,.009,NAVY,7,.51,1)
	var jnt:Vector3=handle[6]
	pipe(jnt-Vector3.RIGHT*.069,jnt+Vector3.RIGHT*.069,.021,ASH,.004,.03,10)
	var badge:=p+Vector3(.0,DECK+.198,-r-.005)
	drop(badge,.073,FRONT,GREEN)
	water_scale(p+Vector3(-r,DECK+.204,.0),LEFT,.202,.03)

func _cup(p:Vector3):
	paint(RED,.36,.29,4)
	loft(p,[[.269,.091,.091],[.276,.106,.106],[.396,.117,.117],[.405,.114,.114],
		[.406,.103,.103],[.286,.099,.099]],18)
	ring(p+Vector3.UP*.402,Vector3.UP,.115,.008,PEARL,19)
	paint(PEARL,.61,.09)
	rod(p+Vector3.UP*.313,p+Vector3.UP*.323,.099,-1.,.0,18)
	ring(p+Vector3(.119,.344,.0),Vector3.BACK,.05,.012,RED,17)
	snowflake(p+Vector3(.0,.334,-.112),.047)

func _birch():
	# Связка лежит торцами к тропе за салазками.
	var rng:=RandomNumberGenerator.new()
	rng.seed=83
	for tier in 3:
		for j in 4-tier:
			var p:=Vector3(.291+j*.143+.07*tier,.336+tier*.129,.68)
			var z:=Vector3.BACK*(.193+rng.randf_range(-.023,.017))
			var r:=rng.randf_range(.067,.079)
			paint(CUT.lerp(FOAM,rng.randf_range(.14,.66)),.81,.0,WOOD+2)
			rod(p-z,p+z,r,-1.,.0,10)
			paint(OAK.lerp(CUT,rng.randf()),.78,.0,CHOP)
			rod(p+z,p+z+Vector3.BACK*.005,r*.908,-1.,.0,10)
	rope([Vector3(.205,.27,.711),Vector3(.212,.419,.709),Vector3(.353,.634,.711),
		Vector3(.555,.676,.711),Vector3(.661,.646,.705),Vector3(.811,.352,.697),Vector3(.811,.265,.697)],.014,ASH,8,.03,3)

func _ice(level:int):
	var p:=FEED
	var top:float=LIPS[level]
	var base:float=FLOORS[level]
	var size:=Vector3(.777,top-base-.082,.701)
	if level==1: size=Vector3(.496,top-base-.088,.477)
	elif level==2: size=Vector3(.643,top-base-.091,.552)
	elif level>=3: size=Vector3(.669+(level-3)*.033,top-base-.114,.622+(level-3)*.023)
	if level==0:
		p=Vector3(.695,.0,.053)
		size=Vector3(.561,.56,.573)
	var start:=_v.size()
	packed_ice(p+Vector3.UP*base,size,681)
	if level>0:
		var rng:=RandomNumberGenerator.new()
		rng.seed=1238
		for i in 10:
			var q:=p+Vector3(rng.randf_range(-.145,.145),base+size.y+.061,
				rng.randf_range(-.133,.118))
			var v:=Vector3(.179,.179,.153)*rng.randf_range(.66,1.19)
			paint(CYAN.lerp(FOAM,rng.randf_range(.19,.89)),.21,.07)
			box(q,v,.019,Basis.from_euler(Vector3(.047*i,.414*i,.384*i)),1)
	for i in range(start,_v.size()): _d[i]=Vector2(FLOE,clampf((_v[i].y-base)/size.y,.0,1.))

func _hopper(level:int):
	var y:float=LIPS[level]
	var floor_y:float=FLOORS[level]
	var slope:float=[.0,.102,.164,.214,.242,.28,.317][level]
	var rx:float=[.0,.423,.451,.469,.487,.5,.518][level]
	var rz:float=[.0,.387,.397,.407,.421,.438,.454][level]
	var shape:float=[1.,.945,.58,.41,.327,.282,.276][level]
	var waist:=.348 if level<3 else .306
	var skirt:=.327 if level<3 else .286
	var rim:=FEED+Vector3.UP*y
	var teal:Color=TEAL if level<5 else GREEN
	var plate_color:=SAFETY if level>=3 else teal
	# Раскрытая горловина имеет собственную полость, скос со стороны
	# обслуживающего прохода и внутренний отбойник над дробилкой.
	var levels:=[
		loop(FEED+Vector3.UP*(floor_y-.156),waist,skirt,.0,32,shape),
		loop(FEED+Vector3.UP*(floor_y+.018),waist+.022,skirt+.02,.0,32,shape),
		loop(rim-Vector3.UP*.196,rx-.039,rz-.034,slope*.77,32,shape),
		loop(rim-Vector3.UP*.067,rx,rz,slope,32,shape),
		loop(rim,rx,rz,slope,32,shape)]
	var inside:=[
		loop(FEED+Vector3.UP*(floor_y-.009),waist-.027,skirt-.025,.0,32,shape),
		loop(FEED+Vector3.UP*(floor_y+.016),waist-.013,skirt-.012,.0,32,shape),
		loop(rim-Vector3.UP*.194,rx-.078,rz-.071,slope*.77,32,shape),
		loop(rim-Vector3.UP*.066,rx-.041,rz-.041,slope,32,shape),
		loop(rim,rx-.04,rz-.04,slope,32,shape)]
	paint(plate_color,.409,.32,4)
	skin(levels,1.,true,[.49,.62,.94,1.,1.])
	paint(GREEN,.48,.48,4)
	skin(inside,-1.,true,[.31,.43,.72,.84,.97])
	_cap(inside[0],Vector3.UP,.27)
	paint(BRASS,.43,.61)
	skin([levels.back(),inside.back()])
	_collar(levels.back(),.034 if level>=3 else .025,NAVY if level>1 else TIN)
	_collar(inside.back(),.012,ALLOY)
	if level<=2:
		_collar(levels[2],.019,BRASS)
		_collar(levels[1],.015,IRON)
		for s in [-1.,1.]:
			var q:=rim+Vector3(s*(rx-.01),-.121,.0)
			rope([q+Vector3.BACK*.125,q+Vector3(.081*s,.0,.117),
				q+Vector3(.081*s,.0,-.119),q+Vector3.FORWARD*.125],.015,IRON,9)
			pipe(q+Vector3(.084*s,.0,.071),q+Vector3(.084*s,.0,-.071),.026,ASH,.006,.02,10)
		if level==2:
			# Стальная корзина старого тепловоза усиливает клёпаный бак.
			var points:=loop(rim-Vector3.UP*.111,rx-.009,rz-.006,slope*.92,36,shape)
			for i in range(0,points.size(),2):
				var q:Vector3=points[i]
				var d:Vector3=(q-FEED)*Vector3(1.,.0,1.)
				rivet(q,d.normalized(),.013,BRASS)
	else:
		_collar(levels[3],.019,GOLD)
		for s in [-1.,1.]:
			for t in [-1.,1.]:
				var lower:=FEED+Vector3(s*.414,.407,t*.364)
				var upper:=rim+Vector3(s*(rx-.054),slope*rz*t-.083,t*(rz-.064))
				pipe(lower,upper,.028,NAVY,.005,.62,8)
				elbow(upper.lerp(lower,.45),Vector3.UP,.029)
				rivet(upper,Vector3.RIGHT*s,.028,TIN)
		var rear:=rim+Vector3(.0,slope*rz+.019,rz)
		snow_on(rear,.473,.094,147)
		if level>=4: _roller(level)
	# Основание расширяется вместе с бункером, первый бак помещается
	# в обечайке, старшие приводы требуют прямоугольной станины.
	if level==1:
		pipe(FEED+Vector3.UP*DECK,FEED+Vector3.UP*(floor_y+.03),.367,GREEN,.027,.41,28)
		strap(FEED,.387,DECK+.039,.067,NAVY)
		strap(FEED,.378,.543,.048,BRASS)
		water_scale(FEED+Vector3(.0,.449,-.363),FRONT,.193,.037)
	else:
		var tall:=floor_y-.137
		block(FEED+Vector3(.0,DECK+tall*.5,-.06),Vector3(.832,tall,.851),teal,.052)
		block(FEED+Vector3(.0,.334,-.057),Vector3(.911,.137,.931),NAVY,.023)
		block(FEED+Vector3(.0,floor_y-.051,-.071),Vector3(.882,.086,.906),IRON,.014)
		for s in [-1.,1.]:
			var wall:=FEED+Vector3(.387*s,floor_y*.5+.121,-.495)
			block(wall,Vector3(.073,floor_y-.229,.072),TIN,.01)
		vent(FEED+Vector3(.0,.563,-.482),Vector2(.618,.216),FRONT,4,IRON)
		if level>=4:
			_side_gear(level)
			if level>=5:
				rotor(Vector3(.568,.996,-.619),FRONT,.131,GOLD,ROTOR,5)
		else:
			vent(FEED+Vector3(.419,.552,-.029),Vector2(.606,.241),RIGHT,5,IRON)
	_label(level,y,rz,slope)
	_water(level)

func _collar(points:PackedVector3Array,r:float,hue:Color):
	var lip:=Array(points)
	lip.append(lip[0])
	paint(hue,.418,.654,4)
	path(lip,r,8,Vector3.UP,1.,1,1.,false)

func _label(level:int,y:float,rz:float,slope:float):
	var h:float=y-rz*slope-(.354 if level>=4 else .244)
	var w:=.652 if level>=3 else .581
	var p:=FEED+Vector3(.0,h,-rz-.052)
	var tone:=GREEN if level<3 else NAVY
	block(p+Vector3.BACK*.096,Vector3(w-.111,.235,.164),IRON,.022)
	frame_box(p,Vector3(w,.321,.075),tone,.021,FRONT,BRASS if level<3 else ZENITH)
	words("ЛЁД",p+Vector3(-.072,.047,-.054),.294,CREAM,FRONT,.31)
	snowflake(p+Vector3(.172,.053,-.059),.077,FRONT,CYAN)
	plate_light(p+Vector3(.128,-.078,-.059),.018)
	ice_strip(p+Vector3(-.111,-.078,-.054),.215)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			rivet(p+Vector3(s*(w*.5-.041),.107*t,-.051),Vector3.FORWARD,.011,ALLOY)
	if level==3:
		hazard(p+Vector3(.0,.198,.036),Vector2(.699,.055),FRONT,.016,9)
	elif level>3:
		# Винты закрывают вынос привода с обеих сторон таблички.
		for s in [-1.,1.]:
			var a:=p+Vector3(s*(w*.5+.062),.0,.063)
			block(a,Vector3(.091,.361,.153),NAVY,.018)
			rivet(a+Vector3.FORWARD*.085,Vector3.FORWARD,.022,BRASS)

static func rake(level:int) -> Vector3:
	var h:float=[.0,.0,.0,.0,1.482,1.571,1.666][level]
	return Vector3(.567,h,-.563)

func _roller(level:int):
	var p:=rake(level)
	var width:=.381+.019*(level-4)
	# Лопатки подгребают лёд у кромки, на старшей ступени ходит гребёнка.
	pipe(p-Vector3.RIGHT*(width+.071),p+Vector3.RIGHT*(width+.071),.068,NAVY,.005,.574,17)
	var start:=_v.size()
	for j in 12:
		var q:=p+Vector3.RIGHT*width*(j-5.5)/6.
		var advance:float=.528*absf(j-5.5)
		for k in 4:
			var b:=Basis(Vector3.RIGHT,advance+k*PI*.5)
			paint(TIN if j%3!=0 else GOLD,.428,.614,4)
			box(q+b.y*.069,Vector3(.048,.051,.035),.004,b,1)
	mark(start,VANES)
	for s in [-1.,1.]:
		var d:Vector3=Vector3.RIGHT*s
		var q:=p+d*(width+.039)
		block(q+Vector3(.0,-.026,.067),Vector3(.093,.248,.246),GREEN,.017)
		pipe(q,q+d*.069,.079,NAVY,.003,.622,14)
		rivet(q+d*.069,d,.047,TIN)
	if level==6:
		# Две замкнутые направляющие несут подвижный толкатель.
		for dx in [-.397,.397]:
			var rail:=Vector3(.567+dx,1.91,.191)
			pipe(rail+Vector3.FORWARD*.241,rail+Vector3.BACK*.211,.019,ALLOY,.003,.644,8)
			for z in [-.233,.193]:
				beam(rail+Vector3(.0,.0,z),rail+Vector3(signf(dx)*.096,-.148,z*.56),Vector2(.044,.045),NAVY)
		var a:=_v.size()
		var q:=Vector3(.567,1.912,.165)
		block(q,Vector3(.896,.082,.101),TEAL,.017)
		hazard(q+Vector3.FORWARD*.052,Vector2(.772,.06),FRONT,.014,12)
		for j in 8:
			var tooth:=q+Vector3((j-3.5)*.094,-.119,.0)
			beam(tooth-Vector3.UP*.104,tooth+Vector3.UP*.096,Vector2(.033,.029),TIN,.004)
		mark(a,INTAKE)

func _side_gear(level:int):
	var c:=Vector3(1.047,.61,-.17)
	pipe(c-Vector3.RIGHT*.103,c,.218,GASKET,.003,.563,22)
	var start:=_v.size()
	ring(c+Vector3.RIGHT*.011,Vector3.RIGHT,.152,.036,BRASS,24)
	for i in 12:
		var b:=Basis(Vector3.RIGHT,TAU*i/12.)
		paint(IRON,.44,.53,4)
		box(c+b.y*.18+Vector3.RIGHT*.012,Vector3(.068,.056,.055),.006,b,1)
		if i%2==0:
			pipe(c+Vector3.RIGHT*.011,c+b.y*.156+Vector3.RIGHT*.011,.016,ZENITH,.0,.55,7)
	pipe(c,c+Vector3.RIGHT*.059,.052,RED,.008,.342,10)
	rivet(c+Vector3.RIGHT*.061,Vector3.RIGHT,.026,IRON)
	mark(start,GEAR)
	if level>=5:
		for z in [-.41,.092]:
			var pos:=Vector3(1.043,.87,z)
			pipe(pos-Vector3.UP*.42,pos+Vector3.UP*.546,.018,ALLOY,.0,.622,7)
			pipe(pos-Vector3.UP*.478,pos+Vector3.UP*.068,.037,SAFETY,.008,.36,9)
			elbow(pos+Vector3.UP*.054,Vector3.UP,.035)
			for h in [.414,1.41]:
				var tip:=Vector3(1.043,h,z)
				pipe(tip-Vector3.RIGHT*.236,tip+Vector3.RIGHT*.048,.045,IRON,.004,.61,10)
				rivet(tip+Vector3.RIGHT*.048,Vector3.RIGHT,.025,BRASS)
		vent(Vector3(.993,.982,-.118),Vector2(.376,.221),RIGHT,5,TEAL)

func _water(level:int):
	# Увеличение горловины сопровождается ростом полезного объёма
	# резервуаров. Второй водосборник включён в общую обратку.
	var count:=1 if level<=2 else 2
	var h:float=[.0,.943,1.119,1.186,1.343,1.51,1.649][level]
	var r:float=[.0,.193,.208,.151,.166,.178,.182][level]
	for i in count:
		var x:=.529 if count==1 else (.334 if i==0 else .719)
		var p:=Vector3(x,.0,.696)
		var top:float=h-((.097 if level==3 else .069) if i==0 and count==2 else .0)
		var color:=TIN if i==0 else TEAL
		paint(color,.372,.686 if i==0 else .32,4)
		loft(p,[[DECK+.023,r*.816,r*.816],[DECK+.081,r,r],[top-.139,r,r],
			[top-.074,r*.921,r*.921],[top-.029,r*.764,r*.764],
			[top+.003,r*.436,r*.436]],17)
		strap(p,r+.013,DECK+.049,.077,IRON)
		strap(p,r+.008,top-.179,.065,GREEN if i==0 else SAFETY,.323)
		strap(p,r+.013,top-.12,.023,NAVY)
		strap(p,r*.536,top+.018,.046,BRASS)
		strap(p,r*.508,top+.049,.022,NAVY)
		drop(p+Vector3(.0,top-.301,r+.006),r*.428,Basis.IDENTITY,CREAM if i>0 else TEAL)
		var t:=top-DECK-.546
		water_scale(p+Vector3(.0,DECK+.124+t*.5,r+.002),Basis.IDENTITY,t,.043)
		if level>3:
			strap(p,r+.007,DECK+.129,.058,IRON)
			var q:=p+Vector3.UP*(top+.064)
			rope([q,q+Vector3(.0,.072,.0),q+Vector3(.0,.117,-.114),
				Vector3(x,top+.115,.21)],.024,COP,9)
			elbow(q+Vector3(.0,.117,-.199),Vector3.FORWARD,.026)
		else:
			var q:=p+Vector3.UP*(top-.173)
			pipe(q-Vector3.BACK*r,q+Vector3.FORWARD*.435,.026,BRASS)
			elbow(q+Vector3.FORWARD*(r+.054),Vector3.FORWARD,.029)
	if count>1:
		pipe(Vector3(.321,.452,.696),Vector3(.707,.452,.696),.036,COP,.003,.73,10)
		elbow(Vector3(.526,.452,.696),Vector3.RIGHT,.038)
		if level>=5:
			var midpoint:=Vector3(.526,h-.31,.865)
			pipe(midpoint+Vector3.FORWARD*.136,midpoint,.031,BRASS)
			wheel(midpoint,Basis.IDENTITY,.079,RED)
