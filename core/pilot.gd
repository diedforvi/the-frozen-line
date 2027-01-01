extends RefCounted
## «Проводник». Автомат ведёт находящуюся под игроком машину по обычному
## маршруту экипажа. Поезд остаётся на месте, предметы и лёд живут в мире.
const Ch=preload("res://core/chapter.gd")
const C = preload("res://core/catalog.gd")
const F = preload("res://fleet/layout.gd")
const Corridor = preload("res://fleet/corridor.gd")
const Kit = preload("res://fleet/conductor.gd")
const Shift = preload("res://fleet/shift.gd")
const Trial = preload("res://core/trial.gd")
const PITCH := [0,0,0,10,6,4]
const PLOW_STEP := 4.35

var host
var shift:Shift
var trial:Trial
var _phase := ""
var _hint := ""
var _path := Corridor.new()
var _planned := false
var _work := -1
var _cut_z := .0
var _ready := false
var _failures := 0
var _snow_delay := .0
var gaze := Vector2.ZERO
var _follow := false

func _init(fleet):
	host = fleet
	shift = Shift.new(fleet)
	trial = Trial.new(fleet)

func preflight():
	# Панель кабины создаётся немного раньше посадки и считывает задания.
	# При несовместимом сохранении не оставляем «занятую» без заказа машину.
	trial.restore()
	shift.restore()
	var run = host.run
	if not active() or not _valid(run.vehicle(run.d.riding)): run.d.pilot = {}

func shift_start(kind:int,target:int) -> bool:
	host.guard_actions()
	return shift.start(kind,target)

func shift_stop(reason:String=""):
	shift.stop(reason)

func shift_active() -> bool:
	return shift.active()

func shift_status() -> Dictionary:
	return shift.status()

func shift_choices() -> Array[int]:
	return shift.choices()

func shift_tick(dt:float):
	shift.tick(dt)
	trial.greet()

func trial_status() -> Dictionary:
	return trial.status()

func trial_start() -> bool:
	return trial.start()

func trial_stop() -> bool:
	return trial.stop()

func active() -> bool:
	var d:Dictionary = host.run.d
	return d.riding >= 0 and d.pilot is Dictionary and d.pilot.get("kind", -1) == d.riding and d.pilot.has_all(["target","clearing","step","direction"])

func start(index:int, clear_path:bool = false) -> bool:
	var run = host.run
	if not run.enabled("pilot"):
		run.notify("Откройте проект «Проводник»", "warn")
		return false
	var d:Dictionary = run.d
	if index < 0 or index >= C.COUNT: return false
	var v:Dictionary = run.vehicle(d.riding)
	if d.riding < 0 or v.is_empty() or not host.vehicles.has(d.riding):
		run.notify("Выберите маршрут из кабины", "warn")
		return false
	if clear_path:
		if d.riding < F.LYNX:
			run.notify("Для расчистки нужна тяжёлая машина", "warn")
			return false
		if not run.enabled("pilot_blade"):
			run.notify("Включите автоматический захват", "warn")
			return false
		if run.intake_space(v) < .001:
			run.notify("Перед расчисткой разгрузите кузов", "warn")
			return false
	var direction := 1 if v.pos.z > -C.STEP * index else -1
	if C.index_at(v.pos.z) == index: direction = heading(v)
	var driver = host.game.player
	_follow = clear_path and host.game.prefs.opts.motion and absf(angle_difference(v.rot,driver.yaw)) < .18 and absf(driver.pitch) < .24
	d.pilot = {"target":index, "kind":v.kind, "clearing":clear_path,
		"step":C.index_at(v.pos.z), "direction":direction, "stage":"travel",
		"speed":host.speed, "wait":host.cooldown,"follow":_follow,"gaze":gaze}
	host.request_work = false
	host.request_roof = false
	host.guard_actions()
	_planned = false
	_failures = 0
	_phase = "На расчистку" if clear_path else "В пути"
	_hint = ""
	run.notify("Проводник   ·   %s № %03d" % ["Расчистка до" if clear_path else "Маршрут до", index+1])
	return true

