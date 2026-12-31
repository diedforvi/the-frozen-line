extends "res://hands/tests/grip_check.gd"
## Цилиндры в натуральную величину, радиусы по чертежам. Координаты
## перчатки считаются после сгибания пальцев в вершинном шейдере.
const Shots=preload("res://story/sequence.gd")
var points:PackedVector3Array
var labels:PackedVector2Array
var records:={}
var poses:=0
var comparisons:=0
var count:=0
var cached:={}
var step:=9

func _cylinder(g:MeshInstance3D,part:Node3D,o:Vector3,right:bool,r:float,low:float,high:float,id:String,t:float):
	if not g.is_visible_in_tree() or not part.is_visible_in_tree():return
	var rel:Transform3D=part.global_transform.affine_inverse()*g.global_transform
	rel.origin-=o
	var p:Vector4=g.get_instance_shader_parameter(&"palm_fit")
	if not id in records:records[id]=[.0,.0,0,.0,.0,.0,0,.0,.0]
	var result:Array=records[id]
	var base:=rel.origin
	var radial:float=Vector2(base.z,base.y if right else base.x).length()
	if radial>r+.159:return
	if p not in cached:
		var bent_points:=PackedVector3Array()
		for i in range(0,points.size(),step):
			bent_points.append(bent(points[i],-labels[i].y,p,Vector4.ZERO,Vector2.RIGHT))
		cached[p]=bent_points
	var coords:PackedVector3Array=rel*cached[p]
	var minimum:=.25
	var tag:=0
	for k in coords.size():
		var v:=coords[k]
		var y:=v.x if right else v.y
		if y<low or y>high:continue
		var m:=Vector2(v.z,v.y if right else v.x).length()
		if m<minimum:
			minimum=m
			tag=int(-labels[k*step].y)
	comparisons+=coords.size()
	poses+=1
	var d:=1000.*(r-minimum)
	if d>result[0]:
		result[0]=d;result[1]=t;result[2]=tag;result[3]=p.y
	if p.y<.001 and radial<.0005:
		result[6]+=1
		result[4]=maxf(result[4],d)
		result[5]=maxf(result[5],-d)
	if d>2. and "log" in args:print("%s t%.3f  %.2f мм ф%d, %.3f, "%[id,t,d,tag,p.y],rel.basis.inverse()*-rel.origin)
	if d>2.:result[7]+=1
	if d>2.:count+=1
	result[8]+=1

func _start()->void:
	if deep:step=1
	var viewport:=SubViewport.new()
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var lens:=Camera3D.new()
	viewport.add_child(lens)
	for k in ["platform","switchboard","receiver"]:
		var scene=load("res://story/"+k+".gd").new()
		viewport.add_child(scene)
		if k=="platform":scene.configure("post",{},false)
		scene.install(lens)
		var hands=scene.tools if k=="platform" else scene.hands
		var data=hands.gloves[1].mesh.surface_get_arrays(0)
		points=data[Mesh.ARRAY_VERTEX]
		labels=data[Mesh.ARRAY_TEX_UV2]
		for a in Shots.STAGES[k]:
			if a not in ["trowel","lid","pull","give","bell","pickup"]:continue
			var total:float=Shots.TIME[a]
			for j in range(0,ceili(60.*total),1 if deep or "log" in args else 3):
				var t:=j/60.
				scene.sample(a,t/total,true)
				match a:
					"trowel","give","lid":
						var prop:Node3D=scene.shovel if k=="platform" else hands.toy
						_cylinder(hands.gloves[1],prop,Vector3.ZERO,false,.0164,-.084,.18,a,t)
						if a=="lid":_cylinder(hands.gloves[0],scene.parts.lid,scene.Parts.HANDLE,true,.015,-.053,.053,"крышка",t)
					"pull":
						for i in 2:
							_cylinder(hands.gloves[i],scene.parts.lever,scene.BOLT,true,.023,-.124,.124,"рычаг"+str(i),t)
					"bell","pickup":
						_cylinder(hands.gloves[0],scene.prop.handle,Vector3.ZERO,false,.022,-.081,.081,a,t)
			cached.clear()
		scene.free()
		lens.environment=null
	viewport.free()
	for k in records:
		var a:Array=records[k]
		print(k,"   вдавление %.3f мм t=%.3f ф%d раскрытие %.3f, захват %.3f / %.3f мм, кадров %d, за пределами %d/%d"%a)
		expect(a[0]<=2.0 and a[5]<2.0,k)
	print("Сечения ",poses,"    выборок ",comparisons,"   нарушений ",count)
	quit(0 if failures.is_empty() and poses>0 else 1)
