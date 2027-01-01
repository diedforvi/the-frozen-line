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
var request_roof:=false
var _guard_main:=false
var _guard_roof:=false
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
const Pilot=preload("res://core/pilot.gd")
var pilot:=Pilot.new(self)
const Gauge=preload("res://core/frost_gauge.gd")
var dial:=Gauge.new()
var comb:=preload("res://core/comb.gd").new()
var tandem:=preload("res://core/twin_head.gd").new()
var engaged:=false
const MachineModel=preload("res://works/machine.gd")
const FoundryInlet=preload("res://works/foundry/inlet.gd")

func setup(context) -> void:
	game=context
	run=game.run
	route=game.route
	logic=game.logistics
	pilot.preflight()
	logic.layout_changed.connect(refresh)
	logic.drill_contact.connect(_drill_contact)
	ghost_mat=StandardMaterial3D.new()
	ghost_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var box:=BoxMesh.new()
	box.material=ghost_mat
	ghost=G.instance(self,box,Vector3.ZERO,false)
	ghost.visible=false
	refresh()

func _drill_contact(id:int,point:Vector3) -> void:
	if machines.has(id) and machines[id].model:
		machines[id].model.aim_at(point)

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
	var trim:=.0
	if s.kind==2:
		var a:Vector3=run.station(s.from).pos
		var receiver:Dictionary=run.station(s.to)
		var b:Vector3=receiver.pos
		var length:float=s.length
		node.look_at(b)
		var belt=G.new()
		trim=FoundryInlet.mouth(belt,a,receiver,length)
		var deck:=length-trim
		belt.box(Vector3(0,.61,trim*.5),Vector3(.88,.16,deck),BLUE)
		for side in [-1,1]:
			belt.box(Vector3(.46*side,.765,trim*.5),Vector3(.065,.24,deck),APRICOT)
			belt.box(Vector3(.46*side,.914,trim*.5),Vector3(.079,.067,deck),METAL)
		for i in range(ceili(deck/.48)):
			belt.box(Vector3(0,.703,length*.5-i*.48),Vector3(.83,.058,.068),METAL)
		for i in range(ceili(deck/2.5)):
			belt.box(Vector3(0,.25,length*.5-i*2.5),Vector3(.75,.55,.13),BLUE)
		belt.node(node)
		size=Vector3(1.,.945,maxf(.4,length-1.82))
		var load_kg=G.new()
		for q in [-1,1]:
			load_kg.ellipsoid(Vector3(.13*q,.21,.23*q),Vector3(.24,.23,.33),Color("#8bbdee"),7,4)
		load_kg.ellipsoid(Vector3(.05,.46,.04),Vector3(.26,.26,.29),Color("#d0fbff"),7,4)
		cargo=load_kg.node(node)
		var enamel:=G.material().duplicate()
		cargo.material_override=enamel
		# У самой стрелки короткая табличка к каждому отводу. Надпись
		# показывает направление или возврат, различима и поверх снега.
		var sign:=Node3D.new()
		node.add_child(sign)
		sign.position=Vector3(.0,1.21,maxf(.0,length*.5-2.36))
		var plate:=G.new()
		plate.box(Vector3.ZERO,Vector3(.883,.23,.041),Color("#322f2c"))
		plate.box(Vector3(.0,-.148,.0),Vector3(.066,.145,.041),METAL)
		plate.node(sign)
		for side in [-1,1]:
			var label:=G.caption(sign,"",Vector3(.0,.0,side*.025),.113,PI if side<0 else .0,APRICOT)
			label.visibility_range_end=19.
		node.set_meta("plate",sign.get_index())
		end=b
	else:
		active=MachineModel.new()
		node.add_child(active)
		active.setup(s.kind)
		if s.kind==0: active.sync_foundry(run)
		size=active.size_box()
	body=G.collider(node,Vector3.UP*size.y*.5,size,"works",s.id)
	if s.kind>=3: body.collision_layer=8
	return {"node":node,"size":size,"model":active,"body":body,"cargo":cargo,"anchor":s.anchor,"trim":trim}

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
	if pilot.shift.assigned(id):
		run.notify("Остановите пробную смену перед вызовом" if run.d.shift.get("trial",false) else "Остановите вторую смену перед вызовом","warn")
		return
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
	if pilot.shift.assigned(id): pilot.shift_stop("Вторая смена · управление у водителя")
	if not vehicles.has(id): vehicles[id]=_vehicle(v)
	var player=game.player
	run.d.riding=id
	vehicles[id].body.collision_layer=0
	player.collision_layer=0
	player.collision_mask=0
	player.warp(v.pos,v.rot,-.09)
	player.hands.show_hands(false)
	request_work=false
	request_roof=false
	guard_actions()
	speed=0.
	comb.reset()
	cooldown=0.
	target=Vector3.ZERO
	pilot.restore(v)
	vehicles[id].node.rotation.y=v.rot
	_position_view(v)
	game.audio.cue("switch")

