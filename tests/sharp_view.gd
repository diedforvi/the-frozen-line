extends SceneTree
## Проверка реального размера и компоновки сцен в корне игры. Уровни
## проверяются на заданных отметках без изменения пользовательской партии.
const Cuts=preload("res://story/sequence.gd")
const Ch=preload("res://core/chapter.gd")
const OUT="res://.cache/sharp140/"
const CASES={"hood":.47,"level":.79,"forest":.72,"note":.53,"post":.46}
var args:=OS.get_cmdline_user_args()
var label:="sample"
var where:=""
var scene
var ui
var run
var film
var failed:=0
var checks:=0
var shots:=0
var expected_native:=true

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	go.call_deferred()

func _check(ok:bool,what:String):
	checks+=1
	if ok:return
	failed+=1
	if failed<30:printerr("ОШИБКА    ",what)

func go():
	for item in args:
		if item.begins_with("out="):label=item.trim_prefix("out=").validate_filename()
	expected_native=not args.has("before")
	where=OUT+label+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(where))
	print("Godot ",Engine.get_version_info().string," · ",RenderingServer.get_video_adapter_name()," · профиль ",OS.get_user_data_dir())
	if not OS.get_user_data_dir().begins_with(ProjectSettings.globalize_path(OUT)):
		printerr("Требуется изолированное окружение в ",OUT)
		quit(2)
		return
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	film=scene.chapter
	run.save_path="user://sharp_"+label+".sav"
	scene.prefs.save_path="user://sharp_"+label+".cfg"
	scene.prefs.opts.motion=not args.has("still")
	scene.prefs.opts.quality=2
	scene.prefs.opts.scale=1.
	scene.configure()
	Engine.max_fps=0
	await _advance(3)
	_check(scene.begin(false,true),"Начальный показ")
	scene.set_process(false)
	scene.set_physics_process(false)
	await _advance(6)
	_check(film.cinematic and ui.page=="episode","В игре идёт вступление")
	_check(root.disable_3d and film.screen.world_3d!=root.world_3d and film.lens.current,"Камера в независимом мире")
	print("Пересчёт UI  ",root.content_scale_mode,"   ",root.content_scale_aspect,"   ",root.get_final_transform(),"   ",ui.get_viewport_transform())
	if args.has("profile"):
		for key in CASES:
			await _sample(key,CASES[key])
			await _capture(key,key in ["hood","level","note"])
			await _benchmark(key,CASES[key])
	if args.has("resize"):await _resize_series()
	if args.has("comparison"):_comparison()
	if args.has("optics"):await _optics()
	if args.has("gallery"):await _gallery()
	if args.has("flow"):await _flow()
	if not (args.has("profile") or args.has("resize") or args.has("gallery") or args.has("flow") or args.has("optics")):
		await _sample("hood",.47)
		await _capture("hood")
	scene.queue_free()
	for k in 6:
		await process_frame
		RenderingServer.force_draw(false)
	print("СНИМКОВ ",shots," · УСЛОВИЙ ",checks," · ОШИБОК ",failed)
	quit(1 if failed>0 else 0)

func _advance(count:int,dt:=.0):
	for k in count:
		if scene.playing:film.update(dt)
		await process_frame
		RenderingServer.force_draw(false)

func _sample(key:String,u:float):
	var clip:=""
	for id in Cuts.FILMS:
		if key in Cuts.FILMS[id]:clip=id
	if not film.cinematic or film.f.id!=clip:
		film.reset()
		run.d.chapter=Ch.fresh()
		if clip!="intro":
			Ch.finish(run.d,"intro",false)
			run.d.chapter.ribbon=true
		if clip=="phone":Ch.finish(run.d,"switch",false)
		film.start(clip)
	_check(film.cinematic and film.f.id==clip,"Показ "+clip)
	film._take(Cuts.FILMS[clip].find(key),Cuts.TIME[key]*u)
	await _advance(6)
	_check(film.shot==key and film.fade<.03,key+" виден")

