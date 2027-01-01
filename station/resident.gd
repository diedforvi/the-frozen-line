extends Node3D
## Рабочие фигуры. Высота, крой, инструменты и позы отличаются у двух
## сотрудников. Наклон головы независим от ног, движение рук от ходьбы.
const T=preload("res://station/tailor.gd")
const Kit=preload("res://station/kit.gd")
const Grip=preload("res://station/grasp.gd")
const Portrait=preload("res://station/portrait.gd")
const G=preload("res://world/geometry.gd")
const INK=Color("#26282a")
const BOOT=Color("#332924")
const BRASS=Color("#cba060")
const COPPER=Color("#99532e")
const EMBER=Color("#ffa34d")
const GOLD=Color("#f8ce81")
const POLAR=Color("#ddd6bf")
const SCARF=Color("#c5843c")
const CARMINE=Color("#79332f")
const TEAL=Color("#314c47")
const GLOVE=Color("#734f35")
const ZIP=Color("#50463c")
const METAL=Color("#8f8c79")
var key:=""
var mechanic:=false
var length:=1.
var shoulder:=.199
var c:=CARMINE
var lining:=Color("#453933")
var pant:=Color("#3a3835")
var glove:=GLOVE
var pelvis:Node3D
var bust:Node3D
var head:Node3D
var portrait:=Portrait.new()
var leg:=[]
var arm:=[]
var props:={}
var held:={}
var stage_pose:=false
var fists:Array[MeshInstance3D]=[]
var resting:Array[MeshInstance3D]=[]
var pos_base:=Vector3.ZERO
var contact:StaticBody3D
var right_y:=0.
var lamp:OmniLight3D
var glance:=Vector2.ZERO
var book_arm:=0.
var lean:=0.
var walk:=0.
var lifting:=0.
var working:=0.
var hand_air:=0.
var old_action:=""
var rng:=RandomNumberGenerator.new()

func setup(id:String) -> void:
	key=id
	mechanic=id=="timur"
	name="Тимур" if mechanic else "Вера"
	rng.seed=1804 if mechanic else 9701
	if mechanic:
		c=Color("#b87735")
		lining=Color("#354b46")
		pant=Color("#3a4141")
		glove=Color("#4c3a2a")
		shoulder=.235
		length=1.069
	if Kit.ready(id):
		Kit.restore(id,self,self,portrait)
		portrait.dress()
		_fit_hands()
		return
	var rig:=Node3D.new()
	add_child(rig)
	pelvis=Node3D.new()
	bust=Node3D.new()
	head=Node3D.new()
	rig.add_child(pelvis)
	pelvis.position.y=.861*length
	pelvis.scale=Vector3.ONE*length
	pelvis.add_child(bust)
	_uniform()
	bust.add_child(head)
	head.position=Vector3(.0,.635,-.017)
	portrait.make(head,mechanic)
	for s in [-1,1]:
		_leg(s)
		_sleeve(s)
	_accessories()
	contact=G.collider(rig,Vector3(0.,.952*length,.0),Vector3(.624,1.646,.495)*length,"station")
	contact.set_meta("point",key)
	contact.collision_layer=8
	contact.collision_mask=0
	Kit.record(id,rig,self,["pelvis","bust","head","leg","arm","props","held","pos_base","contact","right_y","lamp"],portrait,["timur","face","gaze","eyes","pupils","motion","smile"])
	_fit_hands()

