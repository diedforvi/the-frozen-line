extends RefCounted
## Голова, ворот, шапки и очки. Высота глаз отсчитывается от шеи.
const T=preload("res://station/tailor.gd")
const EXPRESSION=preload("res://station/expression.gdshader")
const EYE=Vector3(.033,.0894,-.0813)
const CORNEA=Vector3(.0197,.01131,.00511)
const OPTIC_AXIS=Vector3(.0,.0,-.0034)
const RADIUS=Vector3(.01415,.01194,.0)
static var _faces:={}
const PALE=Color("#ddd2b9")
const INK=Color("#221d1d")
const BRASS=Color("#b68a50")
const RUST=Color("#812e28")
const GREY=Color("#464440")
const LINT=Color("#ccb89a")
const WOOL=Color("#393531")
const FOREST=Color("#274b40")
var skin:=Color("#ce8a67")
var shade:=Color("#925d4c")
var lips:=Color("#994b3c")
var brows:=Color("#533124")
var hair:=Color("#623b2b")
var timur:=false
var face:MeshInstance3D
var gaze:Node3D
var eyes:=[]
var pupils:=[]
var motion:Node3D
var smile:MeshInstance3D
var rng:=RandomNumberGenerator.new()

var feeling:=Vector3.ZERO
var attention:=Vector3.INF

func _material(part:int)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=EXPRESSION
	mat.set_shader_parameter(&"region",part)
	mat.set_shader_parameter(&"mechanic",timur)
	return mat

func make(parent:Node3D,mechanic:bool) -> void:
	timur=mechanic
	face=MeshInstance3D.new()
	parent.add_child(face)
	smile=MeshInstance3D.new()
	parent.add_child(smile)
	for i in 2:
		var eye:=MeshInstance3D.new()
		parent.add_child(eye)
		eyes.append(eye)
		var center:=Node3D.new()
		eye.add_child(center)
		pupils.append(center)
	dress()
	rng.seed=1772 if timur else 2891
	if timur:
		parent.scale=Vector3(1.09,1.055,1.097)
		_fur(parent)
	else:
		parent.scale=Vector3(1.053,1.034,1.057)
		_peaked(parent)

## Лица используют единый комплект сеток на персонажа, даже если
## житель загружен из уже упакованной сцены. Поза у каждого своя.
func dress() -> void:
	if timur:
		skin=Color("#b77554")
		shade=Color("#884c3a")
		lips=Color("#733829")
		brows=Color("#402a20")
		hair=Color("#3e3029")
	if not _faces.has(timur):
		rng.seed=4581 if timur else 2891
		var globe:=T.new()
		globe.round_part(Vector3.ZERO,CORNEA,skin.lerp(shade,.051),32,18)
		_faces[timur]=[_shape(),globe.finish(_material(1)),_mouth()]
	var parts:Array=_faces[timur]
	face.mesh=parts[0]
	face.visibility_range_end=35.
	smile.mesh=parts[2]
	smile.position=Vector3(.0,.029,-.0893)
	smile.visibility_range_end=15.
	smile.extra_cull_margin=.013
	for i in 2:
		var side:=float(i*2-1)
		var eye:MeshInstance3D=eyes[i]
		eye.mesh=parts[1]
		eye.transform=Transform3D(Basis(Vector3.UP,-side*.29),EYE*Vector3(side,1.,1.))
		eye.visibility_range_end=15.
		# У старого узла зрачка оставляем опорную точку. Радужка
		# теперь проецируется на роговицу и скрывается за веками.
		if pupils[i] is MeshInstance3D:pupils[i].mesh=null
	tick(.0,Vector2.ZERO,false)

