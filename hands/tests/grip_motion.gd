extends "res://hands/tests/grip_check.gd"
## Кромки реальных треугольников рукава, корпуса и катушки.
## Отдельно проверяем обе руки на ключевых фазах каждой анимации.
const Winch=preload("res://hands/winch.gd")
const Duration=preload("res://core/mining.gd")
const WINCH=4096
const CUFF=8192
var tests:=0
var threads:=0
var broad:=0
var problematic:=0
var counter:=0
var phase:=""

func _edges(mesh:Mesh) -> PackedVector3Array:
	var xyz:=PackedVector3Array()
	var a:=mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var tri:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var meta:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	for i in range(0,tri.size(),3):
		# Петля темляка изгибается вершинным шейдером отдельно от корпуса.
		if roundi(meta[tri[i]].x)%32==15:continue
		for j in 3:xyz.append(pos[tri[i+j]])
	return xyz

func _cast(tris:PackedVector3Array,placement:Transform3D,layer:int,bounds:AABB,part:String) -> void:
	counter+=1
	var probe:=placement*tris
	ray.collision_mask=layer
	for k in range(0,probe.size(),3):
		if not (bounds.has_point(probe[k]) or bounds.has_point(probe[k+1]) or bounds.has_point(probe[k+2])): continue
		broad+=1
		for i in 3:
			var start:=probe[k+i]
			var finish:=probe[k+(i+1)%3]
			if start.is_equal_approx(finish):continue
			ray.from=start
			ray.to=finish
			tests+=1
			var result:=space.intersect_ray(ray)
			if not result.is_empty():
				problematic+=1
				if problematic<44:print("Пересечение · ",phase," · ",part," · ",result.position*1000.)
				return

# Шейдер изгибает шнур, поэтому в сетке корпуса его вершины ещё
# расположены в исходной позе. Проверяем ось между кольцами отдельно.
func _tether() -> void:
	var local:Transform3D=m._sleeves[0].transform.affine_inverse()*m._held.transform
	var a:Vector3=m._material.get_shader_parameter("cord_socket")
	var b:Vector3=m._material.get_shader_parameter("cord_clip")
	var sag:Vector3=m._material.get_shader_parameter("cord_sag")
	expect((local*b).distance_to(Vector3(.033,.0245,.048))<.00001,"Конец шнура "+phase)
	for layer in [CUFF,PALM|GLOVE|THUMB]:
		var last:=Vector3.ZERO
		for i in range(1,30):
			var t:=float(i)/30.
			var p:=a.lerp(b,t)+4.*t*(1.-t)*sag
			if layer==CUFF:p=local*p
			if i>1:
				ray.collision_mask=layer
				ray.from=last
				ray.to=p
				threads+=1
				var hit:=space.intersect_ray(ray)
				expect(hit.is_empty(),"Темляк проходит сквозь руку "+phase)
			last=p

func _start() -> void:
	var camera:=Camera3D.new()
	root.add_child(camera)
	m=Model.new()
	camera.add_child(m)
	m.sync_mods(3,3,1,2,true)
	ray.hit_from_inside=true
	ray.hit_back_faces=true
	space=camera.get_world_3d().direct_space_state
	var base:=body(load("res://hands/baked/winch_frame.res"),WINCH)
	var drum:=body(load("res://hands/baked/winch_drum.res"),WINCH)
	var seam:=body(m._sleeves[0].mesh,CUFF)
	var guard:=body(m._fittings[1].mesh,CUFF)
	var axis_box:=AABB(Vector3(-.092,-.088,-.084),Vector3(.188,.165,.161))
	var belt_box:=AABB(Vector3(-.21,-.51,-.084),Vector3(.315,.6,.35))
	var jacket:=_edges(m._sleeves[0].mesh)
	jacket.append_array(_edges(m._fittings[1].mesh))
	var list:=[]
	for token in args:
		if token.is_valid_int() and int(token) in range(10):list.append(int(token))
	if list.is_empty():list=range(10)
	for id in list:
		m.equip(id,true)
		var attachments:=[]
		for n in m._held.get_children():
			if n==m._rotor or n in m._gloves or not n.visible or n.mesh==null:continue
			attachments.append(body(n.mesh,SHAFT,n.basis,n.position))
		var arm_box:=m._body.mesh.get_aabb().grow(.035)
		var casing:=_edges(m._body.mesh)
		var palm_group:=[]
		for i in 2:
			if not m._gloves[i].visible:continue
			palm_group.append(_edges(palm(m._gloves[i],.45)))
		if id in [1,3]:attachments.append_array(split(palm(m._gloves[0],.45),m._gloves[0].transform))
		var winch:=Winch.mount_frame(1. if m._gloves[1].visible else .0).affine_inverse()
		await physics_frame
		await physics_frame
		var phases:=[.0,.16,.29,.4,.53,.73,.92] if deep else [.0,.18,.4,.62]
		for index in (6 if "stress" in args else 2):
			var alt:=index%2==1
			var gait:=index>=2
			m.inspect_item=index>=4
			m.clear_sight=index>=4 and id<5
			m.sight_cut=index>=4 and id==9
			m.work_style="echo" if id==8 and gait else ("rotor" if id==9 and gait else "")
			for k in 6:m.pose(.05,1. if gait else .0,gait,Vector2(-55.,38.) if gait else Vector2.ZERO,not gait)
			var span:=Duration.duration(id,alt)
			m.strike(span,alt,id==0 and gait)
			var last:=.0
			for u:float in phases:
				m.pose((u-last)*span,1. if gait else .0,gait,Vector2(70.,-55.) if gait else Vector2.ZERO,not gait)
				last=u
				if alt and u==.0:continue
				phase="%d/%d/%02d"%[id,index,roundi(100.*u)]
				if id in [1,3]:_tether()
				for side in 2:
					if not m._gloves[side].visible:continue
					var arm:Transform3D=m._sleeves[side].transform
					if not "hook_only" in args:
						_cast(jacket,m._held.transform.affine_inverse()*arm,SHAFT,arm_box,"рукав %d и инструмент"%side)
					if side==1 and not "sleeve_only" in args:
						_cast(palm_group[1],winch*m._gloves[side].global_transform,WINCH,axis_box,"перчатка и станина")
						_cast(jacket,winch*arm,WINCH,belt_box,"рукав и подвес")
				if not "sleeve_only" in args:
					_cast(casing,winch*m._held.transform,WINCH,belt_box,"корпус и станина")
		for n in attachments:n.queue_free()
		await process_frame
	base.queue_free()
	drum.queue_free()
	seam.queue_free()
	guard.queue_free()
	camera.queue_free()
	await process_frame
	print("Пар сеток ",counter,", возможных граней ",broad,", лучей ",tests,", пересечений ",problematic)
	print("Отрезков темляков ",threads,", ошибок закрепления ",failures.size())
	quit(0 if problematic==0 and failures.is_empty() else 1)
