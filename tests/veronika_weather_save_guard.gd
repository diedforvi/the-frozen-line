extends SceneTree
# Реальные Session.write_save / load_save / .bak, только изолированный user://.
const Session=preload("res://core/session.gd")
var checks:=0
var bad:=0
var folder:=""
func _initialize()->void:call_deferred("_run")
func ck(value:bool,description:String)->void:
	checks+=1
	if not value:
		bad+=1
		printerr("FAIL "+description)
func _run()->void:
	folder="user://weather_guard_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	ck(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK,"isolated folder")
	var source=Session.new();source.reset()
	var baseline:Dictionary=source.d.duplicate(true)
	var values=[["weather",99],["weather",-1],["weather",2.0],["weather",true],["weather","1"],
		["clock",NAN],["clock",INF],["clock",-0.1],["clock",24.0],["clock","9.2"],["clock",null],
		["sky_timer",NAN],["sky_timer",INF],["sky_timer",-0.1],["sky_timer","145"],["sky_timer",false]]
	var index:=0
	for pair in values:
		index+=1
		var field:String=pair[0]
		var label:="%s=%s"%[field,str(pair[1])]
		var writer=Session.new();writer.reset();writer.save_path=folder.path_join("case_%d.sav"%index)
		writer.d.weather=3
		writer.d.clock=23.75
		writer.d.sky_timer=3600.
		writer.d.money=321.
		ck(writer.write_save(),"write good "+label)
		writer.d[field]=pair[1];writer.d.money=654.
		ck(writer.write_save() and FileAccess.file_exists(writer.save_path+".bak"),"write corrupt primary with previous backup "+label)
		var backup_sha:=FileAccess.get_sha256(writer.save_path+".bak")
		var primary_sha:=FileAccess.get_sha256(writer.save_path)
		var reader=Session.new();reader.reset();reader.save_path=writer.save_path
		var loaded:bool=reader.load_save()
		ck(loaded and reader.from_backup,"fallback to valid backup "+label)
		ck(is_same(reader.d.weather,3) and is_same(reader.d.clock,23.75) and is_same(reader.d.sky_timer,3600.) and is_same(reader.d.money,321.),"recover exact weather and economy "+label)
		ck(backup_sha==FileAccess.get_sha256(writer.save_path+".bak") and primary_sha==FileAccess.get_sha256(writer.save_path),"read alone leaves both untouched "+label)
		if loaded and reader.from_backup:
			ck(reader.write_save(),"repair primary after backup "+label)
			ck(backup_sha==FileAccess.get_sha256(writer.save_path+".bak"),"repair preserves good backup "+label)
			var again=Session.new();again.reset();again.save_path=writer.save_path
			ck(again.load_save() and not again.from_backup and again.d.weather==3 and again.d.money==321.,"repaired primary loads "+label)
		# Corrupt save without backup must fail (never become a valid active session).
		writer.save_path=folder.path_join("badonly_%d.sav"%index)
		ck(writer.write_save(),"bad-only synthetic write")
		var empty=Session.new();empty.reset();empty.save_path=writer.save_path
		ck(not empty.load_save(),"reject corrupt primary without backup "+label)
	# Valid normal domain, including timer overrides used by regression tools.
	for weather in range(4):
		var valid:Dictionary=baseline.duplicate(true)
		valid.weather=weather;valid.clock=0 if weather%2==0 else 23.9999
		valid.sky_timer=0 if weather<2 else 3600.
		var writer=Session.new();writer.reset();writer.d=valid
		writer.save_path=folder.path_join("valid_%d.sav"%weather)
		ck(writer.write_save(),"normal valid write %d"%weather)
		var reader=Session.new();reader.reset();reader.save_path=writer.save_path
		ck(reader.load_save() and not reader.from_backup and reader.d.weather==valid.weather and reader.d.clock==valid.clock and reader.d.sky_timer==valid.sky_timer,"all valid values preserved %d"%weather)
	# Older format: missing weather fields use exactly the reset defaults.
	var legacy=Session.new();legacy.reset();legacy.save_path=folder.path_join("older.sav")
	for field in ["weather","clock","sky_timer"]:legacy.d.erase(field)
	ck(legacy.write_save(),"write old missing-field snapshot")
	var restored=Session.new();restored.reset();restored.save_path=legacy.save_path
	ck(restored.load_save() and not restored.from_backup,"load older missing-field snapshot")
	ck(restored.d.weather==baseline.weather and restored.d.clock==baseline.clock and restored.d.sky_timer==baseline.sky_timer,"older snapshot reset defaults")
	print("WEATHER_SAVE_GUARD ",checks," FAILED ",bad)
	quit(int(bad>0))
