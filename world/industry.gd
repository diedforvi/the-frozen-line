extends Node3D
const G=preload("res://world/geometry.gd")
const S=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
const BLUE=Color("#193649")
const AQUA=Color("#139aaa")
const APRICOT=Color("#f98423")
const CREAM=Color("#fff6e2")
const METAL=Color("#5a7784")
var game
var run
var route
var logic
var vehicles:Dictionary={}
var machines:Dictionary={}
var discoveries:Dictionary={}
var ghost:MeshInstance3D
var ghost_mat:StandardMaterial3D
var last_point:=Vector3.ZERO
var speed:=0.
var request_work:=false
var cooldown:=0.
var already:=false
var target:=Vector3.ZERO
var today:=0.
var tick_count:=0.
var mark:=0.
var relative:float=-1.
var stage:=0
var swift:Node3D
const Hangar=preload("res://works/hangar.gd")
var hangar
const VehicleModel=preload("res://fleet/vehicle.gd")
const MachineModel=preload("res://works/machine.gd")

func setup(context) -> void:
	game=context
	run=game.run
	route=game.route
	logic=game.logistics
	logic.layout_changed.connect(refresh)
	ghost_mat=StandardMaterial3D.new()
	ghost_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var box:=BoxMesh.new()
	box.material=ghost_mat
	ghost=G.instance(self,box,Vector3.ZERO,false)
	ghost.visible=false
	refresh()

func refresh() -> void:
	for key in machines.keys():
		var s=run.station(key)
		if s.is_empty() or s.anchor!=machines[key].anchor:
			machines[key].node.queue_free()
			machines.erase(key)
	tick_count=2.
	sync(0.)

func _device(s:Dictionary) -> Dictionary:
	var node:=Node3D.new()
	node.position=s.pos
	node.rotation.y=s.rot
	add_child(node)
	var active
	var size:=Vector3(1.7,1.3,1.4)
	var cargo
	var end
	var body
	if s.kind==2:
		var a:Vector3=run.station(s.from).pos
		var b:Vector3=run.station(s.to).pos
		var length:float=s.length
		node.look_at(b)
		var belt=G.new()
		belt.box(Vector3(0,.61,0),Vector3(.88,.16,length),BLUE)
		for side in [-1,1]:
			belt.box(Vector3(.46*side,.765,0),Vector3(.065,.24,length),APRICOT)
			belt.box(Vector3(.46*side,.914,0),Vector3(.079,.067,length),METAL)
		for i in range(ceili(length/.48)):
			belt.box(Vector3(0,.703,length*.5-i*.48),Vector3(.83,.058,.068),METAL)
		for i in range(ceili(length/2.5)):
			belt.box(Vector3(0,.25,length*.5-i*2.5),Vector3(.75,.55,.13),BLUE)
		belt.node(node)
		size=Vector3(1.,.945,maxf(.4,length-1.82))
		var load_kg=G.new()
		for q in [-1,1]:
			load_kg.ellipsoid(Vector3(.13*q,.21,.23*q),Vector3(.24,.23,.33),Color("#8bbdee"),7,4)
		load_kg.ellipsoid(Vector3(.05,.46,.04),Vector3(.26,.26,.29),Color("#d0fbff"),7,4)
		cargo=load_kg.node(node)
		end=b
	else:
		active=MachineModel.new()
		node.add_child(active)
		active.setup(s.kind)
		size=active.size_box()
	body=G.collider(node,Vector3.UP*size.y*.5,size,"works",s.id)
	if s.kind>=3: body.collision_layer=8
	return {"node":node,"size":size,"model":active,"body":body,"cargo":cargo,"anchor":s.anchor}