func _shape()->ArrayMesh:
	var d:=T.new()
	d.round_part(Vector3(0.,-.022,.011),Vector3(.053,.102,.056),shade,16,8)
	# Слегка приплюснутая впереди форма щёк и лба.
	d.loft([[-.011,.016,.028,-.033],[-.006,.037,.053,-.031],[.007,.054,.068,-.022],
		[.013,.0587,.0717,-.018],[.024,.0651,.0745,-.014],[.035,.069,.078,-.01],
		[.049,.073,.0831,-.005],[.065,.077,.089,-.001],[.084,.081,.088,.002],
		[.099,.081,.084,.005],[.118,.082,.088,.004],[.149,.082,.089,.009],
		[.179,.073,.077,.011],[.207,.056,.061,.012],[.221,.015,.022,.005]],skin,48,.0,.861)
	# Переносье с невысоким кончиком. Румянец на морозе.
	d.loft([[.046,.009,.006,-.089],[.051,.016,.012,-.093],[.057,.015,.019,-.094],
		[.064,.012,.017,-.094],[.087,.01,.011,-.085],[.111,.012,.009,-.078],
		[.12,.008,.003,-.079]],skin.lerp(lips,.151),28)
	for s in [-1,1]:
		d.round_part(Vector3(s*.078,.066,.005),Vector3(.014,.032,.018),skin.lerp(lips,.16),13,7)
		d.round_part(Vector3(s*.086,.067,.002),Vector3(.008,.019,.011),shade,11,6)
		d.round_part(Vector3(s*.011,.052,-.096),Vector3(.008,.005,.008),skin.lerp(lips,.12),11,6)
		d.round_part(Vector3(s*.0088,.0483,-.098),Vector3(.004,.0019,.0042),shade.darkened(.11),9,5)
		_eyebrow(d,s)
	if timur:_beard(d)
	else:_locks(d)
	return d.finish(_material(0))

func _eyebrow(d:T,s:int)->void:
	var tint:=brows
	tint.a=.25
	const N:=10
	for i in 19:
		var t:=float(i)/18.
		var x:=.013+t*.043
		var k:=sin(t*PI)
		var y:=.105+.0042*t+.0043*k-.0023*smoothstep(.71,1.,t)
		var z:=.004-.086*pow(1.-pow(x/.081,2.32),.43)-.0018
		var weight:=(.00298 if timur else .00211)*(.49+.74*pow(k,.48))*(1.12-.445*t)
		for j in N:
			var angle:=j*TAU/N
			var n:=Vector3(-s*.37*cos(angle),sin(angle),cos(angle))
			d._put(Vector3(s*x,y,z)+Vector3(.0,weight*n.y,.00191*n.z),n,tint)
		if i>0:
			var start:=d.verts.size()-2*N
			if s==1:d._bridge(start,start+N,N)
			else:d._bridge(start+N,start,N)

func _mouth()->ArrayMesh:
	# Участки идут от верхней губы через тёмный зазор к нижней.
	# Канал A задаёт, насколько далеко точка следует за челюстью.
	const N:=29
	var d:=T.new()
	var edge:=lips.darkened(.19)
	var lower:=lips.lerp(skin,.26)
	var gum:=Color("#421f1b")
	var profile:=[
		[.0062,.0014,skin,.0],[.0053,-.0009,edge,.0],[.0033,-.0031,lips,.0],
		[.0013,-.00422,edge,.0],[.00039,-.00319,gum,.0],
		[.00021,-.00248,Color("#9c7156"),.119],[.00009,-.00242,Color("#b98e72"),.202],
		[-.00012,-.00233,Color("#321511"),.225],[-.0004,-.00241,gum,.815],
		[-.00081,-.00378,edge,.924],[-.00242,-.00438,lower,.955],
		[-.00441,-.00327,lower,.92],[-.00603,-.00041,lips,.884],
		[-.00782,.00163,skin,.739]]
	for i in profile.size():
		var row:Array=profile[i]
		for k in N:
			var u:=float(2*k)/(N-1)-1.
			var bow:=pow(1.-u*u,.618)
			var cupid:=.00123*exp(-pow((absf(u)-.284)*5.7,2.))
			var h:float=row[0]*(.094+.906*bow)+.00077*u*u
			if i in [0,1,2]:h+=cupid
			var z:float=row[1]*bow+.00497*u*u
			var tint:Color=row[2].lerp(edge,.57*smoothstep(.6,1.,absf(u)))
			tint.a=row[3]
			var slope:=.54-.246*float(i) if i<4 else (.58-.311*float(i-9) if i>8 else .0)
			d._put(Vector3(.022*u,h,z),Vector3(.32*u,slope,-1.),tint)
			if i>0 and k>0:
				var p:=i*N+k
				d.tris.append_array(PackedInt32Array([p-N-1,p,p-N,p-N-1,p-1,p]))
	return d.finish(_material(2))

