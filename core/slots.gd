extends RefCounted
## Отдельные маршруты. Первый путь прежний, каждый следующий получает свой
## номер. Чужая перезапись открытой партии вызывает ветвление при записи.
const Save=preload("res://core/session.gd")
var base:String
var current:=""
var signature:=""
var chosen:=1
var forked:=false

func _init(path:String=Save.SAVE_PATH) -> void:
	base=path

func file_for(n:int) -> String:
	return base if n<=1 else base.get_basename()+"_%03d.sav"%n

func number_for(path:String) -> int:
	if path==base: return 1
	var prefix:=base.get_basename()+"_"
	if not path.begins_with(prefix) or not path.ends_with(".sav"): return -1
	var stem:=path.trim_prefix(prefix).trim_suffix(".sav")
	if not stem.is_valid_int() or int(stem)<2 or stem.length()>9: return -1
	var num:=int(stem)
	return num if file_for(num)==path else -1

func exists(path:String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")

func latest() -> Array:
	var result:=[]
	var seen:={}
	var folder:=base.get_base_dir()
	for filename in DirAccess.get_files_at(folder):
		var path:=folder.path_join(filename.trim_suffix(".bak"))
		var id:=number_for(path)
		if id<1 or seen.has(id):continue
		seen[id]=true
		var mtime:int=FileAccess.get_modified_time(path if FileAccess.file_exists(path) else path+".bak")
		result.append({"slot":id,"path":path,"time":mtime})
	result.sort_custom(func(a,b):
		if a.time==b.time: return a.slot>b.slot
		return a.time>b.time)
	return result

func next_free() -> int:
	var n:=1
	while exists(file_for(n)):
		n+=1
	return n

func detail(row:Dictionary) -> Dictionary:
	var s:=Save.new()
	s.save_path=row.path
	var res:=row.duplicate()
	res.ok=s.load_save()
	if res.ok:
		var d:=s.d
		res.merge({"player":d.player,"money":d.money,"elapsed":int(d.elapsed),"cleared":d.cleared,"progress":d.train,
			"tool":d.tool,"won":d.won,"backup":s.from_backup,"time":d.saved_at if d.saved_at>0 else row.time})
	return res

func _signature(path:String) -> String:
	if FileAccess.file_exists(path): return "main "+FileAccess.get_sha256(path)
	if FileAccess.file_exists(path+".bak"): return "bak "+FileAccess.get_sha256(path+".bak")
	return ""

func watch(path:String) -> void:
	current=path
	signature=_signature(path)
	chosen=number_for(path)
	forked=false

func save(run:RefCounted) -> bool:
	var original:String=run.save_path
	var split:bool=original==current and _signature(original)!=signature
	if split:
		run.save_path=file_for(next_free())
	var ok:bool=run.write_save()
	if not ok:
		run.save_path=original
		# Если отказ носителя помешал и откату, прежняя запись может
		# оказаться единственной копией в .bak. Узнаём только те же байты.
		if not split and original==current and signature.begins_with("main ") and not FileAccess.file_exists(original):
			var after:=_signature(original)
			if after=="bak "+signature.trim_prefix("main "):signature=after
		return false
	watch(run.save_path)
	forked=split
	return true

static func local_time(stamp:int) -> String:
	var zone:Dictionary=Time.get_time_zone_from_system()
	var info:=Time.get_datetime_dict_from_unix_time(stamp+int(zone.bias)*60)
	return "%02d.%02d.%04d   ·   %02d:%02d" % [info.day,info.month,info.year,info.hour,info.minute]

