extends Node3D
## Тумба у стены занимает зарезервированный пролёт между входом и тамбуром.
## Геометрия подгружается только у ближних вагонов.
const G=preload("res://world/geometry.gd")
const J=preload("res://core/work_orders.gd")
const SHADOW=Color("#282827")
const SLATE=Color("#434844")
const PALE=Color("#c1bba7")
const COPPER=Color("#af623b")
const WOOD=Color("#75503a")
const WOOD_LIGHT=Color("#97664c")
const BRASS=Color("#ca9750")
const CARD=Color("#e6dabb")
const STAMP=Color("#a83828")
const CREAM=Color("#ffe6a1")
const MOSS=Color("#567164")
const GLASS=Color("#758784")
const ORIGIN=Vector3(-1.04,.908,7.794)
static var surface:ShaderMaterial
static var library:Dictionary={}
static var wire:Mesh
static var glass:Mesh
var run
var i:=0
var flag:MeshInstance3D
var status:Label3D

static func _drum(g,p:Vector3,r:float,h:float,shade:Color):
	g.tube(p,p+Vector3.BACK*h,r,r,shade,18)

static func _wheel(g,x:float,h:float,r:float=.118):
	var hub:=Vector3(x,h,.143)
	_drum(g,hub-Vector3.BACK*.13,r+.016,.15,SHADOW)
	_drum(g,hub,r,.029,BRASS)
	_drum(g,hub+Vector3.BACK*.03,r-.011,.012,CARD)
	for k in range(9):
		var d:=Vector3.UP.rotated(Vector3.BACK,(k-4)*.48)
		g.rod(hub+d*r*.73+Vector3.BACK*.046,hub+d*r*.86+Vector3.BACK*.046,.006,SHADOW)
	g.rod(hub+Vector3.BACK*.047,hub+Vector3.BACK*.047+Vector3(.51,.68,.0)*r,.007,STAMP)
	_drum(g,hub+Vector3.BACK*.047,.019,.015,SLATE)

static func _table(g):
	for side in [-1,1]:
		for z in [-.215,.215]:
			g.box(Vector3(side*.337,.39,z),Vector3(.06,.78,.057),SHADOW)
			g.box(Vector3(side*.337,.045,z),Vector3(.078,.08,.074),SLATE)
	g.box(Vector3(.0,.385,.0),Vector3(.683,.51,.46),WOOD)
	for k in 3:
		var y:=.23+k*.161
		g.box(Vector3(0.,y,.23),Vector3(.609,.147,.044),SHADOW)
		g.box(Vector3(0.,y,.248),Vector3(.595,.134,.021),WOOD_LIGHT if k%2 else WOOD)
		g.box(Vector3(.0,y,.266),Vector3(.143,.034,.033),BRASS)
		for side in [-1,1]:_drum(g,Vector3(side*.265,y,.257),.01,.012,SLATE)
	g.box(Vector3(0.,.713,.0),Vector3(.753,.112,.541),SLATE)
	g.box(Vector3(0.,.782,.0),Vector3(.808,.061,.581),WOOD_LIGHT)
	g.box(Vector3(.0,.706,.274),Vector3(.29,.094,.013),SHADOW)
	g.box(Vector3(.0,1.748,-.292),Vector3(.799,.382,.036),WOOD)
	g.box(Vector3(.0,1.748,-.269),Vector3(.748,.337,.019),BRASS)
	g.box(Vector3(.0,1.748,-.248),Vector3(.728,.318,.023),MOSS)
	for side in [-1,1]:
		for dy in [-.115,.115]:
			_drum(g,Vector3(side*.328,1.748+dy,-.234),.011,.012,BRASS)