func _name(dims:Vector2i)->String:
	return "%d×%d"%[dims.x,dims.y]

func _capture(tag:String,lossless:=false):
	var composed:=root.get_texture().get_image()
	var source:Image=film.screen.get_texture().get_image()
	var physical:=composed.get_size()
	var dims:=source.get_size()
	var logical:Vector2=ui.size
	var target:Rect2=ui.get_viewport_transform()*ui.focus_area
	var region:=Rect2i(Vector2(physical)*Vector2(.29,.29),Vector2(physical)*Vector2(.42,.42))
	var stats:=_detail(composed,region)
	var frame:=_detail(source,Rect2i(Vector2(dims)*Vector2(.29,.29),Vector2(dims)*Vector2(.42,.42)))
	var delta:=-1.
	if physical==dims and absf(target.size.x-physical.x)<.01:
		delta=_error(composed,source,region)
	print("КАДР ",tag,"  окно ",_name(root.size),"  экран ",_name(physical),"  холст ",logical,"  сцена ",_name(dims),"  масштаб %.3f  цель "%film.screen.scaling_3d_scale,target,"  резкость %.3f  разница %.4f  свет %.3f  сцена %.3f"%[stats.x,delta,stats.y,frame.y])
	_check(physical==root.size,"Размер изображения окна")
	_check(dims==film.screen.size,"Размер изображения сцены")
	_check(ui.size.is_equal_approx(root.get_visible_rect().size),"Холст равен логическому окну")
	if expected_native:
		_check(physical==dims,"Нативный размер "+tag)
		_check(target.position.length()<.01 and (target.size-Vector2(physical)).length()<.01,"Границы вывода "+tag)
		if not film.paused and film.shot!="forest" and film.fade<.0001:
			_check(delta>=.0 and delta<.01,"Вывод пиксель в пиксель "+tag)
		_check(stats.y>.012 and frame.y>.012,"Кадр не погас "+tag)
	_check(film.screen.msaa_3d==Viewport.MSAA_DISABLED,"Настройки оптики")
	var canvas:=Rect2(Vector2.ZERO,logical)
	for button in ui.buttons:
		_check(canvas.encloses(button[0]),"Кнопка помещается "+button[1])
	_check(ui.caption_area.end.y<=logical.y*.94,"Субтитры выше нижней полосы")
	if not args.has("dry"):
		var path:=where+tag
		var ok:=composed.save_png(path+".png") if lossless else composed.save_jpg(path+".jpg",.96)
		_check(ok==OK,"Запись кадра "+tag)
		shots+=1

func _detail(img:Image,r:Rect2i)->Vector2:
	# Высокие частоты и средняя яркость средней части кадра вне подписей.
	var sharp:=.0
	var light:=.0
	var n:=0
	var data:=img.get_data()
	var stride:=4 if img.get_format() in [Image.FORMAT_RGBA8,Image.FORMAT_RGBE9995] else 3
	var width:=stride*img.get_width()
	for y in range(r.position.y,r.end.y,2):
		for x in range(r.position.x,r.end.x,2):
			var i:=y*width+x*stride+1
			var value:=data[i]
			light+=value
			sharp+=absi(value*4-data[i-stride]-data[i+stride]-data[i-width]-data[i+width])
			n+=1
	return Vector2(sharp/n,light/n/255.)

func _error(a:Image,b:Image,region:Rect2i)->float:
	var x:=a.get_region(region)
	var y:=b.get_region(region)
	x.convert(Image.FORMAT_RGB8)
	y.convert(Image.FORMAT_RGB8)
	var left:=x.get_data()
	var right:=y.get_data()
	if left==right:return .0
	var err:=0
	for i in left.size():err+=absi(left[i]-right[i])
	return float(err)/left.size()

