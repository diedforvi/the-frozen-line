extends SceneTree
# Один и тот же свет и ракурс для контроля положения рук во время работы.
const Model = preload("res://hands/viewmodel.gd")

func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		print("Для снимков нужен графический режим")
		quit(2)
		return
	root.unfocusable=true
	root.mouse_passthrough=true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	run.call_deferred()

func run() -> void:
	var master := Node3D.new()
	root.add_child(master)
	var camera := Camera3D.new()
	master.add_child(camera)
	camera.fov = 76.0
	var sky := ColorRect.new()
	sky.color = Color("#d0e7f6")
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	master.add_child(sky)
	for i in 2:
		var dot := ColorRect.new()
		dot.color = Color("#637c89")
		dot.size = Vector2(18,2) if i == 0 else Vector2(2,18)
		dot.position = root.get_visible_rect().size*0.5-dot.size*0.5
		master.add_child(dot)
	var m := Model.new()
	var start := Time.get_ticks_usec()
	camera.add_child(m)
	print("Сборка комплекта, мс ",(Time.get_ticks_usec()-start)*0.001)
	var args = OS.get_cmdline_user_args()
	var out := "/tmp/frozen_hands/"
	DirAccess.make_dir_recursive_absolute(out)
	for item in args:
		var id: int = int(item)
		var stem := out+"tool%d"%id+("_alt" if item.contains("b") else "")
		start = Time.get_ticks_usec()
		m.equip(id,true)
		print("Инструмент ",id," мс ",(Time.get_ticks_usec()-start)*0.001)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(stem+".png")
		if item.contains("a"):
			m.strike(1.0,item.contains("b"))
			var last := 0.0
			for time in [0.18,0.32,0.40,0.52,0.80]:
				m.pose(time-last,0.0,false,Vector2.ZERO,true)
				last = time
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(stem+"_%d.png"%roundi(time*100))
			m.set_light(0.0)
			m.pose(1.0,0.0,false,Vector2.ZERO,true)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(stem+"_night.png")
			m.set_light(1.0)
	quit()