static func _paper(g,k:int):
	g.box(Vector3(.0,1.08,-.198),Vector3(.65,.53,.066),WOOD)
	g.box(Vector3(.0,1.095,-.154),Vector3(.54,.428,.03),CARD)
	for j in 10:
		var pos:=Vector3(-.05+(j%3)*.016,1.237-.032*j,-.131)
		g.box(pos,Vector3(.35+float(j%4)*.034,.006,.003),SLATE)
	_drum(g,Vector3(.173,.961,-.122),.055,.009,STAMP)
	_drum(g,Vector3(.173,.961,-.108),.044,.009,CARD)
	g.box(Vector3(-.14,.851,.079),Vector3(.395,.08,.246),STAMP)
	g.box(Vector3(-.14,.857,.08),Vector3(.384,.062,.249),PALE)
	g.box(Vector3(-.14,.902,.079),Vector3(.36,.014,.206),CARD,Basis(Vector3.UP,.13))
	g.drum(Vector3(.165,.848,.014),.07,.062,SHADOW,16)
	g.drum(Vector3(.165,.928,.014),.037,.124,WOOD,16)
	g.ellipsoid(Vector3(.165,1.,.014),Vector3(.065,.057,.065),WOOD_LIGHT,15,7)
	if k==179 or k==284:
		_drum(g,Vector3(-.12,1.13,-.106),.159,.083,SLATE)
		_drum(g,Vector3(-.12,1.13,-.023),.11,.009,PALE)
		_drum(g,Vector3(-.12,1.13,-.011),.033,.021,SHADOW)

static func _model(k:int)->Mesh:
	var g:=G.new()
	_table(g)
	match k:
		31:
			g.drum(Vector3(-.063,.842,0),.183,.058,SHADOW,24)
			g.drum(Vector3(-.063,1.037,0),.158,.346,COPPER,28,.188)
			g.drum(Vector3(-.063,1.23,0),.202,.061,BRASS,24,.076)
			g.drum(Vector3(-.063,1.302,0),.061,.099,COPPER,21)
			for side in [-1.,1.]:
				var p:=Vector3(-.063+.153*side,1.14,0.)
				g.rod(p,p+side*Vector3.RIGHT*.075,.027,BRASS)
				g.rod(p+side*Vector3.RIGHT*.075,p+side*Vector3.RIGHT*.075+Vector3.DOWN*.093,.038,SHADOW)
			g.tube(Vector3(-.063,.96,.092),Vector3(-.063,.96,.238),.024,.018,BRASS,12)
			g.drum(Vector3(.255,.887,.082),.058,.132,CARD,16)
			g.drum(Vector3(.255,.954,.082),.052,.007,WOOD,16)
		5,218:
			g.box(Vector3(.0,1.051,-.02),Vector3(.73,.472,.393),SLATE)
			for j in range(3):
				for l in range(2):
					var p:=Vector3((j-1)*.233,.942+.216*l,.178)
					g.box(p,Vector3(.213,.19,.035),STAMP if l==0 else Color("#425443"))
					g.box(p+Vector3(0.,.038,.023),Vector3(.123,.044,.014),CARD)
					_drum(g,p+Vector3(.0,-.038,.02),.021,.042,BRASS)
		202,329,257:
			g.box(Vector3(.0,1.025,-.096),Vector3(.689,.421,.319),MOSS)
			_wheel(g,-.158,1.103,.116)
			_wheel(g,.158,1.103,.116)
			for x in [-.23,-.12,.12,.23]:
				_drum(g,Vector3(x,.91,.047),.03,.095,SHADOW)
			if k==202:
				g.box(Vector3(.0,.846,.19),Vector3(.282,.048,.161),SHADOW)
				g.rod(Vector3(-.111,.878,.19),Vector3(.101,.923,.19),.021,BRASS)
				g.drum(Vector3(.107,.939,.19),.042,.044,WOOD,14)
		126,395,423,447:
			g.box(Vector3(.0,.977,.0),Vector3(.691,.32,.382),MOSS)
			for x in [-.206,.0,.206]:
				_drum(g,Vector3(x,1.,.184),.058,.036,SHADOW)
				_drum(g,Vector3(x,1.,.22),.046,.03,BRASS)
				g.drum(Vector3(x,1.15,.0),.046,.08,COPPER,14)
				g.ellipsoid(Vector3(x,1.235,.0),Vector3(.077,.101,.077),CREAM,18,8)
		221:
			g.box(Vector3(0.,1.284,-.085),Vector3(.687,.064,.125),SLATE)
			for side in [-1.,1.]:
				g.box(Vector3(side*.312,1.04,-.085),Vector3(.042,.468,.096),WOOD)
				g.rod(Vector3(side*.16,1.288,-.085),Vector3(side*.16,1.064,-.085),.02,SHADOW)
				for j in range(9):
					var p:=Vector3(side*.16,1.015,-.085)
					g.rod(p+Vector3.UP.rotated(Vector3.BACK,j*.53)*.054,p+Vector3.UP.rotated(Vector3.BACK,(j+1)*.53)*.054,.02,BRASS)
		_:_paper(g,k)
	if not surface:
		surface=ShaderMaterial.new()
		surface.shader=preload("res://world/workfinish.gdshader")
	return g.finish(surface)

