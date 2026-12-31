extends SceneTree
## Перебор независимых покупок и местных комбинаций каскада.
const Station=preload("res://works/machine.gd")
const Session=preload("res://core/session.gd")
const Geometry=preload("res://world/geometry.gd")
const Catalog=preload("res://core/catalog.gd")
const Projects=preload("res://core/projects.gd")
const Inlet=preload("res://works/foundry/inlet.gd")
var checks:=0
var errors:=0
var cases:=0
var max_triangles:=0
var min_triangles:=1<<30
var max_shapes:=0
var counts:={}
var worst:=""
var init_cost:=PackedFloat64Array()
var delta_cost:=PackedFloat64Array()

func _initialize():
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	_go.call_deferred()

func _ok(yes:bool,note:String):
	checks+=1
	if yes: return
	errors+=1
	if errors<21: printerr("Ошибка · ",note)

func _triangles(item:MeshInstance3D,body:ShaderMaterial,limit:AABB) -> int:
	_ok(item.material_override==body,"Отдельный материал "+item.name)
	if not item.visible:
		_ok(not item.mesh,"Неосвобождённая сетка "+item.name)
		return 0
	var m:=item.mesh
	_ok(m and m.get_surface_count()==1,"Поверхность "+item.name)
	_ok(limit.encloses(m.get_aabb()),"Выход из габарита "+item.name)
	if not counts.has(m):
		counts[m]=m.surface_get_array_index_len(0)/3
		_ok(m.resource_path.begins_with("res://works/baked/"),"Отсутствует собранный ресурс "+item.name)
	return counts[m]

func _check(machine,body:StaticBody3D,run,k:Vector4i,rare:bool,chain:int):
	var start:=Time.get_ticks_usec()
	var old_count:=counts.size()
	machine.sync_foundry(run)
	machine.sync_mods(chain,0,0,0,false)
	machine.sync_foundry_shape(body)
	var cost:=Time.get_ticks_usec()-start
	var foundry=machine._foundry
	var grade:int=foundry.chassis(k,rare,chain)
	_ok(machine._foundry_levels==k and machine._crystal==rare,"Покупки")
	_ok(machine._mod_levels==Vector2i(chain,0),"Каскад")
	_ok(machine._body.get_shader_parameter("draining")==bool(k.w),"Состояние насоса")
	_ok(machine._hull.mesh==foundry.model("frame",grade),"Рама")
	_ok(foundry.gear.heater.mesh==foundry.model("heater",k.x),"Печь")
	_ok(foundry.gear.intake.mesh==foundry.model("intake",k.y),"Бункер")
	for slot in ["filters","crystal","pump"]:
		var model=foundry.gear.get(slot)
		var level:int={"filters":k.z,"crystal":5 if rare else 0,"pump":6 if k.w else 0}[slot]
		_ok((model and model.visible)==(level!=0),"Видимость "+slot)
		if level: _ok(model.mesh==foundry.model("line",level),"Присоединение "+slot)
	var dimensions:Vector3=machine.size_box()
	var limit:=AABB(Vector3(-1.201,-.001,-.981),dimensions+Vector3.ONE*.002)
	_ok(is_equal_approx(dimensions.x,2.4) and is_equal_approx(dimensions.z,1.96),"Площадь")
	_ok((dimensions.y>=3.72 if chain else dimensions.y<3.15) and dimensions.y>=2.,"Высота")
	var total:=_triangles(machine._hull,machine._body,limit)
	for node in machine._hull.get_children():
		if node is MeshInstance3D:
			total+=_triangles(node,machine._body,limit)
	for part:CollisionShape3D in body.get_children():
		if part.disabled: continue
		var extent:Vector3=part.shape.size
		_ok(limit.encloses(AABB(part.position-extent*.5,extent)),"Граница коллизии %s %d %s %s"%[k,chain,part.position,extent])
		_ok(extent[extent.min_axis_index()]>.0,"Размер формы")
	if old_count<counts.size(): init_cost.append(cost)
	else: delta_cost.append(cost)
	if total>max_triangles:
		max_triangles=total
		worst="%s   кристалл %s   каскад %d"%[k,rare,chain]
	min_triangles=mini(min_triangles,total)
	max_shapes=maxi(max_shapes,foundry.footprint.used)
	var before:=Vector4i(foundry.revision,machine._hull.get_child_count(),body.get_child_count(),foundry.footprint.used)
	machine.sync_foundry(run)
	machine.sync_mods(chain,0,0,0,true)
	machine.sync_foundry_shape(body)
	_ok(machine._body.get_shader_parameter("incoming"),"Прибытие дрона")
	_ok(before==Vector4i(foundry.revision,machine._hull.get_child_count(),body.get_child_count(),foundry.footprint.used),"Дублирование")
	cases+=1

