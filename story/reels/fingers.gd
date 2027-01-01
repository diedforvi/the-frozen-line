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
const NAIL=Color("#d59d89")
const EDGE=Color("#e9bda4")
const COUNT=24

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
		rows.append_array([[.0,1.19,1.15,.0,.0],[.0042,1.26,1.227,.0,.341],
			[.0079,1.249,1.238,.006,.69],[.0115,1.17,1.17,.012,.962],
			[.0144,1.082,1.098,.019,1.],[.0168,1.02,1.041,.022,1.]])
	elif j==0:
		rows.append_array([[.0,1.01,1.033,.0,.0],[w*.31,.993,.974,.0,.35],
			[w*.69,.965,.949,.023,.839]])
	else:
		# Вокруг сустава длину распределяем шире, чем у кончика.
		# Дуга снаружи образует костяшку, внутренние кромки складываются.
		rows.append_array([[.0,.994,1.008,.0,.0],[w*.137,.992,1.004,.003,.121],
			[w*.286,.986,.995,.008,.263],[w*.454,.974,.979,.012,.448],
			[w*.647,.962,.962,.016,.681],[w*.839,.957,.951,.018,.876]])
	if last:
		rows.append_array([[size*.489,.961,.965,.017,1.],[size*.723,.977,.983,.024,1.],
			[size*.88,.962,.962,.039,1.],[size,.917,.913,.062,1.],
			[size+w*.268,.832,.818,.074,1.],[size+w*.478,.646,.621,.097,1.],
			[size+w*.607,.419,.409,.116,1.],[size+w*.664,.19,.196,.12,1.]])
	else:
		rows.append_array([[size*.48,.935,.966,.026,1.],[size-w*.919,.908,.911,.013,1.074],
			[size-w*.721,.901,.91,.008,1.247],[size-w*.521,.902,.915,.005,1.469],
			[size-w*.312,.91,.925,.002,1.703],[size-w*.146,.917,.931,.0,1.869]])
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
				(signf(z)*pow(absf(z),.954)*spec[2]+spec[3]-.067*crease)*w)
			var dy:float=.026
			if thumb and j==0:
				dy=.259*sin(clampf((y-.006)/.014,-.4,1.)*PI)
			if last and y>=size*.88:dy=clampf((y-size*.824)/(w*.878),0.,1.4)
			var n:=Vector3(x,dy,z)
			if j==0 and y<.002 and not thumb:n=n.lerp(Vector3(.19*x,.17*maxf(0.,z),z),.76)
			var tone:=tint.lerp(ROSE,.207*pad+.5*crease+.223*(near+far))
			# Тёплая костяшка и тонкая складка на подушечке.
			tone=tone.darkened(.063*crease+.022*(near+far)*absf(z))
			b._put(p,n,tone)
		var weight:float=spec[4]
		_bind(b.verts.size(),bone+floori(weight),weight-floorf(weight))
		if k>0 or j>0:b._bridge(b.verts.size()-COUNT*2,b.verts.size()-COUNT,COUNT)
	if last:
		b._cap(b.verts.size()-COUNT,COUNT,base+U*(size+.682*w)+Z*w*.12,1.,tint)
		var anchor:=b.offset
		b.offset=base
		_nail(b,size,w,rows)
		b.offset=anchor
		_bind(b.verts.size(),bone+1)

## Форма ногтя следует тем же сечениям, что и последняя фаланга.
## Края уходят в кожу, на середине остаётся небольшой выпуклый блик.
func _nail(b:G,length:float,w:float,rows:Array) -> void:
	const W:=19
	const H:=16
	var start:=b.verts.size()
	for i in H:
		var t:=float(i)/(H-1)
		for j in W:
			var u:=float(2*j)/(W-1)-1.
			var x:=u*(.502+.189*pow(sin(PI*t),.55))
			var y:=length*(.378+.67*t+u*u*(.146-.251*t))
			var k:=1
			while k+1<rows.size() and rows[k][0]<y:k+=1
			var a:Array=rows[k-1]
			var c:Array=rows[k]
			var rate:=inverse_lerp(a[0],c[0],y)
			var radius:=lerpf(a[1],c[1],rate)
			var h:=lerpf(a[2],c[2],rate)*pow(1.-pow(absf(x/radius),2./.939),.477)
			var body:=1.-smoothstep(.751,1.,absf(u))
			var thickness:=lerpf(.002,.036,body*smoothstep(.0,.194,t))
			var z:=lerpf(a[3],c[3],rate)-h-thickness
			var dy:=maxf(.0,(y-.81*length)/w)
			var color:=NAIL.lerp(WARM,.56*(1.-body))
			color=color.lerp(EDGE,.563*smoothstep(.854,.97,t))
			color=color.lerp(EDGE,.221*(1.-smoothstep(.04,.211,t+.064*u*u)))
			b._put(Vector3(x*w,y,z*w),Vector3(x,dy,-h).normalized(),color)
			if i>0 and j>0:
				var p:=start+i*W+j
				b.tris.append_array(PackedInt32Array([p-W-1,p,p-1,p-W-1,p-W,p]))
