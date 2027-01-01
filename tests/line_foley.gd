extends SceneTree
## Проверка только эффектов планшета. В основной игре эти записи
## существуют в оперативной памяти. Здесь образцы сохраняются в user://.
## Запускать с --headless --audio-driver Dummy без --fixed-fps.
const Mixer=preload("res://audio/mixer.gd")
const Foley=preload("res://story/line_foley.gd")
const BUS="Приборы путевой связи"
const RATE=Foley.RATE
var f:=Foley.new()
var checks:=0
var faults:=0
var report:={}
var mixer:=Mixer.new()
var capture:=AudioEffectCapture.new()

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	call_deferred("_start")

func _require(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		faults+=1
		if faults<16:printerr("Ошибка · ",msg)

func _stats(bytes:PackedByteArray,channels:int,start:float=.0,span:float=11.,ear:=0)->Dictionary:
	var first:=roundi(start*RATE)
	var last:=mini(bytes.size()/(2*channels),first+roundi(span*RATE))
	var square:=.0
	var peak:=.0
	var total:=.0
	for i in range(first,last):
		var v:=bytes.decode_s16(2*(i*channels+ear))/32768.
		square+=v*v
		total+=v
		peak=maxf(absf(v),peak)
	var n:=maxi(1,last-first)
	return {"peak":peak,"rms":sqrt(square/n),"dc":total/n}

func _onsets()->void:
	# Позиции и длины штрихов из ui/line_audio.gd при скорости 200 пкс/с.
	for name in ["horn","kettle"]:
		var marks:=[[196,124]] if name=="horn" else [[196,24],[288,90],[450,14],[498,11],[530,8],[550,5]]
		for x in range(-5,6):
			var clip:=f.clip(name,x)
			var bytes:=clip.data
			_require(clip.stereo and clip.mix_rate==RATE and absf(clip.get_length()-3.55)<.0001,"ширина дорожки")
			for point in marks:
				var pos:float=point[0]/200.
				var span:float=point[1]/200.
				for ear in 2:
					var z:float=pos+x*ear*.14
					var s:=_stats(bytes,2,z,minf(span,.06),ear)
					_require(s.peak>.025 and s.peak<.86,"импульс %s/%d у %.3f с, %.4f"%[name,x,z,s.peak])
					if x==0 and point[0] in [196,288]:
						var quiet:=_stats(bytes,2,z-.03,.03,ear)
						var stop:=_stats(bytes,2,z+span,.04,ear)
						_require(quiet.peak==.0 and stop.peak==.0,"границы свиста и сигнала")
			if x!=0:
				var at:=.98+minf(.0,x*.14)
				var left:float=_stats(bytes,2,at,.09,0).rms
				var right:float=_stats(bytes,2,at,.09,1).rms
				_require((left>right*2.) if x>0 else (right>left*2.),"сдвиг и сторона микрофона")
		var raw:=f.clip(name,0).data
		if name=="kettle":
			var close:float=Foley.MESSAGE_END/Foley.SCAN
			var left:=_stats(raw,2,close+.03,.45,0)
			var right:=_stats(raw,2,close+.03,.45,1)
			_require(right.rms>.0006 and left.rms<right.rms*.33,"Конец сообщения и продолжение записи")
			var prev:=1.
			for z in [2.25,2.49,2.65,2.75]:
				var s:=_stats(raw,2,z,.031)
				_require(s.rms<prev and s.rms>.013,"затухание отскока %.2f = %.4f"%[z,s.rms])
				prev=s.rms
	var key0:=_stats(f.clip("key0").data,1,.12,.038)
	var key1:=_stats(f.clip("key1").data,1,.12,.038)
	_require(key0.rms<.002 and key1.rms>.018,"разная длительность нажатия")
	var film:=f.clip("motion")
	var before:=_stats(film.data,1,4.31,.45)
	var horn:=_stats(film.data,1,5.08,.54)
	_require(absf(film.get_length()-9.5)<.0001 and horn.rms>before.rms*2.7,"гудок у пятой секунды движения")
	for t in [.18,.55,1.56,1.88,2.2]:
		_require(_stats(f.clip("echo").data,1,t,.062).rms>.029,"ответ из трубы")
	for t in [.58,1.36]:
		_require(_stats(f.clip("shovel").data,1,t,.056).rms>.021,"два удара у лампы")
	_require(f.clip("back").data!=f.clip("forward").data,"обратная протяжка")

func _clips()->void:
	for k in ["horn","kettle","phone","key0","key1","telegraph","unplug","lights","pipe0","pipe1","echo","glass","shovel","motion","rewind","back","forward"]:
		var tick:=Time.get_ticks_usec()
		var wav:=f.clip(k)
		var time:float=(Time.get_ticks_usec()-tick)*.001
		var bytes:=wav.data
		var step:=2 if wav.stereo else 1
		var stat:=_stats(bytes,step)
		stat.ms=time
		stat.duration=wav.get_length()
		stat.bytes=bytes.size()
		report[k]=stat
		print("%-12s   %.2f мс   %.2f с   пик %.2f дБ   средний %.2f дБ"%[k,time,stat.duration,linear_to_db(stat.peak),linear_to_db(stat.rms)])
		_require(stat.peak<.86 and stat.peak>.072 and absf(stat.dc)<.003,"границы уровня "+k)
		_require(absf(bytes.decode_s16(0))<8 and absf(bytes.decode_s16(bytes.size()-2))<8,"переходы через ноль "+k)
		_require(f.clip(k)==wav,"повтор без пересборки "+k)
	_onsets()

func _sample(file:String,segments:Array)->void:
	var source:=PackedByteArray()
	var gap:=PackedByteArray()
	gap.resize(roundi(.135*RATE)*4)
	for row in segments:
		var snd:=f.clip(row[0],row[1])
		var raw:=snd.data
		var first:=roundi(row[2]*RATE)
		var last:=mini(roundi(row[3]*RATE),raw.size()/(4 if snd.stereo else 2))
		source.append_array(gap)
		if snd.stereo:source.append_array(raw.slice(first*4,last*4))
		else:
			var sub:=PackedByteArray()
			sub.resize((last-first)*4)
			for i in range(first,last):
				var s:=raw.decode_s16(i*2)
				sub.encode_s16((i-first)*4,s)
				sub.encode_s16((i-first)*4+2,s)
			source.append_array(sub)
	source.append_array(gap)
	var sample:=Foley._stream(source,true)
	_require(sample.save_to_wav("user://"+file+".wav")==OK,"сохранение образца "+file)

func _reset()->void:
	f.stop()
	for p in mixer.pool:p.stop()
	await create_timer(.125).timeout
	capture.clear_buffer()

func _capture(label:String)->float:
	var buf:=capture.get_buffer(capture.get_frames_available())
	var acc:=.0
	var peak:=.0
	for s in buf:
		peak=maxf(maxf(peak,absf(s.x)),absf(s.y))
		acc+=s.length_squared()
	var rms:=sqrt(acc/(2.*maxi(1,buf.size())))
	_require(buf.size()>900 and peak<.85,"снимок шины "+label)
	print("Шина · ",label," · пик ",snappedf(peak,.00001)," · средний ",snappedf(rms,.00001))
	report[label]={"rms":rms,"peak":peak,"frames":buf.size()}
	return rms

func _panel()->bool:
	# Декорации и инструменты работают в test_mode. Подключаем только
	# звуки планшета к измеряемой шине, музыка и окружение не запускаются.
	var scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.run.save_path="user://line_foley.sav"
	scene.prefs.save_path="user://line_foley.cfg"
	scene.prefs.opts.autosave=false
	_require(scene.begin(false),"новая партия для стенда")
	var q=scene.dispatch
	q.foley.bind(mixer)
	q.open("archive")
	q.replaying=true
	var elapsed:float=scene.run.d.elapsed
	var money:float=scene.run.d.money
	var sound=q.foley
	var work=Foley.W
	var event:=work.new_board(8,work.ORDER[8].find("kettle"))
	q._place(event)
	_require(scene.ui.page=="line" and sound._player.playing and sound._current==sound.clip("kettle",2),"совмещение при входе")
	_require(q.seeking==q.timer and q.stop_after==3.55,"курсор планшета")
	await create_timer(.11).timeout
	q.handle("line_move",-1)
	_require(sound._current==null and q.seeking<0.,"остановка на сдвиге")
	q.handle("line_move",-1)
	q.handle("line_audio",null)
	_require(event.x==0 and sound._current==sound.clip("kettle",0) and q.seeking==q.timer,"повтор после совмещения")
	q._place(work.new_board(4,work.ORDER[4].find("telegraph")))
	_require(sound._current==null,"свой ключ ждёт команду")
	q.handle("line_pick",0)
	_require(sound._current==sound.clip("key0"),"короткое нажатие")
	q.handle("line_pick",1)
	_require(sound._current==sound.clip("key1"),"длинное нажатие")
	q.handle("line_audio",null)
	_require(sound._current==sound.clip("telegraph"),"прослушивание позывного")
	q.handle("line_pick",-1)
	_require(sound._player==null,"сброс набора прерывает передачу")
	q._place(work.new_board(6,work.ORDER[6].find("knock")))
	q.handle("line_pick",0)
	_require(sound._current==sound.clip("pipe0"),"удар по трубе")
	q._place(work.new_board(10,work.ORDER[10].find("motion")))
	_require(sound._current==sound.clip("motion"),"движение плёнки")
	# Только для испытания звука задаём доступ к просмотру старой записи.
	# Прохождение сюжета и условия наград проверяются отдельно.
	q.state().credits=true
	q.tick(5.08-q.timer)
	_require(scene.save_game(),"запись партии посреди показа")
	_require(scene.begin(true) and not scene.run.from_backup,"открытие сохранённой плёнки")
	await create_timer(.14).timeout
	_require(q.kind()=="motion" and sound._player!=null and sound._player.get_playback_position()>5.08,"проектор и гудок восстановлены")
	q._place(work.new_board(10,work.ORDER[10].find("rewind")))
	q.handle("line_move",-1)
	_require(sound._current==sound.clip("back"),"протяжка назад")
	q.handle("line_move",1)
	_require(sound._current==sound.clip("forward"),"протяжка вперёд")
	q.handle("line_pick",3)
	_require(sound._current==sound.clip("back"),"выбор предыдущего кадра мышью")
	q.handle("line_pick",6)
	_require(sound._current==sound.clip("forward"),"выбор следующего кадра мышью")
	q._place(work.new_board(8,work.ORDER[8].find("horn")))
	await create_timer(.12).timeout
	scene.open_menu("pause")
	_require(sound._player==null and sound._current==null,"при выходе в паузу плёнка остановлена")
	_require(scene.run.d.elapsed==elapsed and scene.run.d.money==money,"смена ленты без движения экономики")
	scene.queue_free()
	await process_frame
	await process_frame
	return true

func _live()->void:
	var index:=AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index,BUS)
	AudioServer.set_bus_volume_db(index,-80.)
	capture.buffer_length=12.
	AudioServer.add_bus_effect(index,capture)
	mixer._effect_pool()
	for p in mixer.pool:p.bus=BUS
	mixer._sound_level=.0
	mixer.prefs.sound=1.
	await _reset()
	f.play("kettle",0)
	await create_timer(3.21).timeout
	_require(_capture("kettle_fx")>.014,"есть запись чайника")
	await _reset()
	f.play("horn",2)
	mixer.prefs.sound=.25
	mixer._update_fx()
	_require(absf(f._player.volume_db-linear_to_db(.25))<.001,"изменение громкости во время записи")
	mixer.prefs.sound=.0
	mixer._update_fx()
	_require(not f._player.playing,"заглушить на нуле")
	mixer.prefs.sound=1.
	await _reset()
	f.play("motion")
	f.resume_motion(5.08)
	await create_timer(.293).timeout
	_require(f._player.get_playback_position()>=5.16,"перемотка в середину гудка")
	_require(_capture("resumed")>.052,"гудок сразу после загрузки на отметке 5,08")
	await _reset()
	f.play("motion")
	f.resume_motion(8.82)
	await create_timer(.225).timeout
	_require(f._player.get_playback_position()>=8.90,"продолжение у конца плёнки")
	_require(_capture("late")<.050,"без повторного гудка после уже пройденного переезда")
	f.play("motion")
	f.resume_motion(9.5)
	_require(f._player==null,"за последним кадром нет звука")
	f.play("motion")
	await create_timer(.22).timeout
	var p=f._player
	paused=true
	await create_timer(.23,true).timeout
	_require(p.stream_paused,"пауза шины вместе с деревом")
	paused=false
	await create_timer(.12).timeout
	_require(p.playing and not p.stream_paused,"выход из паузы")
	await _reset()
	for i in 12:
		f.play("kettle",i%7-3)
		f.press("telegraph",i%2)
		f.step(1 if i%2 else -1)
		await create_timer(.022).timeout
	f.play("lights")
	await create_timer(.32).timeout
	_require(_capture("changes")>.005,"ручная протяжка и сигналы после быстрых смен")
	f.stop()
	await create_timer(.15).timeout
	capture.clear_buffer()
	await create_timer(.23).timeout
	_require(_capture("after_stop")<.00001,"затихание при уходе со страницы")
	f.play("motion")
	p=f._player
	# Тот же голос занял другой эффект игры. Смена экрана не обрывает его.
	mixer.cursor=mixer.pool.find(p)
	for speaker in mixer.pool:
		if speaker==p:continue
		speaker.stream=f.clip("motion")
		speaker.volume_db=-81.
		speaker.play()
	mixer.bank["__test_unrelated"]=f.clip("key1")
	var other=mixer.play("__test_unrelated")
	f.stop()
	_require(other==p and other.playing,"переиспользованный голос не погашен")
	for speaker in mixer.pool:
		speaker.stop()
		speaker.stream=null
	_require(not mixer.bank.has(Foley.ALIAS),"в банке не остаются записи")
	await create_timer(.136).timeout
	if "panel" in OS.get_cmdline_user_args():
		capture.clear_buffer()
		_require(await _panel(),"прогон планшета до выхода")
	_require(capture.get_discarded_frames()==0,"нет пропущенных кадров шины")
	AudioServer.remove_bus(index)

