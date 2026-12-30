extends "res://landmarks/station.gd"
## Строения с наземными фундаментами. Старые и новые варианты используют
## одно и то же место, а движущиеся части не выходят в проезд.

const POST := Vector3(3.66,0.,-1.88)
const WING := Vector3(0.,4.856,0.)
const DRIVE := Vector3(-2.187,1.77,1.061)
const CARRIAGE := Vector3(-1.96,1.20,-.94)
const RADAR := Vector3(.21,8.19,-.46)
const GAUGE := Vector3(-1.47,8.98,1.85)

func dispatch_closed() -> void:
	_dispatch(false)

func dispatch() -> void:
	_dispatch(true)
	semaphore(true)
	# Трос дистанционного привода от балкона до рычага семафора.
	g.rod(Vector3(.121,1.47,-.5),Vector3(1.74,2.24,-1.35),.034,STEEL)
	g.rod(Vector3(.048,4.87,-.136),Vector3(.107,1.27,-.411),.061,GOLD)
	g.tube(Vector3(0.,4.856,-.26),Vector3(0.,4.856,.32),.127,.127,IRON,9)
	g.tube(Vector3(0.,4.856,.32),Vector3(0.,4.856,.36),.074,.074,GOLD,8)

func _dispatch(live: bool) -> void:
	var p := POST
	var wall := SEA if live else BEAM
	g.box(p+Vector3.UP*.43,Vector3(4.1,.96,4.64),STEEL)
	g.box(p+Vector3.UP*2.194,Vector3(3.878,3.54,4.49),wall)
	for j in 10:
		var y := 1.01+.264*j
		g.box(p+Vector3(0,y,0),Vector3(3.916,.043,4.531),wall.lightened(.107))
	g.box(p+Vector3.UP*.92,Vector3(4.22,.177,4.81),IRON)
	g.box(p+Vector3.UP*1.03,Vector3(4.22,.083,4.81),SNOW)
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			g.box(p+Vector3(1.923*s,2.425,2.216*t),Vector3(.211,2.906,.198),CERAMIC if live else PINE)
		for j in 2:
			var pane := p+Vector3(-1.948,2.76,(.82+1.4*j)*s)
			if j==1:
				pane = p+Vector3(s*.808,2.76,2.255)
				g.box(pane,Vector3(1.602,1.503,.146),CERAMIC if live else IRON)
				if live:
					lit.box(pane+Vector3.BACK*.081,Vector3(1.408,1.316,.023),GLOW)
					g.box(pane+Vector3.BACK*.118,Vector3(.069,1.348,.071),BEAM)
					g.box(pane+Vector3(0,.27,.12),Vector3(1.43,.066,.071),BEAM)
				else:
					for k in 4:
						g.box(pane+Vector3(0.,-.59+.387*k,.103),Vector3(1.657,.31,.112),PINE.darkened(.11*k))
			elif live:
				cabin_window(pane,1.314,1.292,CERAMIC)
			else:
				g.box(pane,Vector3(.133,1.51,1.482),IRON)
				for k in 5:
					g.box(pane+Vector3(-.119,-.54+.273*k,0.),Vector3(.096,.231,1.562),PINE.darkened(.12*(k%3)))
				g.rod(pane+Vector3(-.178,-.713,-.706),pane+Vector3(-.167,.68,.743),.128,CEDAR)
	g.box(p+Vector3(-1.96,1.594,.0),Vector3(.339,.379,3.92),RED if live else STEEL)
	g.box(p+Vector3(-2.11,1.613,0.),Vector3(.097,.066,3.925),CERAMIC if live else RUST)
	pitched_roof(p+Vector3.UP*3.921,2.409,2.746,1.041,CORAL if live else IRON)
	if not live:
		g.ellipsoid(p+Vector3(-1.861,.097,.823),Vector3(1.312,.852,1.754),SNOW,10,5)
		return
	g.box(p+Vector3(.988,4.87,-1.135),Vector3(.659,2.146,.614),RED)
	g.box(p+Vector3(.988,5.936,-1.135),Vector3(.794,.212,.752),IRON)
	for s: int in [-1,1]:
		g.box(p+Vector3(-2.213,3.847,s*1.95),Vector3(.47,.153,.161),IRON)
		lit.box(p+Vector3(-2.338,3.755,s*1.95),Vector3(.25,.136,.224),GLOW)
	g.box(p+Vector3(-2.532,4.286,0.),Vector3(.162,.747,3.428),IRON)
	g.box(p+Vector3(-2.621,4.286,0.),Vector3(.057,.616,3.272),TEAL)
	g.box(p+Vector3(-2.565,4.7,0.),Vector3(.296,.12,3.576),SNOW)
	sparkle(p+Vector3(0.,4.309,2.586),.812,false)
	var pt := p+Vector3(-1.27,5.116,-1.197)
	g.drum(pt,.057,2.046,IRON,6)
	for k in 4:
		g.rod(pt+Vector3(0.,.267*k,-.455),pt+Vector3(0.,.267*k,.455),.042,IRON)

