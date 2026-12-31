extends "res://story/reels/stage.gd"
## Кухня в сумерках. Два источника — снег за окном и лампа с абажуром.
## Стакан и ложка жёстко привязаны к столу даже во время звука в трубке.
const YARD=preload("res://story/reels/yard.gdshader")
const GLASS=preload("res://story/reels/crystal.gdshader")
const TWILL=preload("res://story/reels/twill.gdshader")
const TEA=Vector3(.158,.781,.142)
const TOP:=.762
const BLUE_WARE=Color("#446f83")
const OAK=Color("#734b32")
const TEAL=Color("#446362")
const TILE=Color("#bfc8b4")
const PORCELAIN=Color("#e2d6c3")
const WALL=Color("#a99b83")
const CHAIR=Vector3(-.294,0.,-.296)
var snow:ShaderMaterial
var spoon:MeshInstance3D
var glass:Node3D

func kitchen() -> void:
	light_room(Color("#839fae"),.337,Color("#263542"),.934)
	_walls()
	_counter()
	_table()
	_light()
	_tea()
	G.spot(self,Vector3(.982,1.787,-1.401),Vector3(-.169,.795,.314),Color("#8ac8ff"),5.432,4.52,49.)
	G.omni(self,Vector3(.576,1.196,-.867),Color("#83bfff"),.284,1.64)
	G.omni(self,Vector3(-.749,1.424,-1.085),Color("#ffbc7d"),.661,1.608,true)
	G.omni(self,Vector3(-.891,1.132,1.24),Color("#e3b594"),.372,2.1)

func _walls() -> void:
	var stone:=G.new()
	var oak:=G.new()
	var paint:=G.new()
	var pipe:=G.new()
	stone.box(Vector3(-.789,1.298,-1.711),Vector3(2.086,2.639,.113),WALL)
	stone.box(Vector3(1.748,1.298,-1.711),Vector3(.424,2.639,.113),WALL)
	stone.box(Vector3(.916,.407,-1.711),Vector3(1.346,.844,.113),WALL)
	stone.box(Vector3(.916,2.436,-1.711),Vector3(1.347,.391,.113),WALL)
	for s in [-1.,1.]:
		stone.box(Vector3(1.799*s,1.326,.416),Vector3(.084,2.652,4.146),WALL)
		paint.box(Vector3(1.74*s,.412,.416),Vector3(.034,.827,4.146),TEAL)
		oak.box(Vector3(1.707*s,.837,.416),Vector3(.032,.026,4.146),OAK)
	stone.box(Vector3(0.,2.676,.421),Vector3(3.55,.14,4.22),G.CREAM)
	stone.join(self,G.STONE)
	for i in 25:
		oak.box(Vector3(0.,-.022,-1.579+i*.168),Vector3(3.51,.045,.167),OAK.darkened(.11+.034*cos(i*3.1)))
	oak.join(self,G.WOOD)
	var center:=Vector3(.889,1.54,-1.675)
	snow=ShaderMaterial.new()
	snow.shader=YARD
	G.patch(self,center,1.396,1.611,snow)
	paint.face_frame(center+Z*.056,1.369,1.527,.1,.087,PORCELAIN)
	paint.face_frame(center+Z*.111,1.221,1.378,.021,.027,Color("#a49f91"))
	paint.box(center+Z*.061,Vector3(.058,1.485,.117),PORCELAIN)
	paint.box(center+Z*.127,Vector3(.079,1.465,.038),G.CREAM)
	for y in [-.11,.463]:
		paint.box(center+Vector3(0.,y,.081),Vector3(1.334,.052,.118),PORCELAIN)
		paint.box(center+Vector3(0.,y,.127),Vector3(1.343,.073,.03),G.CREAM)
	paint.box(Vector3(.898,.844,-1.514),Vector3(1.538,.057,.342),G.CREAM)
	paint.box(Vector3(.898,.799,-1.537),Vector3(1.472,.041,.19),WALL)
	pipe.tube(Vector3(.905,1.491,-1.429),Vector3(.905,1.387,-1.429),.012,.013,G.BRASS)
	for y in [1.476,1.409]:
		pipe.disc(Vector3(.905,y,-1.486),.016,.12,G.BRASS)
	for j in 17:
		var x:=.353+j*.066
		paint.slab(Vector3(x,.446,-1.519),Vector3(.056,.564,.146),.019,TILE,I,.012)
		paint.slab(Vector3(x,.446,-1.438),Vector3(.032,.447,.016),.014,WALL,I,.003)
	for y in [.229,.645]:
		paint.tube(Vector3(-.082,y,-1.516),Vector3(1.728,y,-1.516),.033,.033,TILE,12)
	paint.join(self,G.PAINT)
	pipe.join(self,G.STEEL)
	_pot(Vector3(1.292,.874,-1.493))
	_pot(Vector3(.431,.874,-1.45),.639)
	var curtains:=G.new()
	for s in [-1.,1.]:
		var color:=Color("#687e77")
		curtains.offset=Vector3(.89+s*.678,.891,-1.387)
		curtains.loft([[0.,.142,.038],[.016,.141,.04],[.189,.109,.029],
			[.294,.096,.033],[.37,.063,.029],[.486,.072,.036],
			[.707,.101,.038],[.977,.124,.041],[1.382,.143,.053],
			[1.428,.14,.053]],color,36,.024,.583)
		curtains.loft([[.337,.076,.054],[.348,.083,.061],
			[.386,.081,.061],[.402,.074,.054]],G.CREAM.darkened(.156),23,.003)
		for j in 3:
			curtains.box(Vector3(0.,.043+.016*j,.053),Vector3(.283,.007,.004),G.CREAM)
	curtains.join(self,G.CLOTH)

