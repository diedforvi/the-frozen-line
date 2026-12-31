extends RefCounted
## Разовая демонстрация смены у зимней оранжереи. Граница работы всегда
## одна и та же, в том числе после перехвата машины и продолжения партии.
const C = preload("res://core/catalog.gd")
const F = preload("res://fleet/layout.gd")
const Doorway = preload("res://core/doorway.gd")
const HOUSE := 52
const FIRST := HOUSE+1
const LAST := HOUSE+3
const GATE := C.STEP*.5+2.

var host

func _init(fleet):
	host = fleet

func restore():
	var d:Dictionary = host.run.d
	var trial:Dictionary = d.trial
	if trial.is_empty(): return
	# Никаких ссылок на 3D-узлы и копий машин в журнале. Повреждение
	# необязательной записи не должно делать технику недоступной.
	var valid := true
	for flag in ["announced","started","done"]:
		if not trial.get(flag,false) is bool: valid = false
	for key in ["kg","ready_at"]:
		var number = trial.get(key,.0)
		if typeof(number) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(number) or number < .0:
			valid = false
	if trial.get("started",false) == true and (not trial.get("kind") is int or trial.kind not in [F.BOREAL,F.VORTEX]):
		valid = false
	if trial.get("done",false) == true:
		for i in range(FIRST,LAST+1):
			if host.run.clear_fraction(i)<1.: valid = false
	if not valid: d.trial = {}

func active() -> bool:
	return host.pilot.shift.active() and host.run.d.shift.get("trial",false) == true

static func in_range(index:int) -> bool:
	return index >= FIRST and index <= LAST

static func _at_house(place:Vector3) -> bool:
	return absf(place.z+C.STEP*HOUSE) <= GATE

static func _on_route(place:Vector3) -> bool:
	return _at_house(place) or in_range(C.index_at(place.z))

func accepts(order:Dictionary) -> bool:
	var run = host.run
	var state:Dictionary = run.d.trial
	if not state.get("started",false) or state.get("done",false): return false
	if order.kind != state.kind or order.kind not in [F.BOREAL,F.VORTEX]: return false
	if order.direction != 1 or order.target != LAST or not in_range(order.step): return false
	var vehicle:Dictionary = run.vehicle(order.kind)
	if vehicle.is_empty() or not vehicle.active or order.kind == run.d.riding: return false
	if not _on_route(vehicle.pos): return false
	for index in range(FIRST,order.step):
		if run.clear_fraction(index)<1.: return false
	return true

func _candidate(resume:bool) -> Dictionary:
	var run = host.run
	var driver:int = run.d.riding
	var point:Vector3 = host.game.player.position
	var best := {}
	var distance := INF
	for kind in [F.BOREAL,F.VORTEX]:
		if driver >= 0 and driver != kind: continue
		var v:Dictionary = run.vehicle(kind)
		if v.is_empty() or not v.active: continue
		if driver < 0 and absf(v.get("drive",.0)) >= .001: continue
		var near := _at_house(point) and _at_house(v.pos)
		var meters := point.distance_to(v.pos)
		if not near and not (resume and _on_route(v.pos) and (_at_house(point) or meters <= 6.5)): continue
		if resume and kind!=run.d.trial.kind: meters += 100.
		if run.intake_space(v) < .001: meters += 1000.
		if meters < distance:
			best = v
			distance = meters
	return best

func status() -> Dictionary:
	var run = host.run
	var state:Dictionary = run.d.trial
	var on := active()
	var resume:bool = state.get("started",false)
	var info := {"visible":false,"ready":false,"active":on,"done":false,"kind":-1,
		"first":FIRST,"target":LAST,"step":LAST,"count":0,"kg":state.get("kg",.0),
		"distance":.0,"pos":Vector3.ZERO,"phase":"","hint":"","label":"Пробная смена"}
	for index in range(LAST,FIRST-1,-1):
		if run.clear_fraction(index) >= 1.: info.count += 1
		else: info.step = index
	if not on:
		if resume:
			var last:Dictionary = run.vehicle(state.kind)
			if not last.is_empty():
				info.kind = last.kind
				info.pos = last.pos
				info.distance = host.game.player.position.distance_to(last.pos)
		if state.get("done",false) or info.count == LAST-FIRST+1:
			info.done = true
			info.hint = "Участок № 054–056 свободен"
			return info
		if run.d.permits.get("shift",false) or host.pilot.shift.active():
			info.hint = "Заказы доступны во «Второй смене»"
			return info
	var v:Dictionary = run.vehicle(run.d.shift.kind) if on else _candidate(resume)
	if v.is_empty():
		info.hint = "Подведите «Борей» или «Вихрь» к № 053"
		return info
	info.kind = v.kind
	info.pos = v.pos
	info.distance = host.game.player.position.distance_to(v.pos)
	info.visible = true
	if on:
		info.label = "Остановить"
		info.phase = host.pilot.shift.phase
		if info.phase.is_empty(): info.phase = "В пути"
		info.hint = host.pilot.shift.hint
		if info.hint.is_empty(): info.hint = "Машина у № %03d"%(C.index_at(v.pos.z)+1)
		return info
	if run.intake_space(v)<.001:
		info.visible = state.get("announced",false)
		info.hint = "Дождитесь разгрузки кузова"
		return info
	info.ready = true
	if resume: info.label = "Продолжить"
	info.phase = "Пауза" if resume else "У оранжереи"
	info.hint = ("Выйти и отправить" if run.d.riding >= 0 else "Отправить")+" «"+F.NAMES[v.kind].capitalize()+"» до № 056"
	return info

