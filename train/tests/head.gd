extends "res://train/tests/recovery.gd"
## Кадры движущегося состава для проверки витринных вагонов и направлений фар.
func _test():
	_stage()
	var ties:=MultiMesh.new()
	ties.transform_format=MultiMesh.TRANSFORM_3D
	var bar:=BoxMesh.new()
	bar.size=Vector3(2.42,.09,.19)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("634d44")
	bar.material=mat
	ties.mesh=bar
	ties.instance_count=100
	for i in 100:
		ties.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(0.,-.021,-37.+i*.739)))
	var sleepers:=MultiMeshInstance3D.new()
	sleepers.multimesh=ties
	stage.add_child(sleepers)
	for i in 4:
		var coach:=Car.new()
		stage.add_child(coach)
		coach.position.z=i*20.
		coach.setup_display(499-i,[L.ENGINE,L.MAIL,L.PASSENGER,L.FREIGHT][i],i==0)
		if i==0: car=coach
	await _shoot(7,"front",Vector3(5.5,1.52,-15.7),Vector3(.0,2.1,-7.9),36.,true)
	await _shoot(7,"portrait",Vector3(-.25,1.82,-16.3),Vector3(.0,2.04,-9.5),39.)
	await _shoot(7,"side",Vector3(10.47,1.33,-12.58),Vector3(.0,2.01,-4.58),36.)
	await _shoot(7,"wheel_bogie",Vector3(4.,.42,-7.831),Vector3(.759,.55,-6.47),36.)
	car.set_travel(.481)
	await _shoot(7,"wheel_roll",Vector3(4.,.42,-7.831),Vector3(.759,.55,-6.47),36.)
	car.set_travel(1.437)
	await _shoot(7,"passing",Vector3(6.52,1.36,-11.69),Vector3(.0,2.17,-6.67),47.)
	car.set_travel(2.311)
	await _shoot(7,"crest",Vector3(5.22,5.51,-13.8),Vector3(.0,2.75,-6.08),43.)
	car.state.powered=false
	car.refresh()
	await _shoot(7,"quiet",Vector3(5.5,1.52,-15.7),Vector3(.0,2.1,-7.9),36.)
	print("Кабина и состав • ошибок ",bad)
	quit(1 if bad else 0)