func _pot(point:Vector3,factor:=1.) -> void:
	var vase:=G.pivot(self,point)
	vase.scale=Vector3.ONE*factor
	var b:=G.new()
	b.drum(Vector3(0.,.073,0.),.079,.145,OAK.lightened(.061),27,.105)
	b.drum(Vector3(0.,.147,0.),.113,.034,Color("#a06048"),27)
	b.drum(Vector3(0.,.165,0.),.096,.011,WALNUT.darkened(.324),27)
	b.drum(Vector3(0.,.017,0.),.119,.022,Color("#ac6a52"),28)
	b.join(vase,G.CERAMIC)
	var branches:=G.new()
	for j in 9:
		var root:=Vector3(.029*cos(4.1*j),.162,.029*sin(4.13*j))
		var end:=root+Vector3(.101*cos(j*2.18),.173+.117*cos(3.02*j),.069*sin(j*2.8))
		var color:=Color("#4f6342").lightened(.047*cos(2.3*j))
		branches.tube(root,end,.004,.0023,color,8)
		for k in 5:
			var at:=root.lerp(end,.36+.146*k)
			var rot:=Basis(U,j*4.78+k*2.47)*Basis(Z,-.997+.29*cos(j))
			branches.round_part(at+rot.y*.039,Vector3(.021,.055,.008),color.lightened(.013*k),11,7,rot)
	branches.join(vase,G.PAINT)

