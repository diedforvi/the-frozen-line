extends "res://story/reels/stage.gd"
## Механизм виден со стороны ручки. Ось проектора направлена по +X,
## плоскость проекции совпадает со стеной по другую сторону стола.
const Hand=preload("res://story/reels/hand.gd")
const LIGHT=preload("res://story/reels/beam.gdshader")
const PROJECTION=preload("res://story/reels/projection.gdshader")
const ENAMEL:=Color("#46635f")
const STEEL:=Color("#85908d")
const BAKELITE:=Color("#382b23")
const SHAFT:=Vector3(-.079,1.005,.101)
const HEIGHT:=.796
const APERTURE:=Vector3(.234,1.052,0.)
var housing:Node3D
var spool:Array[Node3D]=[]
var lever:Node3D
var hand:Hand
var bulb:OmniLight3D
var glow:Node3D
var image:ShaderMaterial
var dust:ShaderMaterial
var shine:Node3D
var wall:Node3D
var cylinder:Node3D

func setup() -> void:
	light_room(Color("#799eb9"),.321,Color("#263746"),.949)
	_darkroom()
	_mechanism()
	_beam()
	_screen()
	G.spot(self,Vector3(-.582,1.787,-.61),Vector3(-.147,1.016,.057),BLUE,3.98,2.7,51.)
	G.spot(self,Vector3(.791,2.075,.587),Vector3(0.,1.048,.0),AMBER,1.746,2.29,52.)
	G.omni(self,Vector3(.126,.949,.662),BLUE,.167,1.39)
	G.omni(self,Vector3(-.576,1.677,-.416),Color("#a6cde8"),.263,.897)
	G.omni(wall,Vector3(.674,.162,.49),AMBER,.293,1.91)
	G.omni(wall,Vector3(-.838,.411,.491),BLUE,.279,2.04)

func _darkroom() -> void:
	var stone:=G.new()
	var oak:=G.new()
	var paint:=G.new()
	var window:=G.new()
	var steel:=G.new()
	var table:=G.new()
	stone.box(Vector3(.743,1.661,-1.041),Vector3(2.16,3.4,.15),Color("#8e8879"))
	stone.box(Vector3(-1.85,1.661,-1.041),Vector3(.812,3.4,.15),Color("#8e8879"))
	stone.box(Vector3(-.93,.389,-1.041),Vector3(1.47,.847,.15),Color("#8e8879"))
	stone.join(self,G.STONE)
	window.box(Vector3(-.876,1.68,-1.023),Vector3(1.317,1.73,.048),Color("#b9d6ec"))
	window.join(self,G.LIT,false)
	for i in 4:
		paint.box(Vector3(-1.491+i*.399,1.446,-.968),Vector3(.043,1.32,.08),G.CREAM)
	for y in [.853,1.693]:
		paint.box(Vector3(-.923,y,-.951),Vector3(1.294,.047,.09),G.CREAM)
	paint.box(Vector3(-.898,.843,-.901),Vector3(1.599,.064,.276),G.CREAM)
	steel.tube(Vector3(-1.708,2.103,-.781),Vector3(-.187,2.103,-.781),.016,.016,G.IRON,18)
	var cloth:=G.new()
	cloth.offset=Vector3(-.735,.889,-.773)
	cloth.loft([[0.,.252,.073],[.022,.259,.077],[.32,.255,.079],
		[.393,.247,.086],[.434,.26,.081],[.469,.241,.077],
		[.572,.215,.081],[.728,.198,.087],[.948,.218,.088],
		[1.027,.235,.082],[1.054,.211,.075],[1.114,.08,.063]],
		Color("#29333f"),36,.014,.783)
	cloth.loft([[1.024,.103,.057],[1.067,.106,.08],[1.142,.092,.069],
		[1.181,.097,.063]],Color("#424957"),22,.003)
	cloth.rod(Vector3(.0,.084,.093),Vector3(-.006,1.044,.092),.017,LEAD,.01)
	steel.loop(Vector3(-.738,2.101,-.785),.028,.004,G.BRASS,I,21)
	steel.rod(Vector3(-.738,2.077,-.785),Vector3(-.738,2.024,-.785),.009,G.BRASS)
	for i in 6:
		steel.disc(Vector3(-.759,1.88-i*.13,-.669),.012,.011,BAKELITE,20)
	for side in [-1.,1.]:
		cloth.offset=Vector3(-.735+.235*side,1.917,-.755)
		cloth.basis=Basis(Z,.115*side)
		cloth.loft([[-.711,.064,.068],[-.673,.078,.073],[-.563,.072,.077],
			[-.331,.074,.08],[-.214,.088,.089],[-.026,.092,.093],
			[.011,.086,.091],[.048,.04,.05]],Color("#354351"),24,.006)
		cloth.offset=Vector3(-.735,.889,-.773)
		cloth.basis=I
		cloth.quad(Vector3(.011*side,.772,.103),Vector3(.167*side,.991,.106),
			Vector3(.101*side,1.076,.103),Vector3(.036*side,1.041,.103),Color("#47556a"))
		cloth.rod(Vector3(.086*side,.481,.072),Vector3(.203*side,.423,.059),.036,Color("#222e3d"),.014)
	cloth.join(self,G.CLOTH)
	paint.join(self,G.PAINT)
	steel.join(self,G.STEEL)
	G.veil(self,Vector3(-.306,1.424,-.836),.397,1.42,Color(.54,.78,1.,.51))
	table.box(Vector3(.533,HEIGHT-.043,.0),Vector3(2.831,.086,1.44),Color("#83523a"))
	table.box(Vector3(.228,HEIGHT+.0015,.0),Vector3(1.279,.003,.669),Color("#435950"))
	table.join(self,G.WOOD)
	var props:=G.new()
	for i in 4:
		var rot:=H*Basis(Z,.121*i-.366)
		var center:=Vector3(-.443,.803+i*.016,.161)
		props.slab(center,Vector3(.198,.271,.016),.009,G.CREAM.darkened(.138),rot,.002)
		props.slab(center+U*.008,Vector3(.21,.284,.0028),.004,Color("#685743").lightened(.068*i),rot)
	props.join(self,G.PAGE)
	oak.drum(Vector3(.297,.812,-.224),.096,.034,G.COPPER,36)
	oak.loop(Vector3(.297,.834,-.224),.094,.004,G.BRASS,H,40)
	oak.join(self,G.STEEL)

