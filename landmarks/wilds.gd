extends "res://landmarks/model.gd"

func logs() -> void:
	for end: int in [-1,1]:
		g.box(Vector3(0,.044,end*1.467),Vector3(2.514,.212,.231),BEAM)
		for side: int in [-1,1]:
			g.box(Vector3(side*1.083,.439,end*1.467),Vector3(.138,1.127,.18),BEAM)
	for layer in 3:
		for j in 4-layer:
			var x := -.756+.253*layer+.505*j
			var y := .34+.404*layer
			var a := Vector3(x,y,-1.92-.102*((j+layer)%3))
			var b := Vector3(x,y,1.85+.124*((j*2+layer)%3))
			var r := .237 + .014*(j%2)
			g.tube(a,b,r,r,BEAM if j%2==0 else PINE,9)
			for p: Vector3 in [a,b]:
				var direction := Vector3.BACK*signf(p.z)
				g.tube(p,p+direction*.019,r*.852,r*.847,Color("d9a86b"),9)
				g.tube(p+direction*.018,p+direction*.031,r*.48,r*.46,CEDAR,8)
			if layer == 2 or j == 0 or j == 3-layer:
				var offset := Vector3.UP*.164
				if layer < 2:
					offset.x = .106*signf(x)
				g.tube(a+offset,b+offset,.181,.177,SNOW,8)
	for s: int in [-1,1]:
		g.rod(Vector3(-.933,.123,s*.892),Vector3(-.436,1.371,s*.892),.076,STEEL)
		g.rod(Vector3(.933,.123,s*.892),Vector3(.436,1.371,s*.892),.076,STEEL)
	g.ellipsoid(Vector3(-.912,.043,-.602),Vector3(.625,.263,1.025),SNOW,8,4)

func woodshed() -> void:
	for z: int in [-1,1]:
		for x: int in [-1,1]:
			g.box(Vector3(.891*x,1.148,1.724*z),Vector3(.187,2.411,.19),BEAM)
			g.rod(Vector3(.891*x,1.573,1.724*z),Vector3(.891*x,2.271,1.082*z),.128,PINE)
		for i in 7:
			g.box(Vector3(.12,.481+.217*i,1.732*z),Vector3(1.47,.182,.131),PINE)
	g.box(Vector3(0,.154,0),Vector3(1.981,.287,3.718),BEAM)
	for i in 11:
		g.box(Vector3(.913,1.148,1.439-i*.293),Vector3(.123,2.27,.254),PINE if i%2 else CEDAR)
	for i in 7:
		for j in 4-(i%2):
			var p := Vector3(-.44+.084*((i+j)%3),.503+i*.211,-1.403+j*.289+.133*(i%2))
			g.tube(p,p+Vector3.RIGHT*1.124,.126,.118,BEAM,7)
			g.tube(p,p+Vector3.LEFT*.021,.105,.106,CEDAR,7)
	crate(Vector3(.026,.648,1.04),Vector3(1.021,.677,.83),PINE)
	for k in 2:
		var low := Vector3(-1.25,0.,.252+.204*k)
		var high := low + Vector3(.351,2.,-.132)
		g.rod(low,high,.072,RED if k==1 else GOLD,.157)
		g.rod(high,high+Vector3(-.138,.254,0),.074,RED if k==1 else GOLD,.157)
		g.box(low + Vector3(.168,.861,0.),Vector3(.166,.21,.099),IRON)
	pitched_roof(Vector3(0,2.267,0),1.346,2.157,.88,RED)
	g.ellipsoid(Vector3(-.676,.079,1.71),Vector3(.923,.561,.898),SNOW,9,5)

func barrier() -> void:
	for j in range(-1,2):
		var z := j*2.731
		g.rod(Vector3(-.588,-.194,z),Vector3(.483,3.694,z),.215,BEAM)
		g.rod(Vector3(.251,2.88,z),Vector3(1.887,-.119,z),.186,RUST)
		g.rod(Vector3(-.288,.656,z),Vector3(1.61,.62,z),.154,IRON)
	for j in 11:
		var y := .29+j*.318
		var x := -.82+.091*j
		g.box(Vector3(x,y,0),Vector3(.161,.221,6.14),PINE.darkened((j%3)*.07),Basis(Vector3.BACK,-.264))
		if j%2 == 0:
			g.box(Vector3(x-.029,y+.142,0),Vector3(.224,.093,6.16),SNOW)
	g.ellipsoid(Vector3(-.88,-.119,.6),Vector3(1.239,1.237,2.453),SNOW,10,5)

