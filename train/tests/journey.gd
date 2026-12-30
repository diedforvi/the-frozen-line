extends SceneTree
## Титульная сцена под настоящими кнопками. Отдельное окно и тестовый путь.
const Journey=preload("res://world/journey.gd")
const L=preload("res://train/layout.gd")
const SAVE:="user://title_journey_test.sav"
const FOLDER:="/tmp/fg_train_journey/"
var game
var panel:SubViewport
var shot:Journey
var camera:Camera3D
var graphical:=false
var args:PackedStringArray
var checks:=0
var failed:=0
var output:=FOLDER

func _initialize():
	args=OS.get_cmdline_user_args()
	graphical=DisplayServer.get_name()!="headless"
	if graphical:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		if args.has("--offscreen"):
			process_frame.connect(_render)
		DirAccess.make_dir_recursive_absolute(output)
	call_deferred("_test")

func _render():
	RenderingServer.force_draw(false,1./60.)

func _check(ok:bool,label:String):
	checks+=1
	if not ok:
		failed+=1
		printerr("Не пройдено | ",label)

func _test():
	panel=SubViewport.new()
	panel.size=Vector2i(1440,900)
	panel.world_3d=World3D.new()
	panel.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(panel)
	if graphical:
		RenderingServer.viewport_set_measure_render_time(panel.get_viewport_rid(),true)
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	var begin:=Time.get_ticks_usec()
	panel.add_child(game)
	game.run.save_path=SAVE
	game.prefs.opts.autosave=false
	game.set_process(false)
	game.set_physics_process(false)
	camera=game.view
	shot=game.journey
	_check(shot!=null and not game.route,"заставка в main.tscn")
	if not shot:
		quit(2)
		return
	print("Штатная заставка из main.tscn • вход со сборкой интерфейса %.1f мс"%((Time.get_ticks_usec()-begin)*.001))
	_set_quality(1)
	game.ui.file_found=false
	game.ui.resume={}
	_motion()
	if graphical:
		await _photograph()
		if not args.has("--quick") and not args.has("--frames"):
			await _sample()
	if not args.has("--quick"):
		await _handoff()
	_check(game.run.save_path==SAVE,"отдельный слот")
	print("ЗАСТАВКА • ",checks-failed,"/",checks)
	quit(1 if failed>0 else 0)

func _handoff():
	_check(game.test_mode and game.run.save_path==SAVE,"передача в отдельную тестовую партию")
	if not game.test_mode or game.run.save_path!=SAVE:return
	_set_quality(1,false,true)
	_check(game.begin(false),"новая партия с титула")
	for i in 4:await process_frame
	_check(game.playing and game.route and not game.journey and not is_instance_valid(shot),"заставка выгружена")
	_check(panel.get_camera_3d()==game.player.camera,"камера от первого лица")
	_check(game.save_game(),"запись отдельного файла")
	var saved:Vector3=game.run.d.player
	var before:=Time.get_ticks_usec()
	game._show_title()
	print("Возврат с трассы • %.2f мс"%((Time.get_ticks_usec()-before)*.001))
	_check(not game.playing and game.journey and not game.route and panel.get_camera_3d()==game.view,"повторный вход в меню")
	_check(not game.journey.motion and game.ui.file_found and not game.ui.resume.is_empty(),"продолжение маршрута при статичном виде")
	var restored:Transform3D=game.view.transform
	game._titles(2.)
	_check(game.view.transform==restored,"параметры движения после возврата")
	game.prefs.opts.motion=true
	game.configure()
	game._titles(.4)
	_check(game.view.transform!=restored,"возобновление из настроек")
	_check(game.begin(true),"загрузка маршрута с заставки")
	_check(game.run.d.player==saved and not game.journey and game.playing,"поза из сохранения")
	for i in 3:await process_frame

func _set_quality(level:int,moving:=true,with_snow:=true):
	var opt:Dictionary=game.prefs.opts
	opt.motion=moving
	opt.snow=with_snow
	opt.quality=level
	opt.scale=1.
	panel.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][level]
	panel.scaling_3d_scale=1.
	shot.configure(opt)

