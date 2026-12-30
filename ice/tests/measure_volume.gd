extends SceneTree
const IceField = preload("res://ice/field.gd")
const Surface = preload("res://ice/surface.gd")
func _init() -> void:
	var field := IceField.new()
	field.setup(0,0.4,{})
	var original := _volume(field)
	print("field ",field.initial_kg, " geom ",original, " ratio ",original/field.initial_kg)
	for brush: float in [.22,.30,.40,.65,1.0,1.5,4.0]:
		var f:=IceField.new()
		f.setup(0,0.4,{})
		var amount:=f.cut(Vector3(2.07547,1.88,5.8), Vector3.ONE*brush, 50000.)
		var visual:=original - _volume(f)
		print("r=",brush, " field ",amount, " mesh ",visual, " % ",visual/amount*100.)
	quit()
func _volume(field: IceField)->float:
	var sum:=0.
	var span:=Vector3i(24,24,24)
	var dims: Vector3i = (field.dimensions - Vector3i.ONE * 2) / span + Vector3i.ONE
	for z in dims.z:
		for y in dims.y:
			for x in dims.x:
				var arrays:=Surface.extract(field,Vector3i(x,y,z),span)
				if arrays.is_empty():
					continue
				var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
				for i in range(0,ids.size(),3):
					sum += verts[ids[i]].cross(verts[ids[i+2]]).dot(verts[ids[i+1]]) / 6.
	return sum * IceField.DENSITY
