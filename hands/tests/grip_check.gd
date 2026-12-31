extends SceneTree
## Радиальные сечения двух тел через фактические сетки, без физики партии.
## Запуск только проверки — Godot --headless -s res://hands/tests/grip_check.gd
const Model=preload("res://hands/viewmodel.gd")
const Outfit=preload("res://hands/outfit.gd")
const CACHE="res://.cache/grasp130/"
const RINGS=45
const SPOKES=48
const SHAFT=128
const GLOVE=256
const PALM=512
const THUMB=1024
var args:PackedStringArray
var space:PhysicsDirectSpaceState3D
var ray=PhysicsRayQueryParameters3D.new()
var failures:=PackedStringArray()
var m:Model
var deep:=false

func _init() -> void:
	args=OS.get_cmdline_user_args()
	deep="deep" in args
	call_deferred("_start")

func expect(ok:bool,what:String) -> void:
	if not ok:
		push_error(what)
		failures.append(what)

# Эквивалент power_grip из finish.gdshader для проверки без Metal.
func turn(p:Vector2,center:Vector2,angle:float) -> Vector2:
	return (p-center).rotated(angle)+center

func bent(v:Vector3,seam:float,params:Vector4,shape:Vector4,axis:Vector2) -> Vector3:
	if seam<.5:return v
	var part:=floori(seam)
	var t:=fposmod(seam,1.)/.85
	var opening:=params.y
	var effort:=(params.z-.45)*(1.-opening)
	var point:=Vector2(v.x,v.z)
	var r:=point.length()
	var direction:=point/maxf(.001,r)
	var axes:=(Vector2(params.x,params.w)+v.y*Vector2(shape.x,shape.y)).clamp(Vector2.ONE*.014,Vector2.ONE*.026)
	var physical:=Vector2(direction.dot(axis),direction.dot(Vector2(-axis.y,axis.x)))
	var dr:=1./(physical/axes).length()-.016
	var reach:=1.-smoothstep(.030,.068,r)
	point+=reach*(direction*(dr-.00040*effort)+Vector2(shape.z,shape.w))
	if part==6:
		var tip:=smoothstep(.15,.83,t)
		var lift:=1.-pow(1.-opening,2.)
		var a:=-lift*1.04*smoothstep(.06,.68,t)-tip*effort*.050
		point.y-=tip*effort*.0025
		v.y+=tip*(lift*.016-effort*.006)
		point=turn(point,Vector2(.041,.037),a)
	elif part>=2:
		var amount:=smoothstep(.22,.96,t)
		var index:=part-2
		var move:=opening*(1.+(.16-.091*index)*(1.-opening))
		v.y+=amount*(1.46-index)*(move*.0076-effort*.0013)
		point=point.rotated(amount*(dr*56.-effort*.085))
		if move>.0:
			point=turn(point,Vector2(-.028,.002),move*.89*smoothstep(.47,.80,t))
			point=turn(point,Vector2(-.011,-.027),move*.91*smoothstep(.18,.51,t))
			point=turn(point,Vector2(.031,-.023),move*.46*smoothstep(.06,.28,t))
	return Vector3(point.x,v.y,point.y)

func body(mesh:Mesh,layer:int,basis:Basis=Basis.IDENTITY,origin:Vector3=Vector3.ZERO) -> StaticBody3D:
	var b:=StaticBody3D.new()
	b.collision_layer=layer
	b.collision_mask=0
	var c:=CollisionShape3D.new()
	var shape:=mesh.create_trimesh_shape()
	shape.backface_collision=true
	c.shape=shape
	b.add_child(c)
	b.transform=Transform3D(basis,origin)
	root.add_child(b)
	return b

func palm(g:MeshInstance3D,pressure:float) -> ArrayMesh:
	var a:=g.mesh.surface_get_arrays(0)
	var xyz:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var seam:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var params:=Vector4(.016,.0,.45,.016)
	var shape:=Vector4.ZERO
	var fit=g.get_instance_shader_parameter(&"palm_fit")
	if fit is Vector4:params=fit
	var form=g.get_instance_shader_parameter(&"palm_form")
	if form is Vector4:shape=form
	var axis:Vector2=g.get_instance_shader_parameter(&"palm_axis")
	params.z=pressure
	for k in xyz.size():
		xyz[k]=bent(xyz[k],-seam[k].y,params,shape,axis)
	a[Mesh.ARRAY_VERTEX]=xyz
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return result