func _mechanism() -> void:
	housing=G.pivot(self)
	var metal:=G.new()
	var shell:=G.new()
	var copper:=G.new()
	var lamp:=G.new()
	for x in [-.12,.12]:
		for z in [-.062,.062]:
			shell.drum(Vector3(x,.818,z),.023,.039,BAKELITE,16)
			metal.drum(Vector3(x,.831,z),.025,.009,G.BRASS,24)
	shell.slab(Vector3(0.,.85,0.),Vector3(.367,.047,.19),.018,ENAMEL,I,.008)
	shell.slab(Vector3(-.032,.975,-.007),Vector3(.291,.24,.161),.033,ENAMEL,I,.007)
	shell.slab(Vector3(-.035,.976,.078),Vector3(.267,.214,.018),.02,ENAMEL.darkened(.164),I,.004)
	shell.slab(Vector3(.122,1.037,-.034),Vector3(.064,.091,.119),.012,LEAD,I,.005)
	shell.face_frame(Vector3(-.049,.921,.091),.169,.046,.006,.003,G.BRASS)
	metal.slab(Vector3(-.049,.921,.089),Vector3(.168,.046,.004),.003,BAKELITE)
	G.type(housing,"ЛУЧ   •   16",Vector3(-.048,.922,.092),.122,.017,G.CREAM,I,2)
	for x in [-.144,.079]:
		for y in [.893,1.06]:
			metal.disc(Vector3(x,y,.089),.0047,.006,G.SILVER)
			metal.box(Vector3(x,y,.092),Vector3(.007,.001,.0011),LEAD,Basis(Z,x*y*13.))
	for j in 17:
		var x:=-.149+.0093*j
		shell.slab(Vector3(x,1.055,.0875),Vector3(.004,.033,.003),.0019,Color("#101b20"))
		lamp.box(Vector3(x,1.054,.089),Vector3(.0012,.027,.0015),Color("#d98840"))
	for data in [[.153,.063,.029,STEEL],[.173,.017,.041,LEAD],[.193,.032,.038,G.BRASS],
		[.213,.021,.036,ENAMEL],[.225,.015,.039,LEAD],[.231,.007,.041,G.BRASS]]:
		metal.disc(Vector3(data[0],APERTURE.y,0.),data[2],data[1],data[3],36,G.SIDE)
	lamp.disc(APERTURE,.034,.002,Color("#ffefd4"),32,G.SIDE)
	glow=G.pivot(housing)
	lamp.join(glow,G.LIT,false)
	for j in 26:
		var a:=TAU*j/26.
		metal.rod(Vector3(.183,1.052+.038*cos(a),.038*sin(a)),
			Vector3(.203,1.052+.038*cos(a),.038*sin(a)),.0022,G.COPPER)
	for j in 2:
		var x:=(-.144 if j==0 else .079)
		var y:=(1.233 if j==0 else 1.214)
		var axis:=Vector3(x,y,.069)
		var rod:=Vector3((-.073 if j==0 else .021),1.032,-.023)
		metal.rod(rod,Vector3(x,y,-.023),.036,LEAD,.031)
		metal.tube(Vector3(x,y,-.056),axis+Z*.019,.017,.014,G.BRASS,20)
		var hub:=G.pivot(housing,axis)
		spool.append(hub)
		var drum:=G.new()
		var width:=.069 if j==0 else .046
		drum.disc(Vector3.ZERO,width,.017,Color("#342a25"),52)
		for i in 7:
			drum.loop(Vector3(0.,0.,.0086),width-.0053*i,.00056,BAKELITE.lightened(.112),I,40,5)
		for s in [-1.,1.]:
			var center:Vector3=Z*.011*s
			drum.disc(center,.027,.003,STEEL,28)
			drum.loop(center,.095,.004,STEEL.lightened(.07),I,48,8)
			drum.loop(center,.087,.0053,STEEL,I,48,8)
			for k in 6:
				var a:=k*PI/3.
				var spoke:=Vector3(cos(a),sin(a),0.)
				drum.box(center+spoke*.056,Vector3(.072,.016,.0042),STEEL,Basis(Z,a))
				drum.box(center+spoke*.056+Z*.003,Vector3(.061,.007,.0019),G.SILVER,Basis(Z,a))
		drum.disc(Z*.017,.014,.016,G.BRASS,32)
		drum.slab(Z*.025,Vector3(.026,.009,.005),.003,G.COPPER)
		drum.join(hub,G.STEEL)
	# Протяжка через три ролика окна и нижний маховик.
	var path:=[Vector3(-.212,1.233,.069),Vector3(-.2116,1.104,.069),
		Vector3(-.191,1.098,.069),Vector3(.114,1.124,.069),Vector3(.125,1.108,.069),
		Vector3(.128,1.054,.069),Vector3(.142,.976,.069),Vector3(.156,.978,.069),
		Vector3(.148,1.169,.069),Vector3(.119,1.241,.069)]
	for k in range(1,path.size()):
		metal.rod(path[k-1],path[k],.016,BAKELITE,.002)
	for c in [path[1],path[3],path[6]]:
		metal.disc(c,.013,.028,STEEL)
		metal.disc(c+Z*.0146,.0065,.0076,G.BRASS)
	metal.disc(Vector3(.057,.983,.098),.033,.021,G.BRASS,36)
	metal.disc(Vector3(.057,.983,.109),.025,.009,BAKELITE,32)
	cylinder=G.pivot(housing,Vector3(.057,.983,.115))
	var roller:=G.new()
	for i in 8:
		var a:=TAU*i/8.
		roller.box(Vector3(.019*cos(a),.019*sin(a),0.),Vector3(.014,.004,.004),STEEL,Basis(Z,a))
	roller.disc(Z*.0014,.009,.009,STEEL)
	roller.join(cylinder,G.STEEL)
	metal.disc(SHAFT,.019,.036,G.BRASS)
	metal.disc(SHAFT+Z*.015,.014,.021,LEAD)
	lever=G.pivot(housing,SHAFT+Z*.027)
	copper.slab(Vector3(.033,0.,0.),Vector3(.091,.018,.009),.0089,G.BRASS,I,.002)
	copper.disc(Z*.005,.008,.01,G.SILVER)
	copper.disc(Vector3(.067,0.,.021),.008,.053,G.SILVER)
	copper.disc(Vector3(.067,0.,.067),.013,.079,BAKELITE)
	copper.disc(Vector3(.067,0.,.108),.013,.006,G.BRASS)
	copper.join(lever,G.STEEL)
	hand=Hand.make(housing,1.,Color("#82433c"))
	shell.join(housing,G.PAINT)
	metal.join(housing,G.STEEL)
	G.veil(housing,Vector3(0.,.8,.002),.694,.469,Color(.023,.026,.03,.81),H)

