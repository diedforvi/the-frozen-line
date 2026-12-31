extends SceneTree
## --fixed-fps 30. Обычная заставка со стыком на четвёртой секунде.
func _initialize():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.unfocusable=true
	root.mouse_passthrough=true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("go")

func go():
	var game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.prefs.opts.motion=true
	game.prefs.opts.snow=true
	game.prefs.opts.quality=2
	game.prefs.opts.scale=1.
	game.configure()
	var sample:Dictionary=game.run.d.duplicate(true)
	var folder:="res://.cache/title_clip/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for j in 35:await process_frame
	game.journey.tick(fposmod(19.96666666-game.journey.elapsed,24.))
	var crossings:=0
	var last:float=game.journey.distance
	for j in range(360):
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		if img.save_jpg(folder+"take_%04d.jpg"%j,.961)!=OK:
			quit(3)
			return
		if j in [0,119,120,121,222,312]:
			img.save_png(folder+"title_%03d.png"%j)
		var distance:float=game.journey.distance
		if distance<last:crossings+=1
		var diff:=fposmod(distance-last,480.)
		if j>0 and absf(diff-20./30.)>.0001:
			printerr("Скорость ",j,"  ",diff)
			quit(4)
			return
		last=distance
	if game.run.d!=sample or game.route or crossings!=1:
		printerr("Партия, мир или стык ",crossings)
		quit(5)
		return
	print("Перегон 12 с · 360 кадров · стык ",crossings," · партия не менялась")
	game._exit_clean()
