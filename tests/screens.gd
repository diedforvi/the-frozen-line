extends SceneTree
var game
var out:="res://.cache/"
var elapsed:=0.
var foo:=""
func _initialize():
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	root.mouse_passthrough=true
	call_deferred("go")
func go():
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	await snap("menu",36)
	game.begin(false)
	await snap("hud",36)
	print("aim ",game.player.probe)
	game.player.miner.press(false)
	await create_timer(.48).timeout
	await snap("impact",5)
	print("mined ",game.run.d.mined)
	game.player.warp(game.player.position,-2.62,-.09)
	await snap("boiler",10)
	for page in ["tools","upgrades","map","pack","stats","settings","help","factory","network","archive","vehicles","pause"]:
		game.open_menu(page)
		await snap(page,6)
		if page=="tools":
			for i in [0,2,4,6,9]:
				game.ui.selected=i
				await snap("tool%d"%i,4)
		if page=="upgrades":
			game.ui._pin_tech("swift")
			await snap("swift",5)
			game.ui._pin_tech("relay")
			await snap("relay",5)
			game.ui.group=3
			await snap("kits",4)
		if page=="factory":
			game.ui.selected=3
			await snap("bot",5)
		if page=="settings":
			game.ui.settings_tab=1
			await snap("keys",4)
	game.close_menu()
	var first=game.run.d.mined
	print("save ",game.save_game())
	print("load ",game.begin(true))
	await snap("loaded",8)
	print("loaded kg ",game.run.d.mined," matches ",first==game.run.d.mined)
	print("Finished")
	quit()
func snap(id:String,frames:int):
	for j in range(frames): await process_frame
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	pic.save_png(out+id+".png")
	print(id," ",pic.get_size()," fps ",Engine.get_frames_per_second()," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