func _position_view(v:Dictionary) -> void:
	var player=game.player
	var car:Dictionary=vehicles[v.kind]
	var eye:Vector3=car.model.eye()
	player.position=v.pos
	player.rotation.y=v.rot
	player.camera.position=eye
	player.camera.rotation=Vector3(player.pitch+pilot.gaze.y,wrapf(player.yaw-v.rot+pilot.gaze.x,-PI,PI),0.)

func dismount() -> void:
	var id:int=run.d.riding
	if id<0: return
	var v=run.vehicle(id)
	tandem.cancel(run.d)
	pilot.stop()
	run.d.riding=-1
	# Пока линия молчит, запоминаем только последнюю машину игрока.
	# Участок бригады и спецтехника в рейсе к маяку не привязаны.
	run.d.chapter.beacon=id
	dial=Gauge.new()
	engaged=false
	v.drive=0.
	vehicles[id].body.collision_layer=1
	var player=game.player
	player.collision_layer=4
	player.collision_mask=3
	var side:=signf(v.pos.x)
	var place:Vector3=v.pos+Vector3(side*(vehicles[id].size.x*.5+.66),.12,0.)
	if absf(place.x)>11.: place.x=v.pos.x-side*(vehicles[id].size.x*.5+.66)
	if absf(place.x)<3.+C.thickness(C.index_at(place.z)): place.z+=4.
	player.warp(place,signf(place.x-v.pos.x)*1.5,-.28)
	player.hands.show_hands(true)
	player.update_cursor()
	game.audio.cue("switch")
	speed=0.
	comb.reset()
	relative=-1.

func manual_motion(v:Dictionary,move:Vector2,dt:float,maximum:float) -> Vector3:
	var car:Dictionary=vehicles[v.kind]
	var desired:float=-move.y*maximum
	if comb.held:
		desired=-move.y*comb.limit(v)
	elif v.kind>=3 and Input.is_action_pressed("jump"):
		desired=-move.y*Gauge.low(run,v.kind)
	elif Input.is_action_pressed("sprint"): desired*=1.1
	var braking:=absf(desired)<.04 or speed*desired<.0 or absf(speed)>absf(desired)
	var accel:float=run.amount("pilot_brake" if braking else "pilot_track")
	speed=move_toward(speed,desired,accel*dt)
	if move.is_zero_approx() and is_zero_approx(speed): return v.pos
	var dest:Vector3=v.pos+Vector3(move.x*(3.52 if comb.held else 5.5)*dt,0.,-speed*dt)*Pilot.heading(v)
	dest.z=clampf(dest.z,-10007.,25.)
	var side:=signf(v.pos.x)
	var i:=C.index_at(dest.z)
	var edge:=6.34 if run.d.quarry.active and dest.z>8. else 3.4
	for q in range(maxi(0,i-1),mini(i+2,C.COUNT)):
		if absf(dest.z+C.STEP*q)>10.+car.size.z*.5: continue
		if run.d.progress.get(q,0.)<1.: edge=maxf(edge,3.25+1.51*C.thickness(q))
	dest.x=side*clampf(absf(dest.x),edge,9.43)
	for o in run.d.stations+run.d.vehicles:
		if o.has("vehicle"):
			if o.kind==v.kind: continue
		elif o.kind>1: continue
		var bounds:Vector3=Pilot.F.footprint(o) if o.has("vehicle") else MachineModel.BOUNDS[o.kind]
		var dist:float=(car.size.x+bounds.x)*.5+.05
		var along:float=(car.size.z+bounds.z)*.5+.05
		if absf(dest.z-o.pos.z)<along and absf(dest.x-o.pos.x)<dist:
			if o.has("vehicle"):
				# При встрече со сменой не переносим кабину на целый
				# габарит в сторону. Оставляем свободную ось для объезда.
				var before:Vector3=v.pos-o.pos
				if absf(before.z)>=along-.001:
					dest.z=o.pos.z+signf(before.z)*along
					speed=0.
				elif absf(before.x)>=dist-.001:
					dest.x=o.pos.x+signf(before.x)*dist
				elif dest.distance_squared_to(o.pos)<v.pos.distance_squared_to(o.pos):
					dest=v.pos
					speed=0.
				continue
			var x1:float=o.pos.x-side*dist
			var x2:float=o.pos.x+side*dist
			if absf(x1)>edge: dest.x=x1
			elif absf(x2)<9.93: dest.x=x2
			else:
				dest=v.pos
				speed=0.
	if absf(dest.z-v.pos.z)<.00001:speed=0.
	return dest