func _beam() -> void:
	bulb=G.omni(housing,APERTURE+Vector3(.049,.005,.021),Color("#ffc96c"),.187,.531)
	shine=G.pivot(housing,APERTURE)
	dust=ShaderMaterial.new()
	dust.shader=LIGHT
	G.patch(shine,Vector3(.836,.052,0.),1.678,.812,dust,Basis(Z,.062))
	G.veil(shine,Vector3(.021,.002,.001),.238,.22,Color(.992,.77,.395,.47))
	G.veil(shine,Vector3(.015,0.,0.),.144,.129,Color(1.,.911,.707,.711),G.SIDE)

func _screen() -> void:
	wall=G.pivot(self,Vector3(1.862,1.119,0.),Basis(U,-PI*.5))
	var stone:=G.new()
	var oak:=G.new()
	var pen:=G.new()
	var files:=G.new()
	stone.box(Vector3(0.,.493,-.061),Vector3(3.21,3.38,.121),Color("#776d5a"))
	stone.box(Vector3(0.,-.961,-.034),Vector3(3.2,1.173,.132),Color("#37564e"))
	stone.join(wall,G.STONE)
	oak.box(Vector3(0.,-.321,.036),Vector3(3.21,.031,.023),WALNUT)
	oak.join(wall,G.WOOD)
	for s in [-1.,1.]:
		var nail:=Vector3(.674*s,.471,.009)
		pen.disc(nail,.013,.018,G.IRON)
		pen.disc(nail+Z*.009,.0054,.008,LEAD)
	for i in 4:
		var rot:=H*Basis(Z,-.099+i*.069)
		var center:=Vector3(.423,-.313+.021*i,.291)
		files.slab(center,Vector3(.271,.341,.021),.009,PAPER.darkened(.16),rot,.002)
		files.slab(center+U*.011,Vector3(.278,.349,.0023),.007,
			Color("#826245").darkened(i*.053),rot)
		files.slab(center+U*.013,Vector3(.169,.079,.001),.003,LINEN,rot)
		files.marks(center+U*.014,.129,.054,4,G.INK,rot)
	var cup:=Vector3(-.467,-.322,.297)
	pen.drum(cup+U*.056,.045,.112,ENAMEL,28)
	pen.loop(cup+U*.112,.045,.004,G.IRON,H)
	pen.drum(cup+U*.113,.039,.004,G.NIGHT,26)
	for j in 9:
		var start:=cup+Vector3(rng.randf_range(-.022,.022),.081,rng.randf_range(-.029,.029))
		var end:=start+Vector3(rng.randf_range(-.056,.063),rng.randf_range(.076,.163),rng.randf_range(-.05,.05))
		var color:Color=[G.IRON,G.CRIMSON,G.BRASS,LEAD][j%4]
		var tip:=end+(end-start).normalized()*.016
		pen.tube(start,end,.0051,.0051,color,6)
		pen.tube(end,tip,.0047,.001,PAPER,6)
		pen.tube(tip,tip+(end-start).normalized()*.005,.0013,.0001,LEAD,6)
	pen.join(wall,G.STEEL)
	files.join(wall,G.PAGE)
	image=ShaderMaterial.new()
	image.shader=PROJECTION
	G.patch(wall,Vector3(.0,.051,.003),1.569,.843,image)
	G.veil(wall,Vector3(0.,.062,.0036),1.988,1.208,Color(.766,.646,.396,.083))

