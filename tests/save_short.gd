extends SceneTree
## Один дочерний процесс с ограничением на размер записи. Два различных
## корректных файла и контроль исходных байтов создаёт scripts/audit_regression.py.
const Session=preload("res://core/session.gd")

func _initialize()->void:
	var path:=OS.get_user_data_dir().replace("\\","/")
	var args:=OS.get_cmdline_user_args()
	if not "/.cache/audit_short/" in path or args.size()!=1 or args[0] not in ["normal","short"]:
		printerr("Требуется отдельный каталог audit_short")
		quit(2)
		return
	var session:=Session.new()
	var name:String=session.save_path
	var main:=FileAccess.get_sha256(name)
	var backup:=FileAccess.get_sha256(name+".bak")
	if main==backup or main.is_empty() or backup.is_empty() or not session.load_save() or session.from_backup:
		printerr("Ожидались две разные контрольные точки")
		quit(2)
		return
	var stamp:int=session.d.saved_at
	session.d.halt_pin=[1,"egor"]
	var ok:=session.write_save()
	var accepted:=args[0]=="normal"
	var valid:=ok==accepted
	if accepted:
		valid=valid and FileAccess.get_sha256(name+".bak")==main and not FileAccess.file_exists(name+".tmp")
	else:
		valid=valid and session.d.saved_at==stamp and FileAccess.get_sha256(name)==main and FileAccess.get_sha256(name+".bak")==backup
	var next:=Session.new()
	valid=valid and next.load_save() and not next.from_backup and (next.d.halt_pin==[1,"egor"])==accepted
	print("SAVE_SHORT mode=",args[0]," written=",ok," preserved=",valid)
	quit(0 if valid else 1)
