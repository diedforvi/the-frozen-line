extends Node3D
## Водитель. Кисти ведут движение от предметов. Локти решаются заново
## для каждого положения ползунка времени, в том числе при перемотке.
const P=preload("res://story/crossing/press.gd")
const Grasp=preload("res://story/crossing/grasp.gd")
const Optic=preload("res://story/crossing/optic.gd")
const Saloon=preload("res://story/crossing/saloon.gd")
const X=P.X
const Y=P.Y
const Z=P.Z
const BAND=0x6a2c28
const SKIN=0xb87856
const COAT=0x293f48
const SHADE=0x192934
const SEAM=0x456062
const SCARF=0x934032
const FUR=0x423e3e
const HAIR=0x656060
const HAT=0x303437
const REST=Vector3(.352,1.436,.514)
var head:=Node3D.new()
var body:=Node3D.new()
var lower:Array[Node3D]=[]
var upper:Array[Node3D]=[]
var left:=Grasp.new()
var right:=Grasp.new()
var pad:=MeshInstance3D.new()
var palm:MeshInstance3D
var _root:=REST

func prepare():
	add_child(body)
	add_child(head)
	body.name="Полушубок"
	head.name="Ушанка"
	_costume()
	left.name="Левая варежка"
	right.name="Правая варежка"
	for hand in [left,right]:
		add_child(hand)
		hand.prepare(hand==right)
	_prepare_pad()
	palm=_fingers().place(self,"Правая кисть")
	for side:float in [-1.,1.]:
		var shoulder:=P.new()
		var forearm:=P.new()
		for piece:P in [shoulder,forearm]:
			var r:=.086 if piece==shoulder else .069
			_sleeve(piece,r,side)
		forearm.cylinder(-Z*.321,-Z,.063,.043,SHADE,P.LEATHER,16,.057)
		forearm.rim(-Z*.316,-Z,.062,.0028,SEAM,P.WOOL,17)
		forearm.cylinder(-Z*.325+Y*.060,Y,.009,.006,P.GOLD,P.BRASS,11)
		upper.append(shoulder.place(self,"Плечо слева" if side<.0 else "Плечо справа"))
		lower.append(forearm.place(self,"Левый рукав" if side<.0 else "Правый рукав"))

func _sleeve(m:P,r:float,side:float):
	# У стёганого рукава на сгибе остаётся запас ткани. Шов идёт
	# по внешней стороне и повторяет форму складок, включая обшлаг.
	m.ellipsoid(P.O,Vector3(r,r,r),COAT,P.WOOL)
	m.ellipsoid(-Z*.316,Vector3(r*.82,r*.82,.026),COAT,P.WOOL)
	var seam:=[]
	var course:=[.0,.021,.081,.109,.116,.135,.173,.206,.214,.227,.259,.285,.299,.319,.34]
	var radius:=[1.,1.04,1.083,1.05,.988,1.041,1.077,1.052,.953,1.023,1.,1.02,.939,.924,.871]
	var steps:=18
	m.paint(COAT,P.WOOL)
	for j in course.size():
		var length:float=course[j]
		for k in steps+1:
			var a:=k*TAU/steps
			var n:=Vector3(cos(a),sin(a),.0)
			var wave:=.073*sin(a*3.+length*13.)+.037*cos(a*7.+length*11.)
			var depth:=length+sin(a+.67*j)*.006*minf(1.,length*8.)
			var width:float=r*(1.-length*.262)*(radius[j]+wave)
			var here:=n*width-Z*depth
			var i:=m.vertices.size()
			m.uv.y=.86 if j in [4,8,12] else 1.
			m.point(here,(n+Vector3(.0,.0,.13*cos(length*58.))).normalized())
			if j and k:m.panel(i-steps-2,i-1,i,i-steps-1)
			if k==(0 if side>0. else 9):seam.append(here+n*.001)
	m.pipe(seam,.00236,SEAM,P.WOOL,6)

