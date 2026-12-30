extends CharacterBody3D
const Hands=preload("res://hands/viewmodel.gd")
const C=preload("res://core/catalog.gd")
const Miner=preload("res://core/mining.gd")
const S=preload("res://core/session.gd")

var camera:=Camera3D.new()
var lantern:=SpotLight3D.new()
var hands
var game
var run
var prefs
var miner
var yaw:=0.
var pitch:=0.
var look:=Vector2.ZERO
var step:=0.
var animate:=0.
var last_floor:=false
var cross:Dictionary={}
var probe:Dictionary={}
var hit_time:=0.
var hit_amount:=0.
var hit_kind:=0
var speed:=0.
var footsteps:=0.
var gamepad_walk:=Vector2.ZERO
const Doorway=preload("res://core/doorway.gd")
var doorway=Doorway.new()
var foot_of_ramp:=Vector3.ZERO
var package
var package_target:=false
var package_focus:=false
var package_hint:=false
var ramp_index:=-1
var target_ramp:=false
var cable:MeshInstance3D
var hook:=Vector3.ZERO
var hooked:=false
var tension:=0.
var step_buffer:=0.
var grace:=0.
var lift:=0.
var safe_time:=0.
var move_time:=0.

func setup(owner_game) -> void:
	game=owner_game
	run=game.run
	prefs=game.prefs
	collision_layer=4
	collision_mask=3
	floor_max_angle=deg_to_rad(52.)
	floor_snap_length=.26
	floor_constant_speed=true
	max_slides=6
	var body:=CollisionShape3D.new()
	var shape:=CapsuleShape3D.new()
	shape.height=Doorway.HEIGHT
	shape.radius=Doorway.RADIUS
	body.shape=shape
	body.position.y=Doorway.CENTER
	add_child(body)
	add_child(camera)
	camera.current=true
	camera.fov=prefs.opts.fov
	camera.position=Vector3.UP*1.619
	camera.near=.049
	camera.far=496.
	camera.add_child(lantern)
	lantern.light_color=Color("#fff6e2")
	lantern.light_energy=3.1
	lantern.spot_range=23.
	lantern.spot_angle=38.
	lantern.spot_angle_attenuation=2.3
	lantern.position=Vector3(.1,-.12,0.)
	lantern.visible=run.d.get("lantern",false)
	hands=Hands.new()
	camera.add_child(hands)
	hands.equip(run.d.tool,true)
	_make_line()
	miner=Miner.new(run)
	miner.start.connect(func(sec,alt):
		hands.strike(sec,alt,target_ramp)
		game.audio.swing(run.d.tool,sec,alt,target_ramp))
	miner.contact.connect(_impact)
	warp(run.d.player,run.d.yaw,run.d.pitch)

func warp(pos:Vector3,angle:float,tilt:float) -> void:
	release_hook()
	doorway.reset()
	position=pos
	yaw=angle
	pitch=tilt
	velocity=Vector3.ZERO
	rotation.y=yaw
	camera.rotation=Vector3(pitch,0.,0.)
	camera.position=Vector3.UP*1.619
	miner.cancel()
	cross={}
	probe={}
	look=Vector2.ZERO
	step_buffer=0.
	grace=0.
	step=0.
	lift=0.
	last_floor=false
	speed=0.

