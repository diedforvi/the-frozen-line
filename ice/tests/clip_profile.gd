extends SceneTree
## Наблюдение за самым дорогим случаем — большой ковш при почти полном кузове.
const Field = preload("res://ice/field.gd")

class Meter extends Field:
	var fallback := false
	var estimate := -1.
	var exact := -1.
	var population := 0

	func _subtract(p: Vector3, r: Vector3, limit: float, axis: Vector3, accelerated: bool, widened: bool = false, first:int=0) -> float:
		if widened:
			fallback = true
		return super._subtract(p,r,limit,axis,accelerated,widened,first)

	func _bracket(p: Vector3, lo: Vector3i, hi: Vector3i, budget: float, radius: float,
			qxx: float, qyy: float, qzz: float, qxy: float, qxz: float, qyz: float) -> float:
		estimate = super._bracket(p,lo,hi,budget,radius,qxx,qyy,qzz,qxy,qxz,qyz)
		return estimate

	func _clip_radius(a: PackedFloat64Array, b: PackedFloat64Array, r: float, budget: float) -> float:
		exact = super._clip_radius(a,b,r,budget)
		population = a.size()
		return exact

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91953
	for depth: float in [.4,1.8,3.]:
		var f := Meter.new()
		f.setup(282,depth,{})
		var deltas := PackedFloat64Array()
		var times := PackedFloat64Array()
		var failures := 0
		var ids := 0
		var worst := ""
		var max_ms := 0.
		for j in 128:
			var sample := f.mesh_copy() as Meter
			sample.left_kg = f.left_kg
			sample.initial_kg = f.initial_kg
			var p := Vector3(1.6+depth,rng.randf_range(.1,4.),rng.randf_range(-10.,10.))
			if j%4==0:
				p = f.next_target()
			elif j%4==1:
				p = Vector3(0.,4.52,p.z)
			if j%8==0:
				p = p.lerp(Vector3(0.,2.34,p.z),.39)
			var axes: Vector3 = [Vector3(7.5,6.6,5.9)*1.26,Vector3(7.5,6.6,5.9),
				Vector3(4.5,4.14,3.87)*1.26][j%3]
			var cap: float = [.04,1.,34.,320.,1500.,5100.,7600.,12700.,18500.,37200.,60000.][j%11]
			var start := Time.get_ticks_usec()
			sample.cut(p,axes,cap)
			var elapsed := (Time.get_ticks_usec()-start)*.001
			times.append(elapsed)
			if elapsed>max_ms:
				max_ms = elapsed
				worst = "итерация %d лимит %.2f кг ширина %.2f повтор %s" % [j,cap,axes.x,sample.fallback]
			if sample.exact>=0. and sample.estimate>=0.:
				deltas.append(absf(sample.estimate-sample.exact))
			if OS.get_cmdline_user_args().has("verbose") and (sample.fallback or elapsed>15. or
					(sample.exact>=0. and absf(sample.estimate-sample.exact)>1.)):
				print("  %.2f кг · %.2f → %.2f · %.2f мс · повтор %s · точек %d" %
					[cap,sample.estimate,sample.exact,elapsed,sample.fallback,sample.population])
			ids += sample.population
			failures += 1 if sample.fallback else 0
			if j%11==10:
				f.cut(f.next_target(),Vector3(2.4,1.7,2.0),300.)
		times.sort()
		deltas.sort()
		print("Глубина ",depth," м, повторов ",failures,", средняя полоса ",ids/128,", пик ",worst)
		print("  Отклонение оценки p50 %.2f, p95 %.2f, максимум %.2f ячеек" % [deltas[deltas.size()/2],
			deltas[floori(.95*deltas.size())],deltas[deltas.size()-1]])
		print("  Удар p50 %.2f, p95 %.2f, максимум %.2f мс" % [times[64],times[121],times[127]])
	quit()
