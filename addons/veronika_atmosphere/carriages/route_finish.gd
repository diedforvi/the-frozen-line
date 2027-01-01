extends "carriage_details.gd"
## Отделка неподвижных игровых вагонов. Индекс и тип должны совпасть.
## Точки проверены на геометрии и всём навесном оборудовании в данной поставке.
## При замене моделей/игровых навесок сверить эти привязки заново; незнакомый
## вагон остаётся чистым. Здесь нет сохранений, случайности партии и коллизий.
const SITE := [
	Vector3(1.52499998, 1.50000, -2.62000),
	Vector3(1.52499998, 1.50000, -3.05000),
]
const APPROVED := {
	18: Vector3i(0, 0, 0),
	19: Vector3i(3, 1, 1),
	27: Vector3i(0, 0, 2),
	38: Vector3i(3, 1, 3),
	54: Vector3i(0, 0, 4),
	55: Vector3i(3, 1, 0),
	90: Vector3i(0, 0, 1),
	107: Vector3i(0, 0, 2),
	171: Vector3i(0, 0, 3),
	188: Vector3i(0, 0, 4),
	207: Vector3i(0, 0, 0),
	332: Vector3i(0, 0, 1),
	379: Vector3i(3, 1, 2),
}

func apply_quality(level:int) -> void:
	if level <= 0:
		set_enabled(false)
		return
	setup(17011, 2 if level == 2 else 1, false)
	set_enabled(true)

func consider(index:int,car:Node3D) -> void:
	if not APPROVED.has(index) or not is_instance_valid(car): return
	var slot:Vector3i=APPROVED[index]
	if car.get("kind") != slot.x or car.get("details") != true: return
	bind_body(index, car, Transform3D(Basis.IDENTITY, SITE[slot.y]), slot.z)