func warning() -> void:
	g.box(Vector3(0,.78,0),Vector3(.169,1.686,.177),BEAM)
	for s: int in [-1,1]:
		var a := Vector3(-.85,1.616,s*.051)
		var b := Vector3(.85,1.616,s*.051)
		var c := Vector3(0.,3.023,s*.051)
		if s < 0:
			g.tri(b,a,c,GOLD)
		else:
			g.tri(a,b,c,GOLD)
		var z := s*.084
		g.tri(Vector3(-.471,1.806,z),Vector3(.082,1.806,z),Vector3(-.183,2.371,z),IRON)
		for j in 3:
			g.box(Vector3(.083+.172*j,2.298-.172*j,z),Vector3(.123,.14,.026),IRON,Basis(Vector3.BACK,.484+j*.31))
	g.rod(Vector3(-.85,1.616,0),Vector3(.85,1.616,0),.131,CORAL)
	for s: int in [-1,1]:
		g.rod(Vector3(s*.85,1.616,0),Vector3(0,3.023,0),.129,CORAL)
		g.rod(Vector3(s*.85,1.721,0),Vector3(0,3.128,0),.088,SNOW)

func cascade() -> void:
	# Два уступа на скалах, свисающие сосульки и ледяная осыпь.
	var rng := RandomNumberGenerator.new()
	rng.seed = 713
	for j in 7:
		var z := j*2.618-7.854
		var height := rng.randf_range(12.877,18.336)
		var x := -.188+.322*absf(j-3.)
		var tone := Color("5b788b").lightened(rng.randf_range(.0,.13))
		g.tube(Vector3(x,0.,z),Vector3(x+1.714,height,z+.287),3.7,2.724,tone,7)
		g.ellipsoid(Vector3(x+1.568,height,z+.225),Vector3(2.943,.871,2.982),SNOW,8,4)
	for level in 2:
		var top := 17.4 if level == 0 else 9.11
		var low := 8.07 if level == 0 else .7
		var x := -1.591 if level == 0 else -3.404
		var width := 5.257 if level == 0 else 6.792
		var prev: Array[Vector3] = []
		for j in 25:
			var z := lerpf(-width,width,j/24.0)
			var side := .881*(absf(z)/width)**3
			var xi := x + rng.randf_range(-.243,.308) + side
			var edge := top + rng.randf_range(-.397,.394)
			var heel := low + rng.randf_range(-.89,.311)
			var strand: Array[Vector3] = [
				Vector3(xi+.253,edge,z),
				Vector3(xi-.593,edge-.946,z),
				Vector3(xi-1.026,lerpf(edge,heel,.71),z),
				Vector3(xi-1.553,heel,z)
			]
			if j > 0:
				for k in 3:
					var hue: Color = [Color("e4f2ff"),Color("4793b2"),Color("306383")][k]
					var color := hue.lightened(rng.randf_range(.0,.43))
					gloss.quad(prev[k],strand[k],strand[k+1],prev[k+1],color)
			if j%4 != 0:
				var lip := strand[1]+Vector3(-.126,.367,0)
				var point := strand[2]+Vector3(-.723,rng.randf_range(-1.61,2.75),.1)
				var tint := LENS.lightened(.51) if j%3 else GLACIER
				gloss.tube(lip,point,rng.randf_range(.138,.36),.007,tint,6)
				if j%3 == 2:
					g.ellipsoid(lip+Vector3.UP*.127,Vector3(.661,.529,.855),SNOW,7,3)
					for i in 3:
						var root := lip+Vector3(-.432,.139,-.289+.276*i)
						var tip := root + Vector3(-.313,rng.randf_range(-2.831,-1.286),-.009)
						gloss.tube(root,tip,.151,0.,SNOW,5)
			prev = strand
		g.ellipsoid(Vector3(x-.071,top-.026,0),Vector3(1.568,.784,width+.364),SNOW,13,5)
		for s: int in [-1,1]:
			ballast(Vector3(x-.226,low+.046,s*width),Vector3(2.21,3.118,2.817),STEEL)
	for j in 12:
		var p := Vector3(-4.412,rng.randf_range(.647,1.119),-6.46+1.17*j)
		gloss.ellipsoid(p,Vector3(1.233,rng.randf_range(.817,1.881),1.487),SHADE if j%3 else LENS,7,4)
		for t in 2:
			var q := p+Vector3(rng.randf_range(-1.921,-.548),-.864,t*.343)
			var tip := q+Vector3(rng.randf_range(-1.896,-.162),rng.randf_range(1.778,3.456),.227)
			gloss.tube(q,tip,.671,.124,GLACIER.lightened(.151*(j%4)),5)
			g.tube(tip.lerp(q,.124),tip+Vector3.UP*.052,.213,.088,SNOW,5)

