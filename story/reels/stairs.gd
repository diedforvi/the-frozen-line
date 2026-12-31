extends "res://story/reels/stage.gd"
## Борис на лестнице. Сначала человек и дверь, затем оставленный ключом
## отпечаток. При возвращении в общий ракурс взгляд уже поднят.
const Speaker=preload("res://story/reels/speaker.gd")
const Hand=preload("res://story/reels/hand.gd")
const WRIST=Vector3(-.145,.126,.424)
const BODY=Vector3(-.072,.572,-.222)
var man:Speaker
var right:Hand
var other:Hand
var key:Node3D
var loop:Node3D

func setup() -> void:
	light_room(Color("#95b0c9"),.31,Color("#303f53"),.89)
	_entrance()
	_boris()
	_key()
	G.spot(self,Vector3(-1.3,1.97,.7),Vector3(-.11,1.,-.08),Color("#accfff"),2.72,5.,62.)
	G.spot(self,Vector3(.97,2.14,-.96),Vector3(-.093,.96,-.08),AMBER,6.1,4.2,54.)
	G.omni(self,Vector3(.674,1.22,.667),Color("#ffd6aa"),.331,1.91)
	G.omni(self,Vector3(-.601,2.1,-1.28),Color("#cae6ff"),1.29,1.8)
	G.omni(self,Vector3(-.22,.971,.377),Color("#ffce99"),.034,.52)

func _entrance() -> void:
	var stone:=G.new()
	var paint:=G.new()
	var steel:=G.new()
	var wood:=G.new()
	var lit:=G.new()
	var green:=Color("#48787a")
	var plaster:=Color("#c1b399")
	var stair:=Color("#817a6e")
	var rail:=Color("#273942")
	for j in 7:
		var y:=(j+1)*.162
		var z:=.43-.291*j
		stone.box(Vector3(-.2,y-.087,z-.155),Vector3(2.42,.173,.31),stair)
		stone.box(Vector3(-.2,y-.018,z),Vector3(2.439,.036,.034),stair.lightened(.086))
		stone.box(Vector3(-.2,y-.063,z+.002),Vector3(2.417,.057,.003),stair.darkened(.229))
		for k in 65:
			var x:=rng.randf_range(-1.34,.98)
			var ch:=rng.randf_range(.0015,.0085)
			stone.box(Vector3(x,y+.0001,z-rng.randf_range(.024,.274)),Vector3(ch*1.72,.0004,ch),
				stair.lightened(rng.randf_range(-.28,.21)),Basis(U,rng.randf_range(0.,3.1)))
		var grip:=Vector3(.885,y+.81,z-.143)
		steel.rod(grip-U*.826,grip,.026,rail)
		steel.box(grip-U*.788,Vector3(.087,.054,.069),rail.lightened(.13))
		steel.rod(grip-U*.725+Z*.145,grip-U*.579-Z*.14,.028,rail)
	steel.rod(Vector3(.885,.892,.44),Vector3(.885,2.013,-1.57),.048,rail)
	wood.rod(Vector3(.885,.922,.44),Vector3(.885,2.043,-1.57),.088,WALNUT,.045)
	steel.rod(Vector3(.885,2.018,-1.565),Vector3(.885,2.018,-2.433),.05,rail)
	wood.rod(Vector3(.885,2.045,-1.561),Vector3(.885,2.045,-2.433),.084,WALNUT,.045)
	stone.box(Vector3(0.,-.083,.46),Vector3(6.,.166,5.),stair)
	stone.box(Vector3(0.,1.048,-2.04),Vector3(6.,.171,1.12),stair)
	stone.box(Vector3(0.,2.211,-2.519),Vector3(6.,4.7,.095),plaster)
	stone.box(Vector3(0.,1.21,-2.455),Vector3(6.,1.88,.034),green)
	paint.box(Vector3(0.,2.17,-2.431),Vector3(6.,.035,.035),green.darkened(.3))
	stone.box(Vector3(-1.425,1.68,-.322),Vector3(.07,3.8,5.),plaster)
	stone.box(Vector3(-1.363,.766,.39),Vector3(.056,1.96,2.74),green)
	stone.box(Vector3(-1.363,1.009,-1.752),Vector3(.056,2.47,1.64),green)
	paint.box(Vector3(-1.327,2.257,-1.752),Vector3(.03,.033,1.64),green.darkened(.3))
	paint.box(Vector3(-1.327,1.776,-.159),Vector3(.03,.033,1.64),green.darkened(.3))
	for j in 121:
		var height:=rng.randf_range(1.23,2.15)
		var z:=rng.randf_range(-2.39,-1.007)
		var center:=Vector3(-1.333,height,z)
		var chip:=rng.randf_range(.009,.051)
		stone.tri(center,center+U*chip*.32+Z*chip,center+U*chip*.71-Z*chip*.14,plaster.darkened(.25))
	stone.box(Vector3(1.999,1.68,-.322),Vector3(.18,3.8,5.),green.darkened(.21))
	# Полотнище старой двери, филёнки и тёмные поля.
	var door:=Vector3(-.348,2.191,-2.376)
	wood.box(door,Vector3(1.028,2.105,.125),Color("#714132"))
	wood.face_frame(door+Z*.061,1.176,2.258,.143,.078,WALNUT.darkened(.217))
	for j in 3:
		wood.face_frame(door+Vector3(0.,.65-.67*j,.071),.823,.568,.046,.039,Color("#925d42"))
		wood.face_frame(door+Vector3(0.,.65-.67*j,.073),.736,.486,.034,.016,Color("#633c2c"))
	steel.slab(door+Vector3(.421,.034,.089),Vector3(.092,.269,.032),.019,G.BRASS)
	steel.rod(door+Vector3(.426,.061,.142),door+Vector3(.275,.062,.141),.034,G.BRASS)
	steel.disc(door+Vector3(.424,.06,.114),.033,.051,G.BRASS)
	steel.disc(door+Vector3(.424,-.039,.107),.023,.008,rail)
	steel.disc(door+Vector3(0.,.485,.091),.017,.041,G.BRASS)
	steel.slab(door+Vector3(0.,.72,.081),Vector3(.193,.097,.012),.019,rail)
	G.type(self,"18",door+Vector3(0.,.72,.088),.14,.064,G.CREAM,I,2)
	for j in 2:
		var cord:=Vector3(.361+j*.043,1.141,-2.391)
		steel.rod(cord,cord+U*2.37,.028,rail)
	paint.box(Vector3(.76,2.687,-2.357),Vector3(.84,.72,.167),rail.lightened(.17))
	for j in 3:
		paint.face_frame(Vector3(.76,2.91-j*.213,-2.254),.798,.201,.043,.022,rail)
		steel.box(Vector3(.684,2.932-j*.213,-2.232),Vector3(.41,.036,.031),rail)
		steel.disc(Vector3(.998,2.89-j*.213,-2.21),.032,.023,G.BRASS)
	lit.box(Vector3(-1.293,2.231,.222),Vector3(.03,1.48,1.777),Color("#c8e3fc"))
	for j in 3:
		paint.box(Vector3(-1.241,2.231,-.612+.823*j),Vector3(.086,1.67,.074),G.CREAM)
	paint.box(Vector3(-1.24,2.413,.222),Vector3(.091,.077,1.802),G.CREAM)
	stone.box(Vector3(-1.19,1.476,.222),Vector3(.289,.09,1.937),plaster)
	stone.join(self,G.STONE)
	paint.join(self,G.PAINT)
	wood.join(self,G.UPRIGHT)
	steel.join(self,G.STEEL)
	lit.join(self,G.LIT,false)
	G.veil(self,Vector3(-1.16,2.16,.22),2.33,2.33,Color(.7,.82,.95,.27),G.SIDE)
	G.veil(self,Vector3(-.092,.4877,-.193),.841,.471,Color(.06,.053,.044,.86),H)

