extends "res://tests/chapter_flow.gd"
## Монтажный прогон без музыки. Входы в эпизоды подготовлены, время и
## громкость берутся из проекта. Пишем лишь выход тестового микшера.
var take:=AudioEffectRecord.new()
var device:=0
var created:=0
var last_frame:=""
var cue:={}
var scene_names:=[]
var test_sample:=false

func _stamp(tag:String):
	var t:float=float(Time.get_ticks_usec()-created)*1.e-6
	cue[tag]=t
	print("%.3f   "%t,tag)

func _keyframes():
	var v:Dictionary=run.d.chapter
	# Все три повтора доступны для контроля монтажа.
	v.ribbon=true
	Ch.finish(run.d,"switch",false)
	Ch.finish(run.d,"phone",false)
	v.radio=[]
	for id in ["intro","switch","phone"]:
		m.start(id,true)
		while m.cinematic:
			if m.shot!=last_frame:
				last_frame=m.shot
				_stamp(last_frame)
				scene_names.append(last_frame)
				if test_sample and m.shot=="level":return
			await process_frame
		await frames(9)
	scene.close_menu()
	var ids:=["catch","safe","far","water","wheels","board"]
	for id in ids:
		v.heard.erase(id)
		Ch.offer(run.d,id)
	while not v.radio.is_empty():
		var label:String=v.radio.front()
		if last_frame!=label:
			last_frame=label
			_stamp(last_frame)
		await process_frame
	await frames(10)
	check(scene_names.size()==28,"три сцены целиком")

func go():
	_setup("mix")
	test_sample=args.has("sample")
	scene.prefs.opts.autosave=false
	scene.prefs.opts.music=.0
	scene.audio.setup(scene.prefs.opts,false)
	scene.audio.music.stop()
	scene.begin()
	Engine.max_fps=60
	await frames(15)
	check(AudioServer.get_driver_name()=="Dummy","только внутреннее устройство")
	if bad>0:
		await _end_run()
		return
	device=AudioServer.get_bus_index("Master")
	AudioServer.add_bus_effect(device,take)
	take.set_recording_active(true)
	created=Time.get_ticks_usec()
	await _keyframes()
	_stamp("stop")
	take.set_recording_active(false)
	await frames(6)
	var wave:=take.get_recording()
	var file:="res://.cache/episode/"+("sample" if test_sample else "mix")
	if wave!=null:
		print("Запись ",wave.get_length()," с   ",wave.mix_rate," Гц")
		check(wave.get_length()>3.,"записаны звуковые кадры")
		check(wave.save_to_wav(ProjectSettings.globalize_path(file+".wav"))==OK,"запись микса")
		var out:=FileAccess.open(file+".json",FileAccess.WRITE)
		out.store_string(JSON.stringify(cue,"\t",false))
		out.close()
	else:check(false,"нет экспортируемых кадров")
	AudioServer.remove_bus_effect(device,AudioServer.get_bus_effect_count(device)-1)
	await _end_run()