func _costume():
	var m:=P.new()
	m.ellipsoid(Vector3(.0,-.331,.0),Vector3(.274,.568,.181),COAT,P.WOOL,P.B,22,14)
	m.ellipsoid(Vector3(.0,-.027,.0),Vector3(.287,.146,.169),COAT,P.WOOL,P.B,22,13)
	m.ellipsoid(Vector3(.0,.042,.054),Vector3(.246,.108,.174),FUR,P.FELT)
	for i in 8:
		m.cylinder(Y*(.052+.008*i),Y,.155-i*.003,.011,SCARF if i%4!=3 else BAND,P.KNIT,24)
	m.box(Vector3(.086,-.195,-.159),Vector3(.107,.406,.043),SCARF,P.KNIT,.015,Basis(Z,.073))
	m.box(Vector3(.0,-.285,-.177),Vector3(.044,.586,.018),SHADE,P.LEATHER,.006)
	for i in 5:m.cylinder(Vector3(.0,-.102-.102*i,-.192),Z,.012,.008,P.GOLD,P.BRASS)
	for s:float in [-1.,1.]:
		m.box(Vector3(.153*s,-.191,-.138),Vector3(.134,.124,.038),COAT,P.WOOL,.012,Basis(Y,-.374*s))
		m.box(Vector3(.153*s,-.131,-.167),Vector3(.129,.043,.021),SHADE,P.WOOL,.009,Basis(Y,-.374*s))
		m.rod(Vector3(.12*s,.097,-.071),Vector3(.253*s,-.011,-.107),.007,SEAM,P.WOOL)
	m.place(body)
	m=P.new()
	# Профиль держим в тени. Линия бровей закрыта отворотом шапки.
	m.ellipsoid(Y*.008,Vector3(.094,.124,.105),0x6c4838,P.MATTE,P.B,24,16)
	m.ellipsoid(Vector3(.0,-.062,-.019),Vector3(.079,.071,.089),0x563832,P.MATTE)
	m.ellipsoid(Vector3(.0,-.014,-.107),Vector3(.019,.032,.026),0x845040,P.MATTE,Basis(X,.35))
	m.ellipsoid(Vector3(.0,-.062,-.09),Vector3(.055,.016,.026),HAIR,P.FELT)
	m.ellipsoid(Vector3(.0,-.099,-.061),Vector3(.061,.039,.042),HAIR,P.FELT)
	m.ellipsoid(Y*.09,Vector3(.134,.102,.136),HAT,P.LEATHER,P.B,26,14)
	m.ellipsoid(Vector3(.0,.112,-.073),Vector3(.127,.081,.094),FUR,P.FELT)
	m.ellipsoid(Vector3(.0,.025,.088),Vector3(.114,.129,.072),FUR,P.FELT)
	for s:float in [-1.,1.]:
		m.ellipsoid(Vector3(.092*s,.006,.02),Vector3(.042,.112,.076),HAT,P.LEATHER,Basis(X,-.147))
		m.ellipsoid(Vector3(.084*s,.006,.0),Vector3(.04,.115,.071),FUR,P.FELT)
		m.ellipsoid(Vector3(.031*s,.001,-.097),Vector3(.016,.006,.007),0x1b1715,P.MATTE)
		m.ellipsoid(Vector3(.039*s,.021,-.089),Vector3(.036,.012,.013),HAIR,P.FELT)
		m.pipe([Vector3(.11*s,-.064,-.037),Vector3(.097*s,-.091,-.049),Vector3(.063*s,-.116,-.061)],.005,0x2d2926,P.LEATHER)
	# Заиндевевшие ворсинки ловят контровой свет на кромке ушанки.
	var rng:=RandomNumberGenerator.new()
	rng.seed=341
	for i in 124:
		var az:=rng.randf_range(.0,TAU)
		var dy:=rng.randf_range(-.71,.66)
		var d:=Vector3(cos(az)*cos(dy),sin(dy),sin(az)*cos(dy))
		var p:=Vector3(.0,.112,-.073)+d*Vector3(.127,.081,.094)
		m.rod(p-d*.002,p+d*rng.randf_range(.001,.006),.0015,HAIR if i%4==0 else FUR,P.FELT,5)
	m.place(head)

const EDGE=Vector3(.302,.0,.033)
const LAY=Basis(Vector3.UP,PI+.049)
var _flat:=PackedVector3Array()
var _soft:=PackedVector3Array()