func event(e:InputEvent) -> void:
	if e is InputEventMouseMotion:
		var s:float=prefs.opts.sensitivity*.011
		var drift:Vector2=e.screen_relative
		if drift.is_zero_approx(): drift=e.relative
		yaw=wrapf(yaw-drift.x*s,-PI,PI)
		pitch=clampf(pitch+drift.y*s*(1. if prefs.opts.inverse else -1.),-1.54,1.54)
		look+=drift
		if run.d.riding<0:
			rotation.y=yaw
			camera.rotation.x=pitch
	elif e.is_action_pressed("winch") and run.d.riding<0 and game.placement<0:
		if hooked: release_hook()
		elif run.d.mods.get("winch",false): _attach()
	elif e.is_action_pressed("light"):
		lantern.visible=not lantern.visible
		run.d.lantern=lantern.visible
		game.audio.cue("switch")
	elif e.is_action_pressed("jump"):
		step_buffer=.18
	elif e.is_action_pressed("primary") or e.is_action_pressed("secondary"):
		if game.placement>=0:
			if e.is_action_pressed("primary"): game.confirm_place()
			else: game.cancel_place()
		elif run.d.riding>=0:
			game.fleet.request_work=true
		else:
			miner.press(e.is_action_pressed("secondary"))
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var steps:int=-1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1
		var index:int=run.d.tools.find(run.d.tool)
		select(run.d.tools[posmod(index+steps,run.d.tools.size())])
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode>=KEY_1 and e.physical_keycode<=KEY_9:
			select(e.physical_keycode-KEY_1)
		elif e.physical_keycode==KEY_0: select(9)

func select(id:int) -> void:
	if not id in run.d.tools or run.d.riding>=0 or id==run.d.tool: return
	run.equip(id)
	switch()

func switch() -> void:
	miner.cancel()
	game.audio.cue("tool")
	hands.equip(run.d.tool)

