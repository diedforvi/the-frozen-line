extends "res://story/reels/stage.gd"
## В телевизоре свой мир и объектив. Сигнал не обновляется, когда глава
## приостановлена, пропущена или камера перешла на другой план.
const Speaker=preload("res://story/reels/speaker.gd")
const Portrait=preload("res://story/reels/portrait.gd")
const Hand=preload("res://story/reels/hand.gd")
const Spectacles=preload("res://story/reels/spectacles.gd")
const CRT=preload("res://story/reels/crt.gdshader")
const GLASS=preload("res://story/reels/window.gdshader")
const SCREEN:=Vector3(-.048,1.193,.067)
const ORANGE=Color("#d28742")
const STATION=Color("#4e7380")
const CUT_IN:=5.55
const CUT_OUT:=7.492
var transmission:SubViewport
var lens:Camera3D
var display:ShaderMaterial
var reflection:ShaderMaterial
var interview:Node3D
var family:Node3D
var presenter:Speaker
var spectacles:Spectacles
var daughter:Portrait
var hand:Hand
var mic:Node3D
var reporter:Hand
var lower:Control
var previous:=-1.
var previous_motion:=false

func setup() -> void:
	light_room(Color("#97aac2"),.42,Color("#1c2938"),.956)
	_cabinet()
	_broadcast()
	_report()
	_home()
	_caption()
	G.spot(self,Vector3(.725,2.135,.646),Vector3(.286,1.071,.019),AMBER,1.782,3.04,49.)
	G.omni(self,Vector3(-.341,1.386,.457),BLUE,.123,1.52)
	G.omni(self,Vector3(-.661,.963,-.138),Color("#bc7c55"),.181,1.144)
	display=ShaderMaterial.new()
	display.shader=CRT
	display.set_shader_parameter("broadcast",transmission.get_texture())
	G.patch(self,SCREEN,.541,.405,display)

func _cabinet() -> void:
	var wood:=G.new()
	var black:=G.new()
	var steel:=G.new()
	var lit:=G.new()
	var files:=G.new()
	wood.box(Vector3(0.,.857,-.074),Vector3(2.17,.085,.625),WALNUT)
	wood.box(Vector3(0.,1.424,-.599),Vector3(2.06,1.5,.053),WALNUT.darkened(.239))
	wood.slab(Vector3(0.,1.183,-.205),Vector3(.783,.516,.421),.036,Color("#855033"),I,.014)
	var bezel:=Color("#292e31")
	black.slab(Vector3(.0,1.182,.016),Vector3(.757,.49,.078),.03,bezel,I,.016)
	steel.face_frame(SCREEN-Z*.009,.567,.429,.016,.006,G.SILVER)
	black.face_frame(SCREEN-Z*.004,.551,.414,.021,.009,G.NIGHT.darkened(.4))
	black.slab(Vector3(.291,1.188,.056),Vector3(.087,.432,.019),.008,Color("#131d25"),I,.004)
	for x in [-.29,.29]:
		black.slab(Vector3(x,.914,-.034),Vector3(.069,.034,.185),.014,bezel)
	for i in 2:
		var y:=1.357-.091*i
		steel.disc(Vector3(.292,y,.073),.033,.02,G.SILVER,39)
		black.disc(Vector3(.292,y,.088),.028,.019,bezel,39)
		steel.slab(Vector3(.292,y,.099),Vector3(.047,.007,.004),.003,G.SILVER,Basis(Z,-.86+.74*i))
		for j in 17:
			var a:=j*PI/16.
			steel.box(Vector3(.292+.037*cos(a),y+.037*sin(a),.067),Vector3(.003,.001,.001),G.SILVER,Basis(Z,a))
	for j in 31:
		steel.box(Vector3(.292,1.192-.00536*j,.066),Vector3(.064,.0019,.001),G.IRON)
	for j in 5:
		black.disc(Vector3(.261+.015*j,1.215,.068),.0056,.008,Color("#6f7677"),16)
	lit.disc(Vector3(.293,1.008,.076),.005,.006,Color("#ff9a62"),21)
	steel.box(Vector3(.292,1.235,.066),Vector3(.061,.007,.004),G.SILVER)
	for j in 4:
		var c:=Vector3(.499,.914+.029*j,.046)
		black.slab(c,Vector3(.196,.027,.123),.007,bezel.lightened(.043*j))
		files.slab(c+Z*.062,Vector3(.161,.019,.0009),.0008,PAPER)
		files.marks(c+Z*.063,.116,.012,3,G.BLUE)
	for j in 6:
		var c:=Vector3(-.427-.034*j,1.021,-.024)
		black.slab(c,Vector3(.032,.237,.145),.005,bezel.lightened(.038*j))
		files.slab(c+Z*.073,Vector3(.023,.16,.001),.002,Color("#c1ab79"))
		files.marks(c+Z*.075,.019,.084,11,G.BLUE)
	black.join(self,G.PAINT)
	wood.join(self,G.WOOD)
	steel.join(self,G.STEEL)
	lit.join(self,G.LIT,false)
	files.join(self,G.PAGE)
	G.veil(self,Vector3(.293,1.008,.085),.047,.047,Color(1.,.352,.109,.5))