func _uniform() -> void:
	var d:=T.new()
	var hem:float=-.131 if mechanic else -.218
	var width:float=.203 if mechanic else .18
	# Утеплённая куртка, складка над поясом, свободное место для шарфа.
	d.loft([[hem,.188,.139],[hem+.017,.198,.145],[.036,.205,.152,.01],
		[.131,width+.004,.152,.009],[.176,width-.013,.137],[.205,width-.008,.151],
		[.248,width+.003,.16],[.347,width+.011,.164,-.006],[.426,width+.021,.152],
		[.484,width+.019,.125,.006],[.508,.139,.11,.015],[.531,.095,.102,.017]],
		c,26,.004,.825)
	d.loft([[hem-.002,.19,.139],[hem+.004,.201,.15],[hem+.03,.203,.151]],lining,25,.0013,.825)
	var belt:=T.new()
	belt.loft([[.134,width+.006,.151],[.143,width+.009,.154],[.183,width+.003,.15],[.19,width+.002,.148]],BOOT,26,.001,.822)
	belt.box(Vector3(.0,.163,-.152),Vector3(.088,.063,.021),BRASS)
	belt.box(Vector3(.0,.163,-.166),Vector3(.073,.046,.008),BOOT)
	belt.box(Vector3(.012,.163,-.173),Vector3(.046,.008,.005),BRASS)
	for s in [-1,1]:
		# Накладные карманы спереди и отражающая полоска на клапане.
		var rot:=Basis(Vector3.UP,-s*.304)
		var center:=Vector3(s*.121,.037,-.126)
		d.box(center,Vector3(.122,.129,.039),c.darkened(.168),rot)
		d.box(center+rot*Vector3(0.,.043,-.021),Vector3(.13,.049,.015),c.darkened(.065),rot)
		d.round_part(center+rot*Vector3(.0,.037,-.032),Vector3(.009,.009,.005),BRASS)
		for edge in [-1,1]:
			for k in 6:
				d.box(center+rot*Vector3(.051*edge,.012-.013*k,-.021),Vector3(.002,.006,.003),lining,rot)
		# Планки на плечах и продольные швы куртки.
		var base:=Vector3(s*(width-.043),.506,.0)
		d.box(base,Vector3(.122,.029,.081),lining,Basis(Vector3.BACK,-s*.14))
		d.round_part(base+Vector3(-s*.041,.016,.0),Vector3(.012,.005,.012),BRASS)
		for j in 2:
			d.box(base+Vector3(s*(.012+j*.019),.009,.0),Vector3(.009,.012,.081),BRASS)
		d.cord([Vector3(s*.116,.215,-.128),Vector3(s*.127,.333,-.149),
			Vector3(s*.136,.42,-.128),Vector3(s*.166,.475,-.084)],.0023,c.darkened(.31))
		d.box(Vector3(.084*s,.162,-.146),Vector3(.026,.078,.018),c,rot)
		if mechanic:
			if s==1:d.loft([[.337,.218,.173,-.006],[.373,.218,.173,-.006]],POLAR.darkened(.121),28,.001,.79)
			d.box(Vector3(.115*s,.289,-.139),Vector3(.113,.087,.033),TEAL,rot)
			d.box(Vector3(.115*s,.317,-.153),Vector3(.117,.032,.027),lining,rot)
			d.round_part(Vector3(.115*s,.311,-.167),Vector3(.009,.009,.005),BRASS,8,4)
		else:
			d.tube(Vector3(.071*s,.455,-.089),Vector3(.035*s,.269,-.162),.055,.019,lining,9)
			for k in 3:
				d.round_part(Vector3(.043*s,.22+.051*k,-.162-.003*k),Vector3(.012,.013,.008),BRASS,9,5)
	var seam:=[Vector3(0.,hem+.014,-.156),Vector3(0.,.07,-.154),Vector3(0.,.145,-.143),
		Vector3(0.,.214,-.155),Vector3(0.,.341,-.173),Vector3(0.,.424,-.154),Vector3(0.,.483,-.139)]
	d.cord(seam,.009,lining)
	for j in 25:
		var t:=j*.04
		var m:=floori(t*5.)
		var p:Vector3=seam[m].lerp(seam[m+1],fposmod(t*5.,1.))
		d.box(p+Vector3.FORWARD*.009,Vector3(.009,.004,.004),METAL)
	if mechanic:
		# Поднятый ворот с меховой кромкой вокруг затылка.
		d.loft([[.466,.149,.124,.03],[.52,.184,.146,.063],[.577,.145,.131,.054],
			[.612,.125,.098,.064]],TEAL,23,.006)
		for j in 31:
			var a:float=lerpf(-2.16,2.16,j/30.)
			var p:=Vector3(sin(a)*.139,.547+.066*cos(a),.067+.112*cos(a))
			d.round_part(p,Vector3(.031,.041,.039),POLAR.darkened(rng.randf_range(.146,.307)),8,5)
		var bag:=Vector3(.185,.127,-.043)
		d.box(bag,Vector3(.098,.154,.104),BOOT)
		for k in 2:
			var a:=bag+Vector3(.018,.075,.025-k*.047)
			d.drum(a,.019,.168,INK,7)
			d.drum(a+Vector3.UP*.08,.017,.024,CARMINE if k==1 else BRASS)
	else:
		# Нагрудная планка с ручками и маленьким латунным колесом.
		var a:=Vector3(.123,.387,-.14)
		d.box(a,Vector3(.087,.043,.019),BRASS,Basis(Vector3.UP,-.358))
		d.box(a-Vector3(.0,.0,.009),Vector3(.074,.029,.013),CARMINE,Basis(Vector3.UP,-.358))
		for j in 3:d.box(a+Vector3((j-1)*.018,.0,-.013+(j-1)*.007),Vector3(.006,.019,.01),GOLD)
		var sash:=Vector3(-.131,.322,-.135)
		for j in 2:
			var a1:=sash+Vector3(-.019*j,.018*j,.017*j)
			d.tube(a1-Vector3.UP*.061,a1+Vector3.UP*.065,.007,.007,BRASS if j==0 else TEAL,8)
		d.box(sash+Vector3(0.,-.015,-.004),Vector3(.061,.083,.012),c.darkened(.11),Basis(Vector3.UP,.334))
	# Шарф собран из отдельных витков разной ширины.
	var wool:=TEAL if mechanic else SCARF
	d.loft([[.432,.087,.08,-.059],[.47,.117,.123,-.034],[.505,.139,.142,-.014],
		[.54,.122,.125,.001],[.568,.128,.124,.0],[.61,.111,.102,.0]],wool,22,.0024,.932)
	for k in 4:
		var band:=wool.darkened(.139*(k%2))
		var y:=.493+.023*k
		d.loft([[y,.127-.005*k,.135-k*.006,-.02],[y+.008,.128-.005*k,.137-k*.006,-.019]],band,22,.002)
	if not mechanic:
		for k in 8:
			var angle:=Basis(Vector3.BACK,-.264)
			var p:=Vector3(-.076-.008*k,.462-.024*k,-.161+.004*k)
			d.box(p,Vector3(.077,.037,.021),wool.darkened(.17 if k%4==0 else .03),angle)
		for k in 6:
			var p:=Vector3(-.151+.012*k,.298,-.134)
			d.tube(p,p+Vector3(-.014,-.072+.019*(k%2),.013),.003,.003,BRASS,5)
	d.build(bust)
	belt.build(bust,Vector3.ZERO,28.)

