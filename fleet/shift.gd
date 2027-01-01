extends RefCounted
## Вторая смена. Маршрут привязан к машине, а не к контроллеру водителя.
const S = preload("res://core/session.gd")
const C = preload("res://core/catalog.gd")
const F = preload("res://fleet/layout.gd")
const Corridor = preload("res://fleet/corridor.gd")
const Sound = preload("res://fleet/shift_sound.gd")
var host
var path := Corridor.new()
var planned := false
var phase := ""
var hint := ""
var _observed := {}
var _hold := .0
var _misses := 0
var _mark := .0
var _listening := false
var _passing := false
var _reserved := false
var _sound:Sound

func _init(fleet):
	host = fleet

func allowed() -> bool:
	var run = host.run
	return run.d.get("permits",{}).get("shift",false) and run.enabled("pilot_blade")

func active() -> bool:
	var order = host.run.d.get("shift",{})
	return order is Dictionary and order.has_all(["kind","target","step","speed","direction","wait","working_at","portal"]) and order.kind is int and order.kind >= F.LYNX and order.kind <= F.VORTEX

func assigned(kind:int) -> bool:
	return active() and host.run.d.shift.kind == kind

func restore():
	var run = host.run
	var duty = run.d.get("shift",{})
	# Остаточная тяга после потери назначения не должна мешать
	# повторному пуску с земли. Проверяем обе стороны сохранённой связи.
	var old_kind = run.d.trial.get("kind")
	if old_kind is int and old_kind in [F.BOREAL,F.VORTEX] and old_kind!=run.d.riding and not assigned(old_kind):
		var parked:Dictionary = run.vehicle(old_kind)
		if not parked.is_empty(): parked.drive = .0
	if duty is Dictionary and duty.is_empty(): return
	if active() and _valid(duty) and (not duty.get("trial",false) or host.pilot.trial.accepts(duty)): return
	if duty is Dictionary:
		var k = duty.get("kind")
		if k is int and k>=F.LYNX and k<=F.VORTEX and k!=run.d.riding:
			var v:Dictionary = run.vehicle(k)
			if not v.is_empty(): v.drive = .0
	run.d.shift = {}

func _valid(a:Dictionary) -> bool:
	if not a.get("trial",false) is bool: return false
	for key in ["target","step"]:
		if not a[key] is int or a[key]<0 or a[key]>=C.COUNT: return false
	for key in ["speed","wait","settle"]:
		var number = a.get(key,.0)
		if typeof(number) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(number) or absf(number)>80.: return false
	if a.direction not in [-1,1] or (a.target-a.step)*a.direction<0: return false
	if a.get("clearing") != true or not a.get("working_at") is Vector3 or not a.portal is bool: return false
	return a.working_at.is_finite()

func choices() -> Array[int]:
	var out:Array[int] = []
	var run = host.run
	for v in run.d.vehicles:
		if v.kind < F.LYNX or v.kind == run.d.riding or not v.active: continue
		if active() and run.d.shift.kind == v.kind: continue
		if absf(v.get("drive",.0)) < .001: out.append(v.kind)
	out.sort()
	return out

func start(kind:int,to:int) -> bool:
	var run = host.run
	if not allowed():
		run.notify("Для второй смены нужны допуск и автозахват","warn")
		return false
	if active():
		run.notify("Сначала завершите действующий заказ","warn")
		return false
	if to<0 or to>=C.COUNT or not kind in choices():
		run.notify("Выберите свободную тяжёлую машину","warn")
		return false
	var v:Dictionary = run.vehicle(kind)
	if run.intake_space(v) < .001:
		run.notify("Сначала разгрузите кузов","warn")
		return false
	var step := C.index_at(v.pos.z)
	var dirty := false
	for id in range(mini(step,to),maxi(step,to)+1):
		if run.clear_fraction(id)<1.:
			dirty = true
			break
	if not dirty:
		run.notify("Участок уже свободен")
		return false
	var direction := 1 if step < to else -1
	if step == to: direction = 1 if cos(v.rot) >= .0 else -1
	_begin(v,step,to,direction)
	run.notify("Вторая смена · %s до № %03d"%[C.VEHICLES[kind][0],to+1])
	return true

func begin_trial(v:Dictionary,step:int,to:int,wait:float):
	_begin(v,step,to,1)
	host.run.d.shift.trial = true
	host.run.d.shift.wait = wait

