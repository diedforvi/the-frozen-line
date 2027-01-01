extends Node3D
## Смена передаёт местное время и фазу реального шага. Фигура не
## запускает таймеров, не выбирает маршрут и не трогает сохранение.
const Performer=preload("res://story/switchboard/performer.gd")
const Resident=preload("res://station/resident.gd")
const Wardrobe=preload("res://station/stops/wardrobe.gd")
const Features=preload("res://station/stops/features.gd")
const Gestures=preload("res://station/stops/wardrobe_pose.gd")
const CONTACT=preload("res://story/crossing/contact.gdshader")

# В сценах Инея уже записаны автогенерируемые имена. При повторной
# сборке счётчик Godot может назначить новой рукавице имя старой кисти.
class Rig extends Resident:
	func _fit_hands()->void:
		for chain in arm:
			var hand:Node3D=chain[2]
			for j in hand.get_child_count():
				hand.get_child(j).name="Деталь ладони %d"%j
		super._fit_hands()

var head:Node3D
var contact:StaticBody3D
var key:String
var actor:Performer
var body:Rig
var features:=Features.new()
var gestures:=Gestures.new()
var size_factor:=1.
var offset:=.0
var seated:=false
var seat_height:=.46
const DecorRig=preload("res://addons/veronika_atmosphere/station_life/rig_overlay.gd")
var decor_sample:Callable
var decor_motif:StringName=&""
var decor_joints:Array[Node3D]=[]
var decor_before:Array[Transform3D]=[]
var decor_after:Array[Transform3D]=[]
var decor_active:=false

func clear_decor_pose()->void:
	if not decor_active:return
	for i in decor_joints.size():
		# Do not restore over a newer pose written by the conversation/cinematic host.
		if decor_joints[i].transform.is_equal_approx(decor_after[i]):decor_joints[i].transform=decor_before[i]
	decor_active=false

func _add_decor_pose(job:String,speed:float,face:bool,working:Vector3)->void:
	if not decor_sample.is_valid() or not DecorRig.Guard.may_overlay(StringName(job),speed,face,seated,working,gestures.used,gestures.held):return
	var add:Dictionary=decor_sample.call()
	if Vector3(add.get("head",Vector3.ZERO)).is_zero_approx() and Vector3(add.get("arm_l",Vector3.ZERO)).is_zero_approx() and Vector3(add.get("arm_r",Vector3.ZERO)).is_zero_approx():return
	if decor_joints.is_empty():
		decor_joints.append(head)
		for i in 2:
			for j in 3:decor_joints.append(body.arm[i][j])
		decor_before.resize(decor_joints.size())
		decor_after.resize(decor_joints.size())
	for i in decor_joints.size():decor_before[i]=decor_joints[i].transform
	DecorRig.apply(self,decor_motif,add)
	for i in decor_joints.size():decor_after[i]=decor_joints[i].transform
	decor_active=true
static var shades:Array[PlaneMesh]=[]
var marks:Array[MeshInstance3D]=[]

func setup(id:String)->void:
	key=id
	offset=fposmod(id.hash()*.001,7.99)
	actor=Performer.new()
	body=Rig.new()
	add_child(actor)
	actor.add_child(body)
	body.setup("vera" if id in Wardrobe.FEMALE else "timur")
	Wardrobe.new().fit(body,id)
	features.fit(body,id)
	size_factor=body.length
	head=body.head
	actor.bind_body(body)
	contact=body.contact
	var shape:=BoxShape3D.new()
	shape.size=Vector3(.581,1.66,.47)*size_factor
	contact.get_child(0).shape=shape
	contact.position=Vector3.UP*.912*size_factor
	contact.set_meta("action","halt")
	contact.set_meta("point",key)
	contact.collision_layer=8
	contact.collision_mask=0
	for prop in body.props.values():prop.hide()
	_shadows()
	gestures.install(self,actor,key)

func _shadows()->void:
	# Небольшая полутень от корпуса и отдельный отпечаток каждого
	# ботинка. Плоскость над верхним ребром досок пешеходной тропы.
	if shades.is_empty():
		for i in 3:
			var mat:=ShaderMaterial.new()
			mat.shader=CONTACT
			mat.set_shader_parameter("weight",[.216,.384,.112][i])
			mat.set_shader_parameter("square",.0 if i==0 else .44)
			mat.render_priority=-8
			var mesh:=PlaneMesh.new()
			mesh.material=mat
			mesh.size=Vector2(1.11,.976) if i==0 else Vector2(.318,.543)
			shades.append(mesh)
	for i in 3:
		var mark:=Resident.G.instance(self,shades[mini(1,i)],Vector3.UP*.055,false)
		mark.scale=Vector3.ONE*size_factor
		mark.visibility_range_end=34.
		marks.append(mark)