func greet():
	var d:Dictionary = host.run.d
	if d.trial.get("announced",false) or d.trial.get("started",false): return
	if not _at_house(host.game.player.position) or not status().ready: return
	d.trial.announced = true
	host.run.notify("%s   Карта · пробная смена у оранжереи"%host.game.prefs.label("map"),"good")

# При выходе проверяем настоящую капсулу игрока с учётом льда, столбов и
# построенных станков. Для разворота освобождаем радиус вокруг гусениц.
func _exit_point(v:Dictionary) -> Vector3:
	var shape := CapsuleShape3D.new()
	shape.height = Doorway.HEIGHT
	shape.radius = Doorway.RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.margin = .025
	query.collision_mask = 3
	var space:PhysicsDirectSpaceState3D = host.game.player.get_world_3d().direct_space_state
	var width:float = F.BODY_SIZE[v.kind].x*.5+.74
	var rear:float = F.BODY_SIZE[v.kind].z*.5+.91
	var side := signf(v.pos.x)
	var turning := absf(angle_difference(v.rot,.0))>.0001
	for z in [1.32,rear,-rear]:
		for x in [side*width,-side*width,.0]:
			if x == .0 and z != rear: continue
			if absf(z) < rear and (turning or absf(v.pos.x)<6.9): continue
			var point:Vector3 = v.pos+Vector3(x,.08,z)
			if absf(point.x)<3.+C.thickness(C.index_at(point.z)) or absf(point.x)>11.25: continue
			query.transform = Transform3D(Basis.IDENTITY,point+Vector3.UP*Doorway.CENTER)
			if space.intersect_shape(query,1).is_empty(): return point
	return Vector3.INF

func start() -> bool:
	var run = host.run
	var info := status()
	if not info.ready:
		if not info.active: run.notify(info.hint,"warn")
		return false
	var v:Dictionary = run.vehicle(info.kind)
	var wait := clampf(run.d.trial.get("ready_at",.0)-run.d.elapsed,.0,1.1)
	if run.d.riding >= 0:
		var exit := _exit_point(v)
		if not exit.is_finite():
			run.notify("Нет места для выхода · подвиньте машину","warn")
			return false
		wait = maxf(wait,host.cooldown)
		host.dismount()
		var aim:Vector3 = v.pos+Vector3(0.,0.,-4.7)-exit
		host.game.player.warp(exit,atan2(-aim.x,-aim.z),-.08)
		host.game.player.update_cursor()
	host.guard_actions()
	host.game.player.guard_actions()
	run.d.trial = {"started":true,"announced":true,"kind":v.kind,"kg":info.kg,"done":false}
	host.pilot.shift.begin_trial(v,info.step,LAST,wait)
	run.notify("Пробная смена · № 054–056. Можно заняться оранжереей","good")
	return true

func stop() -> bool:
	if not active(): return false
	host.pilot.shift.stop()
	return true

func finish(v:Dictionary,reason:String):
	var run = host.run
	var state:Dictionary = run.d.trial
	if not state.get("started",false) or state.get("done",false): return
	var parked:String = "" if v.is_empty() else " · "+F.NAMES[v.kind].capitalize()+" у № %03d"%(C.index_at(v.pos.z)+1)
	if status().count == LAST-FIRST+1:
		state.done = true
		run.notify("Смена завершена"+parked+" · «Вахта на мосту» № 180 и 203","good")
		return
	state.ready_at = run.d.elapsed+run.d.shift.wait
	var detail := reason.trim_prefix("Вторая смена · ")
	if detail.is_empty(): detail = "пауза"
	run.notify("Пробная смена · "+detail+("" if "№" in detail else parked))
