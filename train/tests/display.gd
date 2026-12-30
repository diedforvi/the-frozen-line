extends SceneTree
# Витринные вагоны не добавляют физику, не зависят друг от друга и от партии.
const Car = preload("res://train/car.gd")
const L = preload("res://train/layout.gd")
var checks:=0
var errors:=0

func _initialize():
	call_deferred("_test")

func _check(ok:bool,kind:int,what:String):
	checks+=1
	if not ok:
		errors+=1
		printerr("Не пройдено | ",L.SIGNS[kind]," • ",what)

func _test():
	for k in 8:
		var still:=Car.new()
		root.add_child(still)
		still.setup_display(0,k)
		_check(still._car_meshes.size()==2,k,"оболочка и дверь")
		for version in 2:
			var car:=Car.new()
			root.add_child(car)
			if version==0:
				car.setup_display(0,k,true)
				_check(still._enamel==car._enamel and still._coach.mesh==car._coach.mesh,k,"общие сетки")
			else:
				car.setup(1,k,{"powered":true},false)
			_check(car.find_children("*","CollisionObject3D",true,false).is_empty(),k,"отсутствие физики")
			_check(not car.is_processing(),k,"пассивная модель")
			_axles(car)
			car.set_travel(.383*PI*.5)
			var params:Vector4=car._coach.get_instance_shader_parameter(&"machinery")
			_check(is_equal_approx(params.z,1.5*PI),k,"направление поезда")
			_check(params.x==1.,k,"питание витринного вагона")
			_check(is_zero_approx(still._coach.get_instance_shader_parameter(&"machinery").z),k,"сосед стоит")
			if version==0: _ride(car,still)
			car.set_travel(-.383*PI*.5)
			_check(is_equal_approx(car._coach.get_instance_shader_parameter(&"machinery").z,.5*PI),k,"задний ход")
			car.state.powered=false
			car.refresh()
			params=car._coach.get_instance_shader_parameter(&"machinery")
			_check(is_equal_approx(params.z,.5*PI) and params.x==0.,k,"свет независим от хода")
			if version==0:
				_check(not car._fixtures.front().visible,k,"освещение салона выключено")
				if k==L.ENGINE:
					car.set_travel(13.5)
					_check(not car._headlights.visible,k,"фары и блики погашены")
					_check(is_zero_approx(car._coach.get_instance_shader_parameter(&"suspension").w),k,"дворники без питания")
			car.free()
		still.free()
	print("Витринные модели и вращение колёс • ",checks-errors,"/",checks)
	quit(1 if errors>0 else 0)

func _axles(car):
	var arrays:Array=car._coach.mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var uv2:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var axes:={}
	var last_cap:=.0
	var first_cap:=INF
	var lining:=0
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var coat:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var largest:=0.
	var smallest:=INF
	var frame:=0
	var coils:=0
	var left_wiper:=0
	var right_wiper:=0
	for i in pos.size():
		if absf(pos[i].y-3.5485)<.00025 and uv[i].y<.0 and coat[i].r>.87:
			first_cap=minf(first_cap,pos[i].z)
			last_cap=maxf(last_cap,pos[i].z)
			lining+=1
		if absf(uv2[i].y)<4.:
			var value:=uv2[i].y
			if value>3.7:frame+=1
			elif value>3.:coils+=1
			elif value>2.85:right_wiper+=1
			elif value< -2.85:left_wiper+=1
			continue
		var point:=pos[i]
		var pivot:=uv2[i].y
		var k:=roundi(absf(pivot)*1000)*signi(int(pivot))
		axes[k]=true
		var radius:=Vector2(point.y-.483,point.z-pivot).length()
		largest=maxf(largest,radius)
		if absf(absf(point.x)-.853)<.001:
			smallest=minf(smallest,point.y)
	_check(axes.size()==4 and axes.has_all([-7449,-5367,5367,7449]),car.kind,"четыре пары")
	_check(lining>0 and last_cap<9.36 and first_cap>(4.052 if car.kind==L.TANK else -9.36),car.kind,"обшивка потолка внутри торцевой стенки")
	_check(largest<=.406 and largest>=.382,car.kind,"геометрия колеса")
	_check(smallest>=.099 and smallest<=.121,car.kind,"поверхность катания")
	_check(frame>0,car.kind,"неподвижная рама тележки")
	_check((coils>0)==car.details,car.kind,"ближние рессоры")
	var fitted:bool=car.details and car.kind==L.ENGINE
	_check((left_wiper>0)==fitted and (right_wiper>0)==fitted,car.kind,"пара стеклоочистителей")

