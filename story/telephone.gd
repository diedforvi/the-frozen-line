extends Node3D
## Настенный аппарат из эбонита, бронзовые чашки и пружинный рычаг.
## Одна геометрия для вагона и крупных планов. Начало системы координат
## находится на стенке, нормаль циферблата направлена по +Z.
const P=preload("res://story/reels/props.gd")
const G=preload("res://world/geometry.gd")
const Stamp=preload("res://story/switchboard/dispatch.gd")
const NEAR:=Vector3(-1.342,2.218,5.879)
const FAR:=Vector3(1.019,2.267,-7.051)
const EAR:=Vector3(-.172,.019,.176)
const BASE=Vector3(-.085,-.225,.097)
const EBON=Color("#282427")
const MID=Color("#393536")
const BLACK=Color("#15151a")
const WOOD=Color("#703d28")
const BRASS=Color("#c39254")
const GOLD=Color("#efc283")
const LINEN=Color("#ebd8b3")
const COPPER=Color("#b47345")
const RED=Color("#a83624")
const DEEP=Color("#203c38")
const AXIS=Basis(Vector3.RIGHT,PI*.5)
var handle:Node3D
var hammer:Node3D
var hook:Node3D
var lamp:MeshInstance3D
var lamp_mat:=StandardMaterial3D.new()
var flash:OmniLight3D
var braid:MeshInstance3D
var body:StaticBody3D
var far:=false
var last_end:=Vector3.INF
var active:=false

func install(is_far:bool,clickable:=false)->void:
	far=is_far
	position=FAR if far else NEAR
	rotation.y=.0 if far else PI*.5
	var panel:=P.new()
	var plates:=P.new()
	var bronze:=P.new()
	panel.slab(Vector3(0,0,.033),Vector3(.456,.733,.077),.033,WOOD,Basis.IDENTITY,.012)
	panel.slab(Vector3(0,0,.071),Vector3(.42,.691,.027),.03,Color("#875034"),Basis.IDENTITY,.01)
	plates.slab(Vector3(0,-.041,.103),Vector3(.273,.388,.082),.031,EBON,Basis.IDENTITY,.02)
	# Обе линии под напряжением. Цвет корпуса и огонька не оценивает
	# выбор игрока, аппараты различимы по биркам и номерам.
	plates.slab(Vector3(0,-.044,.143),Vector3(.245,.351,.019),.027,DEEP,Basis.IDENTITY,.006)
	bronze.face_frame(Vector3(.0,-.045,.154),.216,.304,.004,.0035,BRASS)
	for sy in [-1,1]:
		for sx in [-1,1]:
			var q:=Vector3(.185*sx,.318*sy,.085)
			bronze.disc(q,.009,.006,BRASS)
			plates.box(q+Vector3.BACK*.0037,Vector3(.012,.002,.001),BLACK,Basis(Vector3.BACK,.451*sx))
		var a:=Vector3(.087*sy,.206,.124)
		plates.disc(a-Vector3.BACK*.024,.077,.028,BLACK,40)
		bronze.round_part(a,Vector3(.074,.074,.054),COPPER if far else BRASS,32,14)
		bronze.loop(a+Vector3.BACK*.01,.074,.005,BRASS,Basis.IDENTITY,40)
		bronze.disc(a+Vector3.BACK*.055,.013,.012,GOLD)
		plates.disc(a+Vector3.BACK*.062,.005,.004,EBON,8)
	hammer=P.pivot(self,Vector3(0.,.1,.113))
	var clack:=P.new()
	clack.tube(Vector3.ZERO,Vector3(0,.098,.0),.005,.004,BRASS,8)
	clack.round_part(Vector3(0,.094,.0),Vector3(.011,.013,.011),GOLD)
	clack.join(hammer,P.STEEL)
	bronze.slab(Vector3(.0,-.285,.093),Vector3(.354,.068,.025),.012,BRASS,Basis.IDENTITY,.004)
	plates.slab(Vector3(.0,-.285,.107),Vector3(.327,.051,.009),.007,DEEP)
	P.type(self,"РЕСТОРАН   II" if far else "РЕСТОРАН   I",Vector3(.0,-.284,.113),.282,.028,LINEN,Basis.IDENTITY,2,true)
	var pivot:=Vector3(.0,-.079,.168)
	plates.disc(pivot,.101,.027,BLACK,42)
	bronze.disc(pivot+Vector3.BACK*.016,.094,.009,BRASS,42)
	bronze.loop(pivot+Vector3.BACK*.022,.088,.002,GOLD,Basis.IDENTITY,42)
	for k in 10:
		var az:=k*PI*.168+.435
		var point:=pivot+Vector3(cos(az)*.0685,sin(az)*.0685,.022)
		plates.disc(point,.0133,.006,EBON,14)
		bronze.loop(point+Vector3.BACK*.002,.014,.0017,GOLD,Basis.IDENTITY,12,4)
		if not clickable:P.type(self,str((k+1)%10),point+Vector3.BACK*.0038,.014,.011,LINEN,Basis.IDENTITY,1)
	bronze.rod(pivot+Vector3(.071,-.056,.026),pivot+Vector3(.052,-.026,.028),.009,GOLD)
	plates.disc(pivot+Vector3.BACK*.027,.049,.012,BLACK,40)
	_seal(pivot+Vector3.BACK*.0334)
	bronze.disc(Vector3(.0,.053,.172),.031,.035,BRASS)
	plates.disc(Vector3(.0,.053,.191),.025,.008,BLACK)
	var diode:=P.new()
	diode.round_part(Vector3(.0,.053,.197),Vector3(.021,.021,.022),Color.WHITE,18,10)
	lamp_mat.emission_enabled=true
	lamp_mat.roughness=.21
	lamp=diode.node(self,lamp_mat,false)
	flash=P.omni(self,Vector3(0.,.066,.262),Color("#ffb953"),.0,.62)
	hook=P.pivot(self,Vector3(-.124,.079,.114))
	var seat:=P.new()
	seat.rod(Vector3.ZERO,Vector3(-.052,0,.067),.013,BRASS)
	for side in [-1,1]:
		seat.rod(Vector3(-.045,.0,.059),Vector3(-.048,.0,.059+.045*side),.012,BRASS)
		seat.rod(Vector3(-.048,.0,.059+.043*side),Vector3(-.049,.03,.059+.043*side),.009,GOLD)
	seat.join(hook,P.STEEL)
	panel.join(self,P.UPRIGHT)
	plates.join(self,P.PAINT)
	bronze.join(self,P.STEEL)
	_handpiece()
	if clickable:
		# На расстоянии руки печать с циферблата не различить в полутьме.
		# Повторяем клише на бумажной бирке сбоку от звонка.
		var tag:=P.pivot(self,Vector3(.289,.054,.096),Basis(Vector3.BACK,-.056))
		var slip:=P.new()
		slip.slab(Vector3(-.051,.105,-.027),Vector3(.153,.032,.019),.008,BRASS)
		slip.disc(Vector3(-.117,.105,-.016),.009,.008,COPPER)
		slip.slab(Vector3(0.,0.,-.012),Vector3(.223,.247,.018),.009,LINEN)
		slip.disc(Vector3(.0,.104,.0),.009,.008,COPPER)
		slip.join(tag,P.PAGE)
		preload("res://story/post_bay.gd").imprint(tag,Vector3(0,-.008,.001),.201,far)
		var paper=G.collider(tag,Vector3(.0,.0,-.006),Vector3(.221,.244,.022),"handset",1 if far else 0)
		paper.collision_layer=8
		paper.collision_mask=0
		body=G.collider(self,Vector3(-.014,.0,.156),Vector3(.53,.755,.22),"handset",1 if far else 0)
		body.collision_layer=8
		body.collision_mask=0
	pose(EAR,Basis.IDENTITY,.0,.0)
	pulse(.0)

