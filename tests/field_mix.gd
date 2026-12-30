extends SceneTree
## Натурный микс на внутреннем аудиодрайвере. Исходная музыка воспроизводится
## из ресурсов проекта, наружу записываются только уровни и служебные события.
const BUS=["Проба","Радио","Воздух","Действия"]
const Mining=preload("res://core/mining.gd")
const MASS=[4.,11.,40.,38.,112.,95.,430.,705.,1450.,3550.]
const FILE="user://field_mix.sav"
const OPTIONS="user://field_mix_options.cfg"
var scene
var mixer
var monitors:Array[AudioEffectCapture]=[]
var channels:Array[int]=[]
var bench:=0
var rate:=44100
var folder:=""
var failures:=0
var report:Dictionary={"actions":[],"states":[],"transitions":[]}
var baseline:=false
var peak:=-160.
var started:=0

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		printerr("Требуются --headless --audio-driver Dummy")
		quit(2)
		return
	call_deferred("_start")

func _require(condition:bool,note:String) -> void:
	if condition: return
	printerr("ОШИБКА ",note)
	failures+=1

func _time() -> float:
	return (Time.get_ticks_msec()-started)*.001

func _frames(n:int) -> void:
	for i in n:
		# В двух контролируемых измерениях используем фиксированную обстановку.
		# Все остальные этапы работают со штатными обновлениями мира.
		if bench==1: mixer.tick(1./60.,.23,false,-1.,.28,.12,true)
		if bench==2: mixer.tick(1./60.,1.,false,.87,1.,1.,true)
		await process_frame

func _start() -> void:
	var args:=OS.get_cmdline_user_args()
	baseline="baseline" in args
	started=Time.get_ticks_msec()
	folder="user://field_mix_%s/" % Time.get_datetime_string_from_system(true).replace(":","-")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	print("Данные ",ProjectSettings.globalize_path(folder))
	seed(345678)
	rate=roundi(AudioServer.get_mix_rate())
	for i in BUS.size():
		var bus:=AudioServer.bus_count
		AudioServer.add_bus(bus)
		AudioServer.set_bus_name(bus,BUS[i])
		if i>0: AudioServer.set_bus_send(bus,BUS[0])
		else: AudioServer.set_bus_volume_db(bus,-80.)
		var probe:=AudioEffectCapture.new()
		probe.buffer_length=3.
		AudioServer.add_bus_effect(bus,probe)
		monitors.append(probe)
		channels.append(bus)
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	scene.prefs.save_path=OPTIONS
	root.add_child(scene)
	scene.run.save_path="user://field_radio.sav" if "long" in args else FILE
	scene.prefs.save_path=OPTIONS
	scene.set_process_input(false)
	mixer=scene.audio
	# test_mode отключает звук. Запускаем обычный микшер в том же узле.
	if mixer.music.get_parent()==mixer: mixer.remove_child(mixer.music)
	mixer.setup(scene.prefs.opts,false)
	mixer.music.bus=BUS[1]
	for p in mixer.loops.values(): p.bus=BUS[2]
	for p in mixer.pool: p.bus=BUS[3]
	if "title" in args:
		Engine.max_fps=60
		await _title()
		await _close()
		return
	scene.begin(false)
	Engine.max_fps=60
	await _frames(55)
	_state("Старт")
	if "long" in args:
		await _rotation()
	elif "transition" in args:
		mixer._start_track(2)
		await _frames(8)
		await _transition()
	elif "exit" not in args:
		await _opening()
		await _actions()
		await _pause()
		await _transition()
	await _close()

