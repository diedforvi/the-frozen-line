extends SceneTree
## Проверка только игровых эффектов. Вывод идёт на виртуальную шину
## внутри процесса. Плеер музыки и системное аудиоустройство не нужны.
const Mixer=preload("res://audio/mixer.gd")
const C=preload("res://core/catalog.gd")
const Mining=preload("res://core/mining.gd")
const BUS="Проверка инструментов"
var capture:=AudioEffectCapture.new()
var sample_rate:=0
var channel:=0
var mixer
var failures:=0
var directory:=""
var readings:Dictionary={}

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	sample_rate=roundi(AudioServer.get_mix_rate())
	channel=AudioServer.bus_count
	AudioServer.add_bus(channel)
	AudioServer.set_bus_name(channel,BUS)
	AudioServer.set_bus_volume_db(channel,-80.)
	capture.buffer_length=8.
	AudioServer.add_bus_effect(channel,capture)
	# Под нагрузкой виртуальный драйвер получает первый блок позже кадра.
	for i in 90:
		if capture.get_frames_available()>=2048: break
		await process_frame
	print("Частота ",sample_rate," Гц, наблюдаемых кадров ",capture.get_frames_available())
	if capture.get_frames_available()==0:
		printerr("Захват микса недоступен")
		quit(2)
		return
	if "seek" in OS.get_cmdline_user_args():
		await _probe()
	else:
		await _test()
	AudioServer.remove_bus(channel)
	quit(failures)

func _test() -> void:
	seed(74111)
	directory="user://field_audio_%s/" % Time.get_datetime_string_from_system(true).replace(":","-")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	print("Данные ",ProjectSettings.globalize_path(directory))
	mixer=Mixer.new()
	root.add_child(mixer)
	mixer.setup({"sound":1.},true)
	mixer._effect_pool()
	mixer.disabled=false
	for player in mixer.pool: player.bus=BUS
	for cue in ["station","radio"]:
		await _clear()
		mixer.cue(cue)
		await create_timer(2.64).timeout
		_store(cue)
		if readings[cue].rms< -36. or readings[cue].rms> -23.: failures+=1
	for id in 10:
		await _clear()
		mixer.hit(id,[4.,11.,40.,38.,112.,95.,430.,705.,1450.,3550.][id],0,false)
		await create_timer(maxf(1.,C.TOOLS[id][2]+.35)).timeout
		_store("single_%d"%id)
	if "short" not in OS.get_cmdline_user_args():
		for id in range(-1,10):
			var tool:=maxi(0,id)
			var span:=Mining.duration(tool,true)
			await _clear()
			mixer.swing(tool,span,true,id<0)
			await create_timer(span*.4).timeout
			mixer.hit(tool,36.,0,true,id<0)
			await create_timer(maxf(.64,span*.64)).timeout
			_store("edge" if id<0 else "second_%d"%id,roundi(span*400.)+90)
	if "short" not in OS.get_cmdline_user_args():
		for id in 10:
			await _clear()
			var t:=0.
			var n:=0
			while t<4.9:
				var alternate:=n%5==1
				var length:=Mining.duration(id,alternate)
				# Пауза постепенно убывает с 360 мс до нуля.
				var gap:=length+maxf(.0,.36-t*.18)
				mixer.swing(id,length,alternate)
				await create_timer(length*.4).timeout
				mixer.hit(id,4.+n*9.,n%6,alternate)
				# Ещё один голос одновременно с ударом.
				mixer.step(false)
				await create_timer(gap-length*.4).timeout
				t+=gap
				n+=1
			await create_timer(.48).timeout
			_store("repeat_%d"%id,roundi(Mining.duration(id,false)*400.)+90)
			print("  ",C.TOOLS[id][0],"  ударов ",n)
		await _stress()
	await _clear()
	mixer.prefs.sound=0.
	mixer.hit(9,65.,0,false)
	mixer.cue("station")
	mixer.cue("radio")
	mixer.swing(7,.35,false)
	await create_timer(.24).timeout
	var quiet:=capture.get_buffer(capture.get_frames_available())
	for pair in quiet:
		if pair.length_squared()>1.e-10:
			printerr("Не сработал ползунок громкости")
			failures+=1
			break
	if capture.get_discarded_frames()>0:
		printerr("Переполнение буфера ",capture.get_discarded_frames())
		failures+=1
	# Возврат ползунка с нуля и запуск звука в одном кадре.
	mixer._update_fx()
	mixer.prefs.sound=.76
	var first:AudioStreamPlayer=mixer.play("lever",1.,-7.)
	mixer._update_fx()
	mixer.prefs.sound=.35
	var second:AudioStreamPlayer=mixer.play("lever",1.,-7.)
	mixer._update_fx()
	for voice in [first,second]:
		if absf(voice.volume_db-(-7.+linear_to_db(.35)))>.01:
			printerr("Громкость применена дважды ",voice.volume_db)
			failures+=1
	mixer.prefs.sound=0.
	mixer._update_fx()
	if first.playing or second.playing: failures+=1
	for player in mixer.pool:
		player.stop()
		player.stream=null
	mixer.queue_free()
	await create_timer(.14).timeout
	print("Ошибок ",failures)