func ravine() -> void:
	# Стыкуемые берега под мостом. Граница на ±30 совпадает на соседних секциях.
	var prev: Array[Vector3] = []
	var colors := [Color("4c697c"),Color("839baa"),SHADE,Color("6fa4b8"),Color("315e75"),
		Color("578ca4"),Color("86b1c6"),SHADE,Color("92a6b0"),Color("56788b")]
	for j in 13:
		var z := 30.-5.*j
		var wave := sin(z*PI/30.)*4.05
		var turn := cos(z*PI/15.)*2.91
		var row: Array[Vector3] = [
			Vector3(-55.,2.82,z),Vector3(-40.+wave,-4.87,z),Vector3(-28.+wave,-16.73,z),
			Vector3(-19.+turn,-20.3,z),Vector3(-13.+wave,-20.3,z),Vector3(-1.+wave,-20.37,z),
			Vector3(14.+turn,-20.37,z),Vector3(21.+turn,-20.3,z),Vector3(29.+wave,-17.29,z),
			Vector3(42.+wave,-6.27,z),Vector3(55.,2.82,z)]
		if j>0:
			for k in 10:
				var tone: Color = colors[k]
				var mat := gloss if k in [3,4,5,6] else g
				mat.quad(prev[k],prev[k+1],row[k+1],row[k],tone.darkened(.017*(j%3)))
		prev = row
	for i in 18:
		var p := Vector3(sin(1.63*i)*15.,-20.298,cos(.861*i)*27.)
		g.ellipsoid(p,Vector3(1.49+(i%3)*.624,.234,1.067+(i%4)*.477),SNOW,7,3)
	for side: int in [-1,1]:
		for j in 6:
			ballast(Vector3(side*(34.+2.649*sin(j*3.1)),-13.7,-23.55+j*9.367),
				Vector3(6.612,7.144+3.457*cos(j*2.46),5.381),STEEL.lightened(.034*(j%3)))