func _seal(q:Vector3)->void:
	var art:='<svg xmlns="http://www.w3.org/2000/svg" width="384" height="384" viewBox="-192 -192 384 384"><circle fill="#ebd8b3" r="189"/>'+Stamp._stamp(far)+'</svg>'
	var seal:=Image.new()
	if seal.load_svg_from_string(art)!=OK:return
	seal.generate_mipmaps()
	var material:=StandardMaterial3D.new()
	material.albedo_texture=ImageTexture.create_from_image(seal)
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.roughness=.63
	P.patch(self,q,.092,.092,material)

func _handpiece()->void:
	handle=P.pivot(self,EAR)
	var black:=P.new()
	var band:=P.new()
	black.tube(Vector3(0,-.122,.0),Vector3(0,.122,.0),.022,.021,EBON,24)
	for i in 23:
		var at:=Vector3(0,-.064+.0058*i,0.)
		black.loop(at,.021,.0015,MID,AXIS,16,5)
	for side in [-1,1]:
		var q:=Vector3(0,.126*side,.0)
		var rot:=Basis(Vector3.RIGHT,-.21*side)
		black.tube(q-Vector3(0,.05*side,.0),q,.019,.039,EBON,24)
		black.round_part(q,Vector3(.04,.04,.045),MID,20,10)
		band.loop(q-Vector3.UP*(.039*side),.023,.004,BRASS,AXIS)
		black.tube(q,q+rot.z*.056,.03,.052,EBON,26)
		band.loop(q+rot.z*.048,.05,.003,BRASS,rot)
		black.disc(q+rot.z*.061,.053,.014,BLACK,30,rot)
		black.loop(q+rot.z*.066,.048,.006,MID,rot)
		for j in 17:
			var dir:=TAU*j/17.
			band.disc(q+rot*Vector3(.026*cos(dir),.026*sin(dir),.068),.0025,.001,WOOD,6,rot)
	black.join(handle,P.PAINT)
	band.join(handle,P.STEEL)
	braid=MeshInstance3D.new()
	add_child(braid)

func _cable(to:Vector3)->void:
	if to.distance_squared_to(last_end)<.000001:return
	last_end=to
	var p:=P.new()
	var points:=[]
	var span:=to-BASE
	var rot:=span.normalized().cross(Vector3.UP).normalized()
	if rot.length_squared()<.001:rot=Vector3.RIGHT
	var hanging:=maxf(.12,.483-.25*span.length())
	for j in 225:
		var u:=float(j)/224.
		var a:=u*TAU*22.
		var axis:=(span+Vector3.DOWN*hanging*4.*(1.-u*2.)).normalized()
		var radial:=axis.cross(rot)
		var base:=BASE+span*u+Vector3.DOWN*(4.*u*(1.-u)*hanging)
		points.append(base+(cos(a)*rot+sin(a)*radial)*.0103*smoothstep(.0,.08,minf(u,1.-u)))
	p.cord(points,.0035,EBON,5)
	braid.mesh=p.finish(P.pigment(P.PAINT))

func pose(at:Vector3,angle:Basis,weight:float,rattle:float)->void:
	handle.transform=Transform3D(angle,at)
	hook.rotation.x=-.23*weight
	hammer.rotation.z=rattle*.079
	_cable(at+angle*Vector3(.0,-.154,.0))

func pulse(power:float)->void:
	var color:=Color("#ffab32")
	lamp_mat.albedo_color=Color("#672b12").lerp(color,power)
	lamp_mat.emission=color
	lamp_mat.emission_energy_multiplier=power*2.15
	flash.visible=power>.003
	flash.light_energy=.047*power