func _counter() -> void:
	var tile:=G.new()
	var wood:=G.new()
	var body:=G.new()
	var handle:=G.new()
	var hot:=G.new()
	tile.box(Vector3(-.765,1.31,-1.64),Vector3(1.982,.899,.058),Color("#816e5d"))
	for row in 6:
		for col in 13:
			var p:=Vector3(-1.651+col*.148,.978+.143*row,-1.606)
			var tone:=TILE.darkened(rng.randf_range(.0,.11))
			tile.slab(p,Vector3(.146,.141,.017),.005,tone,I,.003,2)
			if row==1 and col%3==0:
				tile.box(p+Z*.009,Vector3(.095,.095,.006),TEAL,Basis(Z,.785))
				tile.box(p+Z*.012,Vector3(.075,.075,.006),TILE,Basis(Z,.785))
				tile.box(p+Z*.015,Vector3(.04,.04,.006),TEAL,Basis(Z,.785))
	body.box(Vector3(-.827,.454,-1.334),Vector3(1.806,.874,.578),TEAL.darkened(.226))
	wood.box(Vector3(-.827,.899,-1.334),Vector3(1.864,.049,.634),OAK)
	body.box(Vector3(-.873,1.907,-1.459),Vector3(1.783,.764,.383),OAK.darkened(.236))
	for j in 4:
		for high in [false,true]:
			var p:=Vector3(-1.504+.433*j,1.907 if high else .457,-1.236 if high else -1.019)
			var tint:=OAK if high else Color("#55766e")
			var frame:=wood if high else body
			frame.slab(p,Vector3(.426,.742,.047),.012,tint,I,.007)
			frame.face_frame(p+Z*.028,.354,.649,.024,.021,tint.lightened(.059))
			frame.face_frame(p+Z*.026,.297,.584,.014,.006,tint.darkened(.131))
			var grip:=p+Vector3(.117,(.159 if not high else -.166),.082)
			for s in [-1.,1.]:
				handle.disc(grip+Vector3(0.,.056*s,-.026),.019,.051,G.BRASS)
			handle.tube(grip-U*.066,grip+U*.066,.01,.01,G.BRASS,14)
	hot.box(Vector3(-.88,1.519,-1.368),Vector3(1.339,.014,.07),Color("#ffd5a1"))
	body.box(Vector3(-.025,.478,-1.337),Vector3(.481,.887,.632),TILE)
	tile.box(Vector3(-.025,.926,-1.337),Vector3(.51,.037,.66),PORCELAIN)
	body.slab(Vector3(-.025,.435,-.997),Vector3(.421,.5,.073),.033,LEAD,I,.01)
	body.slab(Vector3(-.025,.441,-.949),Vector3(.358,.374,.031),.021,Color("#162634"))
	handle.rod(Vector3(-.216,.709,-.932),Vector3(.161,.709,-.932),.029,G.SILVER)
	for j in 4:
		handle.disc(Vector3(-.206+.118*j,.831,-.994),.029,.041,LEAD,24)
		handle.box(Vector3(-.206+.118*j,.841,-.969),Vector3(.004,.027,.009),G.CREAM)
		var center:=Vector3(-.146+(j%2)*.247,.952,-1.459+(j/2)*.247)
		handle.drum(center,.106,.019,G.IRON,29)
		for q in 3:
			handle.loop(center+U*.01,.069+.011*q,.004,LEAD,H,29)
	_kettle(Vector3(-.146,.969,-1.219))
	for j in 4:
		var p:=Vector3(-1.501+.212*j,.93,-1.341)
		tile.drum(p+U*.073,.076,.137,PORCELAIN,24)
		tile.drum(p+U*.141,.082,.022,BLUE_WARE,24)
		tile.drum(p+U*.159,.018,.02,BLUE_WARE,16)
		tile.drum(p+U*.04,.077,.009,BLUE_WARE,24)
		tile.loop(p+Z*.076+U*.092,.026,.0023,CARMINE,I,21)
	var cloth:=G.new()
	cloth.box(Vector3(-.511,.744,-.991),Vector3(.264,.421,.012),LINEN)
	cloth.box(Vector3(-.511,.939,-1.108),Vector3(.264,.012,.248),LINEN)
	for j in 3:
		cloth.box(Vector3(-.511,.574+j*.028,-.981),Vector3(.264,.012,.01),CARMINE)
	cloth.join(self,G.CLOTH)
	handle.tube(Vector3(-1.246,1.375,-1.509),Vector3(-.413,1.375,-1.509),.009,.009,G.BRASS,14)
	for j in 4:
		var p:=Vector3(-1.163+.154*j,1.374,-1.509)
		handle.loop(p,.024,.003,G.BRASS,G.SIDE)
		handle.rod(p-U*.023,p-U*.185,.013,G.SILVER)
		handle.round_part(p-U*.207,Vector3(.029,.044,.016),G.SILVER,15,12,Basis(U,j*.439))
	tile.join(self,G.CERAMIC)
	wood.join(self,G.UPRIGHT)
	body.join(self,G.PAINT)
	handle.join(self,G.STEEL)
	hot.join(self,G.LIT,false)

func _kettle(p:Vector3) -> void:
	var b:=G.new()
	b.offset=p
	var color:=Color("#b3523a")
	b.loft([[0.,.09,.09],[.015,.104,.104],[.022,.113,.113],
		[.061,.12,.12],[.123,.111,.111],[.169,.085,.085],[.186,.071,.071]],color,32)
	b.drum(Vector3(0.,.193,0.),.076,.016,G.SILVER,32)
	b.drum(Vector3(0.,.212,0.),.024,.029,LEAD,21)
	b.half_ring(Vector3(0.,.147,0.),Vector2(.137,.151),.0,PI,.012,LEAD,29)
	b.half_ring(Vector3(0.,.147,0.),Vector2(.137,.151),.293*PI,.414*PI,.022,G.NIGHT,17)
	b.tube(Vector3(-.093,.082,0.),Vector3(-.171,.189,0.),.037,.023,color,18)
	b.tube(Vector3(-.171,.189,0.),Vector3(-.184,.211,0.),.023,.024,G.SILVER,19)
	b.tube(Vector3(-.184,.211,0.),Vector3(-.187,.216,0.),.017,.017,LEAD,19)
	b.loop(Vector3(0.,.013,0.),.1,.007,G.SILVER,H,32)
	b.join(self,G.CERAMIC)