func _begin(v:Dictionary,step:int,to:int,direction:int):
	host.run.d.shift = {"kind":v.kind,"target":to,"step":step,"direction":direction,"clearing":true,
		"speed":.0,"wait":.0,"stage":"travel","working_at":Vector3.ZERO,"portal":false}
	v.drive = .002
	planned = false
	_hold = .0
	_passing = false
	_reserved = false
	_misses = 0
	_mark = .0
	_observed.clear()
	phase = "Назначено"
	hint = ""

func stop(reason:String = ""):
	var run = host.run
	if active():
		var v:Dictionary = run.vehicle(run.d.shift.kind)
		if not v.is_empty() and v.kind!=run.d.riding:
			v.drive = .0
			v.rot = .0 if cos(v.rot)>=.0 else PI
			if host.vehicles.has(v.kind): host.vehicles[v.kind].node.rotation.y = v.rot
		if run.d.shift.get("trial",false) == true:
			host.pilot.trial.finish(v,reason)
		elif not reason.is_empty(): run.notify(reason)
	# Снимок недовырезанного участка возвращается в общее хранилище
	# перед выгрузкой его физического поля. Видимые вагоны живут в route.
	for i in _observed:
		if host.route.remote.has(i): host.route.retire_worker(i)
	_observed.clear()
	planned = false
	_passing = false
	_reserved = false
	phase = ""
	hint = ""
	run.d.shift = {}

func status() -> Dictionary:
	var run = host.run
	var state := {"kind":-1,"target":-1,"step":-1,"current":-1,"cargo":.0,"capacity":.0,
		"phase":phase,"hint":hint,"remaining":.0,"speed":.0,"clearing":false}
	if not active(): return state
	var a:Dictionary = run.d.shift
	var v:Dictionary = run.vehicle(a.kind)
	if v.is_empty(): return state
	var cargo := S.weight(v.stock)
	return {"kind":v.kind,"target":a.target,"step":a.step,"current":C.index_at(v.pos.z),"cargo":cargo,
		"capacity":cargo+run.room(v),"phase":phase,"hint":hint,"remaining":absf(v.pos.z+C.STEP*a.target),
		"speed":a.speed,"clearing":true}

func invalidate():
	planned = false

# Сначала идёт такт водителя. При сближении машина смены пропускает
# его, а штурман один раз перестраивает путь вокруг занятого места.
# В следующем такте запрос продлевается только на время разъезда.
func reserve(v:Dictionary,goal:float,top:float) -> bool:
	if not active(): return false
	var run = host.run
	var worker:Dictionary = run.vehicle(run.d.shift.kind)
	if worker.is_empty() or signf(worker.pos.x) != signf(v.pos.x): return false
	var distance:float = v.pos.z-goal
	var gap:float = (v.pos.z-worker.pos.z)*signf(distance)
	var speed:float = top*run.amount("pilot_cruise")
	var radius := maxf(34.,14.+.7*speed+speed*speed/(2.*run.amount("pilot_brake")))
	if distance==.0 or gap< -7.5 or gap>minf(radius,absf(distance)+7.): return false
	_reserved = true
	return not _passing

func _update_position(v:Dictionary):
	if host.vehicles.has(v.kind):
		var car = host.vehicles[v.kind]
		car.node.position = v.pos
		car.node.rotation.y = v.rot

func _yield_to_player(v:Dictionary,next:Vector3,dt:float,turn:bool) -> bool:
	var run = host.run
	var pos:Vector3 = host.game.player.position
	var size:Vector3 = F.BODY_SIZE[v.kind]*.5
	var clearance := Vector3(.43,.0,.43)
	var rider:int = run.d.riding
	if rider >= 0:
		clearance = F.footprint(run.vehicle(rider))*.5 + Vector3(.052,.0,.052)
	elif pos.y>2.*size.y+.18:
		return false
	if turn:
		var r := Vector2(size.x,size.z).length()
		size.x = r
		size.z = r
	var relative:Vector3 = (v.pos+next)*.5-pos
	var ext:Vector3 = size+clearance+(next-v.pos).abs()*.5
	if absf(relative.x)>=ext.x or absf(relative.z)>=ext.z:
		_hold = .0
		return false
	# Не тянем игрока кузовом и не толкаем встречную машину.
	if not turn and next.distance_squared_to(pos)>v.pos.distance_squared_to(pos)+.003:
		_hold = .0
		return false
	_hold += dt
	run.d.shift.speed = .0
	v.drive = .002
	hint = "Освободите место перед машиной"
	phase = "Уступает дорогу"
	planned = false
	if _hold > 4.: stop("Вторая смена · освободите место перед машиной")
	return true