func look_ray(reach:float,mask:int=11) -> Dictionary:
	var from:=camera.global_position
	var ray:=PhysicsRayQueryParameters3D.create(from,from-camera.global_basis.z*reach,mask,[get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray)

func update_cursor() -> void:
	probe=look_ray(30.)
	cross=probe if not probe.is_empty() and camera.global_position.distance_to(probe.position)<3.45 else {}

	ramp_index=C.index_at(position.z)
	foot_of_ramp=Vector3.ZERO
	target_ramp=false
	doorway.clear()
	package=null
	package_focus=false
	package_hint=false
	package_target=false
	if run.d.riding<0 and game.placement<0 and position.x>1.55 and game.route.services.has(ramp_index):
		_package_probe(game.route.services[ramp_index].package)
	if run.d.riding>=0 or game.placement>=0 or position.x<1.38 or position.x>7.5: return
	if absf(position.z+20.*ramp_index-5.8)>4.: return
	if game.route.ramp_blocked(ramp_index):
		foot_of_ramp=game.route.cars[ramp_index].get_ramp_obstacle()
		target_ramp=_aimed_at_ramp(probe)
	elif game.route.detailed.has(ramp_index) and run.d.cars.get(ramp_index,{}).get("open",false) and position.y<2.:
		doorway.update(self,ramp_index,game.route.fields[ramp_index])

func _package_probe(bag) -> void:
	if not bag or not bag.visible or position.distance_to(bag.pickup)>11. or camera.is_position_behind(bag.pickup):return
	package=bag
	var to_bag:Vector3=package.pickup-camera.global_position
	var forward:Vector3=-camera.global_basis.z
	var dist:float=forward.cross(to_bag).length()
	package_focus=dist<.995
	package_hint=prefs.opts.hints and run.d.objective and S.weight(run.d.bag)<run.value("bag")-.002 and (package_focus or (ramp_index==0 and 1 not in run.d.tools and run.d.sold>.001) or (camera.is_position_in_frustum(package.pickup) and to_bag.length()<=5.))
	if package.mark==Vector3.ZERO or not package_focus:return
	var rel:Vector3=package.mark-camera.global_position
	if rel.length()>run.range_of(run.d.tool) or forward.dot(rel)<0. or forward.cross(rel).length()>.128:return
	if not probe.is_empty() and probe.position.distance_to(camera.global_position)<rel.length()-.26:return
	package_target=true

func _aimed_at_ramp(hit:Dictionary) -> bool:
	# Край ступени может быть скрыт снегом или порогом. Точный контакт
	# получаем от геометрии, и только если игрок навёлся на него вручную.
	if foot_of_ramp==Vector3.ZERO or ramp_index<0: return false
	if not game.route.ramp_blocked(ramp_index): return false
	var rel:Vector3=foot_of_ramp-camera.global_position
	if rel.length()>minf(4.6,run.range_of(run.d.tool)): return false
	var dir:Vector3=-camera.global_basis.z
	if dir.dot(rel)<0. or dir.cross(rel).length()>.17: return false
	if not hit.is_empty():
		var body=hit.collider
		if body.has_meta("ice_id"):
			if body.get_meta("ice_id")!=ramp_index: return false
		elif body.get_meta("action","")!="floor" and not game.route.cars[ramp_index].is_ancestor_of(body): return false
		if hit.position.distance_to(camera.global_position)+.43<rel.length(): return false
	return true

func _impact(alt:bool) -> void:
	var tool_id:int=run.d.tool
	var hit:=look_ray(run.range_of(tool_id))
	if _aimed_at_ramp(hit):
		var contact:Vector3=game.route.cars[ramp_index].get_ramp_obstacle()
		if contact!=Vector3.ZERO and contact.distance_to(foot_of_ramp)<.04:
			hit={"ramp_id":ramp_index,"position":contact,"normal":Vector3.RIGHT,"stair":true}
	elif doorway.locked:
		hit=doorway.strike(self,hit)
	elif package_target and package and package.visible and package.mark!=Vector3.ZERO:
		var gap:Vector3=package.mark-camera.global_position
		var field=game.route.fields[ramp_index]
		if not field.is_rebuilding() and field.progress()==package.checked and gap.length()<=run.range_of(tool_id) and camera.global_basis.z.cross(gap).length()<.128 and (hit.is_empty() or hit.position.distance_to(camera.global_position)>=gap.length()-.26):
			hit={"ramp_id":ramp_index,"position":package.mark,"normal":Vector3.RIGHT}
	var kg:float=miner.strike(game.route,hit,-camera.global_basis.z,alt)
	if kg>.0001:
		hit_kind=run.ice_kind(hit.ramp_id if hit.has("ramp_id") else hit.collider.get_meta("ice_id"))
		hit_amount=kg
		hit_time=.93
		game.audio.hit(tool_id,kg,hit_kind,alt,hit.get('stair',false))
		hands.impact(kg,hit_kind)
		if S.weight(run.d.bag)>=run.value("bag")-.002:
			if not game.logistics.send_capsule(position,false) and not (run.d.mods.get("swift",false) and run.d.swift.active):
				run.notify("Рюкзак полон · время разгрузки","warn")
	else:
		game.audio.cue("miss")

func _climb(delta:float,attempt:Vector3) -> void:
	# Короткий шаг на самостоятельно вырубленную ступеньку.
	if not is_on_wall() or not last_floor or velocity.y>0.1: return
	var target:=global_transform
	var delta_xz:=Vector3(attempt.x,0.,attempt.z)
	if delta_xz.length()<.1: return
	delta_xz=delta_xz.normalized()*maxf(.14,speed*delta)
	var up:Vector3=Vector3.UP*run.amount("field_step")
	if test_move(target,up): return
	target.origin+=up
	if test_move(target,delta_xz): return
	target.origin+=delta_xz
	var floor_hit:=KinematicCollision3D.new()
	if test_move(target,-up*1.11,floor_hit) and floor_hit.get_normal().y>.69:
		var rise:=up.y+floor_hit.get_travel().y
		if rise>.018:
			global_position=target.origin+floor_hit.get_travel()
			lift-=rise

func tick(dt:float) -> void:
	hit_time=maxf(0.,hit_time-dt)
	if run.d.riding>=0:
		game.fleet.drive(dt)
	else:
		var v:=Input.get_vector("west","east","north","south")+gamepad_walk
		v=v.limit_length(1.)
		var sprint:=Input.is_action_pressed("sprint")
		var desired:=transform.basis*Vector3(v.x,0.,v.y)
		desired*=run.value("boots")*(1.55 if sprint else 1.)
		var push:=48. if is_on_floor() else 22.
		velocity.x=move_toward(velocity.x,desired.x,push*dt)
		velocity.z=move_toward(velocity.z,desired.z,push*dt)
		if is_on_floor():
			grace=.11
			if not last_floor and move_time>.52: game.audio.cue("land")
			velocity.y=-.09
		else:
			velocity.y-=18.*dt
			grace-=dt
		if step_buffer>0. and grace>0.:
			velocity.y=sqrt(36.*run.value("jump"))
			grace=0.
			step_buffer=0.
			game.audio.cue("jump")
		step_buffer-=dt
		if hooked: _pull(dt)
		last_floor=is_on_floor()
		move_time+=dt
		var attempt:=velocity
		move_and_slide()
		speed=Vector2(get_real_velocity().x,get_real_velocity().z).length()
		_climb(dt,attempt)
		lift=move_toward(lift,0.,dt*2.7)
		var walk:=minf(1.,speed/run.value("boots"))
		if speed>.24 and is_on_floor():
			step+=speed*dt
			animate+=dt*(11.2 if sprint else 8.7)
			if step>(1.95 if sprint else 1.57):
				step=0.
				game.audio.step(position.y>.65)
				game.route.land.stamp(position,yaw,false)
		var bob:=.014*walk*sin(animate) if prefs.opts.motion and is_on_floor() else 0.
		camera.position=Vector3(0.,1.619+lift+bob,0.)
		hands.sync_mods(run.tier('field_sharp'),run.tier('field_gloves'),run.tier('field_aim'),run.tier('field_frost'),run.enabled('field_aim'))
		hands.pose(dt,walk if prefs.opts.motion else 0.,sprint,look if prefs.opts.motion else Vector2.ZERO,is_on_floor())
		hands.set_light(game.route.air.daylight,game.route.air,absf(position.x)<1.56,lantern.visible,position.y<3.6 and absf(position.x)<1.56 and S.Power.on(run.d,C.index_at(position.z)))
		if game.placement<0: miner.tick(dt,Input.is_action_pressed("primary"),Input.is_action_pressed("secondary"))
		position.y=maxf(position.y,-2.)
		if position.y<-.45: game.return_to_track()
	update_cursor()
	run.d.player=position
	run.d.yaw=yaw
	run.d.pitch=pitch
	look=Vector2.ZERO


func _make_line() -> void:
	cable=MeshInstance3D.new()
	cable.mesh=BoxMesh.new()
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#ff9732")
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	cable.material_override=mat
	cable.visible=false
	add_child(cable)
	cable.top_level=true

func _attach() -> void:
	var h:=look_ray(14.)
	if h.is_empty() or not h.collider.has_meta("ice_id"):
		run.notify("Наведитесь на лёд в пределах 14 м")
		return
	hook=h.position
	hooked=true
	tension=0.
	game.audio.cue("switch")

func release_hook() -> void:
	hooked=false
	if cable: cable.visible=false

func _pull(dt:float) -> void:
	tension+=dt
	var front:=camera.global_position+camera.global_basis*Vector3(-.26,-.32,-.64)
	var rise:Vector3=hook-position
	var target:=hook+Vector3.UP*.57
	var steer:=target-position
	if tension>2.65 or steer.length()<.53 or (tension>.5 and get_real_velocity().length()<.09):
		release_hook()
		velocity=velocity.limit_length(3.2)
		return
	# Обтягиваем кромку снизу. Капсула персонажа остаётся в физическом мире.
	var drive:=steer.normalized()*minf(13.5,steer.length()*4.1)
	if rise.y>1.3: drive.y=maxf(8.7,drive.y)
	if is_on_wall() and rise.y>-.6: drive.y=maxf(6.7,drive.y)
	velocity=velocity.move_toward(drive,dt*59.)
	cable.visible=true
	var diff:=hook-front
	var rot:=Basis.looking_at(diff,Vector3.UP if absf(diff.normalized().y)<.999 else Vector3.RIGHT)
	cable.global_transform=Transform3D(rot.scaled_local(Vector3(.023,.023,diff.length())),front+diff*.5)