func _start()->void:
	if DisplayServer.get_name()!="headless":
		printerr("Только на отдельном стенде с --headless --audio-driver Dummy")
		quit(2)
		return
	root.add_child(mixer)
	mixer.setup({"sound":.76},true)
	f.bind(mixer)
	f.play("motion")
	f.resume_motion(4.5)
	_require(f._cache.is_empty(),"нет загрузки при отключённом микшере")
	mixer.disabled=false
	mixer.prefs.sound=.0
	f.play("horn")
	_require(f._cache.is_empty(),"нет загрузки при нулевой громкости")
	var args:=OS.get_cmdline_user_args()
	_clips()
	if "samples" in args:
		_sample("instruments",[["kettle",0,.85,3.05],["horn",0,.77,1.74],["key0",0,.0,.20],["key1",0,.0,.30],["pipe0",0,.0,.38],["glass",0,.24,.70],["motion",0,4.75,6.65],["back",0,.0,.16],["forward",0,.0,.16]])
		_sample("alignment",[["kettle",2,.82,3.55],["kettle",0,.82,3.55]])
		_sample("phone",[["phone",0,.0,2.4]])
	if not "quick" in args:await _live()
	f.stop()
	mixer.queue_free()
	await process_frame
	await process_frame
	var file:=FileAccess.open("user://line_readings.json",FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"checks":checks,"faults":faults,"results":report},"\t"))
		file.close()
	print("Измерения ",OS.get_user_data_dir())
	print("Проверок %d, ошибок %d"%[checks,faults])
	quit(2 if faults else 0)
