extends "res://tests/stress.gd"
## Снимки той же базы с отдельной камеры. Нагрузка идёт всё время,
## но в сравнение быстродействия кадры со съёмкой не входят.

func snap_view(tag:String,eye:Vector3,aim:Vector3,degrees:float):
	scene.view.fov=degrees
	scene.view.look_at_from_position(eye,aim,Vector3.UP)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(filename+"_"+tag+".png")

func trial(_title:String,mode:int=0):
	scene.ui.hide()
	scene.player.hands.show_hands(false)
	scene.view.current=true
	scene.view.near=.04
	if mode==0:
		await frames(32)
		await snap_view("a",Vector3(14.44,6.,-128.),Vector3(6.,1.41,-147.),55.)
		await snap_view("b",Vector3(10.03,4.87,-159.5),Vector3(7.84,1.21,-151.),46.)
		await snap_view("c",Vector3(13.45,3.,-150.),Vector3(6.2,1.66,-137.),60.)
		await snap_view("d",Vector3(7.7,1.63,-147.),Vector3(8.55,1.4,-142.),73.)
		await snap_view("e",Vector3(17.,8.7,-142.),Vector3(5.2,1.3,-151.),62.)
		await snap_view("f",Vector3(3.43,5.25,-148.9),Vector3(9.,1.98,-156.),60.)
	else:
		print("Машина ",run.vehicle(3).pos)
		for j in 17:
			await frames(11 if j<9 else 15)
			var team=scene.logistics.swarm.units()
			var center:Vector3=Vector3.ZERO
			for r in team:center+=r.pos
			center/=team.size()
			print("Рейс ",j,"  ",team.map(func(unit): return [unit.pos,unit.phase,unit.trips]))
			var bearing:=1. if j%2==0 else -1.
			await snap_view("w%02d"%j,Vector3(center.x+3.9,center.y+.55,center.z+bearing*2.35),
					center-Vector3.UP*.16,53.)
		await frames(160)
	scene.ui.show()
	scene.player.hands.show_hands(true)
	scene.player.camera.current=true
