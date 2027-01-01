extends "res://tests/chapter_flow.gd"
## Монтажный прогон без музыки. Входы в эпизоды подготовлены, время и
## громкость берутся из проекта. Пишем лишь выход тестового микшера.
var take:=AudioEffectRecord.new()
var device:=0
var created:=0
var start_frame:=0
var synced:=false
var anchors:={}
var last_frame:=""
var cue:={}
var scene_names:=[]
var test_sample:=false
var spoken_frames:=0
var caption_frames:=0
var front:=0

func _inspect()->void:
	if not (m.caption if m.cinematic else m.channel.caption).is_empty():caption_frames+=1
	for slot in [0,1]:
		if m.sound.pools[slot].stream!=null:spoken_frames+=1
	for j in range(2,m.sound.pools.size()):
		if m.sound.pools[j].playing:
			front+=1
			break

func _stamp(tag:String,elapsed:=.0):
	var t:float=float(Time.get_ticks_usec()-created)*1.e-6
	if synced:t=(Engine.get_process_frames()-start_frame)/60.
	t-=elapsed
	var schedules:Dictionary=Ch.Cuts.WORDS if m.cinematic else m.channel.LINES
	var rows:Array=schedules.get(tag,[])
	# В фильме и эфире есть одноимённые участки. Храним оба начала.
	var key:String=tag if not anchors.has(tag) else "radio_"+tag
	anchors[key]={"start":t,"lines":[]}
	for line in rows:
		if line.size()>4:anchors[key].lines.append([line[4],line[0],line[1]])
	cue[tag]=t
	print("%.3f   "%t,tag)

func _keyframes():
	var v:Dictionary=run.d.chapter
	# Все четыре повтора доступны для контроля монтажа.
	v.ribbon=true
	Ch.finish(run.d,"switch",false)
	for i in [6,20,52]:Ch.expose(run.d,i,"bot")
	Ch.finish(run.d,"phone",false)
	run.d.chapter.receiver=1
	Ch.finish(run.d,"exchange",false)
	v.radio=[]
	for id in Ch.CLIPS:
		m.start(id,true)
		while m.cinematic:
			_inspect()
			if m.shot!=last_frame:
				last_frame=m.shot
				_stamp(last_frame)
				scene_names.append(last_frame)
				if test_sample and m.shot=="level":return
			await process_frame
		await frames(9)
	scene.close_menu()
	var ids:=["catch","safe","far","water","wheels","board","fault","letter","red","closed","found","load","fork","tape","complete","local","line","lead"]
	for id in ids:
		v.heard.erase(id)
		Ch.offer(run.d,id)
	while not v.radio.is_empty():
		_inspect()
		var label:String=v.radio.front()
		# Готовый к выдаче вызов бывает в очереди до конца паузы.
		# Время отсчитываем от старта самих субтитров и звука.
		if last_frame!=label and m.channel.current==label and v.cursor>0.:
			last_frame=label
			_stamp(last_frame,v.cursor)
		await process_frame
	await frames(10)
	check(scene_names.size()==32,"четыре сцены целиком")
	for id in ids:
		check(anchors.has("radio_"+id if id in scene_names else id),"время начала эфира "+id)

func go():
	_setup("mix")
	test_sample=args.has("sample")
	scene.prefs.opts.autosave=false
	scene.prefs.opts.music=.0
	scene.prefs.opts.voice=.94
	scene.audio.setup(scene.prefs.opts,false)
	scene.audio.music.stop()
	scene.begin()
	synced=OS.has_feature("movie") or args.has("synced")
	Engine.max_fps=0 if synced else 60
	await frames(15)
	check(AudioServer.get_driver_name()=="Dummy" or OS.has_feature("movie"),"только внутреннее устройство")
	if bad>0:
		await _end_run()
		return
	device=AudioServer.get_bus_index("Master")
	AudioServer.add_bus_effect(device,take)
	take.set_recording_active(true)
	created=Time.get_ticks_usec()
	start_frame=Engine.get_process_frames()
	await _keyframes()
	_stamp("stop")
	take.set_recording_active(false)
	await frames(6)
	var wave:=take.get_recording()
	var output:="user://mix/" if "private" in args else "res://.cache/contact140/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var file:=output+("sample" if test_sample else "mix")
	print("MIX captions=",caption_frames," effects=",front," speech=",spoken_frames," · ",ProjectSettings.globalize_path(file))
	check(spoken_frames==0,"речевые дорожки не запускались")
	for code in m.sound.saved:
		check(code!="broken" and not (code.begins_with("v") and code.substr(1).is_valid_int()),"в кэше нет речи "+code)
	check(front>0 and (test_sample or caption_frames>800),"есть предметные звуки и субтитры")
	if wave!=null:
		print("Запись ",wave.get_length()," с   ",wave.mix_rate," Гц")
		check(wave.get_length()>3.,"записаны звуковые кадры")
		check(wave.save_to_wav(ProjectSettings.globalize_path(file+".wav"))==OK,"запись микса")
		var out:=FileAccess.open(file+".json",FileAccess.WRITE)
		out.store_string(JSON.stringify(cue,"\t",false))
		out.close()
		var rows:=FileAccess.open(file+"_cues.json",FileAccess.WRITE)
		rows.store_string(JSON.stringify(anchors,"\t",false))
		rows.close()
		if synced:check(absf(wave.get_length()-cue.stop)<.1,"аудиодорожка совпала с монтажом в пределах 100 мс")
	else:check(false,"нет экспортируемых кадров")
	AudioServer.remove_bus_effect(device,AudioServer.get_bus_effect_count(device)-1)
	await _end_run()