func _beard(d:T) -> void:
	# Форма подбородка и мягкие пряди, уводящие контур к бакенбардам.
	d.loft([[-.036,.016,.018,-.054],[-.034,.028,.034,-.047],[-.029,.042,.047,-.041],
		[-.019,.06,.061,-.032],[-.006,.069,.076,-.02],[.003,.073,.083,-.014],
		[.013,.074,.082,-.012],[.019,.072,.077,-.009],[.025,.07,.07,-.007]],hair,42,.0021,.928)
	for s in [-1,1]:
		var rot:=Basis(Vector3.BACK,-s*.315)
		d.round_part(Vector3(s*.061,.028,-.026),Vector3(.021,.051,.056),hair,21,12,rot)
		d.round_part(Vector3(s*.072,.104,.017),Vector3(.022,.048,.061),hair,15,8)
		for j in 15:
			var a:=.028+j*.089
			var x:=sin(a)
			var p:=Vector3(s*.072*x,.002+.064*x*x,-.094+.055*x*x)
			var tip:=p+Vector3(-s*.018*x,-.036-.005*x+rng.randf_range(-.004,.003),.011+.028*x*x)
			var mid:=p.lerp(tip,.5)+Vector3(s*.006,.0,-.004)
			var tint:=hair.lerp(GREY,rng.randf()*.42)
			d.loft([[tip.y,.0019,.0019,tip.z,tip.x],
				[mid.y,.0062,.0061,mid.z,mid.x],[p.y,.0075,.0067,p.z,p.x],
				[p.y+.011,.003,.003,p.z+.011,p.x]],tint,9)
	d.round_part(Vector3(0.,.095,.055),Vector3(.085,.069,.064),hair,19,10)
	# Верхняя губа видна при разговоре даже из-под опущенных усов.
	const N:=12
	for i in 45:
		var u:float=(i-22.)/22.
		var k:=absf(u)
		var dip:=exp(-u*u*129.)
		var p:=Vector3(.044*u,.042-.025*pow(k,2.14)-.0011*dip,-.0933+.0139*u*u)
		var width:float=.0079-.0043*pow(k,7.)-.0018*dip
		for j in N:
			var angle:=j*TAU/N
			var normal:=Vector3(u*(.625*sin(angle)-.57*cos(angle)),sin(angle),cos(angle))
			var tint:=hair.lerp(brows,.39-.28*sin(angle))
			d._put(p+Vector3(.0,width*normal.y,width*normal.z),normal,tint)
		if i>0:
			var start:=d.verts.size()-2*N
			d._bridge(start+N,start,N)