func _table() -> void:
	var table:=G.new()
	var chair:=G.new()
	var pottery:=G.new()
	var cloth:=G.new()
	table.slab(Vector3(-.033,.728,.343),Vector3(1.386,.909,.068),.041,Color("#985f42"),H,.009)
	table.face_frame(Vector3(-.033,.658,.343),1.186,.773,.105,.034,OAK,H)
	for x in [-.612,.552]:
		for z in [-.028,.721]:
			table.tube(Vector3(x,0.,z),Vector3(x,.696,z),.032,.053,OAK,9)
			table.drum(Vector3(x,.535,z),.052,.042,OAK.lightened(.058),14)
	table.join(self,G.WOOD)
	var plaid:=ShaderMaterial.new()
	plaid.shader=TWILL
	cloth.box(Vector3(-.042,TOP+.0015,.342),Vector3(1.437,.003,.302),G.CREAM)
	for s in [-1.,1.]:
		cloth.box(Vector3(-.042+.718*s,TOP-.109,.342),Vector3(.007,.231,.302),G.CREAM)
		for j in 17:
			cloth.tube(Vector3(-.042+.719*s,TOP-.208,.201+.017*j),
				Vector3(-.042+.718*s,TOP-.269-.021*sin(j*2.7),.201+.017*j),
				.0043,.0013,G.CREAM)
	cloth.node(self,plaid)
	chair.offset=CHAIR
	chair.basis=Basis(U,.271)
	var color:=Color("#8d5434")
	chair.slab(Vector3(0.,.476,0.),Vector3(.463,.439,.052),.061,color,H,.011)
	for s in [-1.,1.]:
		chair.tube(Vector3(.21*s,.014,.186),Vector3(.186*s,.451,.163),.017,.024,color,14)
		chair.tube(Vector3(.206*s,.014,-.181),Vector3(.188*s,1.116,-.211),.022,.025,color,16)
		chair.tube(Vector3(.196*s,.221,-.173),Vector3(.196*s,.221,.165),.014,.014,color,14)
		chair.round_part(Vector3(.188*s,1.115,-.211),Vector3(.029,.031,.029),color,16,10)
	for j in 7:
		var x:=(j-3)*.044
		chair.tube(Vector3(x,.497,-.183),Vector3(x,1.091,-.205),.009,.008,color,14)
		for k in 3:
			chair.drum(Vector3(x,.889+.024*k,-.199),.011,.012,color.darkened(.13),12)
	chair.slab(Vector3(0.,1.059,-.211),Vector3(.409,.091,.043),.02,color,I,.008)
	chair.slab(Vector3(0.,1.052,-.188),Vector3(.357,.014,.008),.006,color.darkened(.177))
	chair.slab(Vector3(0.,.586,-.174),Vector3(.412,.051,.041),.013,color)
	chair.join(self,G.UPRIGHT)
	var jar:=Vector3(-.49,TOP,-.001)
	pottery.offset=jar
	pottery.loft([[0.,.058,.058],[.019,.063,.063],[.069,.084,.084],
		[.102,.073,.073],[.114,.066,.066]],PORCELAIN,27)
	pottery.drum(Vector3(0.,.12,0.),.071,.019,BLUE_WARE,26)
	pottery.drum(Vector3(0.,.142,0.),.018,.029,BLUE_WARE,18)
	pottery.loop(Vector3(0.,.021,0.),.064,.002,BLUE_WARE,H,26)
	pottery.offset=Vector3(-.318,TOP,.11)
	pottery.drum(Vector3(0.,.009,0.),.092,.014,PORCELAIN,34,.107)
	pottery.loop(Vector3(0.,.017,0.),.099,.003,BLUE_WARE,H,33)
	for j in 12:
		var at:=Vector3(.035*cos(j*2.7),.024+.02*floorf(j*.162),.043*sin(j*2.71))
		pottery.slab(at,Vector3(.02,.021,.024),.003,Color("#fff0d6"),Basis(U,j*.619)*H,.001)
	pottery.join(self,G.CERAMIC)
	G.veil(self,jar+U*.001,.267,.256,Color(.093,.064,.048,.722),H)
	G.veil(self,Vector3(-.318,TOP+.001,.11),.337,.241,Color(.128,.065,.037,.713),H)