func _boris() -> void:
	man=Speaker.new()
	add_child(man)
	man.position=BODY
	man.sculpt(true)
	man.sleeve(Vector3(-.224,.324,.031),Vector3(-.284,.146,.204),WRIST)
	man.sleeve(Vector3(.224,.324,.031),Vector3(.265,.145,.22),Vector3(.154,.101,.409))
	right=Hand.new()
	man.add_child(right)
	right._sculpt(1.,Speaker.COAT,true)
	right.position=WRIST
	other=Hand.new()
	man.add_child(other)
	other._sculpt(-1.,Speaker.COAT,false)
	other.position=Vector3(.154,.101,.409)
	other.basis=Basis(U,-.47)*Basis(R,2.053)
	other.grip(.334)
	var b:=G.new()
	var pants:=Color("#414351")
	for side in [-1.,1.]:
		var knee:=Vector3(.206*side,-.037,.42)
		var begin:=Vector3(.129*side,0.,0.)
		b.offset=begin
		b.basis=Basis(Quaternion(U,(knee-begin).normalized()))
		b.loft([[-.074,.042,.063],[0.,.116,.122],[.181,.11,.096],
			[.323,.099,.098],[.388,.09,.089],[.43,.092,.087],
			[.468,.081,.067],[.487,.046,.039]],pants,24,.007)
		b.offset=knee
		b.basis=Basis(Quaternion(U,(Vector3(.229*side,-.473,.589)-knee).normalized()))
		b.loft([[-.056,.058,.06],[.031,.087,.089],[.116,.081,.078],
			[.224,.074,.076],[.319,.069,.069],[.368,.076,.073],
			[.395,.064,.073]],pants,21,.006)
		b.offset=Vector3(.229*side,-.57,.601)
		b.basis=Basis(U,.199*side)
		b.loft([[0.,.078,.149,.061],[.023,.077,.148,.061],
			[.05,.076,.144,.055],[.07,.073,.131,.044],[.109,.064,.089,.009],
			[.169,.065,.077]],Color("#382e2c"),22,.003,.81)
	b.join(man,G.CLOTH)

