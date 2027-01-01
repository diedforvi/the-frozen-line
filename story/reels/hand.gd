extends Node3D
## Вращения задаются от запястья. Местный +Y направлен к пальцам,
## +Z к ладони, знак hand_side указывает положение большого пальца.
const G=preload("res://story/reels/props.gd")
const Z=Vector3.BACK
const R=Vector3.RIGHT
const U=Vector3.UP
const WARM=Color("#cd9175")
const Bones=preload("res://story/reels/fingers.gd")
var fingers:=[]
var thumb:Node3D
var tip:Node3D
var side:=1.
var arm:Node3D
var bones:=Bones.new()
static var _palms:={}

static func make(parent:Node3D,hand_side:float,cuff:Color,imprint:=false) -> Node3D:
	var palm:=new()
	parent.add_child(palm)
	palm._sculpt(hand_side,cuff,imprint,true)
	return palm

func _sculpt(hand_side:float,cuff:Color,imprint:bool,long_sleeve:=false) -> void:
	side=hand_side
	var b:=G.new()
	var length:=.6 if long_sleeve else .196
	b.loft([[-length,.067,.062],[-length*.789,.056,.058],[-.142,.047,.048],[-.13,.043,.039],[-.078,.048,.045],
		[-.05,.041,.039],[-.046,.044,.036],[-.039,.042,.034],
		[-.03,.036,.03],[-.027,.036,.029]],cuff,24,.0024,.96)
	var k:=cuff.lightened(.086)
	b.loft([[-.036,.037,.031],[-.031,.036,.03],[-.026,.036,.029],
		[-.008,.032,.026],[-.005,.03,.025]],k,24,.0008,.92)
	for j in 34:
		var a:=TAU*j/34.
		b.tube(Vector3(.036*sin(a),-.029,.0301*cos(a)),
			Vector3(.032*sin(a),-.008,.026*cos(a)),.0009,.00072,cuff,5)
	arm=G.pivot(self)
	b.join(arm,G.CLOTH)
	var id:=int(side>0.)+int(imprint)*2
	if not _palms.has(id):_palms[id]=_form(imprint)
	G.instance(self,_palms[id])
	add_child(bones)
	bones.build(self,side)
	fingers=bones.digits.slice(0,4)
	thumb=bones.digits[4][0]
	tip=bones.digits[4][1]
	grip(.14)

func _form(imprint:bool) -> ArrayMesh:
	# Выпуклость у основания большого пальца и возвышение мизинца
	# принадлежат одной поверхности с ладонью.
	var b:=G.new()
	var rows:=[]
	var contour:=[[-.023,.025,.02],[-.012,.027,.02],[-.003,.027,.019],
		[.009,.028,.018],[.023,.033,.016,0.,.002*side],[.043,.038,.015,.001,.003*side],
		[.058,.039,.014,.001,.001*side],[.073,.04,.013],[.081,.038,.011],
		[.085,.034,.009],[.088,.025,.007]]
	for j in contour.size()-1:
		var a:Array=contour[j]
		var c:Array=contour[j+1]
		for k in 4:
			var row:=[]
			for axis in 5:
				row.append(lerpf(a[axis] if axis<a.size() else 0.,c[axis] if axis<c.size() else 0.,k*.25))
			rows.append(row)
	rows.append(contour[-1])
	const N:=44
	b.loft(rows,WARM,N,0.,.744)
	for j in rows.size()*N:
		var p:=b.verts[j]
		var x:=p.x*side
		if p.z<=0.:
			var ridge:=.0
			for i in 4:
				var hand_y:float=Bones.Y[i]
				var dx:float=(x-Bones.X[i]*clampf(.27+8.8*p.y,.31,1.))/.0088
				var dy:float=(p.y-hand_y)/.0088
				ridge+=.0024*exp(-dx*dx-dy*dy)+.00092*exp(-dx*dx*2.8)
			p.z-=smoothstep(.003,.052,p.y)*smoothstep(.0,.009,-p.z)*ridge
			b.verts[j]=p
			continue
		var pad:=Vector3((x-.023+.33*(.041-p.y))/.018,(p.y-.038)/.031,.0).length_squared()
		var base:=Vector3((x+.024)/.014,(p.y-.047)/.031,.0).length_squared()
		var knuckle:=Vector3(.0,(p.y-.076)/.012,.0).length_squared()
		var high:=smoothstep(.0,.011,p.z)
		p.z+=high*(.0079*exp(-pad)+.002*exp(-base)+.0012*exp(-knuckle))
		b.verts[j]=p
		b.paint[j]=WARM.lerp(Color("#bd8069"),.131*exp(-base)+.113*exp(-pad))
	for k in range(1,rows.size()-1):
		for j in N:
			var tangent:=b.verts[k*N+(j+1)%N]-b.verts[k*N+posmod(j-1,N)]
			var along:=b.verts[(k+1)*N+j]-b.verts[(k-1)*N+j]
			b.norms[k*N+j]=tangent.cross(along).normalized()
	for j in b.paint.size():
		var c:=b.paint[j]
		c.a=.889 if side>0. else .111
		b.paint[j]=c
	return b.finish(G.pigment(G.PALM if imprint else G.HAND))

