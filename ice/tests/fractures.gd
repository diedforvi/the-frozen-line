extends SceneTree
## Проверка меток скола хранит все партии только в памяти.
const Field = preload("res://ice/field.gd")
const Quarry = preload("res://ice/quarry.gd")
const Surface = preload("res://ice/surface.gd")
const Catalog = preload("res://core/catalog.gd")
var checks := 0
var errors := 0
var counts := [0,0]
var base := [0,0]
var extra := [0,0]
var top := [0,0]
var verified := 0

func _init() -> void:
	var all := OS.get_cmdline_user_args().has("all")
	var ids := range(Catalog.COUNT) if all else [0,1,7,21,140,215,282,353,499]
	for index: int in ids:
		_car(index)
	var rock := Quarry.new()
	rock.setup(1,Quarry.DEPTH,{},Callable(),true)
	rock.cut(Vector3(2.917,1.67,-4.3),Vector3(1.3,1.,1.02),680.)
	var other := Quarry.new()
	other.setup(1,Quarry.DEPTH,rock.snapshot())
	check(rock.intact==other.intact,"Метки монолита")
	_mesh(other)
	for mode in 2:
		print("%d вагонов, %s. Поля %d байт, маски %d байт (%.3f%%), максимум на вагон %d байт" % [
			counts[mode],"лопатка" if mode==0 else "машина",base[mode],extra[mode],
			100.*extra[mode]/maxi(1,base[mode]),top[mode]])
	print("Проверено вершин ",verified,", прочих проверок ",checks,", ошибок ",errors)
	quit(1 if errors else 0)

func check(ok: bool,reason: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=8:
			push_error(reason)

func _car(index: int) -> void:
	var thickness := Catalog.thickness(index)
	var field := Field.new()
	field.setup(index,thickness,{},Callable(),true)
	check(not field.snapshot().has("fractures"),"На нетронутом льду есть скол")
	var p := Vector3(6.6,1.88,5.8)
	while p.x>1.5 and not field.contains(p):
		p.x-=.04
	check(field.cut(p,Catalog.TOOLS[0][4],34.)>0.,"Нет массы первого удара")
	_record(field.snapshot(),0)
	if index in [0,21,282,499]:
		_mesh(field)
	var current := field.mesh_copy() as Field
	var start := current.signs.duplicate()
	for j in 3:
		if field.cleared:
			break
		field.cut(field.next_target(),Vector3(6.,5.,4.),1900.)
	check(current.signs==start and not current.intact.is_empty(),"Фоновая выборка изменилась во время удара")
	if not field.cleared:
		var record := field.snapshot()
		_record(record,1)
		if index%41==0 or index in [21,282,499]:
			var restored := Field.new()
			restored.setup(index,thickness,record,Callable(),true)
			check(restored.signs==field.signs and restored.intact==field.intact,"Метки после загрузки")
			check(restored.values==field.values and restored.left_kg==field.left_kg,"Масса после загрузки")
			var old := record.duplicate()
			old.erase("fractures")
			var legacy := Field.new()
			legacy.setup(index,thickness,old)
			check(legacy.intact.is_empty() and legacy.signs==restored.signs,"Ошибка чтения старого формата")
			var brush := Vector3(1.3,1.,1.02)
			var pos := field.next_target()
			check(legacy.cut(pos,brush,450.)==restored.cut(pos,brush,450.),"Старые и новые выемки отличаются")
			check(legacy.signs==restored.signs and legacy.values==restored.values,"Удар изменил геометрию")
			if index in [0,21,282,499]:
				_mesh(field)
				_mesh(legacy)
				_mesh(restored)
			field.cut(Vector3.ZERO,Vector3(24.,24.,24.),900000.)
			check(field.cleared and not field.snapshot().has("fractures") and field.intact.is_empty(),
				"Остались метки на чистом вагоне")

func _record(state: Dictionary,mode: int) -> void:
	check(state.has("fractures"),"Потеряны метки")
	if state.has("fractures"):
		base[mode] += state.field.size()
		extra[mode] += state.fractures.size()
		top[mode] = maxi(top[mode],state.fractures.size())
		counts[mode]+=1

func _mesh(field: Field) -> void:
	var span := Vector3i(18,18,16) if field.dimensions.x<45 else Vector3i(20,20,20)
	var grid := (field.dimensions - Vector3i.ONE*2)/span + Vector3i.ONE
	var cuts := 0
	var mismatch := 0
	for z in grid.z:
		for y in grid.y:
			for x in grid.x:
				var arrays := Surface.extract(field,Vector3i(x,y,z),span)
				if arrays.is_empty():
					continue
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var uv := PackedVector2Array()
				if arrays[Mesh.ARRAY_TEX_UV]!=null:
					uv = arrays[Mesh.ARRAY_TEX_UV]
					check(vertices.size()==uv.size(),"Число атрибутов")
				for j in vertices.size():
					var at := Vector3i(((vertices[j]-field.origin)*Field.INVERSE).floor())
					var lost := 0
					var exposed := 0
					for i in 8:
						var col := at.x+(i&1)
						var row := field.dimensions.y*(at.z+(i>>2))+at.y+((i>>1)&1)
						var word := 2*row+col/Field.WORD
						var bit := 1<<(col%Field.WORD)
						if (field.signs[word]&bit)==0:
							exposed+=1
							if field.intact[word]&bit:
								lost+=1
					var current := Vector2.ZERO if uv.is_empty() else uv[j]
					if current!=Vector2(float(lost)/exposed,1. if lost==exposed else 0.):
						mismatch+=1
					if lost:
						cuts+=1
					verified+=1
	check(mismatch==0 and cuts>0,"Ошибка меток на %d вершинах, сколов %d" % [mismatch,cuts])