func _stress() -> void:
	# Верхние значения четырёх фоновых каналов одновременно, поверх них
	# серия ударов с минимальной паузой, шаги и каскад обломков.
	await _clear()
	var background:Array[AudioStreamPlayer]=[]
	for item in [["blizzard",.67,1.16],["kettle",.62,.96],["belt",.58,.91],["motor",.57,1.35]]:
		var p:=AudioStreamPlayer.new()
		p.bus=BUS
		root.add_child(p)
		p.stream=mixer._fetch(item[0])
		p.volume_db=linear_to_db(item[1])
		p.pitch_scale=item[2]
		p.play(.25)
		background.append(p)
	mixer.cue("station")
	for id in [5,5,5,5,5,5,7,7,7,6,9,8,9]:
		var span:=Mining.duration(id,false)
		if id==6: mixer.cue("radio")
		mixer.swing(id,span,false)
		await create_timer(span*.4).timeout
		mixer.hit(id,2500.,4,false)
		mixer.step(false)
		await create_timer(span*.6).timeout
	_store("background")
	for p in background:
		p.stop()
		p.queue_free()

func _clear() -> void:
	for p in mixer.pool: p.stop()
	await create_timer(.12).timeout
	capture.clear_buffer()

func _store(key:String,delay:=80) -> void:
	var data:=capture.get_buffer(capture.get_frames_available())
	var stats:=_report(data)
	print(key," ",stats)
	if stats.peak>=-2. or stats.peak< -32. or stats.onset>delay or stats.rms> -14.:
		printerr("Проверить громкость или задержку ",key)
		failures+=1
	readings[key]=stats
	var f:=FileAccess.open(directory+"readings.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(readings,"\t"))
	f.close()
	var raw:=PackedByteArray()
	raw.resize(2*data.size())
	for i in data.size(): raw.encode_s16(i*2,clampi(roundi(data[i].x*32767.),-32768,32767))
	var wav:=AudioStreamWAV.new()
	wav.mix_rate=sample_rate
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.data=raw
	if wav.save_to_wav(directory+key+".wav")!=OK: failures+=1

func _probe() -> void:
	var p:=AudioStreamPlayer.new()
	p.bus=BUS
	root.add_child(p)
	for pair in [["toy",.271],["jack",.111],["drill",.074],["ice0",.024]]:
		var wav:AudioStreamWAV=load("res://audio/"+pair[0]+".wav")
		p.stream=wav
		for offset in [0.,pair[1]]:
			capture.clear_buffer()
			p.play(offset)
			await create_timer(.48).timeout
			p.stop()
			var stats:=_report(capture.get_buffer(capture.get_frames_available()))
			print(pair[0]," формат ",wav.format," смещение ",offset," ",stats)
			await create_timer(.07).timeout
	p.queue_free()

func _report(samples:PackedVector2Array) -> Dictionary:
	var peak:=0.
	var energy:=0.
	var peak_at:=0
	for i in samples.size():
		var pair:=samples[i]
		var magnitude:=maxf(absf(pair.x),absf(pair.y))
		energy+=pair.length_squared()
		if magnitude>peak:
			peak=magnitude
			peak_at=i
	var onset:=0
	for i in samples.size():
		if absf(samples[i].x)>=peak*.18:
			onset=i
			break
	return {"peak":snappedf(linear_to_db(peak),.01),"rms":snappedf(linear_to_db(sqrt(energy/(samples.size()*2.))),.01),
		"onset":roundi(onset*1000./sample_rate),"at":roundi(peak_at*1000./sample_rate)}
