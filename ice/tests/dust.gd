extends SceneTree
## Регрессия кромки, которая фиксировала трап на высоте меньше миллиметра.
## Стартовый пример строится инструментами игры. Отдельные искусственные
## поля нужны для проверки швов и предельных случаев на последнем вагоне.
const Case = preload("res://ice/tests/dust_case.gd")
const C = preload("res://core/catalog.gd")
const Field = preload("res://ice/field.gd")
const Ice = preload("res://ice/ice.gd")
const Mining = preload("res://core/mining.gd")
const Session = preload("res://core/session.gd")
const Route = preload("res://world/route.gd")
const Ramp = preload("res://train/ramp.gd")
const EPS := .00002
const TEST_RADIUS := Vector3.ONE*.138
var checks := 0
var failures := 0

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var record := Case.legacy()
	await _doorway(record)
	_neighbours()
	await _seam()
	_materials()
	_finish_train()
	print("Проверок крошки ",checks,", ошибок ",failures)
	quit(1 if failures else 0)

func _check(success: bool, label: String) -> void:
	checks += 1
	if not success:
		failures += 1
		push_error(label)

func _mass(field: Field) -> float:
	var volume := .0
	for v: float in field.values:
		volume += v
	return volume*Field.SAMPLE_MASS

func _hit(ice: Ice, stroke: Array, capacity: float) -> float:
	return ice.dig(stroke[0],stroke[1],capacity,stroke[2])

