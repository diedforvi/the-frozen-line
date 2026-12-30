extends SceneTree
# Проверка зазоров по треугольникам, включая неконтактный декор и блики.
# Проверяются проход, подход к органам управления и резерв под сюжетные предметы.
const Car = preload("res://train/car.gd")
const L = preload("res://train/layout.gd")
const AXES := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
var checks:=0
var errors:=0
var car
var data:=[]

func _initialize():
	call_deferred("_test")

func _test():
	for k in 8:
		car=Car.new()
		root.add_child(car)
		car.setup(1,k,{"open":true,"secret":true},true)
		car.update_ramp(null)
		data.clear()
		for item in car._car_meshes:
			if item.visible:
				data.append([item.global_transform*item.mesh.get_aabb(),item.global_transform*item.mesh.get_faces(),
						item.mesh.resource_path.get_file()])
		var z0:float=4.78 if k==L.TANK else -7.29 if k==L.ENGINE else -7.82
		var z1:float=7.82 if L.direction(k)>0. else 7.216
		_area("продольный проход",Vector3(0,1.816,(z0+z1)*.5),Vector3(.68,1.75,z1-z0))
		_area("проём входа",Vector3(1.047,1.82,5.8),Vector3(1.98,1.757,1.15))
		_area("доступ к автомату",Vector3(.611,2.218,6.799),Vector3(.827,.682,.326))
		if k not in [L.TANK,L.ENGINE]:
			_area("стойка у входа",Vector3(-1.04,1.598,7.794),Vector3(.62,1.362,.82))
			_area("табличка",Vector3(-1.334,2.657,7.794),Vector3(.052,.58,.82))
			_area("панель",Vector3(-1.334,2.52,4.676),Vector3(.06,.51,.38))
			_area("декор над скамьёй",Vector3(1.334,2.883,8.415),Vector3(.066,.622,.903))
			_area("лоток для льда",Vector3(-1.099,1.52,5.84),Vector3(.36,.44,.9))
		car.free()
	print("Проверка зазоров по геометрии • ",checks-errors,"/",checks)
	quit(1 if errors>0 else 0)

func _area(hint:String,c:Vector3,size:Vector3):
	checks+=1
	var h:=size*.5
	var rect:=AABB(c-h,size)
	for entry in data:
		if not entry[0].intersects(rect):continue
		var f:PackedVector3Array=entry[1]
		for i in range(0,f.size(),3):
			if _inside(f[i]-c,f[i+1]-c,f[i+2]-c,h):
				errors+=1
				printerr("Занято | ",L.SIGNS[car.kind]," • ",hint," • ",entry[2]," • ",f[i])
				return

func _inside(a:Vector3,b:Vector3,c:Vector3,h:Vector3)->bool:
	# SAT. Сначала три оси параллелепипеда, затем плоскость и 9 попарных осей.
	for i in 3:
		if a[i]>h[i] and b[i]>h[i] and c[i]>h[i]:return false
		if a[i]<-h[i] and b[i]<-h[i] and c[i]<-h[i]:return false
	var n:=(a-b).cross(c-b)
	if absf(n.dot(a))>n.abs().dot(h):return false
	for edge:Vector3 in [a-b,b-c,c-a]:
		for d:Vector3 in AXES:
			var u:=edge.cross(d)
			var r:=h.dot(u.abs())
			var x:=a.dot(u)
			var y:=b.dot(u)
			var z:=c.dot(u)
			if minf(minf(x,y),z)>r or maxf(maxf(x,y),z)<-r:return false
	return true