func _vehicle(v:Dictionary) -> Dictionary:
	var node:=Node3D.new()
	node.position=v.pos
	node.rotation.y=v.rot
	add_child(node)
	var model=VehicleModel.new()
	node.add_child(model)
	model.setup(v.kind)
	var size:Vector3=model.size_box()
	var body=G.collider(node,Vector3(0.,size.y*.5,0.),size,"vehicle",v.kind)
	if run.d.riding==v.kind: body.collision_layer=0
	return {"node":node,"model":model,"body":body,"size":size}

func _find_bay(id:int,loc:Vector3) -> Vector3:
	var side:=1. if loc.x>=0 else -1.
	for ahead in [-4.,4.,-7.5,8.,-14.,14.,21.,-21.]:
		var p:=Vector3(side*7.7,0.,clampf(loc.z+ahead,-10007.,25.))
		if logic.valid_position(p,0) and logic.cargo(p,5.).is_empty() and logic.nearest(p,[0,1],4.).is_empty():
			return p
	return Vector3.ZERO

func call_vehicle(id:int) -> void:
	if run.d.riding!=-1: return
	var v:Dictionary=run.vehicle(id)
	if not v.is_empty() and S.weight(v.stock)>.001:
		run.notify("Для вызова нужен пустой кузов","warn")
		return
	var point:=_find_bay(id,game.player.position)
	if point==Vector3.ZERO:
		run.notify("Освободите место для стоянки","warn")
		return
	if v.is_empty():
		if not run.buy(C.VEHICLES[id][1],C.VEHICLES[id][0]): return
		v=S.device(id,point,id)
		v.vehicle=true
		run.d.vehicles.append(v)
	v.pos=point
	v.rot=0.
	if not vehicles.has(id): vehicles[id]=_vehicle(v)
	vehicles[id].node.position=point
	vehicles[id].node.rotation.y=v.rot
	run.notify("На стоянке · "+C.VEHICLES[id][0])
	game.close_menu()

func mount(id:int) -> void:
	var v=run.vehicle(id)
	if v.is_empty(): return
	if run.d.riding>=0 and run.d.riding!=id:
		run.notify("Выйдите из текущей машины","warn")
		return
	if run.d.riding==-1 and v.pos.distance_to(game.player.position)>6.5:
		run.notify("Подойдите к машине или вызовите её","warn")
		return
	if not vehicles.has(id): vehicles[id]=_vehicle(v)
	var player=game.player
	run.d.riding=id
	vehicles[id].body.collision_layer=0
	player.collision_layer=0
	player.collision_mask=0
	player.warp(v.pos,v.rot,-.09)
	player.hands.show_hands(false)
	request_work=false
	speed=0.
	cooldown=0.
	_position_view(v)
	game.audio.cue("switch")

func _position_view(v:Dictionary) -> void:
	var player=game.player
	var car:Dictionary=vehicles[v.kind]
	var eye:Vector3=car.model.eye()
	player.position=v.pos
	player.rotation.y=v.rot
	player.camera.position=eye
	player.camera.rotation=Vector3(player.pitch,wrapf(player.yaw-v.rot,-PI,PI),0.)

func dismount() -> void:
	var id:int=run.d.riding
	if id<0: return
	var v=run.vehicle(id)
	run.d.riding=-1
	v.drive=0.
	vehicles[id].body.collision_layer=1
	var player=game.player
	player.collision_layer=4
	player.collision_mask=3
	var side:=signf(v.pos.x)
	var place:Vector3=v.pos+Vector3(side*(vehicles[id].size.x*.5+.66),.12,0.)
	if absf(place.x)>11.: place.x=v.pos.x-side*(vehicles[id].size.x*.5+.66)
	if absf(place.x)<3.+C.thickness(C.index_at(place.z)): place.z+=4.
	player.warp(place,v.rot+side*1.5,-.28)
	player.hands.show_hands(true)
	player.update_cursor()
	game.audio.cue("switch")
	speed=0.
	relative=-1.

