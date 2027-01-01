extends "res://tests/halts_run.gd"
## Прослушивание предметов восьми дворов. Отдельный профиль и только
## Dummy. Для записи с правильным темпом нужны --write-movie и --fixed-fps 60.
## Ускоренный контроль самих событий доступен в режиме -- logic.
const Mixer=preload("res://audio/mixer.gd")
const VISITS:=[
	[["chute","#","#"]],
	[["bench","reverse"],["foot_a","solid"],["plank","lay"],["foot_b","#","#","#","wedge"]],
	[["bus","turn_bus","turn_bus","turn_bus","send_bus","turn_bus","send_bus"]],
	[["winch","down","up","down"],["cradle","down","snap","focus","snap"]],
	[["tins","left_tin","right_tin","old","new"],["feed","flip0","dark","flip1","flip2"]],
	[["photos","cw","minus","ccw","ccw","ccw","plus","plus","align"],["tripod","left_leg","right_leg"]],
	[["vents","vent2","vent2","vent2","test","vent1","vent0","vent1","test"]],
	[["lens","beam0","zero","beam1","beam2","beam2","beam2","shine"],["arkady","frame"]]]
var record:=AudioEffectRecord.new()
var used:={}
var events:=[]
var timing:=[]
var start:=0
var trace:=false
var capture:=false
var pace:=0

func _go()->void:
	if AudioServer.get_driver_name()!="Dummy" or (args.is_empty() or not args[0].is_valid_identifier()):
		printerr("Только --audio-driver Dummy, затем -- имя_опыта")
		quit(2)
		return
	capture=args[0]!="logic"
	folder="user://listening/"+args[0]+"/"
	profile=folder
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.music=.0
	game.prefs.opts.voice=.94
	game.configure()
	run.save_path=profile+"route.sav"
	game.audio.setup(game.prefs.opts,false)
	game.audio.music.stop()
	run.sound.connect(_cue)
	expect(game.begin(false),"Начало")
	await step(12)
	if capture:AudioServer.add_bus_effect(0,record)
	for n in 8:
		game.travel(H.SPOTS[n],-1,true)
		await step(14)
		_bind()
		events=[]
		timing=[]
		if capture:record.set_recording_active(true)
		start=Engine.get_process_frames()
		await step(10)
		trace=true
		for row in VISITS[n]:
			await _sample(row)
			if failures:break
		trace=false
		await step(29)
		if capture:await _store(n)
		if failures:break
		expect(halt.state.done,"Закончено дело № %03d"%(H.SPOTS[n]+1))
		if game.ui.page!="":game.close_menu()
		var old:=events.duplicate()
		await _middle(n,"after")
		await step(117 if n==0 else 8)
		expect(halt.state.done and events==old,"Не повторяются звуки после загрузки")
		print("Двор ",n," · ",events)
		if failures:break
	if capture:AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	if not failures:
		for id in Mixer.AT_STOP:expect(used.has(id),"Есть в записи "+id)
		await _silent()
	print("YARD_LISTEN mode=",args[0]," sample_count=",used.size()," actions=",count," checks=",checks," errors=",failures)
	for p in game.audio.pool+game.audio.loops.values()+[game.audio.music]:
		p.stop()
		p.stream=null
	game.queue_free()
	# Даём аудиопотоку закончить текущий буфер и вернуть ссылки.
	for j in 16:
		await process_frame
		if not render:OS.delay_msec(9)
	quit(1 if failures>0 else 0)

func _cue(raw:String)->void:
	if not raw.begins_with("yard_"):return
	var id:=raw.trim_prefix("yard_")
	events.append(id)
	used[id]=true
	expect(trace,"Событие внутри осмотра "+id)
	expect(Mixer.AT_STOP.has(id),"У предмета есть запись "+id)
	if not Mixer.AT_STOP.has(id):return
	var clip:AudioStreamWAV=game.audio.bank[raw]
	expect(clip.resource_name==Mixer.AT_STOP[id][0],"Верный источник "+id)
	var p:AudioStreamPlayer=game.audio.pool[posmod(game.audio.cursor-1,game.audio.pool.size())]
	expect(p.stream==clip,"Звучит в игре "+id)
	pace=ceili(60.*clip.get_length()/p.pitch_scale)+12
	timing.append([(Engine.get_process_frames()-start)/60.,id,clip.resource_name])

func _sample(row:Array)->void:
	var key:String=row[0]
	var opened:=false
	for action in row.slice(1):
		if failures:return
		if action=="#":
			await _chip(key)
			continue
		if not opened:
			await open(key)
			await step(12)
			opened=true
		var amount:=events.size()
		await answer(action)
		expect(events.size()==amount+1 and events.back()==action,"Однократный контакт "+action)
		await step(pace if capture else 5)
	if key=="chute":
		expect(not events.has("sack"),"Ещё нет падения")
		game.open_menu("map")
		var before:=events.duplicate()
		await step(30)
		expect(before==events,"На паузе нет новых контактов")
		game.close_menu()
		await step(141)
		expect(events==["hook","slide","sack"],"События следуют за мешком")
		if events.size()==3:
			var diff:float=timing[2][0]-timing[0][0]
			expect(diff>2. and diff<2.2,"Падение с учётом паузы")
	if game.ui.page!="":game.close_menu()

func _store(n:int)->void:
	record.set_recording_active(false)
	await step(3)
	var wave:=record.get_recording()
	if not expect(wave!=null,"Записан двор "+str(n)):return
	var path:=ProjectSettings.globalize_path(folder+"yard%d"%n)
	expect(wave.save_to_wav(path+".wav")==OK,"Сохранение записи")
	var notes:=FileAccess.open(path+".json",FileAccess.WRITE)
	notes.store_string(JSON.stringify(timing,"  "))
	notes.close()
	var pcm:=wave.data
	var high:=0
	for k in range(0,pcm.size(),2):
		high=maxi(high,absi(pcm.decode_s16(k)))
	expect(high<32765 and high>256,"Уровень микса")
	print("Запись ",n," · %.3f с · %.2f дБ"%[wave.get_length(),linear_to_db(high/32768.)])

func _silent()->void:
	game.prefs.opts.sound=.0
	game.audio._update_fx()
	for id in Mixer.AT_STOP:game.audio.cue("yard_"+id)
	await step(3)
	for p in game.audio.pool:expect(not p.playing,"Регулятор эффектов установлен на ноль")
