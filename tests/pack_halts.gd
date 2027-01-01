extends SceneTree
## Застройка и гардероб. Обновляет только stop_NNN.scn. При передаче
## адресов после -- собирает только перечисленные станции, например 66 353.
const Stop=preload("res://station/stops/stop.gd")
const Modules=Stop.Modules
const H=Stop.H
const Kit=Modules.Kit

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		printerr("Для подготовки многократных экземпляров нужен рендерер")
		quit(2)
		return
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	_pack.call_deferred()

func _pack()->void:
	var args:=OS.get_cmdline_user_args()
	var count:=0
	var bytes:=0
	Modules.drawing=true
	var parent:=Node3D.new()
	root.add_child(parent)
	for n in Stop.YARDS.size():
		if not Stop.YARDS[n].can_instantiate():
			quit(2)
			return
		if not args.is_empty() and not str(H.SPOTS[n]+1) in args:continue
		var yard=Stop.YARDS[n].new()
		var key:=Modules.key(n)
		yard.mount(parent,key,true)
		var dest:=Modules.path_for(n)
		if not Kit.library.has(key) or not yard.rounds.has_all(H.ROSTER[n]) or not yard.props.has_all(H.DEVICES[n]):
			push_error("Неполный двор "+H.NAMES[n])
			quit(2)
			return
		var packed:PackedScene=Kit.library[key]
		if ResourceSaver.save(packed,dest,ResourceSaver.FLAG_COMPRESS)!=OK:
			push_error("Не удалось сохранить "+dest)
			quit(2)
			return
		var file:=FileAccess.open(dest,FileAccess.READ)
		print("№ %03d   ·   "%(H.SPOTS[n]+1),H.NAMES[n],"   ·   ",packed.get_state().get_node_count()," узлов   ·   ",file.get_length()," байт")
		bytes+=file.get_length()
		file.close()
		count+=1
		yard.shell.free()
		Kit.library.erase(key)
		var fresh=Stop.YARDS[n].new()
		Modules.drawing=false
		fresh.mount(parent,key)
		Modules.drawing=true
		if not fresh.shell.has_meta("смена") or fresh.rounds!=yard.rounds or fresh.roofs!=yard.roofs or fresh.titles!=yard.titles:
			push_error("При проверке "+dest+" изменились маршруты или разметка")
			quit(2)
			return
		fresh.animate(.2,H.fresh(n))
		fresh.shell.free()
	parent.free()
	Modules.drawing=false
	print("PACK_HALTS ",count," · ",bytes," байт")
	quit(0 if count==(8 if args.is_empty() else args.size()) else 1)