func _key() -> void:
	key=G.pivot(right)
	var metal:=G.new()
	var nickel:=Color("#d4c9ac")
	metal.slab(Vector3(.022,0.,0.),Vector3(.02,.022,.0038),.007,nickel,I,.00065)
	metal.slab(Vector3(-.007,0.,0.),Vector3(.042,.0085,.0029),.00082,nickel,I,.00032)
	for s in [-1.,1.]:
		metal.box(Vector3(-.007,.00151,s*.00145),Vector3(.041,.0013,.00038),G.BRASS)
		metal.disc(Vector3(.0261,.0,s*.00189),.00274,.00039,LEAD)
		metal.box(Vector3(.011,0.,s*.00174),Vector3(.0034,.013,.00063),G.BRASS)
	for j in 5:
		var d:=.0026 if j%2==0 else .0045
		metal.slab(Vector3(-.025+j*.0064,-.0039,0.),Vector3(.0037,d,.00253),.0005,nickel)
	loop=G.pivot(key,Vector3(.0261,.0,.0))
	var ring:=G.new()
	ring.loop(Vector3(.01,.0,0.),.0104,.00078,G.SILVER,I,34)
	ring.loop(Vector3(.0102,.0006,.00062),.0104,.00069,nickel,I,34)
	ring.join(loop,G.STEEL)
	metal.join(key,G.STEEL)
	var dark:=G.new()
	dark.slab(Vector3(.02,0.,.002),Vector3(.0055,.015,.0003),.002,Color("#6f5443"))
	dark.join(key,G.PAINT)
	G.veil(key,Vector3(-.005,0.,-.00215),.067,.023,Color(.13,.052,.041,.73))
	G.veil(key,Vector3(.022,0.,-.00217),.036,.033,Color(.13,.052,.041,.75))

func pose(_shot:String,u:float,motion:bool) -> void:
	var t:float=u*Sequence.TIME.stairs
	var open:=smoothstep(.366,.532,u)
	var lift:=smoothstep(.609,.711,u)
	var speech:=0.
	for j in [0,2]:
		var line:Array=Sequence.WORDS.stairs[j]
		speech+=smoothstep(line[0],line[0]+.14,t)*(1.-smoothstep(line[1]-.14,line[1],t))
	var pitch:=.333-.504*lift+.022*sin(2.49*t)*speech+.064*sin(u*PI)
	var turn:=-.142+.367*lift+.024*sin(t*1.87)
	man.act(t,Vector3(pitch,turn,.057-.094*lift+.011*sin(t)),Vector2(.17*lift,-.71+1.23*lift),speech,.91-.35*lift)
	right.basis=Basis(U,.355+.038*open)*Basis(-R,Z,U)*Basis(R,.13+.04*sin(t))*Basis(U,.787*(1.-open))
	right.offer(open)
	var slide:=smoothstep(.388,.961,open)
	key.position=Vector3(-.0035+.0045*slide,.051+.016*slide,.0206-.0023*slide+.00012*sin(PI*slide))
	key.basis=Basis(Z,.344+.062*slide)*Basis(U,-.152+.135*slide)*Basis(R,.037)
	loop.basis=Basis(R,.066+.229*slide+.051*sin(t))
	if t<4.326:
		var d:=smoothstep(0.,4.326,t) if motion else .43
		frame(Vector3(.472-.147*d,1.557-.073*d,1.43-.143*d),Vector3(-.107,1.031-.079*d,-.066),44.-2.7*d)
	elif t<7.494:
		var d:=smoothstep(4.326,7.494,t) if motion else .59
		var palm:=BODY+WRIST+Vector3(.028,.014,.042)
		frame(palm+Vector3(.093-.031*d,.308-.018*d,.164-.017*d),palm,23.5-1.11*d,.56)
	else:
		var d:=smoothstep(7.494,11.73,t) if motion else .515
		frame(Vector3(.212-.054*d,1.376-.057*d,.709-.076*d),Vector3(-.051,1.163,-.071),34.51-2.27*d,.54)