func _prepare_pad():
	# Снятая варежка — та же выкройка. Сохраняются большой палец,
	# жаккард, петли обшлага и шов на замшевой накладке.
	var m:=right.open_mitten()
	for i in m.vertices.size():
		var vertex:=m.vertices[i]
		var p:Vector3=LAY*vertex*Vector3(1.,1.,1.16)
		var thumb:=i>=right.thumb_start and i<right.thumb_end
		if thumb:
			# В пустой варежке большой палец расправляется в сторону.
			var turn:=smoothstep(.0,.734,float(i-right.thumb_start)/(right.thumb_end-right.thumb_start))
			p+=Vector3(-.059,.014,.032)*turn
		var x:=p.x+EDGE.x
		var cap:=minf(.028,maxf(.001,(x+.011)*tan(-Saloon.ROLL)))
		var cuff:=smoothstep(.249,.284,x)
		var centre:=lerpf(-.007,.0,smoothstep(.183,.256,x))
		var density:=lerpf(.021,.034,smoothstep(.174,.247,x))
		density=lerpf(density,.05,cuff)
		if thumb:
			density=.035
			centre=-.015
		# У подошвы верх шерсти повторяет плоскость камеры, а по
		# краям расправляется в пологий валик на краске капота.
		var v:=clampf(.5+.5*(p.y-centre)/density,.0,1.)
		var bulge:=.003*sin(x*144.-p.z*62.)*smoothstep(.127,.177,x)*(1.-cuff)
		p.y=v*(cap+bulge)
		m.vertices[i]=p
		m.normals[i]=(LAY*m.normals[i]*Vector3(1.,2.,1.)).normalized()
		var rise:=minf(.017,.068*(x+.011))*(1.-smoothstep(.141,.224,x))
		_soft.append(p+Y*rise*v)
	_flat=m.vertices
	var shape:=ArrayMesh.new()
	shape.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	shape.add_blend_shape("Без нагрузки")
	var opened:=[]
	opened.resize(Mesh.ARRAY_MAX)
	opened[Mesh.ARRAY_VERTEX]=_soft
	opened[Mesh.ARRAY_NORMAL]=m.normals
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,m.mesh().surface_get_arrays(0),[opened])
	shape.surface_set_material(0,P.surface())
	pad.mesh=shape
	pad.name="Подкладка"
	add_child(pad)

func pad_points()->PackedVector3Array:
	var w:=pad.get_blend_shape_value(0)
	if w==0.:return _flat
	if w==1.:return _soft
	var data:=PackedVector3Array()
	for i in _flat.size():data.append(_flat[i].lerp(_soft[i],w))
	return data

func _fingers()->P:
	var m:=P.new()
	# Переход от запястья к костяшкам без открытого торца рукава.
	m.cylinder(Vector3(.0,.0,.041),Z,.044,.075,SHADE,P.KNIT,22,.048)
	m.rim(Vector3(.0,.0,.009),Z,.045,.0027,SEAM,P.KNIT,28)
	var sections:=[[.02,.035,.03,.0],[.0,.034,.027,.0],[-.022,.037,.023,.001],[-.044,.043,.022,.002],[-.067,.048,.021,.002],[-.088,.045,.017,.0],[-.102,.04,.011,-.001],[-.106,.02,.0001,-.002]]
	m.paint(SKIN,P.MATTE)
	for i in sections.size():
		var start:=m.vertices.size()
		var s:Array=sections[i]
		for k in 24:
			var a:=k*TAU/24.
			var p:=Vector3(s[1]*cos(a),s[3]+s[2]*sin(a),s[0])
			var n:=Vector3(.52*cos(a),sin(a),-.17 if i>4 else .0).normalized()
			m.point(p,n)
			var j:=start+(k+1)%24
			if i:m.panel(start+k-24,start+k,j,j-24)
	for i in 4:
		var x:float=(float(i)-1.5)*.021
		var length:float=[.080,.087,.082,.064][i]
		var a:=Vector3(x,.0,-.088)
		var b:=a+Vector3(x*.14,-.003,-length*.53)
		var c:=b+Vector3(x*.05,-.012+.001*i,-length*.41)
		m.rod(a,b,.0111,SKIN)
		m.ellipsoid(a,Vector3(.0112,.0152,.025),SKIN)
		m.cylinder((b+c)*.5,c-b,.0116,b.distance_to(c),SKIN,P.MATTE,14,.0094)
		m.ellipsoid(b,Vector3(.0119,.012,.013),SKIN)
		m.ellipsoid(c,Vector3(.0106,.0105,.0118),SKIN)
		m.ellipsoid(c+Vector3(.0,.009,.003),Vector3(.0063,.0013,.0075),0xcb9074,P.MATTE,Basis(X,-.19))
	m.ellipsoid(Vector3(-.046,-.003,-.065),Vector3(.017,.018,.048),SKIN,P.MATTE,Basis(Y,.542))
	m.ellipsoid(Vector3(-.063,-.011,-.104),Vector3(.014,.017,.027),SKIN)
	return m