func exchange_pencil(returned:bool)->void:
	features.exchange_pencil(returned)

func pose(t:float,job:String,stride:float,speed:float,eye:Vector3,face:bool)->void:
	decor_active=false # The native pose below resets the complete rig each invocation.
	var clock:=t+offset
	var moving:=clampf(speed,.0,1.)
	var sitting:=job=="sit"
	var leaning:=job in ["work","read","write","measure","sweep","pull","warm"]
	if seated!=sitting:
		seated=sitting
		var h:=seat_height+.93*size_factor if sitting else 1.66*size_factor
		contact.get_child(0).shape.size=Vector3(.581*size_factor,h,.47*size_factor)
		contact.position.y=.082*size_factor+h*.5
	var yaw:=sin(stride)*moving
	var wind:=sin(clock*2.18)
	# Возвращаем длины после двухзвенной кинематики в мировых осях.
	for i in actor.joints.size():actor.joints[i].transform=actor.rest[i]
	var lean:=.087*float(leaning)+.035*moving
	if job=="pull" and key in ["stacker1","stacker2"]:
		var phase:=fposmod(t+(5. if key=="stacker2" else .0),10.)
		lean+=.249*smoothstep(.57,.89,phase)*(1.-smoothstep(.927,1.485,phase))
	if sitting and key in ["crane","foreman"]:lean=.196+.084*sin(clock*1.231)
	body.bust.rotation=Vector3(-lean+.006*wind,.077*yaw+.018*sin(clock),.012*wind)
	body.bust.position.y=.003*wind
	body.pelvis.rotation=Vector3(.0,-.061*yaw,.0)
	body.pelvis.position.x=.015*yaw+.006*sin(clock*.81)
	_feet(stride,moving,sitting)
	var point:=Vector3(.19*sin(clock*.77),1.53+.07*sin(clock*1.6),-1.92)*size_factor
	if sitting:point.y-=.32
	for i in 2:
		var s:=2.*i-1.
		var at:=Vector3((body.shoulder+.063)*s,.729+.029*wind,-.091-s*.247*cos(stride)*moving)
		actor.reach(i,at*size_factor,Vector3(s,-1.,.51))
	var working:=gestures.pose(t,clock,job,stride,moving,face)
	if working.is_finite():point=working
	var head_at:=to_local(eye) if face else Vector3.ZERO
	var turned:=face and head_at.z<.136
	if turned:point=head_at
	var mood:=Vector3(.09,.036,.14) if face else Vector3(.0,.114*float(leaning),.039)
	var look:=point
	if not turned:
		look.z=minf(look.z,-.92)
		look.y=maxf(look.y,body.pelvis.position.y+.399)
	actor.focus(clock,look,.67 if job=="talk" else .0,point,mood,Vector3.ZERO,.0 if face else -1.)
	if decor_sample.is_valid():_add_decor_pose(job,speed,face,working)

func _feet(phase:float,speed:float,sitting:bool)->void:
	var feet:=[Vector3.ZERO,Vector3.ZERO]
	var height:=lerpf(.855,.843,speed)*size_factor-.055*pow(cos(phase),2.)*speed/size_factor
	if sitting:height=seat_height+.098*size_factor
	marks[0].position.z=(-.221 if sitting else -.039)*size_factor
	marks[0].scale.z=(1.34 if sitting else 1.)*size_factor
	for j in 2:
		var step:=fposmod(phase/TAU+.5*j,1.)
		var lift:=maxf(.0,(step-.5)*2.)
		var z:=1.22*step-.305 if step<.5 else .305-.61*smoothstep(.019,.965,lift)
		var s:=2.*j-1.
		# Смещение на земле задано длиной шага всей смены. Подъём
		# ступни и высота таза зависят от длины ног конкретного жителя.
		var depth:=(-.383+.043*s)*size_factor if sitting else lerpf(.026*s*size_factor,z,speed)
		feet[j]=Vector3(s*(.139-.029*speed)*size_factor,(.092+.125*sin(PI*lift)*speed)*size_factor,depth)
		if not sitting and speed>.0:
			var reach:=.768*size_factor
			height=minf(height,feet[j].y+sqrt(reach*reach-depth*depth-.002))
		var shade:=marks[j+1]
		shade.position=Vector3(feet[j].x,.056,feet[j].z-.064*size_factor)
		shade.rotation.y=.086*s
		var shadow:=shades[2 if sin(PI*lift)*speed>.42 else 1]
		if shade.mesh!=shadow:shade.mesh=shadow
	actor.feet(height,feet[0],feet[1])
