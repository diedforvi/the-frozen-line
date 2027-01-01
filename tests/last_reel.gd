extends SceneTree
## Два направления одной плёнки. Проверка траекторий и времени рендера.
const Stage=preload("res://story/last_reel.gd")
var bad:=0
var checks:=0
var snaps:=0
var folder:="user://last/"
var onset:=0
var stage
var longest:=.0
var sizes:=[]
var metrics:=PackedFloat32Array()

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()!="headless":DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("go")

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		if bad<6:print("ОШИБКА ",why)
		bad+=1

func sample(t:float)->Array:
	stage._show(t)
	var man=stage.actor
	var state:=[man.head.transform,man.body.transform,man.left.transform,man.palm.transform,
		stage.snow[8].visible,stage.crumbs[4].visible,stage.windows[8].visible,stage.window_light.light_energy]
	for arm in man.lower+man.upper:
		var len:float=arm.basis.z.length()*.34
		longest=maxf(len,longest)
		check(arm.transform.is_finite() and len>.158 and len<.435,"длина рукава %.3f в %.3f с"%[len,t])
		state.append(arm.transform)
	check(man.left.transform.is_finite() and man.palm.transform.is_finite(),"кисти")
	return state

func go()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var camera:=Camera3D.new()
	root.add_child(camera)
	stage=Stage.new()
	root.add_child(stage)
	onset=Time.get_ticks_usec()
	stage.prepare(camera)
	print("Сборка ",(Time.get_ticks_usec()-onset)*.001," мс")
	var track:=[]
	for i in 571:track.append(sample(float(i)/60.))
	for k in range(570,-1,-1):check(sample(float(k)/60.)==track[k],"рассинхрон перемотки в "+str(k))
	for index in Stage.REEL.size():
		stage.frame(float(index))
		check(is_equal_approx(stage.last_frame,Stage.REEL[index]),"шаг "+str(index))
	if DisplayServer.get_name()!="headless":
		var live:bool="live" in OS.get_cmdline_user_args()
		var moments:=[.0,.37,1.12,1.42,1.64,1.88,2.1,2.36,2.92,3.54,4.52,5.51,6.45,7.23,7.64,8.17,9.5]
		for k in 6:await process_frame
		var mark:=Time.get_ticks_usec()
		var pos:=.0
		while not moments.is_empty():
			var now:=Time.get_ticks_usec()
			pos=minf(Stage.SECONDS,float(now-mark)*.000001) if live else moments[0]
			stage._show(pos)
			if not live:await process_frame
			await RenderingServer.frame_post_draw
			metrics.append(.001*(Time.get_ticks_usec()-now))
			if pos>=moments[0]:
				var pic:=root.get_texture().get_image()
				check(pic.get_size()==root.size,"размер")
				check(pic.save_jpg(folder+"take%02d.jpg"%snaps,.92)==OK,"снимок")
				snaps+=1
				moments.pop_front()
		metrics.sort()
		print("Проектор ",snaps," снимков, ",metrics.size()," кадров · время кадра p50 / p95   ",metrics[floori(metrics.size()*.50)]," / ",metrics[floori(metrics.size()*.95)])
	print("Последняя плёнка   проверок ",checks,"   ошибок ",bad,"   наибольшая длина ",longest)
	stage.queue_free()
	camera.queue_free()
	for k in 4:await process_frame
	quit(0 if bad==0 else 1)