func install(session,index:int) -> void:
	run=session
	i=index
	position=ORIGIN
	rotation.y=PI*.5
	name="Работа_%03d"%(i+1)
	if not library.has(i):library[i]=_model(i)
	var fixture:=G.instance(self,library[i])
	fixture.layers=1|(1<<14)
	fixture.visibility_range_end=23.
	var plate:=G.caption(self,J.SITES[i][1],Vector3(0.,1.783,-.231),.065,0.,CARD)
	plate.visibility_range_end=17.
	status=G.caption(self,"",Vector3(0.,1.674,-.231),.037,0.,CREAM)
	status.visibility_range_end=10.
	var glow:=G.new()
	glow.box(Vector3(.0,.707,.289),Vector3(.216,.027,.02),CREAM)
	flag=glow.node(self,G.material(true),false)
	flag.visibility_range_end=12.
	var handle:=G.collider(self,Vector3(.0,.707,.0),Vector3(.797,1.399,.582),"docket",i)
	handle.collision_layer=1
	refresh()

func refresh()->void:
	var done:=J.has_site(run.d,i)
	status.text="ПРИНЯТО" if done else "НАРЯД    /    %03d"%(i+1)
	status.modulate=Color("#c2f6bf") if done else CREAM
	flag.visible=not done

## Общая сетка на все запитанные секции. Вдали от игрока это два вызова
## отрисовки на вагон. Кадры расчистки и дальние переходы её не дублируют.
static func garland(car:Node3D,on:bool)->void:
	var row=car.get_node_or_null("Огни")
	if row:
		row.visible=on
		return
	if not on:return
	if not wire:
		var g:=G.new()
		var lamps:=G.new()
		for side in [-1.,1.]:
			var last:=Vector3.ZERO
			for m in 51:
				var p:=Vector3(1.723*side,4.114-.14*absf(sin(m*.31415926)),-8.7+m*.348)
				if m%10==0:
					var mount:=Vector3(side*1.41,3.664,p.z)
					g.rod(mount,p,.026,SLATE)
					g.rod(mount-Vector3.UP*.13,p-Vector3.UP*.14,.021,SLATE)
					g.rod(p-Vector3.UP*.15,p,.022,BRASS)
				if m>0:g.rod(last,p,.016,SHADOW)
				last=p
				if m%2:continue
				g.rod(p,p+Vector3.DOWN*.058,.023,COPPER)
				var tint:=Color("#ffe9ab") if m%4 else Color("#ff9a4f")
				lamps.ellipsoid(p+Vector3.DOWN*.078,Vector3(.043,.056,.043),tint,9,4)
		wire=g.finish()
		var lit:=G.material(true).duplicate()
		lit.emission_enabled=true
		lit.emission=Color("#ffb75a")
		lit.emission_energy_multiplier=1.84
		glass=lamps.finish(lit)
	row=Node3D.new()
	row.name="Огни"
	car.add_child(row)
	G.instance(row,wire,Vector3.ZERO,false).visibility_range_end=44.
	G.instance(row,glass,Vector3.ZERO,false).visibility_range_end=183.