func _inlets():
	var tests:=0
	for length in [2.74,3.8,25.,260.]:
		for i in range(0,360,15):
			var source:Vector3=Vector3.BACK.rotated(Vector3.UP,deg_to_rad(i))*length
			var station:=Session.device(0,Vector3.ZERO,0)
			station.rot=PI if i%2 else .0
			var geometry:=Geometry.new()
			var trim:=Inlet.mouth(geometry,source,station,length)
			_ok(trim>.93 and length-trim>.851,"Доступ к разгрузке")
			var camera:=Basis.looking_at(-source)
			var base:=source*.5
			for point in geometry.verts:
				if point.y<.46:continue
				var p:Vector3=base+camera*point
				_ok(absf(p.x)>=1.188 or absf(p.z)>=.963,"Боковина закрывает оборудование %d°"%i)
			var prior:=INF
			for t in 17:
				var arrival:=Inlet.cargo(length,trim,t/16.)
				_ok(arrival.z<prior,"Монотонность хода")
				prior=arrival.z
			station.kind=1
			_ok(Inlet.mouth(geometry,source,station,length)==.0,"У контейнера нет второго раструба")
			tests+=1
	print("Концы ленты · ",tests," вариантов угла, длины и разворота")

func _go():
	_inlets()
	var run:=Session.new()
	var machine:=Station.new()
	root.add_child(machine)
	machine.setup(0)
	var body:=Geometry.collider(root,Vector3.UP,Vector3.ONE,"works",0)
	for x in Catalog.UPGRADES.melt[2].size():
		run.d.levels.melt=x
		for y in Catalog.UPGRADES.tank[2].size():
			run.d.levels.tank=y
			for z in Catalog.UPGRADES["yield"][2].size():
				run.d.levels["yield"]=z
				for w in Catalog.UPGRADES.auto[2].size():
					run.d.levels.auto=w
					for rare in [false,true]:
						if rare: run.d.mods.filter=true
						else: run.d.mods.erase("filter")
						for chain in Projects.limit("line_furnace")+1:
							_check(machine,body,run,Vector4i(x,y,z,w),rare,chain)
		await process_frame
	var before:=Time.get_ticks_usec()
	for i in 20000:
		machine.sync_foundry(run)
		machine.sync_mods(2,0,0,0,true)
		machine.sync_foundry_shape(body)
	var steady:=float(Time.get_ticks_usec()-before)/20000.
	init_cost.sort()
	delta_cost.sort()
	print("Комбинаций ",cases," · общих сеток ",counts.size()," · до ",max_shapes," активных форм")
	print("Треугольники модели без огня и пара · ",min_triangles,"…",max_triangles,"   ",worst)
	print("Смена комплекта, мкс · медиана ",delta_cost[delta_cost.size()/2],"   p95 ",delta_cost[floori(.95*delta_cost.size())],"   первая загрузка до ",init_cost[-1])
	print("Без изменений, 20 000 повторов · %.3f мкс за обновление"%steady)
	print("Проверок ",checks," · ошибок ",errors)
	machine.queue_free()
	body.queue_free()
	await process_frame
	quit(2 if errors>0 else 0)