func _snap_state()->Array:
	var values:=[shot.elapsed,shot.distance,camera.transform,camera.fov,shot._road._moving.position]
	for section:Node3D in shot._hills:values.append(section.position)
	for car in shot._cars:
		values.append(car._coach.get_instance_shader_parameter(&"machinery"))
		if car._suspended:
			values.append(car._suspended.transform)
		if car._motor:
			values.append(car._motor.get_instance_shader_parameter(&"machinery"))
	return values

func _time(t:float):
	shot.elapsed=t
	shot._advance()

func _motion():
	_time(.0)
	var base:=_snap_state()
	_check(shot._cars.size()>=8 and shot._hills.size()==8,"состав и участки")
	if graphical:
		_check(shot._tail and shot._tail.multimesh.instance_count+shot._cars.size()==24,"состав до горизонта")
	_check(shot.find_children("*","CollisionObject3D",true,false).is_empty(),"нет игровой физики")
	_check(not game.playing and game.run.d.elapsed==0.,"экономика остановлена")
	_check(shot._cars[0]._headlights.visible,"включены фары")
	_check(shot._cars[0]._fixtures.size()>=7 and shot._cars[0]._fixtures[0].visible,"свет в кабине")
	var drift:=.0
	var depth:=.0
	var sway:=.0
	var front:=Vector3(.0,2.117,-9.61)
	var prev_player:=camera.transform
	var pose:=shot._cars[0]._suspended.transform
	var last:float=shot._cars[0]._rolling_angle
	var crossed:=0
	var previous_z:float=shot._hills[0].position.z
	var step_deviation:=.0
	var reach_min:=Vector2(INF,INF)
	var reach_max:=Vector2(-INF,-INF)
	var gap:=.0
	for k in 1440:
		shot.tick(1./60.)
		var wheel:float=shot._cars[0]._rolling_angle
		var advance:=fposmod(last-wheel,TAU)
		step_deviation=maxf(step_deviation,absf(advance-Journey.SPEED/60./L.WHEEL_RADIUS))
		last=wheel
		var projected:=camera.unproject_position(front)/Vector2(panel.size)
		reach_min=reach_min.min(projected)
		reach_max=reach_max.max(projected)
		var z:float=shot._hills[0].position.z
		if z<previous_z:crossed+=1
		previous_z=z
		drift=maxf(drift,camera.transform.origin.distance_to(prev_player.origin))
		depth=maxf(depth,camera.basis.get_rotation_quaternion().angle_to(prev_player.basis.get_rotation_quaternion()))
		var cur:=shot._cars[0]._suspended.transform
		sway=maxf(sway,cur.origin.distance_to(pose.origin))
		pose=cur
		prev_player=camera.transform
		for i in 8:
			var a:float=shot._hills[i].position.z
			var b:float=shot._hills[(i+1)%8].position.z
			gap=maxf(gap,absf(fposmod(b-a,Journey.LENGTH)-Journey.SECTION))
	_check(_snap_state()==base,"полное совпадение поз после 1440 шагов")
	_check(drift<.018 and depth<.003,"плавное движение камеры")
	_check(sway<.026 and sway>.001,"непрерывность работы рессор")
	_check(crossed==1 and gap<.00012,"стыки участков")
	_check(step_deviation<.0028,"нет отскока колёс на стыке")
	_check(reach_min.x>.69 and reach_max.x<.78 and reach_min.y>.43 and reach_max.y<.56,"лицо локомотива правее заголовка")
	print("Камера • ",reach_min,"–",reach_max," • шаг %.4f м • угол %.5f • рессоры %.4f м • интервалы %.6f м • прокат %.6f рад"%[drift,depth,sway,gap,step_deviation])
	_time(6.34)
	_set_quality(0,false,false)
	var frozen:=_snap_state()
	for i in 121:shot.tick(.11)
	_check(_snap_state()==frozen,"режим без движения")
	_check(not shot.air.sun.shadow_enabled,"базовая графика")
	_check(not shot.air.particles.visible and not shot._powder._on,"снег выключен")
	_set_quality(2,true,true)
	_check(shot._powder._on and shot.air.sun.shadow_enabled,"высокая графика")
	shot.tick(.046)
	_check(_snap_state()!=frozen,"возобновление")
	_set_quality(1)
	_time(.0)

func _photo(label:String,at:float,ui:=true)->Image:
	_time(at)
	game.ui.visible=ui
	for i in 5:await RenderingServer.frame_post_draw
	var pic:=panel.get_texture().get_image()
	_check(pic!=null and not pic.is_empty() and pic.save_png(output+label+".png")==OK,"кадр "+label)
	return pic