func hut() -> void:
	# Рыбацкая будка на полозьях и заиндевевшая труба.
	for s: int in [-1,1]:
		g.box(Vector3(.879*s,.128,0),Vector3(.21,.31,4.355),BEAM)
		g.rod(Vector3(.879*s,.11,2.143),Vector3(.879*s,.519,2.731),.149,BEAM,.266)
		g.box(Vector3(0,.338,s*1.372),Vector3(3.21,.244,.191),PINE)
	g.box(Vector3(0,.48,0),Vector3(3.47,.162,3.945),PINE)
	g.box(Vector3(.061,1.643,0),Vector3(2.872,2.348,3.677),SEA)
	for j in 17:
		g.box(Vector3(-1.399,1.711,-1.737+.216*j),Vector3(.096,2.303,.198),TEAL.darkened(.047*(j%3)))
	for s: int in [-1,1]:
		g.box(Vector3(-1.433,1.743,s*1.814),Vector3(.135,2.399,.143),CERAMIC)
		g.box(Vector3(.066,1.821,1.899*s),Vector3(1.064,.961,.112),CERAMIC)
		lit.box(Vector3(.066,1.81,1.965*s),Vector3(.831,.778,.024),GLOW)
		g.box(Vector3(.066,1.81,1.989*s),Vector3(.074,.801,.033),BEAM)
	pitched_roof(Vector3(0,2.794,0),1.798,2.143,.95,RED)
	cabin_window(Vector3(-1.499,1.87,-.798),1.058,.851,CERAMIC)
	g.box(Vector3(-1.481,1.477,.931),Vector3(.148,1.934,1.081),CERAMIC)
	g.box(Vector3(-1.575,1.413,.931),Vector3(.072,1.787,.934),CORAL)
	g.box(Vector3(-1.627,1.891,.931),Vector3(.056,.496,.584),BEAM)
	lit.box(Vector3(-1.663,1.89,.931),Vector3(.029,.383,.481),GLOW)
	g.box(Vector3(-1.646,1.342,.616),Vector3(.124,.058,.157),GOLD)
	g.box(Vector3(-1.985,.148,.91),Vector3(.531,.323,1.142),BEAM)
	g.box(Vector3(-1.988,.309,.91),Vector3(.561,.083,1.172),SNOW)
	porch_light(Vector3(-1.823,2.48,.931))
	g.drum(Vector3(.75,3.813,-.91),.144,1.886,IRON,9)
	g.drum(Vector3(.75,4.772,-.91),.246,.173,STEEL,9,.109)
	g.drum(Vector3(.75,4.883,-.91),.217,.124,SNOW,9,.116)
	for k in 9:
		var p := Vector3(-1.775,2.849,-1.952+.428*k)
		gloss.tube(p,p+Vector3(-.024,-.193-.058*(k%4),0),.051,0.,LENS,5)
	g.ellipsoid(Vector3(-1.476,.048,-1.132),Vector3(.718,.476,1.237),SNOW,8,4)

func boat() -> void:
	g.box(Vector3(0,.062,.1),Vector3(.803,.222,2.751),BEAM)
	var widths := [.348,.564,.664,.531,.036]
	var zs := [-1.912,-1.244,.113,1.204,2.05]
	for s: int in [-1,1]:
		for j in 4:
			var a := Vector3(s*float(widths[j]),.563+.193*(1 if j==0 else 0),float(zs[j]))
			var b := Vector3(s*float(widths[j+1]),.563+.263*(1 if j==3 else 0),float(zs[j+1]))
			var c := Vector3(b.x*.623,.019,b.z*.78)
			var d := Vector3(a.x*.623,.019,a.z*.78)
			g.quad(a,b,c,d,RED if j%2==0 else RUST)
			g.rod(a,b,.082,PINE)
			g.rod(a+Vector3.UP*.054,b+Vector3.UP*.054,.073,SNOW)
			g.rod(a.lerp(d,.39),b.lerp(c,.39),.057,CERAMIC)
	g.box(Vector3(0,.464,-1.791),Vector3(.709,.554,.123),BEAM,Basis(Vector3.RIGHT,-.299))
	for z: float in [-.874,.63]:
		g.box(Vector3(0,.455,z),Vector3(1.082,.086,.311),PINE)
	g.ellipsoid(Vector3(.036,.278,.028),Vector3(.538,.209,1.362),SNOW,9,4)
	g.rod(Vector3(-.709,.626,-1.054),Vector3(.696,.623,1.079),.054,BEAM)
	g.rod(Vector3(.696,.623,1.079),Vector3(1.032,.615,1.549),.22,PINE,.065)
	g.ellipsoid(Vector3(-.522,.057,-.631),Vector3(.59,.174,1.104),SNOW,8,4)

func fishing() -> void:
	gloss.drum(Vector3(0,.011,0),.558,.032,Color("154559"),11)
	for j in 12:
		var p := Vector3(.61*sin(TAU*j/12.),.037,.61*cos(TAU*j/12.))
		g.ellipsoid(p,Vector3(.19,.084+.039*(j%2),.179),SNOW,6,3)
	g.rod(Vector3(.569,0.,.591),Vector3(.378,1.148,.666),.038,PINE)
	g.tri(Vector3(.378,1.142,.666),Vector3(.418,.902,.666),Vector3(.279,1.05,1.012),CORAL)
	g.drum(Vector3(.937,.232,-.65),.176,.449,SEA,9,.225)
	g.drum(Vector3(.937,.453,-.65),.241,.045,EDGE,9)
	g.drum(Vector3(.937,.482,-.65),.197,.025,IRON,9)
	g.rod(Vector3(.695,.452,-.634),Vector3(.934,.713,-.634),.033,STEEL)
	g.rod(Vector3(1.167,.452,-.634),Vector3(.934,.713,-.634),.033,STEEL)