func _pivot(base:Node3D,p:Vector3) -> Node3D:
	var joint:=Node3D.new()
	base.add_child(joint)
	joint.position=p
	return joint

func _leg(side:int) -> void:
	var thigh:=_pivot(pelvis,Vector3(side*.095,0.,0.))
	var shin:=_pivot(thigh,Vector3(0.,-.394,-.023))
	var foot:=_pivot(shin,Vector3(.0,-.376,.019))
	var d:=T.new()
	d.loft([[-.423,.072,.077,-.019],[-.377,.08,.092,-.021],
		[-.331,.086,.084,-.014],[-.311,.092,.102,-.019],[-.213,.094,.119,-.011],
		[-.101,.102,.128,.0],[-.021,.096,.137],[.045,.086,.117]],pant,15,.005,.921)
	d.build(thigh)
	d=T.new()
	d.round_part(Vector3(.0,-.019,-.002),Vector3(.081,.074,.094),pant,12,8)
	d.loft([[-.347,.059,.067,.018],[-.222,.07,.084,.013],[-.189,.079,.086,.021],
		[-.149,.074,.092,.013],[-.059,.087,.093,.017],[-.023,.081,.09,.0]],pant,14,.004,.928)
	d.loft([[-.391,.069,.076,.019],[-.338,.073,.081,.02],[-.289,.071,.085,.025],[-.187,.083,.093,.017]],BOOT,16,.003,.907)
	d.loft([[-.204,.085,.097,.019],[-.177,.086,.097,.019]],METAL if mechanic else ZIP,16,.001,.907)
	if mechanic:
		d.box(Vector3(.0,-.008,-.089),Vector3(.117,.14,.025),INK,Basis(Vector3.RIGHT,-.151))
		d.loft([[-.146,.083,.093,.018],[-.115,.084,.093,.019]],BRASS,16,.001)
	d.build(shin)
	d=T.new()
	d.loft([[-.088,.079,.144,-.061],[-.066,.081,.15,-.068],[-.056,.081,.147,-.066]],INK,18,.0,.681)
	d.loft([[-.061,.079,.147,-.066],[-.023,.078,.139,-.062],[.008,.07,.108,-.023],
		[.038,.069,.082],[.069,.072,.082]],BOOT,18,.001,.713)
	for k in 5:
		d.box(Vector3(.0,-.088,.053-.058*k),Vector3(.143,.008,.025),INK)
		var y:=.04-.009*k
		d.rod(Vector3(-.037,y,-.079-.007*k),Vector3(.037,y+.003,-.077-.006*k),.006,ZIP)
	d.build(foot)
	leg.append([thigh,shin,foot,side])