func stop(reason:String = "") -> void:
	var on := active()
	if host.game.ui.page != "": host.guard_actions()
	if on:
		var v:Dictionary = host.run.vehicle(host.run.d.riding)
		if not v.is_empty(): _rotate(v,.0 if heading(v) > 0 else PI)
	host.run.d.pilot = {}
	_planned = false
	_ready = false
	_work = -1
	_follow = false
	_phase = ""
	_hint = ""
	if on and not reason.is_empty(): host.run.notify(reason)

func status() -> Dictionary:
	var d:Dictionary = host.run.d
	var on := active()
	var index:int = d.pilot.target if on else -1
	var remaining := absf(host.game.player.position.z + C.STEP * index) if on else .0
	return {"target":index, "remaining":remaining, "phase":_phase,
		"clearing":on and d.pilot.clearing, "speed":host.speed,
		"hint":_hint, "step":d.pilot.step if on else -1}

func toggle_lamp() -> bool:
	var run = host.run
	if run.d.riding < 0 or not run.enabled("pilot_lamp") or not run.enabled("pilot"): return false
	run.d.pilot_light = not run.d.pilot_light
	host.game.audio.cue("switch")
	run.notify("Прожектор включён" if run.d.pilot_light else "Прожектор выключен")
	return true

func scan() -> Dictionary:
	var run = host.run
	if run.d.riding < 0 or not run.enabled("pilot_scan") or not run.enabled("pilot"): return {}
	var v:Dictionary = run.vehicle(run.d.riding)
	if v.is_empty(): return {}
	var i := -1 if v.pos.z > 10. and run.d.quarry.active else C.index_at(v.pos.z)
	var clearing:bool = active() and run.d.pilot.clearing
	if clearing:
		i = run.d.pilot.step
		if absf(v.pos.z + C.STEP*i) > 22.: return {}
	if run.clear_fraction(i) >= 1.: return {}
	var route = host.route
	if i >= 0 and not route.detailed.has(i): return {}
	var ice = route.monolith if i == -1 else route.fields.get(i)
	if not ice or ice.is_clear(): return {}
	var point:Vector3 = ice.next_target()
	var probe:Dictionary = host.game.player.probe
	if not clearing and valid_contact(probe, v, i): point = probe.position
	return {"index":i, "point":point, "left":ice.remaining_kg()}

static func valid_contact(probe:Dictionary, v:Dictionary, index:int) -> bool:
	return not probe.is_empty() and is_instance_valid(probe.collider) \
		and probe.collider.get_meta("ice_id",-2) == index and probe.position.distance_to(v.pos) < 14.

static func heading(v:Dictionary) -> int:
	return 1 if cos(v.rot) >= 0 else -1

func restore(v:Dictionary):
	_planned = false
	_follow = false
	gaze = Vector2.ZERO
	_ready = false
	_work = -1
	_failures = 0
	if not _valid(v):
		host.run.d.pilot = {}
		v.rot = .0 if heading(v) > 0 else PI
		return
	var a:Dictionary = host.run.d.pilot
	_follow = a.get("follow",false) == true and a.clearing and host.game.prefs.opts.motion
	var saved = a.get("gaze")
	if _follow and saved is Vector2 and saved.is_finite(): gaze = saved.limit_length(1.)
	var top:float = C.VEHICLES[v.kind][3]*host.run.value("speed")*host.run.amount("pilot_cruise")
	host.speed = clampf(a.speed, -top, top)
	host.cooldown = clampf(a.wait, .0, 1.1)
	var aim = a.get("working_at",Vector3.ZERO)
	if host.cooldown > .0 and aim is Vector3 and aim.is_finite() and aim.distance_to(v.pos) < 20.:
		host.target = aim
		if a.get("portal",false) and run_enabled("pilot_roof"):
			host.vehicles[v.kind].model.portal(span(a.step))
	_phase = "На расчистку" if a.clearing else "В пути"