func _benchmark(key:String,u:float):
	var rid:RID=film.screen.get_viewport_rid()
	var main:=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	RenderingServer.viewport_set_measure_render_time(main,true)
	var cpu:=PackedFloat32Array()
	var gpu:=PackedFloat32Array()
	var hud:=PackedFloat32Array()
	var n:=60
	for k in range(-9,n):
		var start:=Time.get_ticks_usec()
		var moment:float=clampf(u+(k*.0015-.045),.1,.9)*Cuts.TIME[key]
		film.now=moment
		film.f.time=moment
		film.need_redraw=2
		await _advance(1)
		if k<0:continue
		cpu.append((Time.get_ticks_usec()-start)*.001)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		hud.append(RenderingServer.viewport_get_measured_render_time_gpu(main))
	cpu.sort()
	gpu.sort()
	hud.sort()
	var a:=floori(n*.5)
	var b:=ceili(n*.95)-1
	print("ЗАМЕР %s  %d кадров  цикл p50 %.2f p95 %.2f мс  GPU p50 %.2f p95 %.2f мс  сборка UI p50 %.2f p95 %.2f мс"%[key,n,cpu[a],cpu[b],gpu[a],gpu[b],hud[a],hud[b]])
	RenderingServer.viewport_set_measure_render_time(rid,false)
	RenderingServer.viewport_set_measure_render_time(main,false)

func _window(dims:Vector2i):
	root.size=dims
	root.position=Vector2i(3520,2420)
	await _advance(6)
	_check(root.size==dims,"Получен размер "+str(dims))

func _resize_series():
	await _sample("hood",.47)
	for dims:Vector2i in [Vector2i(1280,720),Vector2i(1280,800),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(2560,1440),Vector2i(1440,1080),Vector2i(1600,900)]:
		await _window(dims)
		await _capture("window_"+_name(dims))
	film.pause(true)
	await _advance(5)
	await _window(Vector2i(1280,800))
	await _capture("pause_1280")
	film.pause(false)
	await _advance(4)
	await _capture("resume_1280")

func _comparison():
	# Точные вырезки в родном размере из двух прогонов с одинаковой камерой.
	var parts:={"hood":Rect2i(928,406,576,368),"level":Rect2i(402,362,576,368),"note":Rect2i(686,393,576,368)}
	var plate:=Image.create(1160,1120,false,Image.FORMAT_RGB8)
	plate.fill(Color("#14191b"))
	var row:=0
	for key in parts:
		var col:=0
		for branch in ["before","after"]:
			var picture:=Image.load_from_file(ProjectSettings.globalize_path(OUT+branch+"/"+key+".png"))
			if picture==null or picture.get_size()!=Vector2i(1920,1080):
				_check(false,"Для сравнения нужны два прогона 1920×1080")
				return
			picture.convert(Image.FORMAT_RGB8)
			plate.blit_rect(picture,parts[key],Vector2i(col*584,row*376))
			col+=1
		row+=1
	_check(plate.save_png(OUT+"comparison.png")==OK,"Сравнение в родном размере")
	var crossing:=plate.get_region(Rect2i(0,0,plate.get_width(),744))
	_check(crossing.save_png(OUT+"crossing.png")==OK,"Сравнение переезда")

func _gallery():
	# Видимость на краях декораций и читаемость титров при 64:27.
	await _window(Vector2i(2560,1080))
	var keys:Array=Cuts.FILMS.intro.duplicate()
	keys.insert(1,"level")
	var grid:=Image.create(1544,ceili(keys.size()/3.)*220-4,false,Image.FORMAT_RGB8)
	grid.fill(Color("#ffffff"))
	for k in keys.size():
		var key:String=keys[k]
		await _sample(key,.27 if k==1 else CASES.get(key,.54))
		_check(film.screen.size==root.size and ui.focus_area==Rect2(Vector2.ZERO,ui.size),"Полная ширина "+key)
		var frame:=root.get_texture().get_image()
		frame.resize(512,216,Image.INTERPOLATE_LANCZOS)
		frame.convert(Image.FORMAT_RGB8)
		grid.blit_rect(frame,Rect2i(0,0,512,216),Vector2i((k%3)*516,floori(k/3.)*220))
		if film.caption.size()>0:
			_check(ui.caption_area.has_area() and ui.caption_area.end.y<=ui.size.y*.94,"Видимые субтитры "+key)
	_check(grid.save_jpg(where+"wide.jpg",.97)==OK,"Монтаж широких кадров")
	print("ПРОВЕРКА    ",keys.size()," широких планов, 2560×1080")