func _ray(point: Vector3, mask: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(point+Vector3.UP*.13,point-Vector3.UP*.13,mask)
	return root.world_3d.direct_space_state.intersect_ray(q)

func _doorway(record: Dictionary) -> void:
	var last: Array = record.strokes[-1]
	var blade: Array = record.strokes[-2]
	for space: float in [52.,.0,.061]:
		var ice := Ice.new()
		root.add_child(ice)
		ice.setup(0,0,C.thickness(0),record.before,true)
		var field := ice._field
		var cell := Case.id(field,Case.CELL)
		var grain := field.values[cell]*Field.SAMPLE_MASS
		var initial := _mass(field)
		_check(absf(grain-.15402893)<EPS,"Найден остаток 1.2")
		_check(ice.has_ice(Case.POINT) and Ramp.intersects(ice,Vector3.ZERO),"Видимый слой под ступенью")
		_check(_hit(ice,blade,.0)==.0 and field.snapshot()==record.before,"Полная сумка изменила лёд")
		var limited := space<grain
		var cap: float = blade[3]+space if limited else space
		var first := _hit(ice,blade,cap)
		var extra := minf(grain,space)
		_check(first<=cap and absf(first-blade[3]-extra)<EPS,"Удар по соседу нарушил баланс")
		_check(field.dust_changes.has(Case.CELL),"Нет события отделения крупинки")
		_check(field.loose.has(cell)==limited,"Неверное распределение крупинки")
		_check(not ice.has_ice(Case.POINT),"Осталась преграда в точке отрыва")
		ice.shards(blade[0],Vector3.RIGHT,first)
		var burst: Ice.Shards = ice.get_child(-1)
		var origin := burst.position+burst.positions[-1]
		_check((origin.distance_to(Case.POINT)<.08)!=limited,"Частицы на месте скола")
		_check(_hit(ice,blade,cap)==.0,"Начислен повторный скол")
		var second := _hit(ice,last,52.)
		_check(absf(second-last[3])<EPS,"Соседняя выемка списала удалённую крупинку")
		_check(absf(_mass(field)-initial+first+second)<EPS,"Масса отлична от интеграла плотности")
		_check(not Ramp.intersects(ice,Vector3.ZERO),"Механизм удерживается пылью")
		ice.flush_mesh()
		await physics_frame
		await physics_frame
		_check(_ray(Case.POINT,2).is_empty(),"Физика льда не освободила ступени")
		_check(_ray(Case.POINT,8).is_empty()!=limited,"Нет разрешённого взаимодействия с крупинкой")
		var saved := ice.get_state()
		if extra>.0 and limited:
			_check(saved.has("crumbs") and field.values[cell]<.5,"Нет остатка частично подобранной крошки")
		var restored := Field.new()
		restored.setup(0,C.thickness(0),saved)
		_check(restored.values==field.values and restored.loose==field.loose,"Состояние при загрузке отличается")
		_check(restored.left_kg==field.left_kg,"Загрузка меняет массу льда")
		print("Кромка • лимит ",cap,", удар ",first,", дополнительная крошка ",first-blade[3],", осталось ",field.left_kg)
		ice.free()
	var legacy: Dictionary = record.after.duplicate()
	legacy.erase("fractures")
	var old := Field.new()
	old.setup(0,C.thickness(0),legacy)
	_check(old.snapshot()==legacy and old.loose.has(Case.id(old,Case.CELL)),"Поле без карты трещин")
	_check(not old.contains(Case.POINT) and old.left_kg==legacy.remaining_kg,"Старый снимок изменил массу")

# Компонента отделена, только когда свободны все 26 соседей. Особенно
# важны 47-й и 48-й столбцы, расположенные в разных словах одного ряда.
func _neighbours() -> void:
	var f := Field.new()
	f._layout(2.95)
	f.signs.resize(f.dimensions.z*f.dimensions.y*2)
	var dz := f.dimensions.y*2
	for x: int in [1,20,40,47,48,49,f.dimensions.x-2]:
		var at := 60*dz+40+x/Field.WORD
		var bit := 1<<(x%Field.WORD)
		f.signs[at] = bit
		for z in range(-1,2):
			for y in range(-1,2):
				for u in range(x-1,x+2):
					if u==x and y==0 and z==0:
						continue
					var k := (60+z)*dz+(20+y)*2+u/Field.WORD
					var neighbour := 1<<(u%Field.WORD)
					f.signs[k] |= neighbour
					_check(Field._isolated(f.signs,at,dz,bit)==0,"Пропущен сосед "+str(Vector3i(u,y,z)))
					f.signs[k] &= ~neighbour
					_check(Field._isolated(f.signs,at,dz,bit)==bit,"Пропущен отдельный узел")
		f.signs[at] = 0

func _example(index: int, thickness: float, cells: Dictionary) -> Dictionary:
	var f := Case.Legacy.new()
	f._layout(thickness)
	f.values.resize(f.stride_z*f.dimensions.z)
	for p: Vector3i in cells:
		f.values[Case.id(f,p)] = cells[p]
	f.index_signs()
	f.modified = true
	f.initial_kg = _mass(f)
	f.left_kg = f.initial_kg
	var state := f.snapshot()
	print("Контрольное поле № ",index+1,", узлов ",cells.size(),", масса ",f.left_kg)
	return state

func _seam() -> void:
	var node := Vector3i(40,20,60)
	var anchor := Vector3i(21,8,105)
	var old := node+Vector3i(1,-2,0)
	var other := node+Vector3i(3,0,0)
	var state := _example(38,2.95,{node:.60,node+Vector3i.ONE:.88,
		anchor:1.,anchor+Vector3i.LEFT:1.,old:.84,other:.72,other+Vector3i.UP:.66})
	var ice := Ice.new()
	root.add_child(ice)
	ice.setup(38,C.sort_id(38),2.95,state,true)
	var f := ice._field
	var p := f.origin+Vector3(node)*Field.STEP
	var hit := p+Vector3.ONE*Field.STEP
	var detached := Case.id(f,node)
	var ancient := Case.id(f,old)
	_check(f.loose.size()==1 and f.loose.has(ancient),"Восстановление на пересечении блоков")
	_check(f.contains(p),"Касание углом не удержало узел")
	var kg := ice.dig(hit,TEST_RADIUS,2.)
	_check(absf(kg-(.60+.88)*Field.SAMPLE_MASS)<EPS,"Собран не тот объём на углу блоков")
	_check(f.values[detached]==.0 and f.values[ancient]>.8,"Выемка затронула старую пыль")
	_check(f.values[Case.id(f,other)]>.7 and f.values[Case.id(f,other+Vector3i.UP)]>.6,"Снесён соседний слой")
	ice.flush_mesh()
	await physics_frame
	await physics_frame
	var ridge := p+Vector3.RIGHT*3.*Field.STEP+Vector3.UP*.05
	# Вертикальный луч из середины соседней корки попал бы на обратную
	# сторону сетки. Ведём луч поперёк стенки заведомо из воздуха.
	var across := PhysicsRayQueryParameters3D.create(ridge+Vector3.RIGHT*.13,ridge-Vector3.RIGHT*.13,2)
	_check(_ray(p,2).is_empty(),"Ложный контакт Jolt на шве")
	_check(not root.world_3d.direct_space_state.intersect_ray(across).is_empty(),"После отрыва пропала соседняя корка")
	for z in [2,3]:
		for y in [0,1]:
			for x in [1,2]:
				var block := Vector3i(x,y,z)
				var fresh := Ice.Surface.extract(f,block,ice._span)
				_check(ice._chunks.has(block)==not fresh.is_empty(),"Геометрия на шве "+str(block))
				if fresh.is_empty() or not ice._chunks.has(block):
					continue
				var body: StaticBody3D = ice._chunks[block]
				var actual: Array = body.get_child(0).mesh.surface_get_arrays(0)
				var shape: ConcavePolygonShape3D = body.get_child(1).shape
				_check(shape.get_faces()==Ice.Builder.faces_for(actual),"Jolt и видимая поверхность не совпали")
				_check(actual[Mesh.ARRAY_VERTEX]==fresh[Mesh.ARRAY_VERTEX],"Устаревшая сетка после скола")
	for j in 3:
		ice.demote()
		_check(ice._grains==null,"При удалении осталась метка")
		ice.promote()
		_check(ice._grains!=null and ice._grains.cells==f.loose,"Переезд потерял метку")
		_check(ice.remaining_kg()==f.left_kg,"Переезд изменил массу")
	ice.free()

func _materials() -> void:
	var run := Session.new()
	run.d.sold = C.SALES[6]
	var stock: Array = run.d.stations[0].stock
	var route := Route.new()
	root.add_child(route)
	route.setup(run)
	var miner := Mining.new(run)
	var total := .0
	var max_error := .0
	var used := 0
	for kind in 6:
		var i := 0
		while C.sort_id(i)!=kind:
			i += 1
		var ice: Ice = route.field_for_worker(i)
		var balance := .0
		for head in 10:
			for alternate in [false,true]:
				var point := ice.next_target()
				var initial := _mass(ice._field)
				var radius := miner.head(head,kind,alternate)
				var cap: float = [.003,5.,34.,391.][(head*2+int(alternate))%4]
				var amount := route.mine(i,point,radius,cap,"player",Vector3.UP,Vector3(1.,.17,.23))
				var delta := initial-_mass(ice._field)
				var error := absf(delta-amount)
				max_error = maxf(max_error,error)
				_check(amount>.0 and amount<=cap,"Лимит инструмента "+str(head)+" сорта "+str(kind))
				_check(error<EPS,"Объём выемки сорта "+str(kind))
				_check(absf(initial-amount-ice.remaining_kg())<EPS,"Остаток вагона "+str(i))
				run.d.bag[kind] += amount
				_check(Session.weight(run.d.bag)<=run.value("bag"),"Превышена вместимость рюкзака")
				var transferred := Session.move_stock(run.d.bag,stock,run.value("tank")-Session.weight(stock))
				balance += amount
				total += amount
				used += 1
				_check(absf(transferred-amount)<EPS and absf(stock[kind]-run.d.production[kind])<EPS,"Перенос между сортами")
		route.retire_worker(i)
		var restored: Ice = route.field_for_worker(i)
		_check(absf(restored.total_kg()-restored.remaining_kg()-balance)<EPS,"Перезагрузка сорта "+str(kind))
		_check(absf(run.d.production[kind]-balance)<EPS,"Производство сорта "+str(kind))
		route.retire_worker(i)
	_check(absf(run.d.manual-total)<EPS and absf(run.d.mined-total)<EPS,"Двойной учёт ручной добычи")
	print("Шесть сортов • ",used," выемок, получено ",total," кг, наибольшая ошибка интеграла ",max_error," кг")
	route.free()

func _finish_train() -> void:
	var run := Session.new()
	var route := Route.new()
	root.add_child(route)
	route.setup(run)
	var index := C.COUNT-1
	for i in index:
		run.d.zone_clear[C.zone(i)] += 1
		run.d.progress[i] = 1.
	run.d.cleared = index
	run.d.train = float(index)
	var state := _example(index,C.thickness(index),{Vector3i(32,14,64):.74})
	run.d.ice[index] = state
	var kind := C.sort_id(index)
	var ice: Ice = route.field_for_worker(index)
	var prize: int = run.d.crystals
	var before: float = run.d.money
	var target := ice.next_target()
	_check(route.mine(index,target,Vector3.ONE*.28,.11,"player")==.0 and Session.Chapter.waiting(run.d,index),
		"Без допуска последняя крупинка остаётся под защитой")
	preload("res://tests/line_fixture.gd").clearances(run.d)
	route.release_head()
	var first := route.mine(index,target,Vector3.ONE*.28,.11,"player")
	_check(first==.11 and not ice.is_clear(),"Недостаточно места для последнего узла")
	_check(run.d.cleared==499 and run.d.crystals==prize and run.d.money==before,"Досрочная награда")
	route.retire_worker(index)
	_check(run.d.ice[index].has("crumbs"),"Остаток ниже порога не сохранён")
	var restored: Ice = route.field_for_worker(index)
	_check(restored.next_target()==target and restored.remaining_kg()>.11,"Цель для последнего узла после загрузки")
	var second := route.mine(index,target,Vector3.ONE*.28,1.,"player")
	_check(absf(first+second-state.total_kg)<EPS,"Не снята вся доступная масса")
	_check(absf(run.d.production[kind]-state.total_kg)<EPS,"Неверное начисление на финише")
	_check(run.d.cleared==500 and run.d.crystals==prize+1 and run.d.money>before,"Награда за последний вагон")
	var credited: float = run.d.money
	_check(route.mine(index,target,Vector3.ONE,1.,"player")==.0,"Повторная добыча после завершения")
	_check(run.d.money==credited and run.d.crystals==prize+1,"Повторная награда")
	print("Финиш ",run.d.cleared,"/500 • собрано ",first," + ",second," кг, награда за последний вагон выдана один раз")
	route.free()
