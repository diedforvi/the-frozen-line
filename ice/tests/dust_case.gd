extends RefCounted
## Повторяемая помеха из версии 1.2. Начальный проём берём из теста
## механизма. Затем каждый удар направлен в точку, возвращённую трапом.
const Field = preload("res://ice/field.gd")
const Ice = preload("res://ice/ice.gd")
const C = preload("res://core/catalog.gd")
const Session = preload("res://core/session.gd")
const Mining = preload("res://core/mining.gd")
const Ramp = preload("res://train/ramp.gd")
const Cases = preload("res://train/tests/ramp_cases.gd")

const EYE := Vector3(3.21,1.619,5.8)
const CELL := Vector3i(25,1,106)
const POINT := Vector3(1.25,0.,6.40625)
const HANDLE_CELL := Vector3i(29,13,102)
const HANDLE_GRAIN := Vector3(1.875,1.875,5.78125)
# Старший бит задаёт скребок, младший — второй режим инструмента.
const SEQUENCE := [1,3,1,0,3,1,1,1,2,3,2,1,3]

class Legacy extends Field:
	# Старый инструмент вычислял только эллипсоид. Так можно получить
	# исходный снимок старого формата без хранения чьей-либо партии.
	func _collect_dust(_prior: PackedInt64Array, _low: Vector3i, _high: Vector3i, _free: float) -> float:
		return 0.

static func legacy() -> Dictionary:
	var ice := Ice.new()
	ice.setup_robot(0,0,C.thickness(0),{})
	var f := Legacy.new()
	f.setup(0,C.thickness(0),{})
	ice._field = f
	var run := Session.new()
	var mining := Mining.new(run)
	var brushes := []
	for brush: Array in [Cases.HANDLE,Cases.PASSAGE]:
		brushes.append([brush[0],brush[1],Vector3.RIGHT,ice.dig(brush[0],brush[1],1200.)])
	var before := {}
	for j in SEQUENCE.size():
		if j==11:
			before = f.snapshot()
		var mode: int = SEQUENCE[j]
		run.d.tool = mode/2
		var point := Ramp.obstacle(ice,Vector3.ZERO)
		var hit := {"ramp_id":0,"position":point,"normal":Vector3.RIGHT,"stair":true}
		var blade := mining.blade(hit,point-EYE,mode%2==1)
		var kg := ice.dig(blade.origin,blade.radius,52.,blade.axis)
		brushes.append([blade.origin,blade.radius,blade.axis,kg])
	var result := {"before":before,"strokes":brushes,"after":f.snapshot(),"contact":Ramp.obstacle(ice,Vector3.ZERO)}
	ice.free()
	return result

static func id(f: Field, cell: Vector3i) -> int:
	return cell.x+cell.y*f.stride_y+cell.z*f.stride_z

## Контрольное поле для прицела. В свободном центре проёма оставляем
## либо крупинку перед ручкой, либо два соединённых узла твёрдой корки.
static func door(state: Dictionary, joined: bool) -> Dictionary:
	var f := Legacy.new()
	f.setup(0,C.thickness(0),state)
	for y in range(2 if joined else 1):
		var i := id(f,HANDLE_CELL+Vector3i.UP*y)
		var before := f.values[i]
		f.values[i] = .74
		f.left_kg += (f.values[i]-before)*Field.SAMPLE_MASS
	f.index_signs()
	f._snapshot = {}
	return f.snapshot()