func _click(button:String):
	for b in ui.buttons:
		if b[1]!=button:continue
		var m:Transform2D=ui.get_viewport_transform()
		var p:Vector2=(m*b[0].get_center()).round()
		_check(Rect2(Vector2.ZERO,root.size).has_point(p),"Физическое положение кнопки "+button)
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=m.affine_inverse()*p
		e.pressed=true
		scene._input(e)
		e.pressed=false
		scene._input(e)
		print("КНОПКА ",button,"   ",root.size,"   ",p)
		return
	_check(false,"Найдена кнопка "+button)

func _interact(pressed:bool):
	var event:=InputEventAction.new()
	event.action="interact"
	event.pressed=pressed
	scene._input(event)

func _flow():
	await _window(Vector2i(1920,1080))
	await _sample("hood",.47)
	var economy:Array=[run.d.money,run.d.mined,run.d.elapsed,run.d.bag.duplicate(),scene.player.position]
	var optics:Transform3D=film.lens.global_transform
	var base:float=film.now
	await _advance(3,.06)
	_check(film.now>base,"Время идёт")
	_check(optics.is_equal_approx(film.lens.global_transform)!=scene.prefs.opts.motion,"Режим движения камеры")
	_click("pause")
	await _advance(6)
	_check(film.paused and film.screen.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Заморозка на паузе")
	var pose:Transform3D=film.lens.global_transform
	var at:float=film.now
	await _window(Vector2i(1280,800))
	_check(film.paused and film.now==at and pose.is_equal_approx(film.lens.global_transform),"Размер на паузе без сдвига сцены")
	_check(film.screen.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Остановка после обновления")
	_click("save")
	_check(film.saved>0. and FileAccess.file_exists(run.save_path),"Сохранение на паузе")
	var saved:Dictionary=run.d.chapter.duplicate(true)
	var reference:Image=film.screen.get_texture().get_image()
	_check(scene.begin(true),"Загрузка отдельного маршрута")
	await _advance(7)
	_check(film.loaded and film.paused and film.cinematic and ui.page=="episode","Пауза при возврате")
	_check(film.now==at and run.d.chapter==saved and pose.is_equal_approx(film.lens.global_transform),"Время и проекция после загрузки")
	_check(economy==[run.d.money,run.d.mined,run.d.elapsed,run.d.bag,scene.player.position],"Время партии, деньги, добыча, рюкзак и позиция")
	var restored:Image=film.screen.get_texture().get_image()
	var err:=_error(reference,restored,Rect2i(Vector2i.ZERO,root.size))
	print("ЗАГРУЗКА    ",film.shot,"  %.3f с  разница RGB %.6f из 255  движение "%[at,err],scene.prefs.opts.motion)
	_check(err<.10,"Сходство исходной сцены после загрузки")
	await _capture("restored")
	for pair in [[0,.72],[0,.5],[0,1.],[1,.92],[2,.75]]:
		scene.prefs.opts.quality=pair[0]
		scene.prefs.opts.scale=pair[1]
		scene.prefs.apply(root)
		Engine.max_fps=0
		await _advance(4)
		var expected:float=pair[1] if pair[0]==0 else 1.
		_check(is_equal_approx(film.screen.scaling_3d_scale,expected),"Внутренний масштаб сцены "+str(pair))
		_check(is_equal_approx(root.scaling_3d_scale,pair[1]),"Игровой мир сохраняет масштаб")
		_check(film.now==at and film.paused,"Смена качества на паузе")
		_check(film.screen.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Нет постоянной перерисовки на паузе")
		print("КАЧЕСТВО   ",pair[0],"   мир %.2f   сцена %.2f"%[root.scaling_3d_scale,film.screen.scaling_3d_scale])
		if pair[0]==0 and pair[1]==.72:await _capture("low")
	_click("resume")
	await _advance(4,.05)
	_check(not film.paused and film.now>at,"Возврат к просмотру")
	await _capture("continued")
	await _sample("glass",.55)
	_check(ui.caption_area.has_area() and Rect2(Vector2.ZERO,ui.size).encloses(ui.caption_area),"Субтитры 16:10")
	await _capture("voice")
	await _sample("dial",.76)
	_check(film.frozen and film.now==Cuts.DIAL_AT,"Ожидание у телефона")
	await _window(Vector2i(2560,1080))
	await _capture("dial")
	_check(film.frozen and film.screen.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Ожидание действия после изменения размера")
	_click("dial")
	await _advance(2,.05)
	_check(not film.frozen and film.now>Cuts.DIAL_AT,"Кнопка действия на широком экране")
	_click("skip")
	await _advance(3)
	_check(not film.cinematic and film.screen==null and not root.disable_3d and scene.player.camera.current and ui.page=="","Возврат в мир")
	await _sample("pull",.08)
	await _advance(3,.06)
	_check(film.lever() and is_equal_approx(film.now,Cuts.SEIZED_AT),"Ожидание у рубильника")
	await _window(Vector2i(1280,720))
	await _capture("lever")
	_check(film.lever() and film.screen.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Ожидание рубильника после resize")
	_interact(true)
	await _advance(4,.05)
	_check(film.pulling and film.now>Cuts.SEIZED_AT,"Удержание действия")
	_interact(false)
	var end:float=film.now
	await _advance(2,.05)
	_check(not film.pulling and film.now==end,"Кнопка действия отпущена")
	print("ДЕЙСТВИЕ   ",film.shot,"   %.3f с"%end)

func _radius()->Vector2i:
	# Два расстояния от вертикальной оси до светлых краёв оправы.
	# Горизонтальный срез проходит ниже риски видоискателя.
	var frame:Image=film.screen.get_texture().get_image()
	var y:=roundi(frame.get_height()*.55)
	var half_width:=floori(frame.get_width()*.5)
	var edges:=Vector2i.ZERO
	for x in half_width:
		if edges.x==0 and frame.get_pixel(x,y).get_luminance()>.08:edges.x=half_width-x
		if edges.y==0 and frame.get_pixel(frame.get_width()-1-x,y).get_luminance()>.08:edges.y=half_width-x
		if edges.x>0 and edges.y>0:break
	return edges

func _optics():
	await _window(Vector2i(1920,1080))
	await _sample("hood",.47)
	scene.prefs.opts.quality=0
	scene.prefs.opts.scale=.72
	scene.prefs.apply(root)
	Engine.max_fps=0
	await _advance(4)
	await _capture("economy")
	await _benchmark("hood",.47)
	scene.prefs.opts.quality=2
	scene.prefs.opts.scale=1.
	scene.prefs.apply(root)
	Engine.max_fps=0
	await _sample("level",.79)
	await _capture("finder_16",true)
	var normal:=_radius()
	await _window(Vector2i(2560,1080))
	await _capture("finder_21",true)
	var wide:=_radius()
	print("ОПРАВА   16:9 ",normal,"   64:27 ",wide," пикселей от оси")
	_check(normal.x>660 and normal.y>660 and normal.x<860 and normal.y<860,"Видимые края оправы")
	_check((normal-wide).length()<3.,"Одинаковый размер оправы")