func _diff(a:Image,b:Image)->Vector2:
	var mean:=.0
	var high:=.0
	var n:=0
	for y in range(0,a.get_height(),3):
		for x in range(0,a.get_width(),3):
			var d:=a.get_pixel(x,y)-b.get_pixel(x,y)
			var delta:=(absf(d.r)+absf(d.g)+absf(d.b))/3.
			mean+=delta
			high=maxf(high,delta)
			n+=1
	return Vector2(mean/maxi(n,1),high)

func _photograph():
	await _photo("title",.0)
	game.ui.file_found=true
	game.ui.resume={"player":Vector3.ZERO,"money":320}
	await _photo("return",.0)
	var first:=await _photo("front",.0,false)
	await _photo("quarter",6.)
	await _photo("half",12.)
	await _photo("late",18.)
	if args.has("--quick"):return
	_set_quality(1,false,true)
	var still:=await _photo("still",3.314,false)
	for i in 14:await RenderingServer.frame_post_draw
	var frozen:=panel.get_texture().get_image()
	var fixed:=_diff(still,frozen)
	_check(fixed.x<.00004,"визуальная неподвижность")
	_set_quality(1,true,true)
	var before:=await _photo("seam_before",24.-1./60.,false)
	var after:=await _photo("seam_after",1./60.,false)
	var d1:=_diff(before,first)
	var d2:=_diff(first,after)
	_check(d1.x<d2.x*2.2 and d2.x>.0002,"соседние кадры в петле")
	_time(.0)
	shot.tick(24.)
	for i in 5:await RenderingServer.frame_post_draw
	var complete:=panel.get_texture().get_image()
	var loop:=_diff(first,complete)
	_check(loop.x<.00004,"совпадение изображения спустя ровно 24 с")
	print("Различия • пауза ",fixed," • стык ",d1," / ",d2," • оборот ",loop)
	_set_quality(1,true,false)
	await _photo("clear",.0,false)
	_set_quality(0)
	await _photo("economy",.0)
	_set_quality(2)
	await _photo("high",.0)
	await _photo("poles",.536)
	await _photo("cabin",12.)
	panel.size=Vector2i(1600,900)
	await _photo("wide",.0)
	panel.size=Vector2i(1280,960)
	await _photo("narrow",.0)
	if args.has("--full") or args.has("--frames"):
		panel.size=Vector2i(1920,800)
		await _photo("panorama",.0)
		await _photo("panorama_high",17.509)
	panel.size=Vector2i(1280,800)

func _sample():
	var iterations:=1440 if args.has("--full") else 132
	for level:int in [0,1,2]:
		_set_quality(level)
		_time(.0)
		var frame:=PackedFloat32Array()
		var cpu:=PackedFloat32Array()
		var gpu:=PackedFloat32Array()
		var motion:=PackedFloat32Array()
		var calls:=PackedInt32Array()
		var triangles:=PackedInt32Array()
		var before:=Time.get_ticks_usec()
		var key:=panel.get_viewport_rid()
		for i in iterations+18:
			var step:=Time.get_ticks_usec()
			shot.tick(Journey.SECONDS/iterations)
			var elapsed:=(Time.get_ticks_usec()-step)*.001
			await RenderingServer.frame_post_draw
			var now:=Time.get_ticks_usec()
			if i>=18:
				frame.append((now-before)*.001)
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(key))
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(key))
				motion.append(elapsed)
				calls.append(panel.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
				triangles.append(panel.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			before=now
		frame.sort()
		cpu.sort()
		gpu.sort()
		motion.sort()
		calls.sort()
		triangles.sort()
		var median:=iterations>>1
		var idx:=floori(iterations*.95)
		print("Графика %d • %d кадров • обновление %.3f / %.3f • CPU %.3f / %.3f • GPU %.3f / %.3f • кадр %.3f / %.3f мс • %.1f кадров/с • вызовы %d–%d • треугольники %d–%d"%[level,iterations,motion[median],motion[idx],cpu[median],cpu[idx],gpu[median],gpu[idx],frame[median],frame[idx],1000./frame[median],calls[0],calls[-1],triangles[0],triangles[-1]])