func old_mill() -> void:
	# Высохшие козлы вокруг старого дровника. Полезный габарит остаётся
	# тем же при замене на цех даже в момент покупки.
	for s: int in [-1,1]:
		g.box(Vector3(s*1.573,.283,0.),Vector3(.94,.682,4.743),BEAM)
		for k in range(-1,2):
			var x := 1.413+k*.249
			g.tube(Vector3(s*x,.721,-2.343),Vector3(s*x,.721,2.376),.18,.18,PINE,8)
		for t: int in [-1,1]:
			g.box(Vector3(1.958*s,1.18,2.249*t),Vector3(.198,2.419,.202),BEAM)
		g.rod(Vector3(2.*s,.278,-2.231),Vector3(2.*s,2.083,2.25),.132,RUST)
		g.box(Vector3(1.577*s,.897,0),Vector3(.962,.116,4.78),SNOW)
	g.ellipsoid(Vector3(-1.721,.13,-.835),Vector3(1.12,.789,1.723),SNOW,9,5)

func mill() -> void:
	g.box(Vector3.UP*.22,Vector3(4.148,.519,4.767),STEEL)
	g.box(Vector3(.291,2.11,0),Vector3(3.47,3.654,4.634),BEAM)
	for k in 17:
		g.box(Vector3(-1.494,2.149,-2.17+k*.27),Vector3(.112,3.49,.261),PINE.lightened(.07*(k%3)))
	for s: int in [-1,1]:
		g.box(Vector3(-1.018,2.153,2.301*s),Vector3(1.971,3.712,.179),PINE)
		g.box(Vector3(.122,2.707,s*2.369),Vector3(2.777,1.573,.169),BEAM)
		lit.box(Vector3(.122,2.707,s*2.463),Vector3(2.566,1.39,.031),GLOW)
		for k in range(-1,2):
			g.box(Vector3(.17+k*.708,2.72,s*2.5),Vector3(.072,1.386,.088),BEAM)
		g.box(Vector3(.119,3.01,s*2.5),Vector3(2.57,.087,.085),BEAM)
		for t: int in [-1,1]:
			var foot := Vector3(t*1.962,2.167,2.307*s)
			g.box(foot,Vector3(.238,3.894,.253),BEAM)
			g.box(foot-Vector3.UP*1.672,Vector3(.296,.332,.327),IRON)
		g.box(Vector3(-2.141,2.76,s*1.76),Vector3(.185,1.345,.114),STEEL)
	g.box(Vector3(-2.13,.77,0.),Vector3(.254,.476,4.882),SEA)
	g.box(Vector3(-2.13,3.633,0.),Vector3(.239,.612,4.863),SEA)
	for k in range(-3,4):
		var base := Vector3(-1.972,.84,-1.064+.33*k)
		g.tube(base-Vector3.RIGHT*.345,base+Vector3.RIGHT*.345,.118,.118,EDGE,8)
	g.box(Vector3(-1.836,1.685,-1.418),Vector3(.353,2.222,.436),RED)
	g.box(Vector3(-1.922,2.52,-1.418),Vector3(.541,.253,1.266),CORAL)
	g.box(Vector3(-1.937,2.834,.114),Vector3(.32,.288,4.304),BEAM)
	lit.box(Vector3(-2.026,2.689,-.76),Vector3(.103,.058,1.21),GLOW)
	cabin_window(Vector3(-1.571,2.052,.73),1.324,.838,BEAM)
	pitched_roof(Vector3.UP*3.934,2.58,2.974,1.489,CORAL)
	sparkle(Vector3(0.,4.454,2.864),.813,false)
	g.drum(Vector3(.975,4.936,-1.23),.253,3.339,STEEL,10)
	for h: float in [5.34,6.52]:
		g.drum(Vector3(.975,h,-1.23),.32,.132,IRON,10)
	g.drum(Vector3(.975,6.85,-1.23),.429,.297,CORAL,10,.21)
	g.drum(Vector3(.975,7.011,-1.23),.312,.184,SNOW,10,.033)

func flywheel() -> void:
	wheel(Vector3.ZERO,true,.89,GOLD,7)
	g.tube(Vector3(-.204,.0,.0),Vector3(.701,.0,.0),.139,.139,STEEL,8)
	g.tube(Vector3(-.193,.0,.0),Vector3(-.21,.0,.0),.206,.206,CORAL,10)
	g.box(Vector3(-.136,.773,0.),Vector3(.046,.174,.307),RED)

func feed() -> void:
	for s: int in [-1,1]:
		g.box(Vector3(.024,.057,s*.599),Vector3(.616,.511,.071),IRON)
		g.box(Vector3(-.264,.145,s*.599),Vector3(.107,.246,.117),GOLD)
	g.box(Vector3(.0,-.181,.0),Vector3(.636,.117,2.121),STEEL)
	g.tube(Vector3(.0,.109,-1.069),Vector3(.0,.109,1.141),.256,.221,CEDAR,10)
	g.tube(Vector3(.0,.109,-1.07),Vector3(.0,.109,1.143),.188,.164,CERAMIC,10)

