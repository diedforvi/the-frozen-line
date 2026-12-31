extends Skeleton3D
## Единое сечение на каждую суставную складку. Промежуточная кость
## поворачивается на половину угла и сохраняет объём согнутого пальца.
const G=preload("res://story/reels/props.gd")
const R=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const RADIUS=[.0103,.0105,.0099,.0086,.012]
const LENGTH=[.075,.083,.077,.064,.066]
const X=[.0293,.0095,-.0103,-.0293,.025]
const Y=[.083,.088,.085,.077,.0375]
const WARM=Color("#cd9175")
const ROSE=Color("#bd8069")
const NAIL=Color("#d6a18b")
const COUNT=20

static var _cache:={}
var digits:=[]
var model:MeshInstance3D
var _bones:=PackedInt32Array()
var _weights:=PackedFloat32Array()

static func joint_length(digit:int,j:int) -> float:
	return LENGTH[digit]*([.47,.294,.236][j] if digit<4 else [.591,.409][j])

func build(palm:Node3D,side:float) -> void:
	var fresh:=not _cache.has(side)
	var form:=G.new()
	var skin:=Skin.new()
	for i in 5:
		var base:=Vector3(X[i]*side,Y[i],.008 if i==4 else .0)
		var parent:=palm
		var chain:=[]
		var count:=3 if i<4 else 2
		for j in count:
			var joint:=G.pivot(parent,base if j==0 else U*joint_length(i,j-1))
			parent=joint
			chain.append(joint)
			var start:=get_bone_count()
			for k in 2:
				add_bone("knuckle_%d_%d_%d"%[i,j,k])
				if fresh:skin.add_bind(start+k,Transform3D(Basis.IDENTITY,-base))
			if fresh:
				_segment(form,base,i,j,start,j==count-1)
			base+=U*joint_length(i,j)
		digits.append(chain)
	if fresh:
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=form.verts
		data[Mesh.ARRAY_INDEX]=form.tris
		data[Mesh.ARRAY_NORMAL]=form.norms
		for i in form.paint.size():
			var color:=form.paint[i]
			color.a=.75 if side>0. else .25
			form.paint[i]=color
		data[Mesh.ARRAY_COLOR]=form.paint
		data[Mesh.ARRAY_BONES]=_bones
		data[Mesh.ARRAY_WEIGHTS]=_weights
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(0,G.pigment(G.HAND))
		_cache[side]=[mesh,skin]
		_bones=PackedInt32Array()
		_weights=PackedFloat32Array()
	model=G.instance(self,_cache[side][0])
	model.skin=_cache[side][1]
	model.skeleton=NodePath("..")
	model.custom_aabb=AABB(Vector3(-.125,-.066,-.09),Vector3(.25,.275,.26))

func update_pose() -> void:
	var index:=0
	for chain in digits:
		var t:=Transform3D.IDENTITY
		for segment in chain:
			var previous:=t.basis
			t=t*segment.transform
			# В основании большого пальца нет продольного стыка с ладонью.
			var rot:=previous.slerp(t.basis,.5) if index!=24 else t.basis
			set_bone_pose(index,Transform3D(rot,t.origin))
			set_bone_pose(index+1,t)
			index+=2

func _bind(to:int,bone:int,mix:float=.0) -> void:
	for j in range(_bones.size()/4,to):
		_bones.append_array(PackedInt32Array([bone,bone+1 if mix>0. else bone,0,0]))
		_weights.append_array(PackedFloat32Array([1.-mix,mix,0.,0.]))

