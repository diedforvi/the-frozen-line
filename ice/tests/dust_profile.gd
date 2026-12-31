extends SceneTree
## Изолируем вклад проверки обломков в расчёт выемки. Каждый удар
## начинается в новом экземпляре одного и того же поля без отрисовки.
const Field = preload("res://ice/field.gd")

class Meter extends Field:
	var dust_usec := 0
	func _collect_dust(prior: PackedInt64Array, low: Vector3i, high: Vector3i, free: float) -> float:
		var start := Time.get_ticks_usec()
		var result := super._collect_dust(prior,low,high,free)
		dust_usec += Time.get_ticks_usec()-start
		return result

func _init() -> void:
	var field := Meter.new()
	field.setup(38,2.95,{})
	for label: String in ["Лопатка","Бур","Робот","Комбайн с лимитом","Большой ковш"]:
		var costs := PackedFloat64Array()
		var hits := PackedFloat64Array()
		var rng := RandomNumberGenerator.new()
		rng.seed = 43813
		var amount := .0
		for i in 96:
			var f := field.mesh_copy() as Meter
			f.left_kg = field.left_kg
			f.initial_kg = field.initial_kg
			var p := Vector3(6.32,rng.randf_range(.24,4.39),rng.randf_range(-9.13,9.13))
			while p.x>1.63 and not f.contains(p):
				p.x -= .05
			var cap := 52.
			var size := Vector3(.31,.30,.30)
			var axis := Vector3.RIGHT
			match label:
				"Бур":
					size = Vector3(1.3,1.,1.02)
					axis = Vector3(1.,.13,.37)
					cap = 160.
				"Робот":
					size = Vector3(6.,5.,4.)
					cap = 4200.
				"Комбайн с лимитом","Большой ковш":
					size = Vector3(7.5,6.6,5.9)*1.26
					cap = 5400. if label=="Комбайн с лимитом" else 225000.
					p.x = 1.64
			var start := Time.get_ticks_usec()
			amount += f.cut(p,size,cap,axis)
			hits.append((Time.get_ticks_usec()-start)*.001)
			costs.append(f.dust_usec*.001)
		hits.sort()
		costs.sort()
		print("%s • за 96 выемок %.2f кг • удар %.3f / %.3f мс • из них крошка %.3f / %.3f мс (p50 / p95)" %
			[label,amount,hits[48],hits[91],costs[48],costs[91]])
	quit()