func _light() -> void:
	var lamp:=Vector3(-.61,1.816,.122)
	var enamel:=G.new()
	var shade:=G.new()
	enamel.offset=lamp
	enamel.tube(Vector3(0.,.071,0.),Vector3(0.,.792,0.),.005,.005,LEAD)
	enamel.drum(Vector3(0.,.117,0.),.039,.098,G.BRASS,24)
	enamel.loft([[0.,.206,.206],[.016,.205,.205],[.022,.194,.194],
		[.09,.092,.092],[.108,.087,.087],[.114,.041,.041]],Color("#53645a"),35)
	enamel.loop(Vector3(0.,.009,0.),.205,.008,G.BRASS,H,37)
	enamel.join(self,G.STEEL)
	shade.drum(lamp-U*.003,.199,.008,Color("#ffd696"),39)
	shade.round_part(lamp-U*.009,Vector3.ONE*.064,Color("#ffe6b4"),24,16)
	shade.join(self,G.LIT,false)
	G.veil(self,lamp-U*.017+Z*.074,.625,.368,Color(.987,.733,.363,.31))
	G.spot(self,lamp-U*.088,Vector3(-.263,.72,.312),Color("#ffd591"),2.917,2.733,53.)
	G.omni(self,lamp-U*.074,AMBER,.282,1.353)

func _tea() -> void:
	glass=G.pivot(self,TEA)
	var porcelain:=G.new()
	porcelain.loft([[-.017,.057,.057],[-.014,.074,.074],[-.006,.091,.091],
		[.0,.093,.093],[.001,.089,.089],[.0001,.075,.075],[-.001,.054,.054]],PORCELAIN,48)
	porcelain.loop(Vector3(0.,.001,0.),.088,.00162,BLUE_WARE,H,52)
	porcelain.loop(Vector3(0.,.001,0.),.081,.00091,BLUE_WARE,H,52)
	porcelain.join(glass,G.CERAMIC)
	G.veil(self,Vector3(TEA.x,TOP+.0046,TEA.z),.306,.281,Color(.051,.042,.032,.713),H)
	var crystal:=G.new()
	crystal.tube(U*.003,U*.103,.036,.041,Color.WHITE,16,false)
	crystal.tube(U*.103,U*.115,.041,.041,Color.WHITE,44,false)
	crystal.drum(Vector3(0.,.007,0.),.036,.009,Color.WHITE,32)
	var mat:=ShaderMaterial.new()
	mat.shader=GLASS
	crystal.node(glass,mat,false)
	var rim:=G.new()
	rim.loop(Vector3(0.,.115,0.),.041,.00146,Color("#dce6e5"),H,46,8)
	rim.loop(Vector3(0.,.103,0.),.041,.00087,Color("#a3b8b8"),H,46,7)
	rim.loop(Vector3(0.,.003,0.),.036,.00217,Color("#a4b4ba"),H,37)
	rim.loop(Vector3(0.,.012,0.),.036,.00093,Color("#a4b4ba"),H,35)
	for j in 16:
		var a:=TAU*j/16.
		var dir:=Vector3(cos(a),0.,sin(a))
		rim.tube(U*.014+dir*.036,U*.1+dir*.041,.00072,.00065,
			Color("#bcc4c4").darkened(.13+.173*sin(a)),7,false)
	rim.join(glass,G.CERAMIC,false)
	var tea:=G.new()
	tea.loft([[.011,.034,.034],[.014,.035,.035],[.053,.0372,.0372],
		[.056,.0371,.0371]],Color("#7e3319"),32)
	tea.drum(Vector3(0.,.0561,0.),.037,.0011,Color("#57240f"),32)
	tea.loop(Vector3(0.,.0564,0.),.0364,.00087,Color("#af5428"),H,32)
	tea.join(glass,G.PAINT)
	var silver:=G.new()
	silver.offset=Vector3(-.024,.018,.012)
	silver.basis=Basis(U,.122)*Basis(Z,-.575)
	silver.round_part(Vector3(0.,.017,0.),Vector3(.013,.023,.0029),G.SILVER,19,12)
	silver.loft([[.027,.007,.002],[.042,.0024,.0016],[.103,.0028,.0016],
		[.135,.0041,.0017],[.149,.006,.0017],[.156,.0072,.0019],
		[.162,.0071,.002],[.165,.005,.0019],[.168,.003,.0015],
		[.169,.0009,.0008]],Color("#d6d4c9"),16)
	silver.cord([Vector3(-.0014,.045,.0011),Vector3(-.0021,.114,.0011),
		Vector3(-.0043,.149,.0015),Vector3(-.0047,.158,.0014),Vector3(-.001,.163,.0015)],
		.00074,Color("#f2e3c9"),6)
	silver.loop(Vector3(0.,.157,.0021),.0034,.00061,G.BRASS,I,17,6)
	spoon=silver.join(glass,G.STEEL,false)