func elbow(at:Vector3) -> void:
	var direction:=basis.inverse()*(at-position).normalized()
	arm.basis=Basis(Quaternion(-U,direction))
	arm.position=-U*.013-direction*.018

## Противопоставление большого пальца. Цель задаёт центр подушечки.
## Направление сустава выбираем наружу от кромки, ноготь от предмета.
func _opposition(goal:Vector3,outside:Vector3,pole:Vector3) -> void:
	var span:=goal-thumb.position
	var a:=Bones.joint_length(4,0)
	var b:=.0235
	var d:=clampf(span.length(),a-b+.0001,a+b-.00005)
	var ray:=span.normalized()
	var mid:=(a*a-b*b+d*d)/(2.*d)
	var radius:=sqrt(maxf(.0,a*a-mid*mid))
	var elbow_point:=ray*mid+pole.slide(ray).normalized()*radius
	var end:=ray*d-elbow_point
	# Поперечная ось идёт за сгибом, даже когда нормаль опоры совпала
	# с осью последней фаланги. Так ноготь не переворачивается у края.
	var y:=end.normalized()
	var bend:=elbow_point.cross(y).normalized()
	var x:=(bend-.836*y.cross(outside)).normalized()
	var distal:=Basis(x,y,x.cross(y))
	var first:=Basis(Quaternion(y,elbow_point.normalized()))*distal
	thumb.basis=first
	tip.basis=first.inverse()*distal

func _flat(plane:float,splay:=.0,arch:=.0) -> void:
	for j in 4:
		var chain:Array=fingers[j]
		var a:float=-.036+.008*j-arch*(1.-.139*j)
		var b:float=.121+.011*j+.542*arch
		var depth:float=plane-Bones.RADIUS[j]*.839
		var remaining:=depth-sin(a)*Bones.joint_length(j,0)-sin(b)*Bones.joint_length(j,1)
		var c:=asin(clampf(remaining/Bones.joint_length(j,2),-.245,.901))
		chain[0].basis=Basis(Z,(j-1.42)*splay*side)*Basis(R,a)
		chain[1].basis=Basis(R,b-a)
		chain[2].basis=Basis(R,c-b)

## Каждая фаланга касается своей стороной круглой рукояти. В сечении
## по YZ следующая фаланга поворачивается до касательной к окружности.
func _curl(j:int,at:Vector2,radius:float,hold:float,release:=1.) -> void:
	var chain:Array=fingers[j]
	var p:=Vector2(Bones.Y[j],.0)
	var before:=.0
	for k in 3:
		var offset:=p-at
		var r:float=radius+Bones.RADIUS[j]*(.956-.065*k)
		var angle:=offset.angle()+acos(clampf(r/offset.length(),.0,1.))+.5*PI
		var arc:=wrapf(angle-before,-PI,PI)
		arc=clampf(arc,.0,1.792 if k==1 else 1.57)
		var opening:float=arc if k==0 else (PI*.5-before if k==1 else .018)
		before+=arc
		var loose:=lerpf(opening,.108+.014*j,release)
		chain[k].basis=Basis(R,lerpf(loose,arc,hold))
		p+=Vector2.from_angle(before)*Bones.joint_length(j,k)

