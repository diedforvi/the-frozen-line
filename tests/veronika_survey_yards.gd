## Offline QA: load the same baked yards as the game; write a private geometric survey.
## Never installed in the shipping scene. Run using --script from the project root.
extends SceneTree
const Stop=preload("res://station/stops/stop.gd")
const Modules=preload("res://station/stops/modules.gd")
func _initialize()->void:
	call_deferred("survey")
func xyz(p:Vector3)->Array:return [p.x,p.y,p.z]
func survey()->void:
	var out:=OS.get_environment("YARD_SURVEY")
	if out.is_empty():quit(2);return
	for n in Stop.YARDS.size():
		var room:=Node3D.new()
		root.add_child(room)
		var yard=Stop.YARDS[n].new()
		yard.mount(room,Modules.key(n))
		var people:Dictionary={}
		for who in yard.rounds:
			var active:Array=[]
			for course in [yard.rounds[who],yard.later.get(who,[])]:
				var points:Array=[]
				for p in course:points.append([xyz(p[0]),str(p[2])])
				active.append(points)
			people[who]=active
		var facts:={"people":people,"interactive":{},"shapes":[]}
		for k in yard.props:
			var node=yard.props[k]
			if node is Node3D:facts.interactive[k]=xyz(node.global_position)
		for sh in room.find_children("*","CollisionShape3D",true,false):
			if sh.disabled or sh.shape==null:continue
			var size:=Vector3.ZERO
			if sh.shape is BoxShape3D:size=sh.shape.size
			elif sh.shape is CylinderShape3D:size=Vector3(sh.shape.radius*2.,sh.shape.height,sh.shape.radius*2.)
			elif sh.shape is SphereShape3D:size=Vector3.ONE*sh.shape.radius*2.
			else:continue
			var box:AABB=sh.global_transform*AABB(-size*.5,size)
			facts.shapes.append([xyz(box.position),xyz(box.end),str(sh.get_parent().get_meta("point",""))])
		var file:=FileAccess.open(out+"/yard_%d.json"%n,FileAccess.WRITE)
		if file==null:quit(3);return
		file.store_string(JSON.stringify(facts));file.close()
		# Store visible faces once; a compact binary soup lets the independent QA
		# test ray samples/clearance against rendered geometry, not only colliders.
		var geom:=FileAccess.open(out+"/yard_%d.v3"%n,FileAccess.WRITE)
		for mesh_node in room.find_children("*","MeshInstance3D",true,false):
			if mesh_node.mesh==null or not mesh_node.is_visible_in_tree():continue
			var faces:PackedVector3Array=mesh_node.mesh.get_faces()
			if not faces.is_empty():geom.store_buffer((mesh_node.global_transform*faces).to_byte_array())
		geom.close()
		print("GEOMETRY-SURVEY yard=",n," m=",facts.shapes.size()," props=",facts.interactive.size()," crew=",people.size())
		room.free()
	quit()