func _ride(car,still):
	var k:int=car.kind
	var spots:Array=car.find_children("*","SpotLight3D",true,false)
	_check(spots.size()==(3 if k==L.ENGINE else 0),k,"передние фонари")
	if k==L.ENGINE:
		for i in spots.size():
			var spot:SpotLight3D=spots[i]
			var d:Vector3=-spot.basis.z
			_check(spot.is_visible_in_tree() and d.z<-.9 and d.y<-.2,k,"направлен на путь")
			_check(spot.position.distance_to(L.HEADLIGHTS[i]+Vector3.FORWARD*.101)<.001,k,"у отражателя")
	var raised:=false
	var tilted:=false
	var contact:=true
	var brake:=true
	for i in 121:
		var distance:=i*.271
		car.set_travel(distance)
		var settings:Vector4=car._coach.get_instance_shader_parameter(&"suspension")
		var pose:Transform3D=car._suspended.transform
		var ang:float=car._coach.get_instance_shader_parameter(&"machinery").z
		raised=raised or absf(settings.y)>.005
		tilted=tilted or (absf(settings.x)>.0005 and absf(settings.z)>.002)
		brake=brake and absf(settings.x)<.004 and absf(settings.y)<.04 and absf(settings.z)<.01
		for z:float in [-7.449,-5.367,5.367,7.449]:
			for s:float in [-1,1]:
				# Эмулируем шейдер на точке текущего контакта колеса с рельсом.
				var axle:=Vector3(.759*s,.483,z)
				var start:=Vector3.DOWN.rotated(Vector3.RIGHT,-ang)*L.WHEEL_RADIUS
				var point:=axle+start.rotated(Vector3.RIGHT,ang)
				var local:=(point-Vector3.UP*settings.y).rotated(Vector3.RIGHT,-settings.x).rotated(Vector3.BACK,-settings.z)
				var actual:=pose*local
				contact=contact and absf(actual.y-.1)<.00001 and actual.distance_to(point)<.00001
	_check(raised and tilted and brake,k,"кузов следует неровностям без скачков")
	_check(contact,k,"все скаты касаются рельса при качке")
	_check(car._coach.get_parent()==car._suspended and car._suspended.is_ancestor_of(car._motor),k,"оболочка и механизмы движутся вместе")
	_check(still._suspended.transform.is_equal_approx(Transform3D.IDENTITY),k,"сосед без качки")
	car.set_travel(13.5,0.)
	_check(car._suspended.transform.is_equal_approx(Transform3D.IDENTITY),k,"качку можно отключить")
	var w:float=car._coach.get_instance_shader_parameter(&"suspension").w
	_check(absf(w-(.702 if k==L.ENGINE else .0))<.0001,k,"ход дворников")
	car.set_travel(.0)
	_check(car._suspended.transform.is_equal_approx(Transform3D.IDENTITY),k,"возврат в ноль")
	car.set_loop_travel(.0)
	var first:Transform3D=car._suspended.transform
	car.set_loop_travel(1.-1./1440.)
	var end:Transform3D=car._suspended.transform
	var angle:float=car._motor.get_instance_shader_parameter(&"machinery").z
	_check(first.origin.distance_to(end.origin)<.006 and first.basis.get_rotation_quaternion().angle_to(end.basis.get_rotation_quaternion())<.005,k,"подвеска на границе проезда")
	_check(absf(angle_round(angle))<.17,k,"привод на границе проезда")
	car.set_loop_travel(1.)
	_check(first==car._suspended.transform and is_zero_approx(car._rolling_angle),k,"повтор полного круга")
	car.set_travel(.0)
	_check(is_zero_approx(car._motor.get_instance_shader_parameter(&"suspension").w),k,"возврат к свободному ходу")

func angle_round(radians:float)->float:
	return wrapf(radians,-PI,PI)