func _sleeve(side:int) -> void:
	var upper:=_pivot(bust,Vector3(side*shoulder,.439,.009))
	var lower:=_pivot(upper,Vector3(.0,-.309,.014))
	var palm:=_pivot(lower,Vector3(.0,-.249,.0))
	var d:=T.new()
	d.loft([[-.362,.037,.048,.009],[-.331,.069,.086,.011],[-.287,.073,.081,.013],
		[-.239,.084,.093,.017],[-.206,.071,.089,.009],[-.142,.081,.098,-.001],
		[-.054,.09,.102,.0],[.021,.081,.07,.0],[.055,.052,.045,.0],[.067,.026,.027]],c,16,.0036)
	var patch:=TEAL if mechanic else lining
	d.loft([[-.177,.089,.104],[-.103,.094,.111]],patch,16,.002)
	for j in 2:
		var y:float=-.169+j*.051
		d.loft([[y,.095,.113],[y+.008,.095,.114]],POLAR if mechanic else BRASS,16,.001)
	d.round_part(Vector3(.083*side,-.137,.0),Vector3(.01,.051,.041),patch,10,7)
	for angle in [-.78,.78]:d.box(Vector3(.096*side,-.137,.0),Vector3(.006,.051,.009),BRASS,Basis(Vector3.RIGHT,angle))
	d.build(upper)
	d=T.new()
	d.round_part(Vector3(.0,.0,.0),Vector3(.077,.067,.077),c.darkened(.05),13,7)
	d.loft([[-.239,.058,.064],[-.21,.074,.073],[-.156,.069,.082],[-.128,.074,.084],
		[-.064,.079,.084,.0],[.005,.074,.082,.0]],c,15,.0032)
	d.loft([[-.247,.062,.066],[-.191,.074,.079]],lining,16,.0021)
	d.loft([[-.211,.076,.077],[-.204,.077,.081]],BRASS,16,.001)
	d.box(Vector3(side*.059,-.225,-.021),Vector3(.011,.037,.062),BOOT)
	d.round_part(Vector3(side*.066,-.225,-.021),Vector3(.007,.009,.009),BRASS,8,4)
	d.build(lower)
	d=T.new()
	d.round_part(Vector3(.0,-.054,-.032),Vector3(.044,.075,.05),glove,12,8,Basis(Vector3.RIGHT,.455))
	d.round_part(Vector3(-.034*side,-.058,-.068),Vector3(.021,.036,.022),glove.lightened(.053),11,7,Basis(Vector3.RIGHT,.211))
	for j in 4:
		var z:float=-.085+j*.022
		d.round_part(Vector3(-.009*side,-.111+j*.002,z),Vector3(.034,.024,.015),glove.darkened(j*.032),10,6)
		d.cord([Vector3(side*.039,-.049,z+.031),Vector3(side*.026,-.087,z+.012),
			Vector3(side*.027,-.108,z)],.0014,BRASS.darkened(.3),5)
	d.build(palm)
	arm.append([upper,lower,palm,side])

func _attach(d,k:String,which:int,p:Vector3) -> void:
	props[k]=d.build(arm[which][2],p,31.)
	props[k].visible=false