func _broadcast() -> void:
	transmission=SubViewport.new()
	transmission.size=Vector2i(832,624)
	transmission.own_world_3d=true
	transmission.gui_disable_input=true
	transmission.render_target_update_mode=SubViewport.UPDATE_DISABLED
	transmission.msaa_3d=Viewport.MSAA_2X
	add_child(transmission)
	lens=Camera3D.new()
	transmission.add_child(lens)
	lens.near=.04
	lens.far=23.
	lens.current=true
	var e:=Environment.new()
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("#82929f")
	e.ambient_light_color=Color("#afc3cf")
	e.ambient_light_energy=.61
	lens.environment=e
	interview=Node3D.new()
	transmission.add_child(interview)
	family=Node3D.new()
	transmission.add_child(family)

func _report() -> void:
	presenter=Speaker.new()
	interview.add_child(presenter)
	presenter.position=Vector3(-.047,.902,-.051)
	presenter.sculpt(false)
	spectacles=Spectacles.new()
	spectacles.fit(presenter)
	presenter.sleeve(Vector3(.213,.333,.032),Vector3(.251,.091,.102),Vector3(.12,-.067,.247))
	mic=G.pivot(interview,Vector3(.269,1.046,.287),Basis(Z,.497))
	var b:=G.new()
	b.drum(Vector3(0.,.072,0.),.019,.174,G.NIGHT,20)
	b.slab(Vector3(0.,.154,0.),Vector3(.086,.073,.064),.004,Color("#24536e"),I,.002)
	b.round_part(Vector3(0.,.222,0.),Vector3(.044,.059,.044),Color("#252937"),21,12)
	b.join(mic,G.PAINT)
	reporter=Hand.make(mic,1.,LEAD)
	reporter.wrap(Vector3(0.,.058,0.),Basis(U,-R,Z),.019)
	reporter.elbow(Vector3(.273,-.169,.167))
	G.type(mic,"ТВ",Vector3(0.,.154,.034),.062,.026,Color.WHITE,I,2)
	var frame:=G.new()
	var sky:=G.new()
	frame.box(Vector3(.095,1.391,-1.421),Vector3(4.761,3.27,.109),STATION)
	sky.box(Vector3(-.793,1.31,-1.314),Vector3(1.516,1.47,.024),Color("#a8c9d4"))
	for i in 4:
		frame.box(Vector3(-1.523+i*.469,1.31,-1.247),Vector3(.042,1.48,.083),G.CREAM)
	frame.box(Vector3(-.797,1.68,-1.241),Vector3(1.58,.048,.067),G.CREAM)
	frame.box(Vector3(.485,1.599,-1.305),Vector3(.78,.951,.063),Color("#2a434e"))
	for j in 4:
		var at:=Vector3(.49,1.87-j*.194,-1.27)
		frame.slab(at,Vector3(.716,.163,.012),.009,Color("#a49e8c"))
		frame.marks(at+Z*.007,.521+.117*sin(j*2.7),.074,5,G.IRON)
		frame.box(at+Vector3(-.307,.043,.007),Vector3(.044,.039,.004),CARMINE)
	frame.join(interview,G.PAINT)
	sky.join(interview,G.LIT,false)
	G.omni(interview,Vector3(.389,1.842,.779),Color("#ffe3c3"),1.024,2.13)
	G.omni(interview,Vector3(-.603,1.626,-.465),BLUE,1.84,2.58)
	G.omni(interview,Vector3(.811,2.,-.634),Color("#ffdfb1"),.89,1.881)