func _locks(d) -> void:
	d.round_part(Vector3(.0,.09,.062),Vector3(.095,.116,.067),hair,16,9)
	for s in [-1,1]:
		d.round_part(Vector3(s*.074,.094,.016),Vector3(.027,.073,.072),hair,13,9)
		d.round_part(Vector3(s*.068,.137,-.042),Vector3(.019,.059,.022),hair,12,7,Basis(Vector3.BACK,s*.401))
		for j in 6:
			var z:float=-.043+.016*j
			var p:=Vector3(.077*s,.139,z)
			d.cord([p,p+Vector3(.007*s,-.045,.0),p+Vector3(.004*s,-.074,.008),
				p+Vector3(-.009*s,-.107,.018)],.006,hair.lightened(rng.randf_range(0.,.093)))
		d.round_part(Vector3(s*.084,.031,-.01),Vector3(.003,.011,.003),BRASS,8,5)
		# Тонкая оправа, дужки огибают виски.
		var a:=Vector3(s*.034,.088,-.0934)
		d.half_ring(a,Vector2(.0265,.0199),0.,TAU,.0019,BRASS,19,.17*s)
		d.cord([a+Vector3(s*.0261,.004,.0045),a+Vector3(s*.039,.004,.0164),
			Vector3(.079*s,.088,.008)],.0024,WOOL,6)
	d.half_ring(Vector3(.0,.086,-.097),Vector2(.008,.004),0.,PI,.0017,BRASS,8)
	for j in 5:
		var rot:=Basis(Vector3.BACK,-.55+j*.021)
		d.round_part(Vector3(-.038-j*.005,.151-.005*j,-.072+.005*j),Vector3(.036,.012,.015),hair.lightened(j*.017),11,7,rot)
	# Собранные на затылке волосы, шарф прячет основание пряди.
	d.round_part(Vector3(.0,.005,.105),Vector3(.076,.056,.058),hair,14,8)
	d.round_part(Vector3(.0,.036,.118),Vector3(.04,.023,.04),RUST,11,6)

func _peaked(parent:Node3D) -> void:
	var d:=T.new()
	d.loft([[.127,.096,.107,.006],[.136,.101,.116,.006],[.17,.102,.119,.006],
		[.173,.11,.121,.005],[.196,.129,.143,-.001],[.211,.126,.142,-.001],[.226,.099,.111,.0],[.236,.008,.011,.0]],RUST,26,.0017)
	d.loft([[.124,.098,.112,.006],[.133,.102,.117,.006],[.166,.107,.121,.006]],
		WOOL,28,.001)
	d.loft([[.162,.109,.123,.006],[.167,.109,.124,.006]],BRASS,28)
	d.round_part(Vector3(.0,.132,-.094),Vector3(.103,.0092,.072),INK,24,7,Basis(Vector3.RIGHT,-.151))
	for s in [-1,1]:
		var p:=Vector3(.082*s,.146,-.068)
		d.tube(p,p+Vector3(.005*s,.0,-.006),.008,.008,BRASS,9)
		d.cord([p,Vector3(s*.042,.141,-.106),Vector3(.0,.141,-.116)],.0029,BRASS)
		d.cord([Vector3(s*.012,.187,-.14),Vector3(s*.038,.192,-.133),Vector3(s*.052,.198,-.124)],.0029,BRASS)
	var emblem:=Vector3(0.,.191,-.138)
	d.round_part(emblem,Vector3(.018,.019,.005),BRASS,15,8)
	d.round_part(emblem+Vector3.FORWARD*.004,Vector3(.013,.014,.004),RUST,12,7)
	d.box(emblem+Vector3.FORWARD*.008,Vector3(.012,.012,.003),PALE,Basis(Vector3.BACK,.785))
	d.build(parent,Vector3.ZERO,46.)

