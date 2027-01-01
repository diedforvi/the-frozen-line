extends SceneTree
# Diagnostic for the normal save read/rotation pipeline. Only generated incomplete mini-profiles.
const S=preload("res://core/session.gd")
func _initialize():
	if not "/.cache/" in OS.get_user_data_dir().replace("\\","/"):
		quit(2)
		return
	var cases=[["zone_clear",7],["production",5],["processed",5]]
	var details=[]
	for spec in cases:
		var field:String=spec[0]
		var count:int=spec[1]
		var seed=S.new()
		seed.d.money=100.
		seed.save_path="user://aggregate_"+field+".sav"
		if not seed.write_save():
			quit(2)
			return
		var copy_path:String=seed.save_path+".bak"
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(seed.save_path),ProjectSettings.globalize_path(copy_path))!=OK:
			quit(2)
			return
		var first_hash:=FileAccess.get_sha256(copy_path)
		var short_state:Dictionary=seed.d.duplicate(true)
		short_state.money=200.
		short_state[field].resize(count)
		var file=FileAccess.open(seed.save_path,FileAccess.WRITE)
		file.store_buffer("FRZN".to_ascii_buffer())
		file.store_var(short_state)
		file.close()
		var loaded=S.new()
		loaded.save_path=seed.save_path
		var did_open:bool=loaded.load_save()
		var out={"field":field,"loaded":did_open,"backup_selected":loaded.from_backup,"read_length":loaded.d[field].size(),"money":loaded.d.money}
		if did_open:
			var hash_broken:=FileAccess.get_sha256(seed.save_path)
			out.rewrite=loaded.write_save()
			out.original_backup_still_protected=(FileAccess.get_sha256(copy_path)==first_hash)
			out.replaced_by_short_record=(FileAccess.get_sha256(copy_path)==hash_broken)
			var again=S.new();again.save_path=copy_path
			out.backup_readable=again.load_save()
			out.backup_read_length=again.d[field].size()
		details.append(out)
	print("AGGREGATE_CHECK ",JSON.stringify(details))
	quit()