func drive(dt:float) -> void:
	var v=run.vehicle(run.d.riding)
	var k:int=v.kind
	var car:Dictionary=vehicles[k]
	var move:Vector2=Input.get_vector("west","east","north","south")
	var maximum:float=C.VEHICLES[k][3]*run.value("speed")
	var desired:float=-move.y*maximum
	if Input.is_action_pressed("sprint"): desired*=1.1
	speed=move_toward(speed,desired,(16. if absf(desired)>.04 else 26.)*dt)
	var step:float=-speed*dt
	var dest:Vector3=v.pos+Vector3(move.x*5.5*dt,0.,step)
	dest.z=clampf(dest.z,-10007.,25.)
	var side:=signf(v.pos.x)
	var i:=C.index_at(dest.z)
	var edge:=6.34 if run.d.quarry.active and dest.z>8. else 3.4
	for q in range(maxi(0,i-1),mini(i+2,C.COUNT)):
		if run.d.progress.get(q,0.)<1.: edge=maxf(edge,3.25+1.51*C.thickness(q))
	dest.x=side*clampf(absf(dest.x),edge,9.43)
	for o in run.d.stations+run.d.vehicles:
		if o.has("vehicle"):
			if o.kind==v.kind: continue
		elif o.kind>1: continue
		var dist:=2.38 if o.kind==0 else 2.16
		if absf(dest.z-o.pos.z)<car.size.z*.5+1.12 and absf(dest.x-o.pos.x)<dist:
			var x1:float=o.pos.x-side*dist
			var x2:float=o.pos.x+side*dist
			if absf(x1)>edge: dest.x=x1
			elif absf(x2)<9.93: dest.x=x2
			else:
				dest=v.pos
				speed=0.
	if absf(dest.z-v.pos.z)<.00001:speed=0.
	v.pos=dest
	car.node.position=dest
	relative=absf(speed)/maximum
	v.drive=relative
	_position_view(v)
	mark+=absf(speed)*dt
	if mark>.34:
		route.land.stamp(dest,v.rot,true)
		mark=0.
	cooldown=maxf(0.,cooldown-dt)
	if request_work or Input.is_action_pressed("primary"):
		if k<3:
			if not logic.heat.nozzle(self,v,request_work) and request_work: run.notify("На этой машине можно только возить лёд")
		elif cooldown<=0.:
			work(v,-1 if v.pos.z>10. and run.d.quarry.active else i,Input.is_action_pressed("secondary"))
	request_work=false

func work(v:Dictionary,i:int,roof:bool=false) -> void:
	var k:int=v.kind
	if run.room(v)<.001:
		run.notify("Кузов полон · разгрузите у плавильни","warn")
		return
	if run.clear_fraction(i)>=1.:
		run.notify("Вагон чист · двигайтесь дальше")
		return
	cooldown=[0.,0.,0.,1.05,.82,.67][k]/run.value("speed")
	var ice=route.field_for_worker(i)
	var aim:Vector3=ice.next_target()
	var shape:Vector3=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3(2.24,2.39,2.19),Vector3(4.5,4.14,3.87),Vector3(7.5,6.6,5.9)][k]
	var hit=game.player.probe
	var aimed:bool=not hit.is_empty() and hit.collider.get_meta("ice_id",-2)==i and hit.position.distance_to(v.pos)<14.
	if aimed: aim=hit.position
	elif k>=4 and not roof:
		aim=aim.lerp(Vector3(0.,2.34,aim.z),.39)
	if roof: aim=Vector3(0,4.52,v.pos.z)
	if run.d.mods.has("cutter"): shape*=1.26
	var bonus:float=logic.heat.boost(v,Input.is_action_pressed("sprint"))
	shape*=bonus
	var amount:float=route.mine(i,aim,shape,run.room(v),"machine",Vector3.RIGHT*signf(v.pos.x))
	if amount<=0. and not aimed:
		aim=ice.next_target()
		amount=route.mine(i,aim,shape,run.room(v),"machine")
	target=aim
	if amount>0.:
		v.stock[run.ice_kind(i)]+=amount
		if bonus>1.:
			logic.heat.burst(v,aim)
			game.audio.play("steam",.86,-14.)
		if vehicles.has(k) and vehicles[k].model:vehicles[k].model.cut_at(vehicles[k].node.to_local(aim),amount)
		game.player.hit_time=.77
		game.player.hit_amount=amount
		game.player.hit_kind=run.ice_kind(i)
		game.audio.hit(9,amount,run.ice_kind(i),false)

