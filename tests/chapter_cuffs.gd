extends "res://hands/tests/grip_motion.gd"
## Манжета и примыкающие жёсткие детали, в локальной системе рукава.
## Та же проверка рёбер, что при игре с инструментами. Без физики партии.
const Cuts=preload("res://story/sequence.gd")
const Vehicle=preload("res://fleet/vehicle.gd")
const F=preload("res://fleet/layout.gd")
var cuff_box:AABB
var totals:={}
var poses:=0

func _model(source:Node3D)->PackedVector3Array:
	var hull:=PackedVector3Array()
	var inv:=source.global_transform.affine_inverse()
	var waiting:=[source]
	while not waiting.is_empty():
		var p:Node3D=waiting.pop_back()
		if p is MeshInstance3D and p.mesh:hull.append_array((inv*p.global_transform)*p.mesh.get_faces())
		waiting.append_array(p.get_children())
	return hull

func _restrict_in(hull:PackedVector3Array,center:Vector3)->PackedVector3Array:
	var region:=AABB(center-Vector3(.167,.18,.148),Vector3(.334,.38,.344))
	var result:=PackedVector3Array()
	for i in range(0,hull.size(),3):
		if not (region.has_point(hull[i]) or region.has_point(hull[i+1]) or region.has_point(hull[i+2])):continue
		for j in 3:result.append(hull[i+j])
	return result

func _pair(hull:PackedVector3Array,obj:Node3D,arm:Node3D,tag:String)->void:
	var relative:Transform3D=arm.global_transform.affine_inverse()*obj.global_transform
	var old:=problematic
	_cast(hull,relative,CUFF,cuff_box,tag)
	if problematic>old:totals[tag]=1+totals.get(tag,0)

func _cabins():
	for i in 6:
		var v:=Vehicle.new()
		root.add_child(v)
		v.setup(i)
		v.set_driver(true)
		var hull:PackedVector3Array=v._body.mesh.get_faces()
		var data:=[]
		for j in 2:
			data.append(_restrict_in(hull,F.grip(i,2.*j-1.)))
		for k in 130:
			v.tick(1./60.,8.*sin(k*.06),k>21 and k<93,.08)
			if k%6!=1:continue
			phase="кабина %d  ·  %d"%[i,k]
			for j in 2:_pair(data[j],v._body,v._cuffs[j],"Кабина %d, рука %d"%[i,j])
			poses+=1
		v.free()

func _start()->void:
	ray.hit_from_inside=true
	ray.hit_back_faces=true
	space=root.world_3d.direct_space_state
	var base:=preload("res://hands/baked/sleeve.res")
	var arm:=body(base,CUFF)
	cuff_box=base.get_aabb().grow(.004)
	await physics_frame
	await physics_frame
	if not "only_scene" in args:_cabins()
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
		var prop:Node3D
		var second:Node3D
		var hands
		match k:
			"platform":prop=scene.shovel;hands=scene.tools
			"switchboard":prop=scene.hands.toy;second=scene.parts.lever;hands=scene.hands
			"receiver":prop=scene.prop.handle;hands=scene.hands
		var main_hull:=_model(prop)
		var extra:=_model(second) if second else PackedVector3Array()
		for a in Cuts.STAGES[k]:
			if a not in ["trowel","lid","pull","give","bell","pickup"]:continue
			var total:float=Cuts.TIME[a]
			for j in range(0,ceili(60.*total),1 if deep else 5):
				var t:=j/60.
				scene.sample(a,t/total,true)
				phase="%s %.3f"%[a,t]
				poses+=1
				for i in 2:
					if hands.sleeves[i].visible:
						if prop.visible:_pair(main_hull,prop,hands.sleeves[i],a+" / предмет "+str(i))
						if a=="pull":_pair(extra,second,hands.sleeves[i],a+" / рычаг "+str(i))
		scene.free()
		lens.environment=null
	arm.free()
	viewport.free()
	await process_frame
	print("Позы ",poses,"   пар ",counter,"    лучей ",tests,"   пересечения ",totals)
	quit(0 if problematic==0 and tests>0 else 1)