func _title() -> void:
	var train:AudioStreamPlayer=mixer.loops.train
	var opts:Dictionary=scene.prefs.opts
	var air:float=opts.ambient
	mixer.set_train_motion(1.)
	await _frames(8)
	var first:=_state("Первые кадры состава")
	await _frames(90)
	var full:=_state("Ход состава")
	_require(train.playing and full.train>first.train+6.,"Нет плавного начала движения")
	opts.ambient=0.
	await _frames(44)
	_require(train.volume_db< -84.,"Шум хода при выключенном окружении")
	opts.ambient=air
	await _frames(45)
	_require(absf(train.volume_db-full.train)<1.5,"Не восстановилась громкость хода")
	mixer.set_train_motion(0.)
	scene.begin(false)
	await _frames(10)
	var fading:=_state("Переход к игре")
	_require(train.playing and fading.train<full.train-3.,"Нет плавного затухания")
	await _frames(90)
	_require(not train.playing,"Состав слышен за пределами меню")
	scene.menu_command("home")
	mixer.set_train_motion(1.)
	await _frames(98)
	var restored:=_state("Возврат к составу")
	_require(train.playing and absf(restored.train-full.train)<1.,"Переход к составу")
	_clear()

func _rotation() -> void:
	# Полный круг со штатным декодированием. Не перематываем записи,
	# не изменяем длительность промежутков и не подменяем часы физики.
	var seen:=[]
	var players:int=mixer.get_child_count()
	var pause_at:=-1.
	var menu_time:=-1.
	var entered_menu:=false
	var resumed:=false
	var restored:=false
	var returned:=false
	_clear()
	for index in 3:
		var id:int=mixer.track_idx
		var length:float=mixer.music.stream.get_length()
		var begin:=_time()
		_require(not id in seen,"Повтор до завершения круга")
		seen.append(id)
		var next:=10.
		while not mixer._finished and _time()-begin<length+60.:
			await _frames(3)
			if monitors[0].get_frames_available()>rate: _clear()
			var position:float=mixer.music.get_playback_position()
			if position>=next:
				_clear()
				next+=10.
				print("Круг ",id," · %.1f с · %.2f дБ · %d каналов · %d узлов без родителей"%
					[position,mixer.music.volume_db,mixer.get_child_count(),Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
			if index==0 and position>=21. and not entered_menu:
				entered_menu=true
				pause_at=position
				menu_time=scene.run.d.elapsed
				scene.open_menu("pause")
				_state("Пауза в композиции")
			if index==0 and position-pause_at>=17. and entered_menu and not resumed:
				resumed=true
				_require(scene.run.d.elapsed==menu_time,"Сдвиг времени мира во время музыки")
				scene.close_menu()
				_state("Продолжение композиции")
			if index==1 and position>=17. and not restored:
				restored=true
				_require(scene.save_game() and scene.begin(true),"Не восстановлена партия")
				_require(mixer.track_idx==id and mixer.music.get_playback_position()>=position-.08,"Музыка сброшена загрузкой")
				_state("Сохранение и загрузка")
			if index==2 and position>=14. and not returned:
				returned=true
				scene.menu_command("home")
				await _frames(150)
				scene.menu_command("load")
				_require(scene.playing and mixer.track_idx==id and mixer.music.get_playback_position()>position,"Сброс в главном меню")
				_state("Возврат из главного меню")
		var stop:=_time()
		var requested:float=mixer.gap
		_require(mixer._finished and requested>20.7 and requested<=38.,"Неверная пауза после композиции")
		_state("Запись завершена")
		if index==0: scene.open_menu("pause")
		while mixer.track_idx==id and _time()-stop<42.:
			await _frames(2)
			if monitors[0].get_frames_available()>rate: _clear()
		var gap:=_time()-stop
		if index==0: scene.close_menu()
		var summary:={"id":id,"length":length,"runtime":stop-begin,"expected_gap":requested,
			"gap":gap,"next":mixer.track_idx,"channels":mixer.get_child_count()}
		report.transitions.append(summary)
		print("Смена ",summary)
		_require(mixer.music.playing and mixer.track_idx!=id,"Не началась следующая композиция")
		_require(absf(gap-requested)<.45,"Пауза не соответствует таймеру")
		_require(mixer.get_child_count()==players,"Разросся пул потоков")
		_clear()
	_require(resumed and restored and returned,"Пропущен сценарий длинной сессии")
	await _frames(190)

func _clear() -> void:
	for m in monitors: m.clear_buffer()

func _buffers() -> Array:
	var result:=[]
	var count:=rate*3
	for m in monitors: count=mini(count,m.get_frames_available())
	_require(count>0,"Нет отсчётов")
	for m in monitors: result.append(m.get_buffer(count))
	return result

func _db(gain:float) -> float:
	return snappedf(linear_to_db(maxf(gain,.00000001)),.01)

func _stats(data:PackedVector2Array,first:int=0,last:int=-1) -> Vector2:
	var high:=0.
	var energy:=0.
	var end:=last if last>=0 else data.size()
	for i in range(first,end):
		var value:=data[i]
		high=maxf(high,maxf(absf(value.x),absf(value.y)))
		energy+=value.length_squared()
	return Vector2(_db(high),_db(sqrt(energy/(2.*maxi(1,end-first)))))

func _state(label:String) -> Dictionary:
	var record:={"name":label,"time":_time(),"music":mixer.track_idx,"playing":mixer.music.playing,
		"level":snappedf(mixer.music.volume_db,.01),"position":snappedf(mixer.music.get_playback_position(),.01)}
	for id in mixer.loops: record[id]=snappedf(mixer.loops[id].volume_db,.01)
	report.states.append(record)
	print("Состояние ",record)
	return record

func _record(id:int) -> void:
	var data:=_buffers()
	var total:PackedVector2Array=data[0]
	var fx:PackedVector2Array=data[3]
	# Выбираем самое громкое окно эффекта в 80 мс, затем анализируем фон
	# именно в этот промежуток, включая ослабление под действием.
	var width:=mini(roundi(.080*rate),fx.size())
	var begin:=0
	var best:=0.
	var current:=0.
	for i in fx.size():
		current+=fx[i].length_squared()
		if i>=width: current-=fx[i-width].length_squared()
		if i>=width-1 and current>best:
			best=current
			begin=i-width+1
	var back:=0.
	for i in range(begin,begin+width):
		back+=(total[i]-fx[i]).length_squared()
	var overall:=_stats(total)
	var music:=_stats(data[1],begin,begin+width)
	var air:=_stats(data[2],begin,begin+width)
	var action:=_stats(fx,begin,begin+width)
	var background:=_db(sqrt(back/(maxi(1,width)*2.)))
	var record:={"scene":bench,"tool":id,"peak":snappedf(overall.x,.01),"effects":snappedf(action.y,.01),
		"music":snappedf(music.y,.01),"air":snappedf(air.y,.01),"bed":background,
		"margin":snappedf(action.y-background,.01),"offset":roundi(begin*1000./rate)}
	report.actions.append(record)
	peak=maxf(peak,overall.x)
	print("Микс ",record)
	_require(overall.x<-.2,"Пик у верхней границы")
	_require(action.y> -70.,"Не слышен инструмент %s"%id)

func _opening() -> void:
	_clear()
	var press:=InputEventAction.new()
	press.action="primary"
	press.pressed=true
	scene._input(press)
	press.pressed=false
	scene._input(press)
	await _frames(47)
	_require(scene.run.d.hits==1,"Не состоялся первый удар")
	_record(0)

func _actions() -> void:
	scene.set_process(false)
	scene.set_physics_process(false)
	bench=1
	mixer._start_track(2)
	await _frames(60)
	for setting in [1,2]:
		bench=setting
		mixer.music.seek(16.2)
		await _frames(55)
		for id in 10:
			mixer.music.seek(19.33)
			if "lead" in OS.get_cmdline_user_args():
				var span:=Mining.duration(id,false)
				mixer.swing(id,span,false)
				await _frames(roundi(span*24.))
			else: await _frames(11)
			_clear()
			mixer.hit(id,MASS[id],0,false)
			await _frames(26)
			_record(id)
			await _frames(36)
		if "lead" in OS.get_cmdline_user_args():
			for k in 2:
				_clear()
				mixer.cue(["station","radio"][k])
				await _frames(92)
				_record(k+10)
				await _frames(76)

func _pause() -> void:
	_state("Перед паузой")
	scene.open_menu("pause")
	bench=0
	scene.set_process(true)
	scene.set_physics_process(true)
	var elapsed:float=scene.run.d.elapsed
	await _frames(86)
	var paused:=_state("Пауза")
	_require(scene.run.d.elapsed==elapsed,"Время на паузе идёт")
	if not baseline:
		for key in ["motor","kettle","belt"]: _require(paused[key]<-58.,"Механизм на паузе "+key)
	var opts:Dictionary=scene.prefs.opts
	var song:float=opts.music
	var air:float=opts.ambient
	scene.open_menu("settings")
	opts.music=0.
	opts.ambient=0.
	await _frames(45)
	_clear()
	await _frames(14)
	var tail:=_stats(_buffers()[0])
	_state("Регуляторы на нуле")
	print("Тишина в меню ",tail)
	if not baseline: _require(tail.x< -64.,"Ползунки не убрали звук в меню")
	# Меню может воспроизвести щелчок в том же кадре, когда меняет громкость.
	var sound:float=opts.sound
	opts.sound=0.
	await _frames(3)
	_clear()
	opts.sound=.76
	var click:AudioStreamPlayer=mixer.play("lever",1.,-7.)
	await _frames(8)
	var level:=_stats(_buffers()[0])
	print("Возврат с нулевой громкости ",level)
	_require(absf(click.volume_db-(-7.+linear_to_db(.76)))<.01 and level.x<-.2,"Громкость учтена дважды")
	opts.sound=sound
	opts.music=song
	opts.ambient=air
	await _frames(35)
	scene.close_menu()
	await _frames(38)
	_state("Возобновление")
	_require(scene.run.d.elapsed>elapsed,"Не возобновился ход времени")

func _transition() -> void:
	var previous:int=mixer.track_idx
	var duration:float=mixer.music.stream.get_length()
	mixer.music.seek(duration-3.5)
	await _frames(130)
	var early:=_state("За 1,3 с до смены")
	await _frames(56)
	var late:=_state("Последний такт")
	for i in 120:
		await _frames(1)
		if not mixer.music.playing and mixer.gap>0.: break
	var gap:float=mixer.gap
	print("Промежуток ",gap)
	_require(not mixer.music.playing and gap>0.,"Не началась пауза между композициями")
	if not baseline: _require(late.level<early.level-6.,"Нет плавного окончания")
	# Сам интервал измеряется в длительном тесте. Здесь оставляем последние 0,18 с.
	mixer.gap=.18
	await _frames(27)
	var start:=_state("Начало следующего трека")
	await _frames(154)
	var active:=_state("Громкость следующего трека")
	_require(mixer.track_idx!=previous and mixer.music.playing,"Следующий трек не начался")
	if not baseline: _require(start.level<active.level-5.,"Нет плавного вступления")
	report.transitions.append({"track":previous,"seconds":duration,"interval":gap,"next":mixer.track_idx})

func _close() -> void:
	mixer.hit(9,650.,3,true)
	mixer.hit(5,380.,1,false)
	mixer.cue("horn")
	if "lead" in OS.get_cmdline_user_args():
		mixer.cue("station")
		mixer.cue("radio")
		mixer.swing(6,.72,false)
	await _frames(2)
	_state("Выход при активных звуках")
	var n:=0
	for p in mixer.get_children():
		if p is AudioStreamPlayer and p.playing: n+=1
	_require(n>=5,"Недостаточно активных звуков перед выходом")
	_clear()
	scene.menu_command("quit")
	await _frames(5)
	var live:=0
	for p in mixer.get_children():
		if p is AudioStreamPlayer and (p.playing or p.stream!=null): live+=1
	_require(mixer.disabled and live==0 and scene.pause_lock,"Звуки остались после _exit_clean")
	var buf:PackedVector2Array=_buffers()[0]
	var tail:=_stats(buf,maxi(0,buf.size()-roundi(rate*.027)))
	_require(tail.x< -64.,"Слышен хвост после остановки")
	print("Выход до ",n,", после ",live,", остаток ",tail)
	report["shutdown"]={"voices_before":n,"voices_after":live,"peak":tail.x}
	report["peak"]=peak
	report["failures"]=failures
	var file:=FileAccess.open(folder+"levels.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("Проверка микса · ошибок ",failures)
	for i in range(channels.size()-1,-1,-1): AudioServer.remove_bus(channels[i])
	if failures: quit(2)
	# Штатный обработчик остановит процесс сам.
	await create_timer(1.).timeout
	printerr("Игра не завершилась через _exit_clean")
	quit(2)