func wrap(center:Vector3,rot:Basis,radius:float,hold:=1.,release:=1.) -> void:
	var axis:=Vector3(.0,.084,.0152+radius)
	for j in 4:_curl(j,Vector2(axis.y,axis.z),radius,hold,release)
	var normal:=Vector3(.0,-.816,.578)
	var pad:=axis+normal*(radius+.0112)+R*(.046 if radius<.011 else .006)*side
	_opposition(pad+Vector3(side*.023,-.01,-.013)*(1.-hold),normal,Z+R*side*.78)
	basis=rot
	position=center-basis*axis
	bones.update_pose()

## Банка лежит на второй ладони. Первая прижимает крышку и подводит
## большой палец под выступ, когда край сошёл с нижней коробки.
func rim(tin:Transform3D,radial:Vector3,offset:Vector3,tuck:float,pressure:float) -> void:
	var up:=-U*side
	var y:=-radial.normalized()
	basis=tin.basis*Basis(y.cross(up),y,up)
	var reach:=.146 if side>0. else .1502
	# Правая ладонь проходит над выступающим бортом крышки.
	var high:=.0026 if side>0. else .0
	position=tin*(radial.normalized()*reach+U*(.01685+.03353*side+high)+offset)
	_flat(.01755+high+.006*(1.-pressure),.037,(.097 if side>.0 else .142)*pressure)
	# Когда подушечка уходит за обод, основание большого пальца
	# поворачивается в ладонь. Сгиб распределён между двумя суставами.
	thumb.position=Vector3((.025-.004*tuck)*side,.0375-.002*tuck,.008-.0042*tuck)
	var angle:=tuck*PI*.5
	var outside:=Vector3(.0,-cos(angle),sin(angle))
	var pad:=Vector3(.025*side,.0575-.0111*cos(angle),.043+high+.0215*sin(angle))
	# Скольжение по закруглению дна. До его края палец удерживает
	# стенку, затем поворачивается и упирается в нижнюю плоскость.
	if side>0.:
		var under:=clampf(1.25*tuck-.25,.0,1.)
		pad+=Vector3(.0,-.00833*tuck+.00213*sin(PI*under),-.0078*tuck)
	else:
		pad+=Vector3(.0,-.0049*tuck,-.0046*tuck)
	_opposition(pad,outside,-U+R*.161*side)
	bones.update_pose()

func grip(amount:float,index_flex:=-1.,thumb_flex:=-1.) -> void:
	for j in fingers.size():
		var f:float=amount*(.91+j*.054)
		if j==0 and index_flex>=0.:
			f=index_flex
		var a:float=([-.084,-.014,.055,.151][j])*side*(1.-f)
		var chain:Array=fingers[j]
		chain[0].basis=Basis(Z,a)*Basis(R,f*1.41)
		chain[1].basis=Basis(R,.049+f*1.709)
		chain[2].basis=Basis(R,.071+f*1.239)
	var t:float=amount if thumb_flex<0. else thumb_flex
	thumb.basis=Basis(U,-side*(.29+1.57*t))*Basis(Z,-side*.871)*Basis(R,.06+.71*t)
	tip.basis=Basis(R,.145+.84*t)
	bones.update_pose()

## Захват маленького края сверху. Указательный палец поднимается
## снизу навстречу большому. У развёрнутого листка пальцы распрямлены.
func edge(at:Vector3,plane:Basis,angle:float,open:float,pressure:=1.) -> void:
	var closed:=1.-open
	var incline:=1.577*closed
	var rot:=Basis(Z,angle)*Basis(R,-incline)
	basis=plane*rot
	var normal:=rot.transposed()*Z
	var goal:=Vector3(.011*side,.09,.03).lerp(Vector3(.025*side,.062,.0614),closed)
	var curl:=1.-pressure
	var pole:=Vector3(.87*side,.0,.91).lerp(Vector3(.35*side,-1.,.51),closed)
	_opposition(goal+normal*.013*curl,normal,pole)
	var pad_center:Vector3=thumb.transform*(tip.transform*Vector3(0.,.0235,0.))
	var depth:=.01154+.00056*closed+.007*curl
	position=at+plane.z*depth-basis*pad_center
	var extent:=normal.dot(pad_center)-depth
	for j in 4:
		var b:=.283+.544*closed
		var c:=.242+.341*closed
		# В плоскости листка важна не длина пальца, а высота
		# самой выступающей точки согнутой подушечки.
		var low:=-.253
		var high:=1.421
		var support:=extent-.011*curl-j*closed*.0019-.00039
		for i in 12:
			var a:=(low+high)*.5
			if _height(j,a-incline,b,c,incline)>support:high=a
			else:low=a
		var chain:Array=fingers[j]
		chain[0].basis=Basis(R,low)
		chain[1].basis=Basis(R,b)
		chain[2].basis=Basis(R,c)
	bones.update_pose()