func _home() -> void:
	daughter=Portrait.new()
	family.add_child(daughter)
	daughter.sculpt(false,true)
	hand=Hand.make(family,-1.,ORANGE)
	var coat:=G.new()
	coat.offset=Vector3(-.058,1.07,-.091)
	coat.loft([[0.,.214,.157],[.129,.223,.139],[.207,.228,.134],
		[.247,.184,.128],[.291,.092,.086]],ORANGE,28,.006)
	coat.loft([[.219,.125,.141,.032],[.247,.127,.148,.037],
		[.286,.139,.129,.034],[.325,.123,.119,.039],[.361,.089,.092,.054]],
		Color("#ac4432"),26,.006)
	coat.round_part(Vector3(.178,.151,.023),Vector3(.102,.157,.109),ORANGE,21,11)
	coat.join(family,G.CLOTH)
	var bus:=G.new()
	var light:=G.new()
	var leather:=Color("#3a545f")
	bus.box(Vector3(0.,1.34,-1.168),Vector3(2.447,1.816,.153),leather)
	light.box(Vector3(-.009,1.52,-1.051),Vector3(1.452,.51,.041),Color("#9db2bf"))
	bus.box(Vector3(.029,1.45,-1.006),Vector3(.058,.766,.142),LEAD)
	for i in 3:
		bus.slab(Vector3(-.611+i*.517,1.118,-.58),Vector3(.471,.666,.098),.065,leather,I,.017)
		bus.slab(Vector3(-.611+i*.517,1.358,-.528),Vector3(.439,.118,.016),.018,Color("#687e77"))
	bus.box(Vector3(-.028,1.154,.341),Vector3(1.391,.201,.039),ORANGE)
	bus.box(Vector3(-.029,1.255,.354),Vector3(1.346,.035,.035),LEAD)
	bus.box(Vector3(-.029,1.233,.359),Vector3(1.346,.016,.031),G.SILVER)
	for s in [-1.,1.]:
		bus.box(Vector3(.276*s,1.496,.329),Vector3(.029,.557,.031),LEAD)
		bus.box(Vector3(.303*s,1.47,.339),Vector3(.041,.61,.039),ORANGE)
		bus.box(Vector3(.278*s,1.49,.348),Vector3(.008,.53,.013),G.SILVER)
	bus.join(family,G.PAINT)
	light.join(family,G.LIT,false)
	reflection=ShaderMaterial.new()
	reflection.shader=GLASS
	G.patch(family,Vector3(0.,1.49,.334),.564,.497,reflection)
	G.omni(family,Vector3(-.358,1.684,.218),Color("#ffedd2"),.351,.998)
	G.omni(family,Vector3(.241,1.702,.357),Color("#fff6ef"),.178,1.22)
	G.omni(family,Vector3(.087,1.834,-.481),BLUE,1.61,1.907)

func _bar(parent:Node,xy:Vector2,size_px:Vector2,fill:Color) -> void:
	var rect:=ColorRect.new()
	rect.position=xy
	rect.size=size_px
	rect.color=fill
	parent.add_child(rect)

func _letters(parent:Node,words:String,xy:Vector2,height:int) -> void:
	var title:=Label.new()
	title.text=words
	title.position=xy
	title.add_theme_font_override("font",G.font(1))
	title.add_theme_font_size_override("font_size",height)
	title.add_theme_color_override("font_color",Color("#f5f2eb"))
	parent.add_child(title)

