extends RefCounted
## Лебёдка «Якорь». Вся тяга проходит через обычное движение капсулы.
## Только фактический контакт пробойника с полем меняет массу льда.
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
const Rope=preload("res://hands/winch.gd")
const L=preload("res://train/layout.gd")
const NONE=-2
const DROP=3.05
const EARTH=18.
const HOLD=1.25
const STANDOFF=1.22
var player
var run
var metal:=false
var hanging:=false
var braking:=false
var latched:=false
var index:=NONE
var normal:=Vector3.UP
var _face:=Vector3.RIGHT
var _shift:=Vector2.ZERO
var _standoff:=STANDOFF
var _drop:=.0
var _travel:=.1
var _cast:=.0
var _travelled:=.0
var _stall:=.0
var _stored_rate:=-1.
var _inspect:=.0
var _recheck:=false
var _scan:=.0
var _audio:=.0
var _paused:=false
var _pending:Dictionary={}
var _waiting:=0.
var _step_request:=false
var _launch:=Vector3.ZERO
var _inertia:=Vector3.ZERO
var _span:=.0
var _start_air:=false
var _waiting_ray:=.0
var _far_probe:Dictionary={}

func _init(owner_player) -> void:
	player=owner_player
	run=player.run
	player.cable=Rope.new()
	player.add_child(player.cable)
	player.cable.setup()

func reach() -> float:
	return run.amount("hook_reach")

func pause(value:bool) -> void:
	_paused=value
	player.cable.visible=not value and player.hooked

func _field():
	if index<0:return player.game.route.monolith if index==-1 else null
	return player.game.route.fields.get(index)

func _save_air() -> void:
	if not braking and _span<=0. and not _start_air:
		run.d.erase("anchor")
		return
	var current:Vector3=_launch if _start_air else player.velocity
	run.d.anchor={"mode":"air","velocity":current,"span":_span,"brake":braking,
		"queued":_start_air,"inertia":_inertia}

func _set_phase(id:String) -> void:
	if not player.hooked:
		_save_air()
		return
	run.d.anchor={"mode":id,"pos":player.hook,"normal":normal,"index":index,
		"metal":metal,"offset":_shift,"face":_face,"flight":_cast,"standoff":_standoff,"drop":_drop,
		"travel":_travel,"distance":_travelled,"elapsed":player.tension,
		"batch":run.d.quarry.seed if index==-1 else 0}

func reset() -> void:
	_pending={}
	_far_probe={}
	_waiting_ray=0.
	_step_request=false
	_launch=Vector3.ZERO
	_inertia=Vector3.ZERO
	_span=0.
	_start_air=false
	_shift=Vector2.ZERO
	_standoff=STANDOFF
	_drop=.0
	_scan=0.
	braking=false
	metal=false
	index=NONE
	_disconnect(false)
	player.hook=Vector3.ZERO

func _disconnect(soft:bool=true) -> void:
	if soft and player.hooked:
		braking=latched and run.enabled("hook_brake")
		if latched: player.game.audio.cue("winch_release")
	player.hooked=false
	player.cable.retract()
	player.tension=0.
	hanging=false
	latched=false
	_waiting_ray=0.
	_step_request=false
	_recheck=false
	_set_phase("")