func _accessories() -> void:
	var d:=T.new()
	if mechanic:
		var oxide:=Color("#776853")
		d.rod(Vector3(.0,-.147,.0),Vector3(0.,.177,.0),.033,METAL,.017)
		d.box(Vector3(.0,.01,.0),Vector3(.016,.14,.02),oxide)
		for s in [-1,1]:
			var a:=Vector3(.0,s*.164,.0)
			d.half_ring(a,Vector2(.046,.044),PI*.5*s+.541,TAU-1.082,.013,METAL,15)
		_attach(d,"spanner",1,Vector3(.0,-.106,-.065))
		return
	# Фонарь висит на дуге и стремится оставаться вертикальным.
	d.half_ring(Vector3(.0,-.086,.0),Vector2(.091,.086),0.,PI,.009,INK,18)
	d.drum(Vector3(.0,-.102,.0),.103,.052,TEAL,14,.061)
	d.drum(Vector3(.0,-.184,.0),.07,.116,BRASS,15)
	d.drum(Vector3(.0,-.262,.0),.089,.052,TEAL,14)
	for k in 5:
		var p:=Vector3(cos(TAU*k/5.)*.079,-.181,sin(TAU*k/5.)*.079)
		d.drum(p,.008,.153,INK,6)
	_attach(d,"lamp",1,Vector3(.0,-.116,-.053))
	d=T.new()
	d.drum(Vector3(.0,-.188,.0),.073,.125,GOLD,14)
	d.node(props.lamp,G.material(true),false)
	lamp=OmniLight3D.new()
	lamp.light_color=Color("#ffb05f")
	lamp.position=Vector3(0.,-.19,-.039)
	lamp.light_energy=.78
	lamp.omni_range=1.84
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=12.
	lamp.distance_fade_length=6.
	props.lamp.add_child(lamp)
	d=T.new()
	d.tube(Vector3(.0,-.129,.032),Vector3(.0,.085,-.026),.008,.008,CARMINE,8)
	d.tube(Vector3(.0,-.129,.032),Vector3(.0,-.149,.038),.008,.001,POLAR,8)
	_attach(d,"pencil",1,Vector3(0.,-.096,-.071))
	d=T.new()
	d.box(Vector3.ZERO,Vector3(.261,.02,.326),BOOT)
	d.box(Vector3(0.,.014,-.006),Vector3(.228,.009,.29),POLAR)
	for i in 12:d.box(Vector3(.0,.019,.016-i*.011),Vector3(.166,.002,.002),ZIP)
	d.box(Vector3(.0,.023,.121),Vector3(.114,.007,.044),BRASS)
	_attach(d,"workbook",0,Vector3(.065,-.123,-.1))
	d=T.new()
	d.round_part(Vector3(.0,.077,.0),Vector3(.041,.062,.04),INK,12,7)
	d.drum(Vector3.ZERO,.024,.141,TEAL)
	d.drum(Vector3(.0,.129,.0),.039,.021,BRASS)
	_attach(d,"microphone",0,Vector3(0.,-.11,-.052))

