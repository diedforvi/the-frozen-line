extends RefCounted
## Проезд вдоль одного борта. По высоте снега путь разбивается на полосы
## у торцов построек. В каждой полосе ищем доступные интервалы поперёк пути
## с учётом размеров машины. Поиск хранит оба варианта объезда до точки
## слияния, поэтому проход между двумя котлами не сводится к выбору одного.
const F = preload("res://fleet/layout.gd")
const C = preload("res://core/catalog.gd")
const Machine = preload("res://works/machine.gd")
const CLEAR := .075
const LATERAL := 5.5
const LANE := 7.79
const EDGE := 11.38
const EPS := .002

class Strip:
	var from:Strip
	var low:float
	var high:float
	var x:float
	var s:float
	var cost:float
	func _init(a:float, b:float, at:float):
		low = a
		high = b
		s = at
		x = clampf(LANE, a, b)

# Точки в плоскости снега (мировые X, Z), путь в метрах от первого узла.
var points := PackedVector2Array()
var lengths := PackedFloat64Array()
var limits := PackedFloat64Array()
var braking := PackedFloat64Array()
var end := .0
var blocked := false
var axis := 1
var destination := .0
var side := 1.
var cursor := 0
var travelled := .0
var velocity := .0
var phase := ""
var arrived := false
var _origin := Vector2.ZERO
var _distance := .0
var _half := Vector2.ZERO
var _blocks := PackedVector2Array()
var _events:Array[Vector3] = []
var _last_brake := -1.

func build(run, v:Dictionary, z:float) -> void:
	var box:Vector3 = F.BODY_SIZE[v.kind]
	_half = Vector2(box.x,box.z)*.5
	_origin = Vector2(absf(v.pos.x),v.pos.z)
	side = 1. if v.pos.x >= 0. else -1.
	axis = 1 if z <= v.pos.z else -1
	destination = z
	_distance = absf(v.pos.z-z)
	points.clear()
	lengths.clear()
	limits.clear()
	braking.clear()
	_last_brake = -1.
	blocked = false
	cursor = 0
	end = .0
	travelled = .0
	velocity = .0
	arrived = false
	_append(_origin.x,.0)
	if _distance < EPS: return
	_world(run, v)
	_events.append(Vector3(_distance,0.,0.))
	_events.sort_custom(func(a:Vector3,b:Vector3):return a.x < b.x)
	var active := {}
	var first := Strip.new(.0, EDGE, .0)
	first.x = _origin.x
	var layer:Array[Strip] = [first]
	var at := .0
	var i := 0
	while i < _events.size():
		var event := _events[i]
		if event.x > at + .0001:
			var exits := _traverse(active, layer, at)
			if exits.is_empty():
				blocked = true
				break
			layer = exits
			at = event.x
		if event.z > .0: active[int(event.y)] = _blocks[int(event.y)]
		elif event.z < .0: active.erase(int(event.y))
		i += 1
	_blocks.clear()
	_events.clear()
	if layer[0] == first: return
	var winner := layer[0]
	for option in layer:
		if option.cost < winner.cost: winner = option
	_compile(winner, at)

func _barrier(z:float, depth:float, low:float, high:float):
	if low >= EDGE or high <= .0: return
	var s := (_origin.y-z)*axis
	var r := depth + _half.y + CLEAR
	var begin := maxf(.0, s-r)
	var finish := minf(_distance, s+r)
	if begin + .0001 >= finish: return
	var id := _blocks.size()
	_blocks.append(Vector2(low, high))
	_events.append(Vector3(begin,id,1.))
	_events.append(Vector3(finish,id,-1.))

func _object(p:Vector3, width:float, depth:float):
	var r := width*.5 + _half.x + CLEAR
	_barrier(p.z,depth*.5,p.x*side-r,p.x*side+r)