static func _height(j:int,a:float,b:float,c:float,angle:float) -> float:
	var p:float=-Bones.Y[j]*sin(angle)
	var w:float=Bones.RADIUS[j]
	p+=Bones.joint_length(j,0)*sin(a)
	var peak:=p+w*.93*absf(cos(a+.5*b))
	p+=Bones.joint_length(j,1)*sin(a+b)
	peak=maxf(peak,p+w*.869*absf(cos(a+b+.5*c)))
	var end:=a+b+c
	p+=Bones.joint_length(j,2)*sin(end)
	return maxf(peak,p+w*.854*sqrt(.878*cos(end)*cos(end)+.46*sin(end)*sin(end)))

## Корпус шириной 78 мм. Указательный под задней крышкой, средний
## и безымянный обхватывают дальнюю рамку, снизу аппарат на мизинце.
func cradle(phone:Transform3D,load:float) -> void:
	var turn:=Basis(Z,-1.35)
	var wrist:=Vector3(-.082,-.059,-.029)
	basis=phone.basis*turn
	position=phone*wrist
	var flex:=[Vector3(.096,.273,1.104),Vector3(.095,.795,1.134),Vector3(.141,.715,1.056),
		Vector3(.251,.403,.907)]
	for j in 4:
		var chain:Array=fingers[j]
		for k in 3:
			var arc:float=flex[j][k]
			var splay:=-.531 if j==3 and k==0 else .0
			chain[k].basis=Basis(Z,splay)*Basis(R,arc)
	var goal:=Vector3(-.0334,-.0316,.0195-.00021*load)
	_opposition(turn.inverse()*(goal-wrist),Z,turn.inverse()*Vector3(-.829,-.721,.65))
	bones.update_pose()

## Ключ выпадает из-под большого пальца на уже открытую ладонь.
func offer(amount:float) -> void:
	for j in 4:
		var release:=smoothstep(.067-.02*j,1.-.068*j,amount)
		var arc:=Vector3(1.051,1.322,.974).lerp(Vector3(.163,.308,.208),release)
		var chain:Array=fingers[j]
		for k in 3:
			var splay:=(j-1.42)*.067*release if k==0 else .0
			chain[k].basis=Basis(Z,splay)*Basis(R,arc[k]+.036*j)
	var opening:=smoothstep(.169,.732,amount)
	var outside:=Vector3(.0,.0,1.).lerp(Vector3(.969,.0,.148),opening)
	var pad:=Vector3(.024,.05,.0375).lerp(Vector3(.069,.069,.032),opening)
	pad.z+=.013*sin(PI*opening)
	_opposition(pad,outside,Vector3(.96,-.24,.606))
	bones.update_pose()

func gesture(amount:float) -> void:
	grip(.796,.829*(1.-amount),.334)
	_opposition(Vector3(-.011,.042+.013*amount,.042),Z,Vector3(-.84,-.758,.614))
	var index:Array=fingers[0]
	var middle:Array=fingers[1]
	index[0].basis=Basis(Z,-side*.177*amount)*Basis(R,1.-amount)
	middle[0].basis=Basis(Z,side*.244*amount)*Basis(R,1.14*(1.-amount))
	middle[1].basis=Basis(R,1.47*(1.-amount))
	middle[2].basis=Basis(R,1.19*(1.-amount))
	bones.update_pose()

func press(at:Vector3,rot:Basis,flex:float,fold:=.567) -> void:
	grip(fold,.14-.109*flex,.333 if fold>.75 else .57)
	basis=rot
	var chain:Array=fingers[0]
	var pad:Vector3=chain[0].transform*(chain[1].transform*(chain[2].transform*Vector3(0.,.016,.005)))
	position=at-rot*pad
