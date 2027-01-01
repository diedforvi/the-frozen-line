extends SceneTree
## Проверка проходов всех типов шасси. Движение по тем же траекториям,
## что и в кабине, без рендера. Целые оболочки проверяются по треугольникам.
const S = preload("res://core/session.gd")
const C = preload("res://core/catalog.gd")
const F = preload("res://fleet/layout.gd")
const Corridor = preload("res://fleet/corridor.gd")
const Machine = preload("res://works/machine.gd")
const Ice = preload("res://ice/ice.gd")
var checks := 0
var failed := 0
var max_dx := .0
var min_gap := INF
var reached := 0
var blocked := 0
var times := PackedFloat64Array()
var rng := RandomNumberGenerator.new()

func _ok(flag:bool,label:String):
	checks += 1
	if not flag:
		failed += 1
		if failed<18: printerr("Ошибка | ",label)

func _world():
	for kind in 6:
		for side:float in [-1,1]:
			for dir:int in [1,-1]:
				var run := S.new()
				var z := .0 if dir==1 else -9980.
				var v := S.device(kind,Vector3(side*7.7,.0,z),kind)
				var path := Corridor.new()
				var t := Time.get_ticks_usec()
				path.build(run,v,-9980.-z)
				times.append((Time.get_ticks_usec()-t)*.001)
				var label := "%d %d %d"%[kind,side,dir]
				_ok(not path.blocked and absf(path.position_at(path.end).z+9980.+z)<.001,"полная длина "+label)
				var size:Vector3 = F.BODY_SIZE[kind]
				var free := INF
				var total := 0
				for s in ceili(path.end):
					var p := path.position_at(s)
					var id := C.index_at(p.z)
					var x := absf(p.x)
					var at := p.z+id*C.STEP
					free = minf(free,x-size.x*.5-1.62-1.66*C.thickness(id))
					if side>.0 and absf(at-C.LAMP_Z)<size.z*.5+C.LAMP_BASE and (id%2==0 or C.zone(id) in [0,4,6]):
						free = minf(free,C.lamp_x(id)-x-C.LAMP_BASE-size.x*.5)
					if C.zone(id)==3: free = minf(free,11.36-x-size.x*.5)
					if signf(p.x)==side: total+=1
				_ok(free>=-.01 and total==ceili(path.end),"габариты "+label+" %.3f"%free)
	times.sort()
	print("24 маршрута   расчёт %.3f мс медиана   %.3f мс максимум"%[times[12],times[-1]])

func _field():
	var run := S.new()
	var half:Vector3 = F.BODY_SIZE[F.VORTEX]*.5
	var patches := 0
	for index in C.COUNT:
		if C.thickness(index)<2.95: continue
		var ice = Ice.new()
		ice.position.z = -C.STEP*index
		ice.setup_robot(index,C.sort_id(index),C.thickness(index),{})
		for side:float in [-1,1]:
			var start := Vector3(side*7.95,.0,ice.position.z+16.)
			var v := S.device(F.VORTEX,start,F.VORTEX)
			var path := Corridor.new()
			path.build(run,v,ice.position.z-16.)
			var conflict := false
			for s in ceili(path.end):
				var p := path.position_at(s)
				var box := AABB(p+Vector3(-half.x,.0,-half.z-.5),2.*half+Vector3.BACK)
				if ice.intersects_box(box):
					conflict = true
					break
			_ok(not conflict and not path.blocked,"лёд № %03d, борт %d"%[index+1,side])
		ice.free()
		patches += 1
	print("Оболочки от 2,95 м   ",patches)

func _layout(sample:int):
	var run := S.new()
	var side := 1. if sample%2 else -1.
	var dir := 1 if sample%4<2 else -1
	var kind := sample%6
	var hz := 60. if (sample/2)%2 else 30.
	run.d.levels.speed = 2
	run.d.research.pilot_track = 2
	run.d.research.pilot_cruise = 2
	run.d.research.pilot_brake = sample%3
	var sz:Vector3 = F.BODY_SIZE[kind]
	var v := S.device(kind,Vector3(side*7.95,.0,.0 if dir==1 else -187.),kind)
	var obstacles := []
	for i in 12:
		var x := rng.randf_range(5.55,10.64)
		var z := -12.-i*13.9+rng.randf_range(-4.92,4.92)
		var k := rng.randi_range(0,1)
		var building:Dictionary = run.new_device(k,Vector3(side*x,.0,z))
		obstacles.append([building.pos,Machine.BOUNDS[k]])
	if sample%5==1:
		var first:Dictionary = run.d.stations[3]
		var second:Dictionary = run.d.stations[5]
		var line:Dictionary = run.new_device(2,first.pos.lerp(second.pos,.5))
		line.from = first.id
		line.to = second.id
		for i in 80:
			obstacles.append([first.pos.lerp(second.pos,i/80.),Vector3(.951,.945,.95)])
	var path := Corridor.new()
	path.build(run,v,-187.-v.pos.z)
	var speed := .0
	var cap:float = C.VEHICLES[kind][3]*run.value("speed")
	var side_top := .0
	var safety := INF
	for tick in 2800:
		var pos := path.advance(run,v,dir,1./hz,cap,speed)
		side_top = maxf(side_top,absf(pos.x-v.pos.x)*hz)
		v.pos = pos
		speed = path.velocity
		for o in obstacles:
			if absf(o[0].z-pos.z) > 5.: continue
			var gap:Vector3 = (o[0]-pos).abs()-.5*(o[1]+sz)
			safety = minf(safety,maxf(gap.x,gap.z))
		if path.arrived: break
	_ok(path.arrived and absf(speed)<.001,"остановка "+str(sample))
	_ok(safety>=-.02,"зазор %d %.3f"%( [sample,safety] ))
	_ok(side_top<5.53,"боковой ход %d %.3f"%[sample,side_top])
	min_gap = minf(min_gap,safety)
	max_dx = maxf(max_dx,side_top)
	if path.blocked: blocked += 1
	else: reached += 1

func _initialize():
	if DisplayServer.get_name() != "headless":
		root.unfocusable = true
		root.mouse_passthrough = true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	rng.seed = 682342
	_world()
	if not OS.get_cmdline_user_args().has("--quick"): _field()
	for i in 144: _layout(i)
	print("144 схемы с постройками   дошли %d   остановились %d   боковой ход %.3f м/с   зазор %.3f м"%[reached,blocked,max_dx,min_gap])
	print("КОРИДОРЫ   ",checks-failed,"/",checks)
	quit(1 if failed>0 else 0)