func restore(value:Variant) -> void:
	if not value is Dictionary or value.is_empty() or not run.enabled("winch") or run.d.riding>=0:return
	if value.get("mode","")=="air":
		# Старые записи содержат только отметку страховки. Сохраняем
		# и импульс для остановки посреди броска между крышами.
		braking=run.enabled("hook_brake") and value.get("brake",true)==true
		var speed=value.get("velocity",Vector3.ZERO)
		var seconds=value.get("span",.0)
		if speed is Vector3 and speed.is_finite() and speed.length_squared()<850.:
			if typeof(seconds) in [TYPE_INT,TYPE_FLOAT] and is_finite(seconds) and seconds>.0 and run.enabled("hook_step"):
				_span=clampf(seconds,.0,.91)
				var momentum=value.get("inertia",speed)
				if not momentum is Vector3 or not momentum.is_finite() or momentum.length_squared()>850.:
					momentum=speed
				_inertia=Vector3(momentum.x,0.,momentum.z)
				_launch=speed
				_start_air=value.get("queued",false)==true
				player.velocity=speed
			elif braking:player.velocity=speed
		_save_air()
		return
	if not value.has_all(["mode","pos","normal","index","metal","offset","face","flight","travel","distance","elapsed"]):return
	if value.mode not in ["cast","pull","hang"] or not value.metal is bool:return
	if not value.index is int or value.index < -1 or value.index>=C.COUNT:return
	if value.index==-1 and (not run.d.quarry.active or value.get("batch",-1)!=run.d.quarry.seed):return
	for key in ["pos","normal","face"]:
		if not value[key] is Vector3 or not value[key].is_finite():return
	if not value.offset is Vector2 or not value.offset.is_finite():return
	if value.normal.length_squared()<.3 or value.face.length_squared()<.3:return
	for key in ["flight","travel","distance","elapsed"]:
		if typeof(value[key]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(value[key]):return
	if value.pos.distance_to(player.camera.global_position)>reach()+2.1:return
	if value.mode=="hang" and value.pos.distance_to(player.position)>5.5:return
	if absf(value.face.y)>.001:return
	if value.metal and not run.enabled("hook_magnet"):return
	# Поля и коллизии появятся после setup персонажа. Проверка точки
	# отложена до первого такта, повторная команда на добычу не посылается.
	_pending=value
	_waiting=.0
	run.d.anchor=value

func _resume(dt:float) -> bool:
	if _pending.is_empty():return false
	var record:=_pending
	_waiting+=dt
	index=record.index
	var route=player.game.route
	if index>=0 and not route.detailed.has(index):
		# Дальняя опора обычно подготовлена в фоне. При загрузке новая
		# сцена ещё не успела построить коллизию. Завершаем её до проверки
		# и оставляем физике один такт для регистрации тела.
		if route.fields.has(index) and absi(index-route.current)<=3:
			if route.fields[index].is_warm() or _waiting>=.09:route.field_for_worker(index)
			player.velocity=Vector3.ZERO
			return true
		if _waiting<.21:
			player.velocity=Vector3.ZERO
			return true
	_pending={}
	player.hook=record.pos
	normal=record.normal.normalized()
	_face=record.face.normalized()
	_shift=Vector2(clampf(record.offset.x,-.65,.65),clampf(record.offset.y,-.42,.51))
	var saved_gap=record.get("standoff",STANDOFF)
	_standoff=clampf(saved_gap,STANDOFF,3.35) if typeof(saved_gap) in [TYPE_FLOAT,TYPE_INT] and is_finite(saved_gap) else STANDOFF
	var saved_drop=record.get("drop",.0)
	_drop=clampf(saved_drop,.0,2.4) if typeof(saved_drop) in [TYPE_FLOAT,TYPE_INT] and is_finite(saved_drop) else .0
	metal=record.metal
	_travel=clampf(record.travel,.045,.77)
	_cast=clampf(record.flight,0.,_travel)
	_travelled=clampf(record.distance,.05,reach())
	player.tension=clampf(record.elapsed,0.,6.)
	latched=record.mode!="cast"
	hanging=record.mode=="hang" and run.enabled("hook_suspend")
	player.hooked=true
	_stall=0.
	_recheck=true
	_inspect=0.
	_audio=.18
	_stored_rate=-1.
	if not _support():
		_disconnect()
		return false
	_set_phase("hang" if hanging else ("pull" if latched else "cast"))
	return false

func _metal_index(hit:Dictionary) -> int:
	# Только наружная оболочка кузова. Стойки станции, тросы, ручки,
	# интерьер, снег и оборудование не служат магнитной опорой.
	var body=hit.get("collider")
	if not is_instance_valid(body) or body.has_meta("action"):return NONE
	var i:=C.index_at(hit.position.z)
	var car=player.game.route.cars.get(i)
	if not car or body.get_parent()!=car:return NONE
	var p:Vector3=car.to_local(hit.position)
	if p.y<.59:return NONE
	if absf(p.x)<1.32 and absf(p.z)<8.7 and p.y<3.57:return NONE
	# Боковина и стекло входят в одну физическую форму. Сверяемся
	# с теми же размерами проёмов, которые использует сборщик кузовов.
	if p.y>L.WINDOW_BOTTOM+L.WINDOW_SEAL and p.y<L.WINDOW_TOP-L.WINDOW_SEAL and absf(p.y-2.889)>.023:
		for pane in L.windows(car.kind):
			var z:=absf(p.z-pane[0])
			if z>pane[1]*.5-L.WINDOW_SEAL:continue
			if car.kind in [L.MAIL,L.WORKSHOP,L.FREIGHT] and (z<.023 or absf(z-pane[1]*.246)<.023):break
			return NONE
	return i

func _target(hit:Dictionary,allow_magnet:=true) -> int:
	if hit.is_empty() or not is_instance_valid(hit.get("collider")):return NONE
	if hit.collider.has_meta("ice_id"):
		var i:int=hit.collider.get_meta("ice_id")
		if i< -1 or i>=C.COUNT or run.clear_fraction(i)>=1.:return NONE
		return i
	return _metal_index(hit) if allow_magnet and run.enabled("hook_magnet") else NONE

func hint() -> String:
	if not run.enabled("winch") or run.d.riding>=0 or player.game.placement>=0:return ""
	var key:String=player.prefs.label("winch")
	if player.hooked:
		var action:="Подвес   ·   " if hanging else ""
		action+=key+" Отпустить"
		if run.enabled("hook_step"):action+="     "+player.prefs.label("jump")+" Выше"
		if run.enabled("hook_sling"):action+="     "+player.prefs.label("sprint")+"+"+key+" Бросок"
		return action
	var hit:Dictionary=player.probe if not player.probe.is_empty() else _far_probe
	if _target(hit)==NONE:return ""
	var gap:float=player.camera.global_position.distance_to(hit.position)
	if gap>reach()+.001 or gap<.37:return ""
	if hit.position.y<player.position.y+2.86 and gap<=run.range_of(run.d.tool) and not braking:return ""
	var label:="Лёд" if hit.collider.has_meta("ice_id") else "Металл"
	return key+"   Зацепиться   ·   "+label+("   %.1f м"%gap).replace(".",",")

func _prepare(distance:float) -> bool:
	# При дальности 28–48 м прицел может захватывать ещё упрощённые
	# вагоны. Подключаем только лежащие на луче прогретые коллизии.
	if distance<8.:return false
	var route=player.game.route
	var from:Vector3=player.camera.global_position
	var ray:Vector3=-player.camera.global_basis.z
	if absf(ray.z)<.22:return false
	var first:=C.index_at(from.z)
	var last:=C.index_at(from.z+ray.z*distance)
	var step:=1 if last>=first else -1
	for i in range(first,last+step,step):
		if route.detailed.has(i) or not route.fields.has(i):continue
		var center:float=(-20.*i-from.z)/ray.z
		var enter:=maxf(.0,center-10./absf(ray.z))
		var leave:=minf(distance,center+10./absf(ray.z))
		if leave<enter:continue
		var a:=from+ray*enter
		var b:=from+ray*leave
		var thick:=C.thickness(i)*1.6
		if minf(a.y,b.y)>5.+thick or maxf(a.y,b.y)<-.1:continue
		if a.x*b.x>0. and minf(absf(a.x),absf(b.x))>2.+thick:continue
		if route.fields[i].is_warm():
			route.field_for_worker(i)
		else:route.fields[i].prewarm()
		return true
	return false

func attach(retry:bool=false) -> void:
	if not run.enabled("winch") or player.hooked or player.game.placement>=0 or run.d.riding>=0:return
	var gap:=reach()
	var h:Dictionary=player.look_ray(gap)
	if h.is_empty() and _prepare(gap):
		if not retry:_waiting_ray=.42
		return
	_waiting_ray=0.
	var i:=_target(h)
	if i==NONE:
		if not h.is_empty() and _metal_index(h)!=NONE:run.notify("К металлу нужна магнитная лапа")
		else:run.notify("Наведитесь на лёд или металл вагона до %d м"%roundi(gap) if run.enabled("hook_magnet") else "Наведитесь на лёд до %d м"%roundi(gap))
		return
	_travelled=player.camera.global_position.distance_to(h.position)
	if _travelled<.26 or _travelled>gap+.001:return
	_pending={}
	_launch=Vector3.ZERO
	_span=0.
	_start_air=false
	braking=false
	player.hook=h.position
	index=i
	metal=not h.collider.has_meta("ice_id")
	normal=h.normal
	if normal.length_squared()<.01:normal=(-player.camera.global_basis.z).normalized()*-1.
	_face=Vector3(normal.x,0.,normal.z)
	if _face.length_squared()<.035:
		_face=player.position-player.hook
		_face.y=0.
	if _face.length_squared()<.001:_face=Vector3.RIGHT*signf(player.position.x+.01)
	_face=_face.normalized()
	_cast=0.
	_travel=clampf(_travelled/65.,.057,.74)
	_shift=Vector2.ZERO
	_standoff=STANDOFF
	_drop=.0
	player.hooked=true
	player.tension=0.
	_stall=0.
	_inspect=0.
	_audio=.0
	latched=false
	hanging=false
	player.step_buffer=0.
	player.grace=0.
	_set_phase("cast")
	player.game.audio.cue("winch_cast")

func _contact() -> void:
	if not _support():
		_disconnect()
		return
	latched=true
	# Меняем фазу до начисления. В сохранение после удара попадает
	# состояние натянутого троса, не повторяющее пробойник при загрузке.
	_set_phase("pull")
	player.game.audio.cue("winch_magnet" if metal else "winch_bite")
	if metal or not run.enabled("hook_hammer"):return
	var room:float=run.value("bag")-S.weight(run.d.bag)
	if room<.001:return
	var depth:float=run.amount("hook_hammer")
	var radius:=Vector3(1.,.43,.43)*depth
	var center:Vector3=player.hook-normal*.047
	var kg:float=player.game.route.mine(index,center,radius,room,"player",normal,-normal)
	if kg<=0.:return
	var kind:int=run.ice_kind(index)
	run.d.bag[kind]+=kg
	player.hit_kind=kind
	player.hit_time=.91
	player.hit_amount=kg
	player.game.audio.cue("winch_hammer")
	_recheck=true
	_inspect=.06
	if S.weight(run.d.bag)>=run.value("bag")-.002:player.game.logistics.send_capsule(player.position,false)

func _sample(point:Vector3,n:Vector3,length:float) -> Dictionary:
	var ray:=PhysicsRayQueryParameters3D.create(point+n*.18,point-n*length,3,[player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(ray)

func _support() -> bool:
	var ice=_field()
	if not metal and ice and ice.is_rebuilding():
		_recheck=true
		return true
	var depth:=1.68 if run.enabled("hook_magnet") else .33
	var offsets:=[Vector3.ZERO]
	if latched and not metal:
		var right:=normal.cross(Vector3.UP)
		if right.length_squared()<.05:right=normal.cross(Vector3.RIGHT)
		right=right.normalized()*.31
		var side:=normal.cross(right)
		offsets.append_array([side,-side,right,-right])
	for offset:Vector3 in offsets:
		var h:=_sample(player.hook+offset,normal,depth)
		if _target(h)!=index:continue
		var is_metal:bool=not h.collider.has_meta("ice_id")
		if metal!=is_metal:
			if not latched or metal:continue
			player.game.audio.cue("winch_magnet")
		metal=is_metal
		player.hook=h.position
		normal=h.normal.normalized()
		_stored_rate=run.clear_fraction(index)
		_recheck=false
		_set_phase("hang" if hanging else ("pull" if latched else "cast"))
		return true
	return false

func _loosen() -> void:
	if not player.hooked:return
	_disconnect()
	player.velocity=player.velocity.limit_length(3.2)

func detach(sling:bool=false) -> void:
	if not player.hooked:
		_waiting_ray=0.
		return
	if sling and latched and run.enabled("hook_sling"):
		var aim:Vector3=-player.camera.global_basis.z
		var forward:=Vector3(aim.x,0.,aim.z).normalized()
		var up:=clampf(10.24+aim.y*2.7,7.8,12.85)
		_launch_air(forward*(20.4-absf(aim.y)*4.4)+Vector3.UP*up,.91)
		player.game.audio.cue("winch_sling")
	else:_disconnect()

func step_up() -> bool:
	if not player.hooked or not run.enabled("hook_step"):return false
	if not latched:
		_step_request=true
		return true
	var height:float=run.amount("hook_step")
	var push:Vector3=-_face
	# Первый такт прыжка уже получает смещение. Поправка на полшага
	# интегратора оставляет именно указанную в депо высоту.
	var up:=sqrt(2.*EARTH*height)-.5*EARTH/Engine.physics_ticks_per_second
	_launch_air(push*(2.76+.18*height)+Vector3.UP*up,sqrt(2.*height/EARTH)+.23)
	player.game.audio.cue("winch_step")
	return true

func _launch_air(power:Vector3,span:float) -> void:
	_disconnect()
	player.grace=0.
	player.step_buffer=0.
	_span=span
	_launch=power
	_start_air=true
	_save_air()

func _air(dt:float,move:Vector2) -> void:
	if _start_air:
		_start_air=false
		player.velocity=_launch
		_inertia=Vector3(_launch.x,0.,_launch.z)
	elif _span>0.:
		_span=maxf(.0,_span-dt)
		var steer:Vector3=player.global_basis*Vector3(move.x,0.,move.y)*3.1
		player.velocity.x=_inertia.x+steer.x
		player.velocity.z=_inertia.z+steer.z
	if braking:player.velocity.y=maxf(player.velocity.y,-DROP)

func _sightline(base:Vector3) -> float:
	# За глухой кромкой вертикальная подвеска закрыла бы игроку и крюк,
	# и скважину. Выбираем самое высокое положение с просветом до лапы.
	var target:Vector3=player.hook+normal*.047
	var eye:=base+_face*_standoff+Vector3.UP*1.619
	var ray:=PhysicsRayQueryParameters3D.create(target,eye,2)
	var space:PhysicsDirectSpaceState3D=player.get_world_3d().direct_space_state
	for k in 17:
		var step:=k*.14
		ray.to=eye-Vector3.UP*step
		if ray.to.y<1.78:break
		if space.intersect_ray(ray).is_empty():return .0 if k==0 else step+.11
	return .0

func _hang_target(walk:Vector2,dt:float) -> Vector3:
	var across:=_face.cross(Vector3.UP)
	if hanging:
		var move:Vector3=player.global_basis*Vector3(walk.x,0.,0.)
		_shift.x=clampf(_shift.x+across.dot(move)*dt*1.52,-.65,.65)
		_shift.y=clampf(_shift.y-walk.y*dt*1.09,-.42,.51)
		run.d.anchor.offset=_shift
	var base:Vector3=player.hook+Vector3.DOWN*HOLD+across*_shift.x+Vector3.UP*_shift.y
	# В узкой скважине видна сталь, но капсула вместе с рюкзаком может
	# упереться в её край. Фиксируем люльку перед ним по факту столкновения.
	if player.is_on_wall() and absf(player.position.y-base.y+_drop)<.39:
		var separation:Vector3=player.position-base
		var distance:=separation.dot(_face)
		if _standoff<3.35 and distance>_standoff+.041 and absf(separation.dot(across))<.79:
			_standoff=minf(3.35,distance+.43)
			if metal:_drop=_sightline(base)
			run.d.anchor.standoff=_standoff
			run.d.anchor.drop=_drop
	return base+_face*_standoff+Vector3.DOWN*_drop

func _pull(dt:float,walk:Vector2) -> void:
	player.tension+=dt
	_inspect-=dt
	if _inspect<=0. and (_recheck or (not metal and run.clear_fraction(index)!=_stored_rate)):
		_inspect=.08
		if not _support():
			_loosen()
			return
	if _step_request and step_up():return
	var suspend:bool=run.enabled("hook_suspend") and normal.y<.65 and player.hook.y>1.7
	var motor:float=run.amount("hook_speed")
	var aim:Vector3
	if suspend:
		aim=_hang_target(walk,dt)
	else:
		if hanging:
			hanging=false
			_set_phase("pull")
			player.tension=.0
		aim=player.hook+Vector3.UP*.57
		if normal.y<.61:aim-=_face*.72
	var gap:Vector3=aim-player.position
	var length:=gap.length()
	if suspend and (hanging or length<.1):
		if not hanging:
			hanging=true
			player.game.audio.cue("winch_lock")
			_set_phase("hang")
		player.velocity=gap.limit_length(.25)*10.4
		return
	if player.tension>maxf(2.65,_travelled/motor+1.94) or (not suspend and length<.39):
		_loosen()
		return
	if player.tension>.41 and player.get_real_velocity().length()<.09:_stall+=dt
	else:_stall=.0
	if _stall>.37:
		_loosen()
		return
	var drive:Vector3=gap.normalized()*minf(motor,length*(6.3 if suspend else 4.65))
	var rise:Vector3=player.hook-player.position
	if not suspend:
		if rise.y>1.3:drive.y=maxf(8.7,drive.y)
		if player.is_on_wall() and rise.y>-.6: drive.y=maxf(6.7,drive.y)
		drive=drive.limit_length(motor)
	elif length<1.6:
		drive=gap*minf(6.4,1./dt)
	var strength:=maxf(62.,motor*5.2)
	player.velocity=player.velocity.move_toward(drive,dt*strength)
	run.d.anchor.elapsed=player.tension
	_audio-=dt
	if _audio<=0.:
		_audio=.19*13.5/motor
		player.game.audio.cue("winch_rapid" if motor>22. else ("winch_fast" if motor>15. else "winch_drive"))

func advance(dt:float,walk:Vector2) -> void:
	if _paused:return
	if not _pending.is_empty() and _resume(dt):return
	if _waiting_ray>0.:
		_waiting_ray=maxf(0.,_waiting_ray-dt)
		attach(true)
		if _waiting_ray==0. and not player.hooked:return
	if not player.hooked:
		if _start_air or _span>0. or braking:_air(dt,walk)
		return
	if not latched:
		_cast=minf(_travel,_cast+dt)
		run.d.anchor.flight=_cast
		if _cast+.000001<_travel:return
		_contact()
		if not player.hooked:return
	_pull(dt,walk)

func after_motion(dt:float) -> void:
	if _paused:return
	if not player.hooked:
		if player.is_on_floor() and not _start_air:
			_span=0.
			braking=false
		if _pending.is_empty() and (braking or _span>.0 or run.d.has("anchor")):_save_air()
		return
	var ratio:=clampf(_cast/maxf(.001,_travel),.0,1.)
	player.cable.tick(player,player.hook,normal,ratio,metal,hanging,dt)

func observe(dt:float) -> void:
	if player.hooked or player.game.placement>=0 or run.d.riding>=0 or not run.enabled("winch"):return
	_scan-=dt
	if _scan>.0:return
	_scan=.10
	_far_probe={}
	if not player.probe.is_empty():return
	var distance:=reach()
	_prepare(distance)
	if distance>30.:_far_probe=player.look_ray(distance)