func guard_actions():
	# Нажатие по карте закрывает меню раньше отпускания кнопки.
	# Удерживаемая кнопка не должна одновременно управлять насадкой.
	_guard_main=Input.is_action_pressed("primary")
	_guard_roof=Input.is_action_pressed("secondary")
	tandem.down=_guard_main and _guard_roof

func drive(dt:float) -> void:
	var v=run.vehicle(run.d.riding)
	var k:int=v.kind
	var car:Dictionary=vehicles[k]
	var move:Vector2=Input.get_vector("west","east","north","south")+game.player.gamepad_walk
	move=move.limit_length(1.)
	var maximum:float=C.VEHICLES[k][3]*run.value("speed")
	var primary:=Input.is_action_pressed("primary")
	var secondary:=Input.is_action_pressed("secondary")
	if not primary or request_work: _guard_main=false
	if not secondary or request_roof: _guard_roof=false
	var roof:=request_roof or (secondary and not _guard_roof)
	var manual:=request_work or (primary and not _guard_main) or (roof and k>=3)
	if pilot.active() and (manual or not move.is_zero_approx()): pilot.stop("Ручное управление")
	engaged=manual and k>=3
	comb.controls(self,v,dt,roof and Input.is_action_pressed("jump") and not primary)
	var old:Vector3=v.pos
	var dest:=pilot.steer(v,dt,maximum) if pilot.active() else manual_motion(v,move,dt,maximum)
	if k>=3:dial.cross(run,C.index_at(old.z),C.index_at(dest.z))
	v.pos=dest
	car.node.position=dest
	car.node.rotation.y=v.rot
	relative=absf(speed)/maximum
	v.drive=relative
	pilot.watch(v,dt)
	_position_view(v)
	mark+=old.distance_to(dest)
	if mark>.34:
		route.land.stamp(dest,v.rot,true,mark)
		mark=0.
	cooldown=maxf(0.,cooldown-dt)
	pilot.snow(v,old,dt)
	var paired:=roof and (request_work or primary and not _guard_main)
	var toward:=Pilot.heading(v)*(-1 if speed<-.12 or Input.is_action_pressed("south") else 1)
	var coupled:=tandem.tick(self,v,dt,paired,toward)
	if pilot.active(): pilot.after_move(v)
	elif coupled:engaged=not run.d.tandem.is_empty()
	elif comb.held:
		comb.advance(self,v,old)
	elif manual and not comb.guard:
		if k<3:
			if not logic.heat.nozzle(self,v,request_work) and request_work: run.notify("На этой машине можно только возить лёд")
		elif cooldown<=0.:
			work(v,-1 if v.pos.z>10. and run.d.quarry.active else C.index_at(v.pos.z),roof)
	request_work=false
	request_roof=false

func reading()->Dictionary:
	var k:int=run.d.riding
	if k<3 or run.d.quarry.active:return {}
	var v:Dictionary=run.vehicle(k)
	var data:=dial.read(self,v)
	data.comb=comb.report(v,Pilot.heading(v))
	return data

func work(v:Dictionary,i:int,roof:bool=false,automatic:bool=false,cut_z:float=INF,away:bool=false) -> float:
	var k:int=v.kind
	if k<3: return .0
	if run.intake_space(v)<.001:
		if not away:
			S.Notes.add(run.d,"bed",float(i+1),8.)
			run.notify("Кузов полон · разгрузите у плавильни","warn")
		return .0
	# Состояние вагона постоянно видно на приборе. Удержание рукоятки
	# больше не ставит подсказки в очередь после последнего вагона.
	if run.clear_fraction(i)>=1.:return .0
	var delay:=Gauge.seconds(run,k)
	if away: run.d.shift.wait=delay
	else: cooldown=delay
	var ice=route.field_for_worker(i)
	var aim:Vector3=ice.next_target()
	var shape:Vector3=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3(2.24,2.39,2.19),Vector3(4.5,4.14,3.87),Vector3(7.5,6.6,5.9)][k]
	var hit=game.player.probe
	var aimed:=not automatic and Pilot.valid_contact(hit,v,i)
	if aimed: aim=hit.position
	elif k>=4 and not roof:
		aim=aim.lerp(Vector3(0.,2.34,aim.z),.39)
	if roof:
		aim=Vector3(0,4.52,cut_z if is_finite(cut_z) else v.pos.z)
		shape=pilot.portal(i,shape)
		if not automatic and S.Chapter.RouteLine.warm(run.d,i):
			shape.z*=1.62
			shape.y*=1.16
	if vehicles.has(k): vehicles[k].model.portal(pilot.span(i) if roof and pilot.run_enabled("pilot_roof") else Vector2.ZERO)
	if run.d.mods.has("cutter"): shape*=1.26
	var governor:bool=automatic and pilot.regulated(v,i)
	var bonus:float=logic.heat.boost(v,(not away and Input.is_action_pressed("sprint")) or governor)
	shape*=bonus
	var amount:=extract(v,i,aim,shape,bonus)
	if amount<=0. and not aimed:
		aim=ice.next_target()
		amount=extract(v,i,aim,shape,bonus)
	if away:
		run.d.shift.working_at=aim
		run.d.shift.portal=roof
	else: target=aim
	return amount