func pose(dt:float,t:float,action:String,step:float,walking:float,focus:Vector3,nearby:bool,force_pose:bool=false) -> void:
	for item in props:props[item].position=held[item]
	var quick:=1. if force_pose else 1.-exp(-dt*7.61)
	var slow:=1. if force_pose else 1.-exp(-dt*5.45)
	walk=lerpf(walk,walking,quick)
	var busy:=action in ["work","grind","log","boxes"]
	var writing:=action=="log"
	var calling:=action=="radio"
	var waving:=action in ["invite","verify"]
	var attentive:=nearby and action not in ["verify","radio","walk","carry"]
	working=lerpf(working,1. if busy and not attentive else .0,slow)
	book_arm=lerpf(book_arm,working if writing else .0,quick)
	hand_air=lerpf(hand_air,1. if calling else .0,quick)
	lifting=lerpf(lifting,1. if waving else .0,slow)
	lean=lerpf(lean,.123*working+.048*walk,quick)
	var swing:=sin(step)
	var breath:=sin(2.16*t+.6)
	var turn:=sin(step+.65)*walk
	var y:=.861-.023*absf(swing)*walk-.014*working
	pelvis.position=Vector3(cos(step)*walk*.018,y*length,.0)
	pelvis.rotation.y=-turn*.068
	bust.rotation=Vector3(-lean+.008*breath,.13*turn+.062*sin(t*3.)*working,.013*breath-.042*turn)
	bust.position.y=.0037*breath
	for limb in leg:
		var phase:=step+(PI if limb[3]==1 else 0.)
		var front:=sin(phase)
		var lifting_leg:=maxf(0.,cos(phase))
		var thigh:=walk*(.371*front+.29*lifting_leg)+.04
		var knee:=walk*(-.596*lifting_leg-.072)-.087
		limb[0].rotation=Vector3(thigh,.016*limb[3],limb[3]*(.054-.041*walk))
		limb[1].rotation.x=knee
		limb[2].rotation=Vector3(-thigh-knee+.199*walk*maxf(0.,front),-.112*limb[3],-limb[0].rotation.z)
	var delta:=focus-(global_position+Vector3.UP*(1.59*length))
	var local_aim:=global_basis.inverse()*delta
	var h:=atan2(-local_aim.x,-local_aim.z)
	var look:=Vector2(.151*sin(t*.812),-.436*working-.088+sin(t*1.5)*.021)
	if action=="verify":look=Vector2(.088,.61+sin(t*2.7)*.066)
	elif action=="radio":look=Vector2(-.087,-.137)
	elif nearby and absf(h)<1.86 or action=="invite":
		look=Vector2(clampf(h,-1.05,1.05),clampf(atan2(delta.y,Vector2(delta.x,delta.z).length()),-.52,.482))
		head.rotation.z=.044*sin(t*2.41)
	else:head.rotation.z=.013*breath
	glance=glance.lerp(look,quick)
	head.rotation.x=glance.y+lean*.57
	head.rotation.y=glance.x-turn*.065
	for limb in arm:
		var s:int=limb[3]
		var arm_swing:=s*swing*walk
		var bend:=.215+.05*breath+.167*absf(arm_swing)
		var rot:=-.083+.334*arm_swing
		var away:=.109+.04*breath
		var inward:=0.
		var wrist:=.04
		if s==1:
			var twist:=sin(t*5.18)
			rot+=working*(.41+.101*twist)+(1.019+.061*sin(t*2.6))*lifting
			bend+=working*(.767+.137*cos(t*5.18))+.68*lifting
			away+=.163*lifting
			wrist-=working*(.547+.166*twist)
			inward=.203*working-.211*lifting
		else:
			rot+=.412*working+.756*hand_air
			bend+=.788*working+1.689*hand_air
			away+=.159*hand_air
			wrist-=working*.357
			inward=-.297*working-.41*hand_air
		limb[0].rotation=Vector3(rot,inward*.48,s*away)
		limb[1].rotation=Vector3(bend,inward*.5,-s*.057)
		limb[2].rotation=Vector3(wrist,s*.091,working*.126*sin(t*5.18))
	if mechanic:
		props.spanner.visible=action!="grind"
		props.spanner.rotation=Vector3(.401+.433*working,0.,.215+sin(t*5.18)*working*.316)
	else:
		props.lamp.visible=action in ["invite","carry","verify","watch"]
		props.pencil.visible=writing and book_arm>.47
		props.microphone.visible=calling
		props.workbook.visible=action=="boxes" and working>.5
		if props.lamp.visible:props.lamp.global_basis=Basis(Vector3.UP,rotation.y)*Basis(Vector3.RIGHT,walk*.146*cos(step))
		if props.pencil.visible:props.pencil.global_basis=Basis(Vector3.UP,rotation.y)*Basis(Vector3.RIGHT,.26)
		if props.workbook.visible:props.workbook.global_basis=Basis(Vector3.UP,rotation.y)*Basis(Vector3.RIGHT,-.206)
		if props.microphone.visible:props.microphone.global_basis=Basis(Vector3.UP,rotation.y)*Basis(Vector3.RIGHT,.175)
	old_action=action
	if not stage_pose:
		_work_gloves()
		var watching:=(attentive or action=="invite") and absf(h)<1.86
		var point:=focus if watching else _work_point(action)
		if not watching and point.is_finite():
			# Теперь рукоять уже установлена в ладони. Исправляем
			# поворот шеи, сохраняя инерцию корпуса при переходе к работе.
			var v:=bust.global_basis.orthonormalized().transposed()*(point-head.global_position)
			var pitch:=atan2(v.y,maxf(.001,Vector2(v.x,v.z).length()))
			pitch-=asin(clampf(Portrait.EYE.y*head.global_basis.y.length()/maxf(v.length(),.119),.0,.889))
			var aim:=Vector3(clampf(.766*pitch,-.68,.64),clampf(.743*atan2(-v.x,-v.z),-.88,.88),head.rotation.z)
			head.rotation=head.rotation.lerp(aim,smoothstep(.42,.91,working))
		portrait.tick(t,look-glance,force_pose and action=="talk",point)

