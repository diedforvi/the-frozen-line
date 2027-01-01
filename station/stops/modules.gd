extends RefCounted
## Модули дворов с неизменными поверхностями. Ничего из состояния
## партии в них нет. Удаление файла возвращает сборку из чертежа.
const Kit=preload("res://station/kit.gd")
const H=preload("res://core/halts.gd")
const Person=preload("res://station/stops/person.gd")
const Gear=preload("res://station/stops/wardrobe_tools.gd")
static var drawing:=false
static var pending:={}

static func key(n:int)->String:
	return "stop_%03d"%(H.SPOTS[n]+1)

static func path_for(n:int)->String:
	return Kit.DEST+key(n)+".scn"

static func warm(center:int,radius:int)->void:
	if drawing or Kit.bake:return
	for n in H.SPOTS.size():
		var km:=absi(int(H.SPOTS[n]/3)-center)
		if km<=radius or km>radius+3 or pending.has(n) or Kit.library.has(key(n)):continue
		var path:=path_for(n)
		if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path,"PackedScene")==OK:
			pending[n]=path

static func service()->void:
	if pending.is_empty():return
	for n in pending.keys():
		if ResourceLoader.load_threaded_get_status(pending[n])!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:finish(n)

static func finish(n:int)->void:
	if not pending.has(n):return
	var scene=ResourceLoader.load_threaded_get(pending[n])
	pending.erase(n)
	if scene is PackedScene:Kit.library[key(n)]=scene

static func clothes(shell:Node)->void:
	if not shell.has_meta("смена"):return
	var model:Dictionary=shell.get_meta("смена")
	Person.Wardrobe.stock.merge(model.coats)
	Person.Features.portraits.merge(model.portraits)
	Gear.items.merge(model.tools)

# Этот метод вызывается только из tests/pack_halts.gd. Готовим скелет на
# существующих ресурсах Инея, в модуль попадают лишь уникальные сетки.
static func prepare(host:Node,yard)->void:
	var costumes:={}
	var portraits:={}
	var tools:={}
	var old:Dictionary=Gear.items
	Gear.items={}
	for id in yard.rounds:
		var actor:=Person.new()
		host.add_child(actor)
		actor.setup(id)
		for point in yard.rounds[id]+yard.later.get(id,[]):
			actor.position=point[0]
			actor.rotation.y=point[1]
			actor.pose(.5,point[2],.0,.0,Vector3.ZERO,false)
		costumes[id]=Person.Wardrobe.stock[id]
		portraits[id]=Person.Features.portraits[id]
		actor.free()
	tools.merge(Gear.items)
	Gear.items=old
	yard.shell.set_meta("смена",{"coats":costumes,"portraits":portraits,"tools":tools})