func _arm(k:int,wrist:Vector3,forward:Vector3):
	var s:float=k*2.-1.
	var shoulder:Vector3=body.transform*Vector3(.222*s,-.014,.0)
	wrist-=forward*.036
	var dir:=wrist-shoulder
	var dist:=maxf(dir.length(),.004)
	var across:=Vector3(.53*s,-1.32,.82)-forward*1.12
	var perp:=(across-across.project(dir)).normalized()
	var elbow:=shoulder.lerp(wrist,.49)+perp*sqrt(maxf(.003,.358*.358-.25*dist*dist))
	var points:=[shoulder,elbow,wrist]
	var pieces:=[upper[k],lower[k]]
	for i in 2:
		var a:Vector3=points[i]
		var b:Vector3=points[i+1]
		var axis:=(b-a).normalized()
		var up:=Y if absf(axis.y)<.98 else Z
		pieces[i].transform=Transform3D(Basis.looking_at(axis,up).scaled_local(Vector3(1.,1.,a.distance_to(b)/.34)),a)

func move(t:float,camera:Transform3D,bottle:Transform3D,hood:Transform3D,covered:bool):
	var stage:=t-4.3
	var crouch:=smoothstep(-.3,1.88,stage)
	var lean:=smoothstep(1.43,2.77,stage)
	var breath:=.004*sin(t*2.7)
	var head_target:=camera*Vector3(-.078,.124,.32)
	var stretch:=smoothstep(.034,.952,t)*(1.-smoothstep(1.196,1.797,t))
	var cup:=smoothstep(1.497,1.856,t)*(1.-smoothstep(2.164,2.664,t))
	_root=REST+Vector3(.014,.03,.0)*sin(t*1.243)+Vector3(-.174,-.134,.012)*crouch
	_root+=Vector3(-.146,-.015,-.094)*stretch+Vector3(.028,-.008,-.064)*cup
	_root=_root.lerp(head_target+Vector3(.022,-.108,.238),lean)
	body.position=_root+Y*breath
	body.rotation=Vector3(-.142-.25*crouch-.39*lean,-.032-.13*lean+.167*stretch,-.048*crouch)
	head.position=(_root+Vector3(-.033,.172,-.147)).lerp(head_target,lean)+Y*breath*(1.-lean)
	head.rotation=Vector3(-.409+.432*lean,.145*(1.-lean),-.037*lean)
	_left(t,camera,bottle)
	_arm(0,left.position,left.basis.x)
	right.visible=covered
	pad.visible=not covered
	palm.visible=not covered
	if covered:
		_carry(t,camera)
		_arm(1,right.position,right.basis.x)
	else:
		_wedge(stage,hood)
		_arm(1,palm.position,-palm.basis.z)

