extends "res://tests/chapter_flow.gd"
## Контрольные ракурсы кабины и рабочих перчаток на моделях из игры.
## Место и занятие задаются явно. Перемещения игрока проверяет chapter_play.
const Resident=preload("res://station/resident.gd")
const Vehicle=preload("res://fleet/vehicle.gd")
const Layout=preload("res://fleet/layout.gd")
var lens:Camera3D
var pad:=Vector3(7.5,.05,-2.61)

func go():
	_setup("glove_"+("current" if args.is_empty() else args[0].validate_filename()))
	scene.begin()
	await frames(9)
	scene.set_physics_process(false)
	scene.set_process(false)
	scene.player.hands.show_hands(false)
	ui.visible=false
	lens=scene.player.camera
	for id in ["vera","timur"]:
		var p:=Resident.new()
		scene.route.add_child(p)
		p.setup(id)
		p.position=pad
		for act in (["work","invite"] if id=="timur" else ["carry","radio","log","boxes"]):
			var k:String="spanner" if id=="timur" else {"carry":"lamp","radio":"microphone","log":"pencil","boxes":"workbook"}[act]
			var prop:MeshInstance3D=p.props[k]
			for i in 145:
				p.pose(.016666,2.1+i/60.,act,i*.06,.35 if act=="carry" else .0,pad+Vector3(.0,1.66,-1.05),false)
				check(prop.transform.is_finite(),"координаты "+k)
			check(prop.visible,"видимость "+k)
			if not prop.visible:continue
			var target:Vector3=prop.global_position
			var side:float=-1. if k in ["microphone","workbook"] else 1.
			lens.look_at_from_position(pad+Vector3(.492*side,1.616,-1.39),target,Vector3.UP)
			lens.fov=39.
			await see(id+"_"+act)
			lens.look_at_from_position(target+Vector3(.418*side,.181,-.428),target,Vector3.UP)
			lens.fov=38.
			await see(id+"_"+act+"_hand")
		p.queue_free()
		await frames(3)
	for i in 6:
		var v:=Vehicle.new()
		scene.route.add_child(v)
		v.setup(i)
		v.position=pad
		v.set_driver(true)
		var eye:=v.to_global(v.eye())
		lens.look_at_from_position(eye,eye+Vector3(0.,-.19,-1.),Vector3.UP)
		lens.fov=79.
		await see("cab_"+str(i))
		for k in 130:
			var speed:=6.*sin(k*.032)
			v.tick(1./60.,speed,k>35 and k<99,.08)
			for j in 2:
				var hand:MeshInstance3D=v._driver.get_child(j*2)
				var target:Vector3=Layout.grip(i,j*2.-1.)
				var axis:=Vector3.RIGHT if i<Layout.LYNX else Vector3.UP
				check(hand.position.distance_to(target)<.023 and absf(hand.basis.y.dot(axis))>.999,"ось рукояти "+str(i))
				if k in [32,72,117]:
					lens.look_at_from_position(eye,v._root.to_global(target),Vector3.UP)
					lens.fov=52.
					await see("side_%d_%d_%03d"%[i,j,k],1)
		v.set_driver(false)
		check(not v._driver.visible,"выход из кабины")
		v.queue_free()
		await frames(3)
	await _end_run()