func _valid(v:Dictionary) -> bool:
	var run = host.run
	if v.is_empty() or not active() or not run.enabled("pilot"): return false
	var a:Dictionary = run.d.pilot
	for name in ["step","target"]:
		if not a[name] is int or a[name] < 0 or a[name] >= C.COUNT: return false
	if a.direction not in [-1,1] or (a.target-a.step)*a.direction < 0: return false
	if not a.clearing is bool: return false
	if a.clearing and (v.kind < F.LYNX or not run.enabled("pilot_blade")): return false
	for name in ["speed","wait","settle"]:
		if name=="settle" and not a.has("settle"): continue
		if typeof(a.get(name)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(a[name]): return false
	return true

func _rotate(v:Dictionary,angle:float):
	var delta := angle_difference(v.rot,angle)
	v.rot = angle
	if is_zero_approx(delta): return
	host.vehicles[v.kind].node.rotation.y = v.rot
	var player = host.game.player
	player.yaw = wrapf(player.yaw+delta,-PI,PI)

func _finish(v:Dictionary, line:String, warn:bool = false):
	host.speed = .0
	v.drive = .0
	stop()
	host.run.notify(line,"warn" if warn else "good")
	host.game.audio.cue("switch")

func _at_sign(v:Dictionary):
	_finish(v,"Проводник   ·   Остановился у ограждения № 500",true)

func watch(v:Dictionary,dt:float):
	var driver = host.game.player
	if not driver.look.is_zero_approx():
		# Не дёргаем камеру обратно при движении мышью. Текущий угол вместе
		# с поправкой передаётся игроку до следующей поездки.
		driver.yaw = wrapf(driver.yaw+gaze.x,-PI,PI)
		driver.pitch = clampf(driver.pitch+gaze.y,-1.54,1.54)
		_follow = false
		gaze = Vector2.ZERO
	if not host.game.prefs.opts.motion:
		_follow = false
		gaze = Vector2.ZERO
	var desired := Vector2.ZERO
	if _follow and _work >= 0:
		var near := 1.-smoothstep(10.,23.,absf(v.pos.z+C.STEP*_work))
		var direction := signf(v.pos.x)*heading(v)
		desired = Vector2(.88*direction,.146 if host.run.enabled("pilot_roof") else -.018)*near
	gaze = gaze.move_toward(gaze.lerp(desired,1.-exp(-dt*3.47)),dt*1.263)
	if gaze.length_squared() < .0000001: gaze = Vector2.ZERO
	if active():
		host.run.d.pilot.follow = _follow
		host.run.d.pilot.gaze = gaze

## Задание (вагон с полем, место остановки машины, плоскость резания).
## Раму выдвигаем вперёд по ходу движения, чтобы её было видно водителю.
func assignment(v:Dictionary,a:Dictionary,away:=false) -> Vector3:
	var run = host.run
	var end := Vector3(-1,-C.STEP*float(a.target),.0)
	if not a.clearing: return end
	# На обратном рейсе оставляем охраняемый участок бригаде. В зачёт
	# освобождённых вагонов он попадёт только после фактического среза.
	while run.clear_fraction(a.step) >= 1. or (a.direction<0 and a.target!=a.step and Ch.waiting(run.d,a.step)):
		if a.step == a.target: return end
		a.step += a.direction
	if Ch.waiting(run.d,a.step):return Vector3(a.step,-C.STEP*a.step,-C.STEP*a.step)
	# Обработанная крыша или бок могут изменить ближайший участок в том
	# же вагоне. Берём следующую точку только из уже загруженного поля.
	var center := -C.STEP*float(a.step)
	if absf(v.pos.z-center) > 19.5: return Vector3(a.step,center,center)
	if not away and not host.route.detailed.has(a.step): return Vector3(a.step,center,center)
	var ice = host.route.field_for_worker(a.step) if away else host.route.fields[a.step]
	var point:Vector3 = ice.next_target()
	# Ширину остановки определяем по фактическому захвату. Иначе на
	# огромном наддуве фреза у края всё равно сделает три остановки.
	var parts:int = PITCH[v.kind]
	if regulated(v,a.step) and run.enabled("pilot_roof"):
		parts = [0,0,0,6,3,2][v.kind]
		if v.kind == F.VORTEX and run.d.mods.has("cutter") and ice.progress()<.5:
			parts = 1
	var width:float = C.STEP/parts
	var band := clampi(floori((point.z-center+10.)/width),0,parts-1)
	var cut := center-10.+(band+.5)*width
	var park := clampf(cut+float(a.direction)*3.87,center-7.92,center+7.92)
	return Vector3(a.step,park,cut)

func regulated(v:Dictionary,i:int) -> bool:
	return i>=0 and host.run.d.get("permits",{}).get("governor",false) and C.thickness(i)>=1.60 and host.logic.heat.boost(v,true)>1.

func steer(v:Dictionary,dt:float,top:float) -> Vector3:
	var run = host.run
	var d:Dictionary = run.d
	_ready = false
	_hint = ""
	if not _valid(v):
		_finish(v,"Проводник отключён",true)
		return v.pos
	var a:Dictionary = d.pilot
	if a.clearing and run.intake_space(v) < .001:
		_finish(v,"Кузов полон · разгрузите лёд",true)
		return v.pos
	var orientation := .0 if a.direction > 0 else PI
	var turn := angle_difference(v.rot,orientation)
	if absf(turn) > .0001:
		if absf(host.speed) > .0:
			_phase = "Торможение"
			return host.manual_motion(v,Vector2.ZERO,dt,top)
		a.stage = "turn"
		_phase = "Разворот"
		_rotate(v,rotate_toward(v.rot,orientation,dt*2.37))
		return v.pos
	if a.get("settle",.0) > .0:
		a.settle -= dt
		_phase = "Расчистка"
		return v.pos
	var job := assignment(v,a)
	if a.clearing and Ch.waiting(d,a.step):
		# Маршрут остаётся на пульте. Возобновляем с текущей позиции.
		_phase="Проверка линии"
		_hint=Ch.objective(d)
		_work=-1
		_planned=false
		_failures=0
		host.speed=.0
		a.speed=.0
		return v.pos
	_work = int(job.x)
	_cut_z = job.z
	var goal := job.y
	if shift.reserve(v,goal,top): _planned = false
	if not _planned or absf(goal-_path.destination) > .005:
		_path.build(run,v,goal)
		_planned = true
	var pos := _path.advance(run,v,a.direction,dt,top,host.speed)
	host.speed = _path.velocity
	a.stage = "travel"
	_phase = _path.phase
	if _work >= 0: _hint = "Участок № %03d" % (_work+1)
	if _path.blocked: _hint = "Впереди нет проезда"
	if _path.arrived:
		if _path.blocked:
			_finish(v,"Проезд у № %03d закрыт · освободите путь" % (C.index_at(pos.z)+1),true)
		elif _work >= 0:
			_ready = true
			a.stage = "cut"
			_phase = "Расчистка"
		else:
			_finish(v,"Проводник · прибыли к № %03d" % (a.target+1))
	return pos

func after_move(v:Dictionary):
	if not active(): return
	var run = host.run
	if _ready and _work >= 0 and host.cooldown <= .0 and run.clear_fraction(_work) < 1.:
		if run.intake_space(v) < .001:
			_finish(v,"Кузов полон · разгрузите лёд",true)
			return
		var amount:float = host.work(v,_work,run.enabled("pilot_roof"),true,_cut_z)
		if Ch.waiting(run.d,_work):
			_ready=false
			_planned=false
			_failures=0
			return
		run.d.pilot.settle = minf(.209,host.cooldown*.43)
		_failures = 0 if amount > .0 else _failures+1
		if _failures >= 3:
			_finish(v,"Нет захвата у № %03d · проверьте насадку" % (_work+1),true)
			return
	if not active(): return
	run.d.pilot.speed = host.speed
	run.d.pilot.wait = host.cooldown
	run.d.pilot.working_at = host.target if host.cooldown > .0 else Vector3.ZERO
	run.d.pilot.portal = host.cooldown > .0 and run.enabled("pilot_roof")

func run_enabled(key:String) -> bool:
	return host.run.enabled("pilot") and host.run.enabled(key)

func span(i:int) -> Vector2:
	var depth := 3. if i < 0 else C.thickness(i)
	return Vector2(1.82+depth*1.21,4.35+depth*1.15)

func portal(i:int,shape:Vector3) -> Vector3:
	if not run_enabled("pilot_roof"): return shape
	var depth := 3. if i < 0 else C.thickness(i)
	# Проекция портала учитывает обе кромки, а продольный захват и высота
	# по-прежнему зависят от головки. У «Вихря» остаётся самый большой срез.
	return Vector3(maxf(shape.x*1.23,2.74+1.93*depth),shape.y*1.24+.52,shape.z*1.22)

func snow(v:Dictionary,old:Vector3,dt:float,away:=false):
	if not away: _snow_delay = maxf(.0,_snow_delay-dt)
	var run = host.run
	if v.kind < F.LYNX or not run.enabled("pilot_snow") or not run.enabled("pilot"): return
	var forward:float = v.pos.z-old.z
	var distance := absf(forward)
	if distance < .00001: return
	var next:float = clampf(v.get("plow_next",.43),.0,PLOW_STEP)
	# Несколько сколов возможны при низкой частоте кадров. Интервал
	# зависит от пройденных метров и сохраняется при перезагрузке.
	while next <= distance:
		var z:float = old.z+signf(forward)*next+heading(v)*(F.EYE[v.kind].z-Kit.SHIELD)
		var i := C.index_at(z)
		next += PLOW_STEP
		var demo:bool = away and run.d.shift.get("trial",false)
		if demo and not Trial.in_range(i): continue
		if absf(z+C.STEP*i) > 10. or run.clear_fraction(i) >= 1. or run.intake_space(v) < .001: continue
		var reach := 1.58+C.thickness(i)*.97
		var p := Vector3(signf(v.pos.x)*reach,.34,z)
		var shape := Vector3(reach-.49,.75+.095*(v.kind-F.LYNX),3.29)
		var amount:float = host.extract(v,i,p,shape,1.,true,not away and _snow_delay<=.0)
		if demo: run.d.trial.kg += amount
		if not away and amount > .0 and _snow_delay <= .0: _snow_delay = .18
	v.plow_next = next-distance

func visual(model,v:Dictionary,here:bool,dt:float):
	var run = host.run
	if not run.enabled("pilot"):
		if model.guide: model.sync_pilot(dt,0,-1,.0,Vector3.ZERO,.0)
		return
	var mask := Kit.CONTROL
	var index := -1
	var aim := Vector3.ZERO
	var duty := shift.assigned(v.kind)
	if run.enabled("pilot_cruise"): mask |= Kit.CRUISE
	if run.enabled("pilot_scan"): mask |= Kit.SCAN
	if run.enabled("pilot_lamp"):
		mask |= Kit.LAMP
		if here and run.d.pilot_light:
			mask |= Kit.LIGHT
			var player = host.game.player
			var camera:Camera3D = player.camera
			aim = camera.global_position-camera.global_basis.z*21.
			if not player.probe.is_empty(): aim = player.probe.position
	if here:
		mask |= Kit.SEATED
		if active():
			mask |= Kit.AUTO
			index = run.d.pilot.target
			if run.d.pilot.clearing: mask |= Kit.CUT
	elif duty:
		mask |= Kit.SEATED|Kit.AUTO|Kit.CUT
		index = run.d.shift.target
		if (mask & Kit.LAMP) and host.route.air.daylight < .64:
			mask |= Kit.LIGHT
			aim = v.pos+Vector3(.0,.0,-heading(v)*16.)
			if run.d.shift.wait>.0: aim = run.d.shift.working_at
	var edge := .0
	if v.kind >= F.LYNX and run.enabled("pilot_snow"):
		mask |= Kit.SNOW
		edge = 1.58+C.thickness(C.index_at(v.pos.z))*.97
	var speed:float = host.speed if here else (run.d.shift.speed if duty else .0)
	model.sync_pilot(dt,mask,index,speed,aim,edge)
