extends SceneTree
## Какой объём неизбежно останется, если выбирать цели до последней видимой
## ячейки. Расчёт разных порогов за один и тот же проход по полю.
const Field = preload("res://ice/field.gd")
const Catalog = preload("res://core/catalog.gd")
const FRACTIONS := [.018,.01,.005,.0025,.001,0.]
var errors := 0

func _init() -> void:
	var all: Array = range(500) if OS.get_cmdline_user_args().has("all") else range(0,500,11)
	_series("Комбайн",all,Vector3(6,5,4),4200.)
	_series("Буровой робот",range(0,500,33),Vector3(1.7,1.35,1.2),800.)
	_series("Ручная лопатка",[0,1,2],Vector3(.31,.30,.30),34.)
	quit(1 if errors else 0)

func _series(title: String, cars: Array, radius: Vector3, limit: float) -> void:
	var total := 0.
	var obtained := PackedFloat64Array()
	obtained.resize(FRACTIONS.size())
	var operations := PackedInt32Array()
	operations.resize(FRACTIONS.size())
	var worst := PackedFloat64Array()
	worst.resize(FRACTIONS.size())
	for i: int in cars:
		var field := Field.new()
		field.setup(i,Catalog.thickness(i),{})
		var stock := field.initial_kg
		total += stock
		# В этом тесте оставляем только условие исчезновения поверхности,
		# которое срабатывает и при наличии остаточной плотности ниже 0,5.
		field.initial_kg = 0.
		var amount := 0.
		var j := 0
		var step := 0
		while not field.cleared:
			var kg := field.cut(field.next_target(),radius,limit)
			if kg<=0. or step>200000:
				push_error("Нет следующей цели у вагона "+str(i))
				errors += 1
				break
			amount += kg
			step += 1
			while j<FRACTIONS.size() and (field.cleared or field.left_kg<=stock*FRACTIONS[j]):
				obtained[j] += amount
				operations[j] += step
				worst[j] = maxf(worst[j],stock-amount)
				j += 1
	print(title,", вагонов ",cars.size())
	for j in FRACTIONS.size():
		print("  %.2f%% · %d операций · собрано %.4f%% · максимум списано %.1f кг" %
			[FRACTIONS[j]*100.,operations[j],obtained[j]/total*100.,worst[j]])
