extends SceneTree
## Одинаковые планы из старого и нового пакета. В отличие от sharp_view тут
## обычное воспроизведение со звуком, меню повтора и стандартным выводом.
const C=preload("res://story/sequence.gd")
const Story=preload("res://core/chapter.gd")
const SERIES=["hood","forest","cabinet","boxes","post","pull","lamp","tape"]
var game
var movie
var samples:=[]
var detail:=2
var edge:=false

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()=="headless":
		printerr("Нужно запустить с окном")
		quit(2)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	# На macOS полностью скрытое окно может менять ритм обновления.
	# У контрольного окна видна только полоса шириной 12 физических пикселей.
	edge="edge" in OS.get_cmdline_user_args()
	if edge:
		var monitor:=DisplayServer.get_primary_screen()
		var rect:=DisplayServer.screen_get_usable_rect(monitor)
		root.position=Vector2i(rect.end.x-12,rect.position.y+64)
		print("Граница экрана ",rect," · положение ",root.position)
	call_deferred("_run")

func _stats(data:Array)->Array:
	var values=data.duplicate()
	values.sort()
	return [values[values.size()>>1],values[floori(.95*(values.size()-1))],values[-1]]

func _run()->void:
	var opts:=OS.get_cmdline_user_args()
	if "low" in opts:detail=0
	if "medium" in opts:detail=1
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.run.save_path="user://cut_rate.sav"
	game.prefs.save_path="user://cut_rate.cfg"
	game.prefs.defaults()
	game.prefs.opts.quality=detail
	game.prefs.opts.music=.0
	game.prefs.opts.autosave=false
	game.prefs.apply(root)
	game.audio.setup(game.prefs.opts,false)
	game.audio.music.stop()
	game.begin()
	movie=game.chapter
	var v:Dictionary=game.run.d.chapter
	v.ribbon=true
	Story.finish(game.run.d,"switch",false)
	v.radio=[]
	for n in 10:await process_frame
	var clock:float=game.run.d.elapsed
	var cuts:=SERIES.duplicate()
	if "reverse" in opts:cuts.reverse()
	if "twice" in opts:cuts.append_array(SERIES)
	var film:=""
	for id in cuts:
		var clip:="intro" if id in C.FILMS.intro else "switch"
		if film!=clip or not movie.cinematic:
			movie.reset()
			v.film={}
			movie.start(clip,true)
			film=clip
		if movie.shot!=id:movie._take(C.FILMS[clip].find(id))
		if movie.shot!=id or not movie.cinematic:
			printerr("План недоступен ",id)
			quit(2)
			return
		var view:RID=movie.screen.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(view,true)
		var frames:=[]
		var gpu:=[]
		var cpu:=[]
		var costs:=[]
		var gaps:=0
		var t:=Time.get_ticks_usec()
		var start:=t
		var extent:Vector2i=movie.screen.size
		var count:=0
		while movie.cinematic and movie.shot==id:
			await process_frame
			var stamp:=Time.get_ticks_usec()
			var ms:float=(stamp-t)*.001
			t=stamp
			count+=1
			# Не включаем прогрев, обращение к следующей сцене и
			# запрос к уже освобождённому буферу в процентили рендера.
			if count<=6 or movie.shot!=id or not movie.cinematic:continue
			frames.append(ms)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(view))
			costs.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.)
			if ms>51.:gaps+=1
		if movie.cinematic and movie.screen.get_viewport_rid()==view:
			RenderingServer.viewport_set_measure_render_time(view,false)
		if frames.size()<20:
			printerr("Недостаточно кадров ",id)
			quit(2)
			return
		var delta:float=(t-start)*1.e-6
		var row:={"shot":id,"extent":[extent.x,extent.y],"count":count,"sec":delta,
			"wall":_stats(frames),"gpu":_stats(gpu),"cpu":_stats(cpu),"process":_stats(costs),"over51":gaps}
		samples.append(row)
		print("%s %s   %.2f кадр/с   более 51 мс %d   время кадра %.2f / %.2f   GPU %.2f / %.2f"%[id,extent,count/delta,gaps,row.wall[0],row.wall[1],row.gpu[0],row.gpu[1]])
	var stats={"quality":detail,"edge":edge,"driver":RenderingServer.get_current_rendering_driver_name(),
		"limit":Engine.max_fps,"samples":samples}
	var f:=FileAccess.open("user://cut_rate.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(stats,"\t"))
	f.close()
	var good:bool=absf(game.run.d.elapsed-clock)<.2 and samples.size()==cuts.size()
	# Остановить активный вызов и дать виртуальному аудиоустройству
	# отпустить буферы. Последний план сменился внутри кадра.
	movie.reset()
	game.audio.disabled=true
	for sound in game.audio.get_children():
		if sound is AudioStreamPlayer:
			sound.stop()
			sound.stream=null
	game.queue_free()
	for n in 14:await process_frame
	quit(0 if good else 2)