func _world(run, v:Dictionary):
	# Неподвижные расставленные игроком объекты. Летающие роботы на своём
	# слое не закрывают проезд. Наклонная лента разбита на короткие секции.
	var stations := {}
	for m in run.d.stations:
		if m.kind > 1: continue
		stations[m.id] = m.pos
		var size:Vector3 = Machine.BOUNDS[m.kind]
		_object(m.pos,size.x,size.z)
	for line in run.d.stations:
		if line.kind != 2 or not stations.has(line.from) or not stations.has(line.to): continue
		var start:Vector3 = stations[line.from]
		var finish:Vector3 = stations[line.to]
		var span := finish-start
		var count := maxi(1, ceili(absf(span.x)/.47))
		var dir := span.normalized()
		for i in count:
			_object(start+span*((i+.5)/count),absf(span.x)/count+absf(dir.z),absf(span.z)/count+absf(dir.x))
	for other in run.d.vehicles:
		if other.kind == v.kind: continue
		var bounds:Vector3 = F.footprint(other)
		_object(other.pos,bounds.x,bounds.z)
	if run.d.quarry.active: _barrier(20.,10.,.0,6.42)
	var first := maxi(0, C.index_at(maxf(_origin.y,destination))-1)
	var last := mini(C.COUNT-1, C.index_at(minf(_origin.y,destination))+1)
	for i in range(first,last+1):
		var z := -C.STEP*i
		var zone := C.zone(i)
		# Внутренняя кромка включает выступающий низ ледяной оболочки.
		var edge := 1.69 + _half.x
		if run.clear_fraction(i) < 1.: edge += 1.66*C.thickness(i)
		_barrier(z,10.,.0,edge)
		if side > .0 and run.d.cars.get(i,{}).get("open",false):
			_barrier(z+5.8,1.02,.0,3.54+_half.x)
		if zone == 3: _barrier(z,10.,11.36-_half.x-CLEAR,20.)
		if side > .0:
			if i <= 1: _barrier(z,10.,11.06-_half.x-CLEAR,20.)
			var lamp:=C.lamp_x(i)
			if lamp>.0:
				# Колёса проходят рядом с цоколем, он шире самой стойки.
				_barrier(z+C.LAMP_Z,C.LAMP_BASE,lamp-C.LAMP_BASE-_half.x-CLEAR,20.)
		else:
			if not zone in [3,6] and i%2 == 0: _object(Vector3(-9.45,0.,z+8.),.39,.39)
			if i%5 == 0: _object(Vector3(-5.4,0.,z+9.),.37,.18)
			if i in C.START: _object(Vector3(-6.55,0.,z+5.),.17,2.4)

func _traverse(active:Dictionary, layer:Array[Strip], at:float) -> Array[Strip]:
	var obstacles := active.values()
	obstacles.sort()
	var low := .0
	var out:Array[Strip] = []
	for box:Vector2 in obstacles:
		if box.x > low + EPS: _gate(out,layer,low,box.x,at)
		low = maxf(low,box.y)
		if low >= EDGE: return out
	if EDGE > low + EPS: _gate(out,layer,low,EDGE,at)
	return out

func _gate(out:Array[Strip], layer:Array[Strip], low:float, high:float, at:float):
	var chosen:Strip
	var cost := INF
	for prev in layer:
		var a := maxf(low,prev.low)
		var b := minf(high,prev.high)
		if a > b: continue
		var x := clampf(LANE,a,b)
		# Из начального положения можно плавно вырулить на обочине.
		# Сквозь стоящий рядом котёл переезжать нельзя.
		if not prev.from and (prev.x < low-.42 or prev.x > high+.42):
			continue
		var d := prev.cost + absf(x-prev.x) + .061*absf(x-LANE)
		if d < cost:
			chosen = prev
			cost = d
	if chosen:
		var gate := Strip.new(low,high,at)
		gate.from = chosen
		gate.cost = cost
		out.append(gate)