func split(hand:ArrayMesh,grip:Transform3D) -> Array:
	# У части сборок Jolt номер треугольника отключён. Разбиваем тела
	# по выкройке и храним её номер на самом результате пересечения.
	var a:=hand.surface_get_arrays(0)
	var xyz:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var labels:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var triangles:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var sectors:=[]
	for i in 7:sectors.append(PackedVector3Array())
	for j in range(0,triangles.size(),3):
		var part:=clampi(floori(-labels[triangles[j]].y),0,6)
		for k in 3:sectors[part].append(xyz[triangles[j+k]])
	var bodies:=[]
	for part in sectors.size():
		if sectors[part].is_empty():continue
		var b:=StaticBody3D.new()
		b.collision_layer=THUMB if part==6 else (PALM if part==1 else GLOVE)
		b.collision_mask=0
		var c:=CollisionShape3D.new()
		var shape:=ConcavePolygonShape3D.new()
		shape.set_faces(sectors[part])
		shape.backface_collision=true
		c.shape=shape
		b.add_child(c)
		b.transform=grip
		b.set_meta("part",part)
		root.add_child(b)
		bodies.append(b)
	return bodies

func shell(seat:Transform3D,h:ArrayMesh,tag:String) -> void:
	var a:=h.surface_get_arrays(0)
	var xyz:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var tri:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	ray.collision_mask=SHAFT
	var crosses:=0
	var location:=Vector3.ZERO
	var distance:=.0
	for k in range(0,tri.size(),3):
		for q in 3:
			var p:=xyz[tri[k+q]]
			if p.x*p.x+p.z*p.z<.00057 and absf(p.y)<.047:continue
			ray.from=seat*p
			ray.to=seat*xyz[tri[k+(q+1)%3]]
			if ray.from.is_equal_approx(ray.to):continue
			var hit:=space.intersect_ray(ray)
			if not hit.is_empty():
				var local:Vector3=seat.affine_inverse()*hit.position
				var radius:=Vector2(local.x,local.z).length()
				if radius>.0265 or absf(local.y)>.054:
					crosses+=1
					if radius>distance:
						distance=radius
						location=local
	expect(crosses==0,"Кисть задевает корпус "+tag)
	print("  Защитная скоба %s · границ %d, точка "%[tag,crosses],location*1000.)

func thumb(grip:Transform3D,tag:String) -> void:
	var closest:=INF
	var contact:=0
	var count:=0
	for ix in range(-19,7):
		for iy in range(1,24):
			var base:=Vector3(float(ix)*.002,float(iy)*.002,.0)
			var upper:=grip*(base+Vector3.BACK*.081)
			var lower:=grip*(base+Vector3.BACK*.014)
			ray.collision_mask=GLOVE
			ray.from=upper
			ray.to=lower
			var pad:=space.intersect_ray(ray)
			if pad.is_empty():continue
			ray.collision_mask=THUMB
			ray.from=lower
			ray.to=upper
			var lock:=space.intersect_ray(ray)
			if lock.is_empty():continue
			var gap:=1000.*(lower.distance_to(lock.position)-lower.distance_to(pad.position))
			count+=1
			closest=minf(closest,gap)
			if absf(gap)<2.:contact+=1
	expect(closest>=-2.55 and closest<.65 and contact>=70,"Нет опоры большого пальца "+tag)
	if "spot" in args:print("  опора большого %s %.2f мм, площадь %d / %d мм²"%[tag,closest,4*contact,4*count])