func _segment(b:G,base:Vector3,digit:int,j:int,bone:int,last:bool) -> void:
	var thumb:=digit==4
	var size:=joint_length(digit,j)
	var w:float=RADIUS[digit]*(1.-j*.073)
	var tint:=WARM.lerp(ROSE,.089+.133*j)
	var rows:=[]
	if j==0:
		# Основание уходит под подушечку ладони.
		if thumb:
			rows.append_array([[-.011, .62,.71,.0,.0],[-.007,.939,.92,.0,.0],
				[-.003,1.08,1.08,.0,.0]])
		else:
			rows.append_array([[-.009,.8,.93,.0,.0],[-.006,.982,1.092,.0,.0],
				[-.003,1.02,1.092,.0,.0]])
	if thumb and j==0:
		rows.append_array([[.0,1.198,1.166,.0,.0],[.008,1.292,1.252,.0,.7],
			[.0115,1.196,1.193,.012,.962],[.0144,1.089,1.087,.019,1.],
			[.0168,1.009,1.023,.022,1.]])
	else:
		rows.append_array([[.0,1.01,1.033,.0,.0],[w*.31,.993,.974,.0,.35],
			[w*.69,.965,.949,.023,.839]])
	if last:
		rows.append_array([[size*.489,.961,.965,.017,1.],[size*.723,.977,.983,.024,1.],
			[size*.88,.962,.962,.039,1.],[size,.917,.913,.062,1.],
			[size+w*.268,.832,.818,.074,1.],[size+w*.478,.646,.621,.097,1.],
			[size+w*.607,.419,.409,.116,1.],[size+w*.664,.19,.196,.12,1.]])
	else:
		rows.append_array([[size*.48,.926,.963,.026,1.],[size-w*.62,.89,.906,.005,1.18],
			[size-w*.295,.911,.926,.0,1.66]])
	for k in rows.size():
		var spec:Array=rows[k]
		var y:float=spec[0]
		var near:=maxf(0.,1.-absf(y)/(.66*w))
		var far:=.0 if last else maxf(0.,1.-absf(size-y)/(.72*w))
		for q in COUNT:
			var angle:=TAU*q/COUNT
			var x:=sin(angle)
			var z:=cos(angle)
			var pad:=maxf(.0,z)
			var crease:=pad*(near+far)
			var p:=base+Vector3(signf(x)*pow(absf(x),.939)*spec[1]*w,y,
				(signf(z)*pow(absf(z),.954)*spec[2]+spec[3]-.105*crease)*w)
			var dy:float=-.04
			if thumb and j==0:dy=.82*(1.-smoothstep(.007,.021,y))
			if last and y>=size*.88:dy=clampf((y-size*.824)/(w*.878),0.,1.4)
			var n:=Vector3(x,dy,z)
			if j==0 and y<.002 and not thumb:n=n.lerp(Vector3(.19*x,.17*maxf(0.,z),z),.76)
			var tone:=tint.lerp(ROSE,.219*pad+.55*crease).darkened(.048*crease)
			b._put(p,n,tone)
		var weight:float=spec[4]
		_bind(b.verts.size(),bone+floori(weight),weight-floorf(weight))
		if k>0 or j>0:b._bridge(b.verts.size()-COUNT*2,b.verts.size()-COUNT,COUNT)
	if last:
		b._cap(b.verts.size()-COUNT,COUNT,base+U*(size+.682*w)+Z*w*.12,1.,tint)
		var anchor:=b.offset
		b.offset=base
		_nail(b,size,w)
		b.offset=anchor
		_bind(b.verts.size(),bone+1)

func _nail(b:G,length:float,w:float) -> void:
	# Пластина идёт по скруглению последней фаланги.
	var previous:=PackedVector3Array()
	var previous_normals:=PackedVector3Array()
	for i in 13:
		var t:=float(i)/12.
		var row:=PackedVector3Array()
		var normals:=PackedVector3Array()
		for j in 17:
			var u:=(j-8)*.125
			var x:=u*(.553+.154*sin(t*PI))
			var y:=.364+.705*t+u*u*(.142-.238*t)
			var narrow:=smoothstep(.774,1.1,y)
			var radius:=.963-.162*narrow
			var h:=radius*pow(maxf(.01,1.-pow(absf(x/.93),2.136)),.469)
			var z:float=-h-.029
			normals.append(Vector3(x,.189*narrow,-h).normalized())
			row.append(Vector3(x*w,y*length,z*w))
			if i>0 and j>0:
				var tint:=NAIL.lerp(ROSE,.203*pow(absf(u),4.)).lightened(.077 if i==12 else .003)
				var first:=b.verts.size()
				b._put(previous[j-1],previous_normals[j-1],tint)
				b._put(row[j-1],normals[j-1],tint)
				b._put(row[j],normals[j],tint)
				b._put(previous[j],previous_normals[j],tint)
				b.tris.append_array(PackedInt32Array([first,first+2,first+1,first,first+3,first+2]))
		previous=row
		previous_normals=normals