func _left(t:float,camera:Transform3D,bottle:Transform3D):
	var thermos:=Grasp.at(bottle,Optic.FLASK_HANDLE,Basis(-Z,-X,Y))
	var seat_angle:=.592*smoothstep(1.723,1.937,t)*(1.-smoothstep(2.121,2.278,t))
	var support:=Grasp.at(camera,Optic.SADDLE,Basis(Z,seat_angle)*Basis(X,-Y,-Z),1.)
	var grip:=Grasp.at(camera,Optic.HANDLE,P.B)
	var stage:=t-4.3
	if t<=2.19:
		# Освободить вертикальную ручку, обойти термос со стороны
		# водителя, развернуть ладонь вверх и поймать кольцо объектива.
		var away:=smoothstep(1.194,1.583,t)
		var seat:=smoothstep(1.502,1.805,t)
		var twist:=smoothstep(1.238,1.741,t)
		var via:=Vector3(-.143,1.171,.193)
		var pos:=thermos.origin.lerp(via,away)
		pos+=Vector3(-.086,.008,.085)*sin(PI*away)
		pos=pos.lerp(support.origin,seat)-Y*.051*sin(PI*seat)
		left.transform=Transform3D(thermos.basis.slerp(support.basis,twist),pos)
		left.pose(1.-.926*smoothstep(1.021,1.224,t)+.926*smoothstep(1.783,1.948,t),twist)
		return
	# Переход веса на одну руку. Выводим ладонь из-под объектива
	# до того, как подошва опустится на капот.
	var relax:=smoothstep(2.19,2.345,t)
	var slide:=smoothstep(2.205,2.466,t)
	var away:=smoothstep(2.401,2.865,t)
	var raise:=smoothstep(3.828,4.468,t)
	var brace:=smoothstep(4.427,4.656,t)
	var release:=smoothstep(1.857,2.106,stage)
	var clear:=smoothstep(2.074,2.546,stage)
	var rest:=smoothstep(2.566,3.257,t)*(1.-smoothstep(4.022,4.369,t))
	var wait:=Transform3D(Basis.from_euler(Vector3(-.188,1.385+.147*rest,.223)),Vector3(-.063,1.154-.068*rest,.526+.132*rest))
	var cleared:=Transform3D(Basis(Y,.867)*Basis(Z,.06)*Basis(X,PI),Vector3(-.188,1.152,.218))
	var trajectory:=support.interpolate_with(cleared,slide)
	trajectory.origin-=Y*(.031*relax*(1.-slide)+.057*sin(slide*PI))
	trajectory.origin=trajectory.origin.lerp(wait.origin,away)
	trajectory.basis=trajectory.basis.slerp(wait.basis,smoothstep(2.401,3.226,t))
	trajectory.origin+=Vector3(-.031,.076,.0)*sin(PI*away)
	trajectory=trajectory.interpolate_with(grip,raise)
	trajectory.origin+=Vector3(-.076,.241,.0)*sin(PI*raise)
	trajectory.origin+=Vector3(-.213,.031,.247)*clear+Y*.114*sin(PI*clear)
	left.transform=trajectory
	left.pose(1.-relax+.231*rest+.065*sin(PI*raise)+brace-release,1.-away)

func _carry(t:float,camera:Transform3D):
	var grip:=Grasp.at(camera,Optic.HANDLE,Basis(-X,Y,-Z))
	var release:=smoothstep(2.727,3.045,t)
	var away:=smoothstep(2.997,3.725,t)
	var rest:=Transform3D(Basis.from_euler(Vector3(-.164,1.916,.99)),Vector3(.783,1.109,.412))
	right.transform=grip.interpolate_with(rest,away)
	right.position+=Vector3(.0,.153,.0)*sin(PI*away)
	right.pose(1.-.929*release+.327*smoothstep(3.073,3.572,t))

func _wedge(stage:float,hood:Transform3D):
	# После смены плана снятая варежка лежит тыльной стороной вверх.
	# Указательный и средний пальцы толкают её за край манжеты.
	var push:=smoothstep(.411,1.65,stage)
	var withdraw:=smoothstep(1.796,2.438,stage)
	var loose:=EDGE+Vector3(.285,.0,.107)*(1.-push)
	pad.transform=hood*Transform3D(P.B,loose)
	pad.set_blend_shape_value(0,1.-smoothstep(1.339,1.80,stage))
	var guide:=loose+Vector3(.176,.077094,.017)
	var wrist:=guide.lerp(Vector3(.743,.124,.312),withdraw)+Y*.09*sin(withdraw*PI)
	var angle:=Basis(Y,1.478-.521*withdraw)*Basis(X,-.154-.067*withdraw+.195*sin(PI*withdraw))*Basis(Z,-.044-.313*withdraw)
	palm.transform=hood*Transform3D(angle,wrist)