func extract(v:Dictionary,i:int,aim:Vector3,shape:Vector3,bonus:float,plow:=false,signal_hit:=true) -> float:
	var k:int=v.kind
	var here:bool=k==run.d.riding
	var on_shift:bool=run.d.shift.get("kind",-1)==k
	var amount:float=route.mine(i,aim,shape,run.intake_space(v),"shift" if on_shift else "machine",Vector3.RIGHT*signf(v.pos.x))
	if amount>0.:
		if here:dial.changed(i,amount)
		v.stock[run.ice_kind(i)]+=amount
		if on_shift:run.d.shift_kg+=amount
		if bonus>1.:
			logic.heat.burst(v,aim)
			if here:game.audio.play("steam",.86,-14.)
		if not plow and vehicles.has(k) and vehicles[k].model:vehicles[k].model.cut_at(vehicles[k].node.to_local(aim),amount)
		if signal_hit and here:
			game.player.hit_time=.77
			game.player.hit_amount=amount
			game.player.hit_kind=run.ice_kind(i)
			game.audio.hit(9,amount,run.ice_kind(i),false)
	return amount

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
			var extra:float=s.length*.5 if s.kind==2 else .0
			var visible_now:bool=absf(s.pos.z-game.player.position.z)<148.+extra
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
			view.cargo.position=FoundryInlet.cargo(s.length,view.trim,s.travel)
			if view.cargo.visible:
				var amount:float=S.weight(s.stock)
				var tint:=Color.BLACK
				for k in 6:tint+=Color.hex(C.TINT[k])*(s.stock[k]/amount)
				tint.a=1.
				view.cargo.material_override.albedo_color=Color.WHITE.lerp(tint,.81)
			var sign:Node3D=view.node.get_child(view.node.get_meta("plate"))
			var suffix:String="назад" if s.get("reversing",false) else ("рез." if logic.net.standby(s) else "→")
			var label_text:String="%02d %s %02d"%[s.from,suffix,s.to]
			if sign.get_child(1).text!=label_text:
				sign.get_child(1).text=label_text
				sign.get_child(2).text=label_text
			continue
		if s.kind>=3:
			view.node.position=view.node.position.lerp(s.pos,1.-exp(-dt*12.))
			view.node.rotation.y=lerp_angle(view.node.rotation.y,s.rot,1.-exp(-dt*9.))
		if view.model:
			var kg:=S.weight(s.stock)
			if s.kind==0: view.model.sync_foundry(run)
			view.model.sync_mods(run.tier("line_furnace") if logic.net.feeders.has(s.id) else 0,run.tier("line_buffer"),run.tier("relay_link"),run.tier("relay_pack"),logic.swarm.reserved(s.id))
			var extent:Vector3=view.model.size_box()
			if s.kind==0:
				view.model.sync_foundry_shape(view.body)
				view.size=extent
			elif view.size!=extent:
				view.body.get_child(0).shape.size=extent
				view.body.position.y=extent.y*.5
				view.size=extent
			view.model.tick(dt,s.active,kg/maxf(.01,kg+run.room(s)),s.busy or s.phase in ["travel","unload","collect","home"],s.water/run.value("tank"))
	for v in run.d.vehicles:
		if not vehicles.has(v.kind): continue
		var car=vehicles[v.kind]
		if car.model:
			var here:bool=run.d.riding==v.kind
			var kg:=S.weight(v.stock)
			var duty:=pilot.shift.assigned(v.kind)
			var velocity:float=speed if here else (run.d.shift.speed if duty else 0.)
			var point:Vector3=run.d.shift.working_at if duty else target
			var working:bool=(run.d.shift.wait>0. if duty else here and cooldown>0.) and not point.is_zero_approx()
			var aim:Vector3=car.node.to_local(point) if working else Vector3.ZERO
			if duty and working and run.d.shift.portal: car.model.portal(pilot.span(run.d.shift.step))
			car.model.set_driver(here,route.air.daylight)
			pilot.visual(car.model,v,here,dt)
			if here and v.kind>=3:
				var probe:Dictionary=game.player.probe
				if not probe.is_empty() and is_instance_valid(probe.collider) and probe.collider.has_meta("ice_id") and probe.position.distance_to(v.pos)<14.:
					car.model.aim_at(car.node.to_local(probe.position))
			car.model.tick(dt,velocity,working,kg/maxf(.01,kg+run.room(v)),aim)
			logic.heat.sync(car,v,here,dt)