func pressure_ridge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1458
	for j in 13:
		var p := Vector3(rng.randf_range(-.638,1.063),-.386,-5.482+j*.936)
		var tip := p + Vector3(rng.randf_range(-1.127,.861),rng.randf_range(1.186,4.673),rng.randf_range(-.81,.81))
		var radius := rng.randf_range(.711,1.533)
		gloss.tube(p,tip,radius,radius*.287,GLACIER.lightened(.04*(j%7)),5)
		g.tube(tip.lerp(p,.136),tip+Vector3.UP*.122,radius*.429,radius*.234,SNOW,5)
	g.ellipsoid(Vector3(-.415,-.102,0),Vector3(2.84,.85,6.91),SNOW,13,5)

func beacon() -> void:
	g.drum(Vector3.UP*.427,2.168,.89,STEEL,14,1.882)
	g.drum(Vector3.UP*.918,1.934,.177,SNOW,14,1.81)
	for j in 5:
		g.drum(Vector3.UP*(1.983+j*1.972),1.694-j*.154,1.98,CORAL if j%2==0 else CERAMIC,14,1.54-j*.154)
	g.drum(Vector3.UP*10.943,1.472,.401,IRON,14,1.673)
	g.drum(Vector3.UP*11.216,1.724,.164,SNOW,14)
	g.drum(Vector3.UP*11.527,1.074,.551,SEA,12)
	lit.drum(Vector3.UP*12.448,.923,1.307,Color("fff0a1"),12)
	g.drum(Vector3.UP*13.172,1.211,.218,IRON,12)
	g.drum(Vector3.UP*13.581,1.297,.641,SNOW,12,.256)
	g.drum(Vector3.UP*14.197,.066,.682,BEAM,7)
	g.ellipsoid(Vector3.UP*14.573,Vector3.ONE*.157,GOLD,7,4)
	for j in 12:
		var a := TAU*j/12.
		var b := TAU*(j+1)/12.
		var u := Vector3(cos(a),0,sin(a))
		var v := Vector3(cos(b),0,sin(b))
		var p := Vector3.UP*11.984
		g.rod(u*1.557 + Vector3.UP*11.258,u*1.557+p,.063,IRON)
		g.rod(u*1.557+p,v*1.557+p,.063,IRON)
		g.rod(u*.927+Vector3.UP*11.748,u*.927+Vector3.UP*13.182,.083,IRON)
	g.box(Vector3(-1.607,2.164,0),Vector3(.189,2.429,1.264),IRON)
	g.box(Vector3(-1.711,2.083,0),Vector3(.062,2.306,1.093),SEA)
	g.box(Vector3(-1.744,2.229,.344),Vector3(.13,.129,.135),GOLD)
	porch_light(Vector3(-1.956,2.96,1.022))
	g.box(Vector3(-1.46,3.079,1.018),Vector3(.614,.131,.148),IRON)
	for i in 4:
		g.box(Vector3(-2.12-i*.322,.739-i*.19,0),Vector3(.379,.225,1.531),STEEL)
		g.box(Vector3(-2.12-i*.322,.853-i*.19,0),Vector3(.389,.063,1.552),SNOW)
	for i in 5:
		var angle := i*.958
		var r := Vector3(-cos(angle),0,sin(angle))
		var p := r*(1.429-.121*i)+Vector3.UP*(4.15+1.363*i)
		g.tube(p,p+r*.14,.271,.269,IRON,10)
		lit.tube(p+r*.139,p+r*.149,.177,.177,GLOW,10)
	for i in 9:
		var angle := .659*i
		ballast(Vector3(2.351*cos(angle),-.018,2.391*sin(angle)),Vector3(.681,.427,.721),STEEL)