## Короткие включения раздельны, ток в середине устанавливается после них.
func middle(u:float) -> float:
	var t:float=u*Sequence.TIME.wall
	if t<4.:return 1.-smoothstep(3.736,3.864,t)
	if t<6.85:return smoothstep(6.23,6.35,t)*(1.-smoothstep(6.51,6.61,t))
	if t<7.69:return smoothstep(7.239,7.35,t)*(1.-smoothstep(7.483,7.58,t))
	return smoothstep(7.731,7.86,t)

func pose(shot:String,u:float,motion:bool) -> void:
	if shot=="projector":
		housing.show()
		wall.hide()
		var cycle:=-TAU*(u*5.13-.037*sin(u*PI*4.))
		lever.rotation.z=cycle
		hand.wrap(lever.transform*Vector3(.067,0.,.067),Basis(Z,-.282+.154*cos(cycle))*Basis(Z,-R,-U),.013)
		hand.elbow(Vector3(.426,.891+.023*sin(cycle),.253))
		for j in 2:
			spool[j].rotation.z=.227*j+cycle*(.53 if j==0 else .719)
		cylinder.rotation.z=-2.161*cycle
		var strength:=smoothstep(.143,.181,u)*(.97+.024*sin(u*163.3))
		bulb.light_energy=strength*.183
		glow.visible=u>=.15
		shine.visible=u>=.143
		dust.set_shader_parameter("strength",strength)
		dust.set_shader_parameter("spin",u)
		var turn:=smoothstep(.004,1.,u) if motion else .431
		var establish:=1.-smoothstep(.015,.59,u) if motion else .339
		frame(Vector3(.035+.354*turn,1.31-.098*turn+.029*establish,1.147-.348*turn+.219*establish),
			Vector3(-.116+.113*turn-.076*establish,1.212-.138*turn+.096*establish,.018),
			40.-4.81*turn+3.1*establish,.92,1.91)
	else:
		housing.hide()
		wall.show()
		var settle:=smoothstep(.01,.649,u) if motion else .543
		var hold:=smoothstep(.632,.96,u) if motion else .134
		image.set_shader_parameter("middle",middle(u))
		image.set_shader_parameter("frame_index",floor(u*Sequence.TIME.wall*17.24))
		frame(wall.transform*Vector3(.14-.11*settle,.139-.101*settle,1.48-.21*settle+.033*hold),
			wall.transform*Vector3(.024-.027*settle,.027+.032*settle,.0),42.-6.7*settle+1.65*hold,.651,2.38)