func _work_point(action:String)->Vector3:
	if working>.42:
		if mechanic and action=="work":
			return props.spanner.to_global(Vector3(.0,-.164,.0))
		if not mechanic:
			if props.pencil.visible:return props.pencil.to_global(Vector3(.0,-.149,.038))
			if props.workbook.visible:return props.workbook.to_global(Vector3(.0,.019,-.041))
	return Vector3.INF


# Сохраняем исходную свободную позу. Варианты хвата не входят в старые
# сцены станции, поэтому их можно ставить и на уже заготовленный костяк.
func _fit_hands()->void:
	for item in props:held[item]=props[item].position
	for limb in arm:
		var hand:Node3D=limb[2]
		for child in hand.get_children():
			if child is MeshInstance3D and not child in props.values():
				resting.append(child)
				break
		var fist:=MeshInstance3D.new()
		fist.visible=false
		fist.visibility_range_end=38.
		hand.add_child(fist)
		fists.append(fist)

func relax(i:int)->void:
	resting[i].visible=true
	fists[i].visible=false

func clutch(i:int,pose_in_world:Transform3D,mm:int,open:=.0)->void:
	var glove_mesh:=Grip.shape(glove,mm)
	var fist:=fists[i]
	if fist.mesh!=glove_mesh:fist.mesh=glove_mesh
	fist.global_transform=pose_in_world
	fist.set_blend_shape_value(0,clampf(open,0.,1.))
	fist.visible=true
	resting[i].visible=false

func _work_gloves()->void:
	if mechanic:
		relax(0)
		if props.spanner.visible:_by_axis(1,props.spanner,Vector3.UP,18)
		else:relax(1)
		return
	if props.microphone.visible:_by_axis(0,props.microphone,Vector3.UP,24)
	elif props.workbook.visible:
		var prop:MeshInstance3D=props.workbook
		prop.global_position=arm[0][2].global_position-prop.global_basis*Grip.BOOK_WRIST
		fists[0].mesh=Grip.board(glove)
		fists[0].global_transform=prop.global_transform
		fists[0].visible=true
		resting[0].visible=false
	else:relax(0)
	if props.lamp.visible:_by_axis(1,props.lamp,Vector3.RIGHT,10)
	elif props.pencil.visible:_by_axis(1,props.pencil,Vector3(.0,1.,-.268),8)
	else:relax(1)

func _by_axis(i:int,item:MeshInstance3D,axis:Vector3,mm:int)->void:
	var handle:=item.global_basis*axis
	var scale_factor:=handle.length()/axis.length()
	var y:=handle.normalized()
	var ray:Vector3=arm[i][2].global_position-item.global_position
	var x:=ray.slide(y).normalized()
	if x.length_squared()<.9:x=global_basis.z.slide(y).normalized()
	if item==props.get("lamp"):
		x=(item.global_basis*Vector3(.0,.981,.198)).normalized()
	var z:=x.cross(y)*(1. if i==1 else -1.)
	var basis_in_world:=Basis(x,y,z)*scale_factor
	# Смещение центра опоры в пределах ручки. Длина запястья одинакова
	# при наклоне и подъёме подвесного фонаря.
	var wrist:Vector3=arm[i][2].global_position
	var center:=wrist-basis_in_world*Grip.wrist(mm)
	item.global_position=center
	clutch(i,Transform3D(basis_in_world,center),mm)
