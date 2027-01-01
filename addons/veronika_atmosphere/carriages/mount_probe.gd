extends RefCounted
## Optional fail-closed helper for a *reviewed*, flat section of the +X side
## sheet of a stationary ordinary wagon. Does not read physics or change mesh.
## Pass only the opaque body skin in train-local coordinates; this is not a
## generic detector for interactions / semantic safety. Cache per shared hull.
const HALF_YZ := Vector2(0.21,0.65)
const MIN_X := 1.35
const MAX_X := 1.72

static func resolve(mesh: Mesh, surface: int, center_yz: Vector2) -> Dictionary:
	if not (mesh is ArrayMesh) or surface<0 or surface>=mesh.get_surface_count():
		return {}
	if (mesh as ArrayMesh).surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
		return {}
	if not center_yz.is_finite() or center_yz.x+HALF_YZ.x>=1.99 or center_yz.x-HALF_YZ.x<0.92 or absf(center_yz.y)>3.10:
		# Below every window and well away from door, ramp, plate and end panels
		# in the reviewed train/layout.gd. Does NOT approve story/service props.
		return {}
	var arrays:=mesh.surface_get_arrays(surface)
	if arrays.size()!=Mesh.ARRAY_MAX:
		return {}
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var inds:PackedInt32Array=PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX]!=null:
		inds=arrays[Mesh.ARRAY_INDEX]
	var count:=vertices.size() if inds.is_empty() else inds.size()
	if count<3 or count%3!=0 or count>600000:
		return {}
	var rect:=Rect2(center_yz-HALF_YZ,HALF_YZ*2)
	var hits: Array[float]=[]
	var probe: Array[Vector2]=[]
	for dy in [-1,0,1]:
		for dz in [-1,0,1]:
			probe.append(center_yz+Vector2(dy*HALF_YZ.x,dz*HALF_YZ.y))
			hits.append(-INF)
	var front_in_rect:float=-INF
	for j in range(0,count,3):
		var ia:int=j if inds.is_empty() else inds[j]
		var ib:int=j+1 if inds.is_empty() else inds[j+1]
		var ic:int=j+2 if inds.is_empty() else inds[j+2]
		if mini(ia,mini(ib,ic))<0 or maxi(ia,maxi(ib,ic))>=vertices.size():
			return {}
		var a:=vertices[ia];var b:=vertices[ib];var c:=vertices[ic]
		if not a.is_finite() or not b.is_finite() or not c.is_finite():
			return {}
		var xmax:=maxf(a.x,maxf(b.x,c.x))
		if xmax<MIN_X or minf(a.x,minf(b.x,c.x))>MAX_X+0.12:
			continue
		var aa:=Vector2(a.y,a.z);var bb:=Vector2(b.y,b.z);var cc:=Vector2(c.y,c.z)
		var tri_box:=Rect2(aa,Vector2.ZERO).expand(bb).expand(cc)
		if not rect.intersects(tri_box,true):
			continue
		# Conservative: a protrusion whose projected bounding box overlaps the
		# mounting surface rejects the candidate; modest false positives are OK.
		front_in_rect=maxf(front_in_rect,xmax)
		var v0:=bb-aa;var v1:=cc-aa
		var den:=v0.cross(v1)
		if absf(den)<0.0000001:continue
		for k in range(probe.size()):
			var r:=probe[k]-aa
			var u:=r.cross(v1)/den;var v:=v0.cross(r)/den
			if u>=-0.0001 and v>=-0.0001 and u+v<=1.0001:
				var x:=a.x+(b.x-a.x)*u+(c.x-a.x)*v
				hits[k]=maxf(hits[k],x)
	var min_hit:float=hits.min()
	var max_hit:float=hits.max()
	if min_hit<MIN_X or max_hit>MAX_X or max_hit-min_hit>0.006 or front_in_rect-max_hit>0.009:
		return {}
	return {"mount":Transform3D(Basis.IDENTITY,Vector3(max_hit+0.002,center_yz.x,center_yz.y))}