func weather_base() -> void:
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			var toe := Vector3(1.737*s,.0,1.86*t)
			var head := Vector3(1.506*s,4.333,1.621*t)
			g.box(toe+Vector3.UP*.373,Vector3(.479,.815,.514),STEEL)
			g.rod(toe,head,.286,IRON)
			g.rod(toe,Vector3(head.x,head.y,-head.z),.105,PINE)
			g.rod(toe,Vector3(-head.x,head.y,head.z),.085,STEEL)
	g.box(Vector3.UP*4.226,Vector3(4.41,.349,4.656),IRON)
	g.box(Vector3.UP*4.462,Vector3(4.434,.133,4.687),SNOW)

func weather_closed() -> void:
	weather_base()
	g.box(Vector3(.014,4.89,.0),Vector3(2.092,.94,2.391),BEAM)
	g.ellipsoid(Vector3(-.183,5.328,.02),Vector3(1.96,.862,2.217),SNOW,9,5)
	g.rod(Vector3(1.521,4.42,-.8),Vector3(-1.28,6.893,1.502),.116,RUST)
	g.rod(Vector3(-1.66,6.828,.885),Vector3(-.842,6.931,1.99),.064,EDGE)

func weather() -> void:
	weather_base()
	g.box(Vector3(.164,5.524,.004),Vector3(3.214,2.354,3.973),CORAL)
	for s: int in [-1,1]:
		cabin_window(Vector3(-1.469,5.882,.842*s),1.33,.796,CERAMIC)
		g.box(Vector3(.031,5.839,s*2.029),Vector3(2.666,1.068,.128),CERAMIC)
		lit.box(Vector3(.031,5.839,s*2.112),Vector3(2.463,.891,.054),GLOW)
		g.box(Vector3(.031,5.839,s*2.152),Vector3(.093,.94,.062),IRON)
		g.box(Vector3(-2.191,5.158,s*2.215),Vector3(.076,1.417,.076),STEEL)
	g.box(Vector3(-2.191,5.49,0.),Vector3(.069,.073,4.5),GOLD)
	g.box(Vector3(.0,6.696,.0),Vector3(4.13,.199,4.61),IRON)
	g.box(Vector3(.0,6.895,.0),Vector3(4.243,.225,4.757),SNOW)
	g.drum(Vector3(.21,7.492,-.46),.233,1.243,TEAL,12)
	g.drum(Vector3(.21,7.991,-.46),.421,.183,IRON,12)
	g.drum(GAUGE-Vector3.UP*1.697,.057,3.423,CERAMIC,7)
	for i in 4:
		g.drum(GAUGE-Vector3.UP*(.33+.67*i),.071,.279,CORAL,7)
	for i in 11:
		g.rod(Vector3(-2.128,.48+i*.363,-1.479),Vector3(-2.159,.48+i*.363,-.978),.069,EDGE)
	for s: int in [-1,1]:
		g.rod(Vector3(-2.14,.051,-1.231+s*.251),Vector3(-2.14,4.447,-1.231+s*.251),.074,STEEL)
	g.rod(Vector3(1.747,6.37,1.943),Vector3(1.747,10.216,1.943),.06,STEEL)
	lit.ellipsoid(Vector3(1.747,10.249,1.943),Vector3.ONE*.121,Color("ff6439"),7,4)

func dish() -> void:
	var aim := Vector3(-1.,.452,0.).normalized()
	var y := Vector3.UP.slide(aim).normalized()
	var z := aim.cross(y)
	var hub := Vector3(.11,.387,.0)
	for i in 24:
		var a := TAU*i/24.
		var b := TAU*(i+1)/24.
		var r := y*cos(a)+z*sin(a)
		var s := y*cos(b)+z*sin(b)
		var u := hub+r*.692+aim*.113
		var v := hub+s*.692+aim*.113
		var w := hub+r*1.358+aim*.564
		var x := hub+s*1.358+aim*.564
		var tint := Color("dae7df") if i%2 else CERAMIC
		g.tri(hub,u,v,tint)
		g.quad(u,w,x,v,tint)
		g.rod(w,x,.067,TEAL)
		if i%6==0:
			g.rod(w,hub+aim*1.597,.036,STEEL)
	g.rod(Vector3.ZERO,hub,.237,STEEL)
	g.tube(hub+aim*1.446,hub+aim*1.739,.146,.119,CORAL,8)

func anemometer() -> void:
	g.drum(Vector3.ZERO,.121,.24,IRON,7)
	for i in 3:
		var a := TAU*i/3.
		var arm := Vector3(cos(a),0,sin(a))
		var tangent := Vector3(-arm.z,0,arm.x)
		g.rod(Vector3.ZERO,arm*.844,.041,IRON)
		g.tube(arm*.871-tangent*.166,arm*.871+tangent*.088,.216,.047,GOLD,9)
		g.tube(arm*.871-tangent*.168,arm*.871-tangent*.17,.181,.181,RUST,9)