func _fur(parent:Node3D) -> void:
	var d:=T.new()
	d.loft([[.123,.094,.108],[.142,.108,.122],[.174,.109,.12],[.206,.105,.113,.002],
		[.226,.09,.098,.006],[.247,.064,.074,.012],[.26,.026,.027,.014]],FOREST,26,.002)
	for s in [-1,1]:
		var p:=Vector3(.087*s,.103,.015)
		d.round_part(p,Vector3(.032,.086,.084),WOOL,14,9)
		for j in 12:
			var a:=PI*j/11.
			var q:=p+Vector3(s*.002,-.081*sin(a),.067*cos(a))
			d.round_part(q,Vector3(.02,.021,.018),LINT.darkened(rng.randf_range(.2,.37)),8,5)
		d.cord([Vector3(.103*s,.079,-.027),Vector3(.107*s,.131,-.027),
			Vector3(.08*s,.186,-.094),Vector3(.065*s,.188,-.099)],.014,INK)
		var a:=Vector3(s*.047,.177,-.117)
		var rot:=Basis(Vector3.UP,-s*.289)
		for pair in [[.046,0.,INK],[.041,.009,BRASS],[.034,.015,Color("#4f6966")]]:
			var q:Vector3=a+rot*Vector3(0.,0.,-pair[1])
			d.tube(q,q+rot*Vector3.FORWARD*.014,pair[0],pair[0],pair[2],18)
		d.half_ring(a+rot*Vector3(0.,.0,-.03),Vector2(.028,.026),.544,1.5,.0023,Color("#b1c2ba"),9,s*.29)
	d.tube(Vector3(-.035,.177,-.118),Vector3(.035,.177,-.118),.011,.012,INK,8)
	d.build(parent,Vector3.ZERO,46.)

## Для обычного движения используем направление поворота. Когда
## собеседник рядом, каждому глазу нужна отдельная точка схождения.
func tick(t:float,focus:Vector2,speaking:bool,target:=Vector3.INF) -> void:
	var jaw:float=.15+.32*absf(sin(t*11.)) if speaking else .0
	var mood:=Vector3(.126*float(speaking),.066,.12*float(speaking))
	look(t,target,mood,.0 if speaking else -1.,focus)
	say(jaw)

## Чувство задаётся высотой бровей, напряжением переносицы и
## движением уголков губ. Веки работают независимо от наклона головы.
func look(t:float,target:Vector3,mood:Vector3,close:float,offset:=Vector2.ZERO) -> void:
	attention=target
	feeling=mood
	if close<.0:
		var phase:=fposmod(t+(.031 if timur else 2.384),4.859)
		close=smoothstep(.0,.067,phase)*(1.-smoothstep(.082,.181,phase))
	var inverse:=Basis.IDENTITY
	if target.is_finite():
		inverse=face.global_basis.orthonormalized().transposed()
	for i in 2:
		var eye:MeshInstance3D=eyes[i]
		var side:=float(i*2-1)
		var aim:=Vector3(-offset.x,offset.y,-1.).normalized()
		if target.is_finite():
			aim=inverse*(target-eye.to_global(OPTIC_AXIS)).normalized()
		# Роговицы развёрнуты слегка наружу. Берём начало оптической
		# оси в плоскости краёв век и переносим точку на выпуклость.
		var desired:=aim*RADIUS
		desired.x=clampf(desired.x,-.00882,.00882)
		desired.y=clampf(desired.y,-.00753,.00542)
		var p:=desired
		for j in 3:
			var r:=Vector2(p.x/CORNEA.x,p.y/CORNEA.y)
			p.z=-CORNEA.z*sqrt(maxf(.02,1.-r.length_squared()))
			p.x=(desired.x-eye.basis.z.x*(p.z-OPTIC_AXIS.z))/eye.basis.x.x
		pupils[i].position=p
		var open:=1.+.118*mood.x-.181*mood.y-.139*maxf(.0,mood.z)
		open-=.38*maxf(.0,-aim.y)
		open=clampf(open,.432,1.148)*(1.-close)
		eye.set_instance_shader_parameter(&"pupil",Vector4(p.x*1000.,p.y*1000.,open,side))

func say(jaw:float) -> void:
	jaw=clampf(jaw,.0,1.)
	smile.position.y=.029-.0045*jaw
	smile.scale=Vector3(1.-.139*jaw,1.+1.748*jaw,1.)
	var state:=Vector4(feeling.x,feeling.y,feeling.z,jaw)
	face.set_instance_shader_parameter(&"expression",state)
	smile.set_instance_shader_parameter(&"expression",state)
