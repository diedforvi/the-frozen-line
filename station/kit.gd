extends RefCounted
## Одна неизменная сцена на каждый модуль Инея. В ней хранятся геометрия
## и адреса подвижных деталей, без ссылок на партию, положение и лица жителей.
## При возвращении создаются новые узлы. Выгруженные полностью освобождаются.
static var library:={}
static var bake:=false
const DEST:="res://station/models/"

static func _capture(root:Node,branch:Node,by_node:Dictionary)->void:
	by_node[branch]=by_node.size()
	for node in branch.get_children():
		node.owner=root
		_capture(root,node,by_node)

static func _flatten(branch:Node,by_id:Array)->void:
	by_id.append(branch)
	for node in branch.get_children():_flatten(node,by_id)

static func _refs(v,registry):
	if v is Array:
		var list:=[]
		for e in v:list.append(_refs(e,registry))
		return list
	if v is Dictionary:
		var d:={}
		for key in v:d[key]=_refs(v[key],registry)
		return d
	if v is Node:return NodePath(str(registry[v]))
	if v is NodePath:return registry[int(str(v))]
	return v

static func record(key:String,branch:Node,host,fields:Array,portrait=null,features:Array=[]) -> void:
	var by_node:={}
	_capture(branch,branch,by_node)
	var keys:={}
	for name in fields:keys[name]=_refs(host.get(name),by_node)
	branch.set_meta("parts",keys)
	if portrait:
		var face:={}
		for name in features:face[name]=_refs(portrait.get(name),by_node)
		branch.set_meta("face",face)
	var snap:=PackedScene.new()
	var result:=snap.pack(branch)
	if result!=OK:
		push_error("Не удалось собрать модуль %s · %s"%[key,error_string(result)])
		return
	library[key]=snap
	if bake:
		var file:=DEST+key+".scn"
		var saved:=ResourceSaver.save(snap,file,ResourceSaver.FLAG_COMPRESS)
		if saved!=OK:push_error("Не удалось записать "+file)
		else:print(file," · ",by_node.size()," узлов")

static func ready(key:String)->bool:
	if not library.has(key) and not bake and ResourceLoader.exists(DEST+key+".scn"):
		library[key]=load(DEST+key+".scn")
	return library.has(key)

static func restore(key:String,parent:Node,host,portrait=null)->Node3D:
	var root:Node3D=library[key].instantiate()
	var nodes:=[]
	_flatten(root,nodes)
	var parts:Dictionary=root.get_meta("parts")
	for name in parts:host.set(name,_refs(parts[name],nodes))
	if portrait:
		var face:Dictionary=root.get_meta("face")
		for name in face:portrait.set(name,_refs(face[name],nodes))
	parent.add_child(root)
	return root