func preview(p:Vector3,can_place:bool) -> void:
	if game.placement<0 or game.placement==2:
		ghost.visible=false
		return
	ghost.visible=true
	var size:=Vector3(2.4,2.45,2.) if game.placement==0 else Vector3(1.55,1.23,1.46)
	ghost.mesh.size=size
	ghost.position=p+Vector3.UP*size.y*.5
	ghost_mat.albedo_color=Color(.12,1.,.68,.46) if can_place else Color(1.,.29,.17,.5)

func sync(dt:float) -> void:
	today+=dt
	if run.d.mods.get("swift",false):
		if not hangar:
			hangar=Hangar.new()
			add_child(hangar)
		hangar.sync(logic.swarm,game.player.position,dt)
		swift=hangar.primary
	tick_count+=dt
	if tick_count>=.54:
		tick_count=0.
		for s in run.d.stations:
			var visible_now:bool=absf(s.pos.z-game.player.position.z)<148.
			if visible_now and not machines.has(s.id): machines[s.id]=_device(s)
			elif not visible_now and machines.has(s.id):
				machines[s.id].node.queue_free()
				machines.erase(s.id)
		for v in run.d.vehicles:
			var show:bool=absf(v.pos.z-game.player.position.z)<126.
			if show and not vehicles.has(v.kind): vehicles[v.kind]=_vehicle(v)
			elif not show and vehicles.has(v.kind):
				vehicles[v.kind].node.queue_free()
				vehicles.erase(v.kind)
	for s in run.d.stations:
		if not machines.has(s.id): continue
		var view:Dictionary=machines[s.id]
		if s.kind==2:
			view.cargo.visible=not s.stock.is_empty() and S.weight(s.stock)>.01
			view.cargo.position=Vector3(0,.72,s.length*(.5-s.travel))
			continue
		if s.kind>=3:
			view.node.position=view.node.position.lerp(s.pos,1.-exp(-dt*12.))
			view.node.rotation.y=lerp_angle(view.node.rotation.y,s.rot,1.-exp(-dt*9.))
		if view.model:
			var kg:=S.weight(s.stock)
			if s.has("aim") and s.busy:
				view.model.aim_at(s.aim)
				s.erase("aim")
			view.model.sync_mods(run.tier("line_furnace") if logic.net.feeders.has(s.id) else 0,run.tier("line_buffer"),run.tier("relay_link"),run.tier("relay_pack"),logic.swarm.reserved(s.id))
			view.model.tick(dt,s.active,kg/maxf(.01,kg+run.room(s)),s.busy or s.phase in ["travel","unload","collect"],s.water/run.value("tank"))
	for v in run.d.vehicles:
		if not vehicles.has(v.kind): continue
		var car=vehicles[v.kind]
		if car.model:
			var here:bool=run.d.riding==v.kind
			var kg:=S.weight(v.stock)
			var aim:Vector3=car.node.to_local(target) if here and cooldown>0. else Vector3.ZERO
			car.model.set_driver(here,route.air.daylight)
			if here and v.kind>=3:
				var probe:Dictionary=game.player.probe
				if not probe.is_empty() and is_instance_valid(probe.collider) and probe.collider.has_meta("ice_id") and probe.position.distance_to(v.pos)<14.:
					car.model.aim_at(car.node.to_local(probe.position))
			car.model.tick(dt,speed if here else 0.,here and cooldown>0.,kg/maxf(.01,kg+run.room(v)),aim)
			logic.heat.sync(car,v,here,dt)