func _caption() -> void:
	_bar(transmission,Vector2(638,76),Vector2(132,49),Color(.12,.17,.22,.741))
	_letters(transmission,"АРХИВ",Vector2(651,76),31)
	lower=Control.new()
	transmission.add_child(lower)
	_bar(lower,Vector2(53,434),Vector2(422,56),Color(.096,.217,.34,.91))
	_bar(lower,Vector2(53,434),Vector2(13,56),Color("#cc6646"))
	_bar(lower,Vector2(53,489),Vector2(423,3),Color("#e9d8a7"))
	_letters(lower,"ПАВЕЛ КОРНЕЕВ",Vector2(86,434),36)

func _sample_signal(t:float,motion:bool) -> void:
	var home:=t>=CUT_IN and t<CUT_OUT
	interview.visible=not home
	family.visible=home
	lower.visible=not home and t>.35 and t<11.74
	var slice:=minf(absf(t-CUT_IN),absf(t-CUT_OUT))
	display.set_shader_parameter("frame_index",floor(t*25.))
	display.set_shader_parameter("splice",1.-smoothstep(.0,.073,slice))
	if home:
		var s:=t-CUT_IN
		var raise:=smoothstep(.003,.358,s)
		var drift:=(s*.023-.013) if motion else .0
		lens.fov=31.37
		lens.look_at_from_position(Vector3(.041+drift,1.486,1.216),Vector3(.0,1.454,.01),U)
		daughter.position=Vector3(-.065,1.362,.019)
		daughter.rotation=Vector3(-.031+.038*cos(3.21*s),.173-.107*raise,.029+.069*raise)
		daughter.act(1.11+s*.61,Vector2(-.04,.135),0.,0.)
		hand.position=Vector3(.139+.02*sin(6.1*s),1.25+.152*raise,.236)
		hand.basis=Basis(Z,.19*sin(6.17*s))*Basis(R,.106)
		hand.gesture(smoothstep(.12,.351,s))
		reflection.set_shader_parameter("drift",drift*4.)
	else:
		var lean:=smoothstep(2.983,3.83,t)-smoothstep(6.13,7.53,t)
		var glance:=smoothstep(6.69,7.651,t)-smoothstep(9.854,10.789,t)
		var speech:=0.
		for line in Sequence.WORDS.news:
			speech+=smoothstep(line[0],line[0]+.117,t)*(1.-smoothstep(line[1]-.183,line[1],t))
		lens.fov=35.1
		var d:=.084 if motion else 0.
		lens.look_at_from_position(Vector3(-.028,1.462,1.072-d*sin(.132*t)),Vector3(-.018,1.416,.041),U)
		var pitch:=.046+.023*sin(3.53*t)+.079*glance-.065*lean
		var turn:=.173+.149*lean-.162*glance+.037*cos(1.71*t)
		presenter.act(t,Vector3(pitch,turn,.011+.036*sin(.732*t)),
			Vector2(.29+.29*lean,-.05-.35*glance),speech,.266+.628*glance)
		# Вторая часть интервью начинается после перебивки. Очки
		# уже на переносице даже при загрузке прямо с этого плана.
		spectacles.sample(t if t<CUT_IN else .0)
		mic.rotation.z=.461+.039*cos(t)+.032*sin(.347*t)
		mic.position.y=1.14+.012*sin(2.1*t)
	transmission.render_target_update_mode=SubViewport.UPDATE_ONCE

func pose(_shot:String,u:float,motion:bool) -> void:
	if u!=previous or previous_motion!=motion:
		_sample_signal(u*Sequence.TIME.news,motion)
		previous=u
		previous_motion=motion
	var d:=smoothstep(.019,.738,u) if motion else .697
	frame(Vector3(-.228+.199*d,1.273-.063*d,1.013-.226*d),
		SCREEN+Vector3(.039-.037*d,.004,0.),37.-2.94*d,.66,2.38)

func suspend() -> void:
	transmission.render_target_update_mode=SubViewport.UPDATE_DISABLED
	previous=-1.
	hide()