func tick(dt:float):
	var run = host.run
	if not active():
		if run.d.get("shift",{}) != {}: restore()
		return
	var a:Dictionary = run.d.shift
	var demo:bool = a.get("trial",false) == true
	if not _valid(a) or not (host.pilot.trial.accepts(a) if demo else allowed()):
		stop("Вторая смена · заказ снят")
		return
	var v:Dictionary = run.vehicle(a.kind)
	if v.is_empty() or not v.active or v.kind == run.d.riding:
		stop("Вторая смена · машина занята")
		return
	if host.vehicles.has(a.kind) and not host.game.audio.disabled:
		if not _sound:
			_sound = Sound.new()
			host.add_child(_sound)
		elif not _sound.is_processing(): _sound.set_process(true)
	if not _listening:
		host.logic.layout_changed.connect(invalidate)
		_listening = true
	if S.Chapter.waiting(run.d,a.step) and (a.direction>0 or a.step==a.target):
		a.speed=.0
		v.drive=.0
		phase="Проверка линии"
		hint=S.Chapter.objective(run.d)
		planned=false
		_misses=0
		return
	if run.intake_space(v)<.001 and run.clear_fraction(a.step)<1.:
		stop("Вторая смена · кузов полон у № %03d"%(C.index_at(v.pos.z)+1))
		return
	hint = ""
	a.wait = maxf(.0,a.wait-dt)
	_passing = _reserved
	_reserved = false
	if _passing:
		a.speed = .0
		v.drive = .002
		phase = "Уступает дорогу"
		hint = "Пропускает водителя"
		planned = false
		return
	var orientation := .0 if a.direction > 0 else PI
	if absf(angle_difference(v.rot,orientation))>.0001:
		if _yield_to_player(v,v.pos,dt,true): return
		a.stage = "turn"
		phase = "Разворот"
		v.rot = rotate_toward(v.rot,orientation,dt*2.37)
		_update_position(v)
		return
	if a.get("settle",.0) > .0:
		a.settle -= dt
		phase = "Расчистка"
		return
	var job:Vector3 = host.pilot.assignment(v,a,true)
	var work := int(job.x)
	if work >= 0:
		_observed[work] = true
		hint = "Участок № %03d"%(work+1)
	if not planned or absf(job.y-path.destination)>.005:
		path.build(run,v,job.y)
		planned = true
	var old:Vector3 = v.pos
	var top:float = C.VEHICLES[v.kind][3]*run.value("speed")
	# Проекционист отдаёт синхронизатор. Ограничители высшей передачи
	# и правила встречи с водителем остаются у обычного «Проводника».
	var sync_rate:=1.4 if not demo and run.d.discoveries.has(461) else 1.
	var next := path.advance(run,v,a.direction,dt,top,a.speed,sync_rate)
	if _yield_to_player(v,next,dt,false): return
	v.pos = next
	a.stage = "travel"
	a.speed = path.velocity
	v.drive = maxf(.002,absf(a.speed)/top)
	phase = path.phase
	_update_position(v)
	_mark += old.distance_to(next)
	if _mark > .34 and host.vehicles.has(v.kind):
		host.route.land.stamp(next,v.rot,true,_mark)
		_mark = .0
	if run.enabled("pilot_snow"):
		_observed[C.index_at(v.pos.z)] = true
		host.pilot.snow(v,old,dt,true)
	if not path.arrived: return
	if path.blocked:
		stop("Вторая смена · нет проезда у № %03d"%(C.index_at(next.z)+1))
		return
	if work < 0:
		stop("Вторая смена · участок до № %03d свободен"%(a.target+1))
		return
	phase = "Расчистка"
	a.stage = "cut"
	if a.wait > .0 or run.clear_fraction(work) >= 1. or run.intake_space(v)<.001: return
	var amount:float = host.work(v,work,run.enabled("pilot_roof"),true,job.z,true)
	if demo: run.d.trial.kg += amount
	elif amount>.0:a.wait/=sync_rate
	if _sound and amount>.0: _sound.contact(v.kind,a.working_at,run.ice_kind(work),amount)
	a.settle = minf(.209,a.wait*.43)
	_misses = 0 if amount>.0 else _misses+1
	if _misses >= 3: stop("Вторая смена · нет захвата у № %03d"%(work+1))
