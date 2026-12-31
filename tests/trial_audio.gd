extends "res://tests/trial_base.gd"
## Только виртуальный драйвер и две измерительные шины внутри тестовой игры.
## Измеряются уровни. Звуковых файлов на выходе нет.
const TRACKS := ["Двигатель смены","Головка смены"]
var bus_ids:Array[int] = []
var taps:Array[AudioEffectCapture] = []
var voice

func _gauges():
	for name in TRACKS:
		var id := AudioServer.bus_count
		bus_ids.append(id)
		AudioServer.add_bus(id)
		AudioServer.set_bus_name(id,name)
		AudioServer.set_bus_volume_db(id,-80.)
		var capture := AudioEffectCapture.new()
		taps.append(capture)
		capture.buffer_length = 6.
		AudioServer.add_bus_effect(id,capture)
		_check(AudioServer.get_bus_index(name)==id,"внутренняя шина "+name)
	print("  Частота ",AudioServer.get_mix_rate()," Гц")

func _source() -> bool:
	await _frames(3)
	voice = pilot.shift._sound
	if not _check(is_instance_valid(voice),"есть пространственные источники"): return false
	voice.motor.bus = TRACKS[0]
	voice.cutter.bus = TRACKS[1]
	voice.ice.bus = TRACKS[1]
	_check(voice.motor.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"непрерывный цикл мотора")
	_check(voice.motor.stream.loop_end>voice.motor.stream.loop_begin,"верные границы цикла")
	return true

func _read(buffer:PackedVector2Array) -> Vector3:
	var l := .0
	var r := .0
	var peak := .0
	for pair in buffer:
		l += pair.x*pair.x
		r += pair.y*pair.y
		peak = maxf(peak,maxf(absf(pair.x),absf(pair.y)))
	var gain := sqrt((l+r)*.5/maxi(1,buffer.size()))
	return Vector3(linear_to_db(maxf(gain,.0000001)),linear_to_db(maxf(peak,.0000001)),
		linear_to_db(sqrt((l+.0000000001)/(r+.0000000001))))

func _measure(name:String,duration:int,engine:bool,cut:bool) -> Array[Vector3]:
	await _frames(10)
	for probe in taps: probe.clear_buffer()
	var strike:int = voice._stroke
	await _frames(duration)
	if cut:
		# Последний такт выемки может предшествовать первому звуковому
		# блоку. Оставляем время хотя бы на одну настоящую атаку.
		for i in 145:
			if voice._stroke!=strike: break
			await physics_frame
		_check(voice._stroke!=strike,"произошёл контакт")
		await _frames(24)
	var scores:Array[Vector3] = []
	for i in 2:
		var n := taps[i].get_frames_available()
		_check(n>2000,"достаточно отсчётов")
		var result := _read(taps[i].get_buffer(n))
		scores.append(result)
		var sound := engine if i==0 else cut
		_check(result.x> -68. if sound else result.x< -85.,"%s, %s RMS %.2f"%( [name,TRACKS[i],result.x] ))
		_check(result.y< -1.,"нет перегруза "+TRACKS[i])
	print("  %-24s   мотор %6.1f / %6.1f  Л−П %5.1f   резец %6.1f / %6.1f дБ"%[name,scores[0].x,scores[0].y,scores[0].z,scores[1].x,scores[1].y])
	return scores

func _probe():
	if not _begin("Двигатель и контакт. Среднеквадратичный уровень / пик"): return
	run.earn(9000000.,"Испытательный бюджет")
	run.equip(1)
	game.player.warp(CENTRE,.0,.0)
	game.route.sync(CENTRE,.16,true)
	game.fleet.call_vehicle(F.BOREAL)
	var v:Dictionary = run.vehicle(F.BOREAL)
	if not _check(pilot.trial_start(),"пуск с земли") or not await _source(): return
	await _frames(4)
	game.player.warp(CENTRE+Vector3(2.4,.0,-6.),.0,.0)
	var before:float = run.d.mined
	await _measure("Пробная смена",118,true,true)
	_check(run.d.mined>before and voice.cutter.position==run.d.shift.working_at,"контакт со льдом в месте выемки")
	_key("map")
	var at:Vector3 = v.pos
	await _frames(14)
	await _measure("Карта",20,false,false)
	_check(at==v.pos,"двигатель остановлен в меню")
	_key("map")
	game.prefs.opts.ambient = .0
	await _measure("Окружение выключено",69,false,true)
	game.prefs.opts.ambient = 1.
	game.prefs.opts.sound = .0
	await _measure("Эффекты выключены",66,true,false)
	# Неподвижный стенд для сравнения панорамы и дистанции при одной
	# нагрузке. Игровое меню здесь закрыто, слушатель двигается по миру.
	game.set_physics_process(false)
	game.player.warp(v.pos+Vector3.RIGHT*3.,.0,.0)
	var left := await _measure("Слева в 3 м",22,true,false)
	game.player.warp(v.pos+Vector3.LEFT*3.,.0,.0)
	var right := await _measure("Справа в 3 м",22,true,false)
	_check(left[0].z>1. and right[0].z< -1.,"панорама по направлению на машину")
	game.player.warp(v.pos+Vector3.BACK*32.,.0,.0)
	var middle := await _measure("Впереди в 32 м",22,true,false)
	_check(middle[0].x<left[0].x-6.,"ослабление на расстоянии")
	game.player.warp(v.pos+Vector3.BACK*92.,.0,.0)
	await _measure("За пределом в 92 м",20,false,false)
	game.player.warp(v.pos+Vector3.RIGHT*2.7,.0,.0)
	game.prefs.opts.sound = .76
	game.prefs.opts.ambient = .64
	game.set_physics_process(true)
	_check(pilot.trial_stop(),"пауза пробной")
	await _frames(17)
	await _measure("После остановки",19,false,false)
	_check(not voice.is_processing(),"в покое такты отключены")
	_check(run.improve("cargo") and run.improve("speed") and run.prototype("pilot"),"базовый проект")
	for key in ["pilot_brake","pilot_cruise","pilot_scan","pilot_roof","pilot_blade"]: _check(run.invest(key),key)
	run.d.permits.shift = true
	_check(pilot.shift_start(v.kind,T.LAST),"смена по допуску")
	await _measure("По допуску",103,true,true)
	_check(voice==pilot.shift._sound and voice.get_child_count()==3,"повторное использование трёх источников")
	game.audio.disabled = true
	game.audio.set_process(false)
	await _frames(18)
	await _measure("Тестовое заглушение",18,false,false)
	_audit("Два способа назначения")

func _test():
	if graphics or AudioServer.get_driver_name()!="Dummy":
		printerr("Требуется --headless --audio-driver Dummy без --fixed-fps")
		quit(2)
		return
	if not _install("trial_audio"):
		quit(2)
		return
	view.audio_listener_enable_3d = true
	game.prefs.opts.music = .0
	game.audio.setup(game.prefs.opts,false)
	game.audio.music.stop()
	_gauges()
	await _probe()
	game.audio.disabled = true
	for player in game.audio.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	await _frames(12)
	for id in range(bus_ids.size()-1,-1,-1): AudioServer.remove_bus(bus_ids[id])
	await _finished("TRIAL_AUDIO")
