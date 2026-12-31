extends "res://tests/field_audio.gd"
## Сигналы лебёдки и нагрузка одновременного применения «Якоря» и отбойника.
func _test() -> void:
	seed(88805)
	directory="user://field_hook_sound_%s/"%Time.get_datetime_string_from_system(true).replace(":","-")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	print("Данные ",ProjectSettings.globalize_path(directory))
	mixer=Mixer.new()
	root.add_child(mixer)
	mixer.setup({"sound":1.},true)
	mixer._effect_pool()
	mixer.disabled=false
	for player in mixer.pool:player.bus=BUS
	for key in Mixer.CUES:
		if not key.begins_with("winch_"):continue
		await _clear()
		mixer.cue(key)
		var clip:Array=Mixer.CUES[key]
		await create_timer(.081+mixer.bank[clip[0]].get_length()/clip[1]).timeout
		_store(key,86)
		if readings[key].rms< -38.:
			printerr("Тихий эффект ",key)
			failures+=1
	for cycle in 3:
		await _clear()
		var drive:String=["winch_drive","winch_fast","winch_rapid"][cycle]
		var step:float=[.19,.135,.095][cycle]
		mixer.cue("winch_cast")
		await create_timer(.063).timeout
		mixer.cue("winch_bite")
		mixer.cue("winch_hammer")
		for i in 16:
			mixer.cue(drive)
			if i==1:mixer.cue("winch_magnet")
			if i%5==2:mixer.swing(5,.25,false)
			if i%5==3:
				mixer.hit(5,135.,4,false)
				mixer.step(false)
			await create_timer(step).timeout
		mixer.cue("winch_lock")
		await create_timer(.17).timeout
		mixer.cue("winch_release")
		mixer.cue("winch_sling")
		await create_timer(.73).timeout
		_store("mixed_%d"%cycle)
	await _clear()
	mixer.prefs.sound=.0
	for key in Mixer.CUES:
		if key.begins_with("winch_"):mixer.cue(key)
	await create_timer(.18).timeout
	for p in mixer.pool:
		if p.playing:failures+=1
		p.stream=null
	if capture.get_discarded_frames()>0:failures+=1
	mixer.queue_free()
	await create_timer(.15).timeout
	print("Проверено звуков и миксов ",readings.size()," · ошибок ",failures)