func results(id:int,side:int,pressure:float,grip:Transform3D) -> void:
	var differences:=PackedFloat32Array()
	var radii:=PackedFloat32Array()
	var contact:=0
	var hollow:=0
	var digits:=PackedFloat32Array([INF,INF,INF,INF,INF,INF,INF])
	var support:=PackedInt32Array([0,0,0,0,0,0,0])
	var tag:="%d%s %d"%[id,"Л" if side==1 else "П",roundi(100.*pressure)]
	var wrap:=PackedByteArray()
	wrap.resize(SPOKES)
	var end:=Vector3.ZERO
	var spot:=Vector3.ZERO
	for i in RINGS:
		var level:=Vector3.UP*(i-22)*.002
		var center:=grip*level
		for j in SPOKES:
			var radial:=grip.basis*Vector3.RIGHT.rotated(Vector3.UP,j*TAU/SPOKES)
			ray.collision_mask=SHAFT
			ray.from=center+radial*.0265
			ray.to=center
			var touch:=space.intersect_ray(ray)
			if touch.is_empty():continue
			var radius:=center.distance_to(touch.position)
			radii.append(radius*1000.)
			ray.collision_mask=GLOVE|PALM|THUMB
			ray.from=center
			ray.to=center+radial*.067
			var hit:=space.intersect_ray(ray)
			if hit.is_empty():
				hollow+=1
				continue
			var gap:=1000.*(center.distance_to(hit.position)-radius)
			if differences.is_empty() or gap<end.x:
				end=Vector3(gap,i,j)
				spot=grip.affine_inverse()*hit.position
			differences.append(gap)
			var part:int=hit.collider.get_meta("part")
			digits[part]=minf(digits[part],absf(gap))
			if absf(gap)<1.10:
				contact+=1
				wrap[j]=1
				support[part]+=1
			elif gap>3.:hollow+=1
	if differences.is_empty():
		expect(false,"Нет сечений "+tag)
		return
	differences.sort()
	radii.sort()
	var size:=radii.size()
	var palm_hits:=wrap.count(1)*100./SPOKES
	var coverage:=contact*100./size
	var empty:=hollow*100./size
	var arm:Transform3D=m._held.transform*grip
	var line:Vector3=m._sleeves[side].basis.y.normalized()
	var along:=line.dot(arm.basis.y)
	var outward:=line.dot(arm.basis*Vector3(.06,.0,.035).normalized())
	print("%s r%.2f…%.2f mm мин%.2f p05%.2f p50%.2f | контакт %.1f%%, пусто %.1f%%, охват %.1f%% | в осях %.2f %.2f | точек %s"%[tag,radii[0],radii[-1],differences[0],differences[floori(differences.size()*.05)],differences[differences.size()/2],coverage,empty,palm_hits,along,outward,support])
	if "spot" in args:print("  максимум ",spot*1000.," зазор ",digits)
	thumb(grip,tag)
	expect(palm_hits>=81.,"Угловой охват "+tag)
	expect(coverage>46.,"Общая опора "+tag)
	expect(differences[0]>-1.95,"Сильное вхождение в рукоять "+tag)
	for k in range(1,6):expect(support[k]>70,"Нет прижима детали %d, "%k+tag)

func _start() -> void:
	var camera:=Camera3D.new()
	root.add_child(camera)
	m=Model.new()
	camera.add_child(m)
	var list:=[]
	for token in args:
		if token.is_valid_int() and int(token) in range(10):list.append(int(token))
	if list.is_empty():list=range(10)
	ray.hit_from_inside=true
	ray.hit_back_faces=true
	space=camera.get_world_3d().direct_space_state
	for id in list:
		m.equip(id,true)
		var test_mesh:=CACHE+"stage/body%d.res"%id
		if "stage" in args and ResourceLoader.exists(test_mesh):m._body.mesh=load(test_mesh)
		var tool:=body(m._body.mesh,SHAFT)
		for side in 2:
			var g:MeshInstance3D=m._gloves[side]
			if not g.visible:continue
			if "stage" in args:g.mesh=load(CACHE+"stage/glove.res")
			var pressures:=[.17,.45,1.] if deep else [.45]
			for effort in pressures:
				var hand:=palm(g,effort)
				var physical:=split(hand,g.transform)
				await physics_frame
				await physics_frame
				results(id,side,effort,g.transform)
				if "shell" in args:shell(g.transform,hand,"%d-%d"%[id,side])
				for item in physical:item.queue_free()
				await process_frame
		tool.queue_free()
		await process_frame
	camera.queue_free()
	await process_frame
	print("Проверка сечений, ошибок ",failures.size())
	quit(mini(failures.size(),1))