func _compile(last:Strip, finish:float):
	# Портал двух полос — пересечение их свободных интервалов. Можно
	# сгладить траекторию в таких пределах без срезания углов построек.
	var edge := PackedVector3Array([Vector3(finish,last.low,last.high)])
	var node := last
	while node.from:
		edge.append(Vector3(node.s,maxf(node.low,node.from.low),minf(node.high,node.from.high)))
		node = node.from
	edge.reverse()
	var x := PackedFloat64Array()
	x.resize(edge.size())
	x[0] = clampf(_origin.x,edge[0].y,edge[0].z)
	for i in range(1,edge.size()): x[i] = clampf(LANE,edge[i].y,edge[i].z)
	for pass_id in 3:
		for j in range(1,edge.size()-1):
			var i := j if pass_id%2 == 0 else edge.size()-1-j
			var before := 1./maxf(.01,edge[i].x-edge[i-1].x)
			var after := 1./maxf(.01,edge[i+1].x-edge[i].x)
			x[i] = clampf((before*x[i-1]+after*x[i+1]+.093*LANE)/(before+after+.093),edge[i].y,edge[i].z)
	for i in edge.size():
		if i>0 and i+1<edge.size() and absf(x[i]-x[i-1])<.0002 and absf(x[i]-x[i+1])<.0002: continue
		_append(x[i],edge[i].x)

func _append(x:float,s:float):
	var next := Vector2(side*x,_origin.y-axis*s)
	if not points.is_empty():
		var delta := next-points[-1]
		var length := delta.length()
		if length < .0001: return
		end += length
		limits.append(LATERAL*length/maxf(.00001,absf(delta.x)))
	points.append(next)
	lengths.append(end)

func _segment(s:float):
	while cursor + 1 < limits.size() and s >= lengths[cursor+1]: cursor += 1
	while cursor > 0 and s < lengths[cursor]: cursor -= 1

func position_at(s:float) -> Vector3:
	var q := points[-1]
	if s < end:
		_segment(s)
		q = points[cursor].lerp(points[cursor+1],inverse_lerp(lengths[cursor],lengths[cursor+1],s))
	return Vector3(q.x,0.,q.y)

func speed_at(s:float,decel:float,dt:float) -> float:
	if s >= end: return .0
	_segment(s)
	# Предел скорости рассчитывается назад от полной остановки. Короткий
	# боковой манёвр ограничивает разгон ещё на подходе к препятствию.
	if _last_brake != decel:
		_last_brake = decel
		braking.resize(points.size())
		braking[-1] = .0
		for i in range(limits.size()-1,-1,-1):
			var distance := lengths[i+1]-lengths[i]
			braking[i] = minf(limits[i]*limits[i],braking[i+1]+2.*decel*distance)
	var b := decel*dt
	var rest := lengths[cursor+1]-s
	var limit := sqrt(braking[cursor+1]+2.*decel*rest+b*b)-b
	return minf(limits[cursor],limit)

func advance(run,v:Dictionary,direction:int,dt:float,top:float,old_speed:float,sync_rate:=1.) -> Vector3:
	var brake:float = run.amount("pilot_brake")*sync_rate
	var cap:float = top*run.amount("pilot_cruise")
	var allowed := minf(cap,speed_at(travelled,brake,dt))
	var wanted := allowed*float(axis*direction)
	var slower := old_speed*wanted < .0 or absf(old_speed) > allowed
	velocity = move_toward(old_speed,wanted,dt*(brake if slower else run.amount("pilot_track")*sync_rate))
	phase = "Торможение" if slower else ("Разгон" if absf(velocity) < allowed-.01 else "В пути")
	if velocity*wanted >= .0: travelled = minf(end,travelled+absf(velocity)*dt)
	var next := position_at(travelled)
	if absf(next.x-v.pos.x) > .009: phase = "Объезд"
	if travelled >= end-.003:
		velocity = .0
		arrived = true
		next = position_at(end)
	return next
