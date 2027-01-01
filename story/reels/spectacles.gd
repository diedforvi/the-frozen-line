extends Node3D
## Снимает очки за правый шарнир. Касание брови считается от кончика
## противоположной дужки. Все точки в системе координат говорящего.
const G=preload("res://story/reels/props.gd")
const Hand=preload("res://story/reels/hand.gd")
const Speaker=preload("res://story/reels/speaker.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const SHOULDER=Vector3(-.213,.333,.032)
const HINGE=Vector3(-.067,.10,.079)
const TIP=Vector3(.081,.094,-.018)
const UPPER:=.289
const FOREARM:=.252
const GRASP=Vector3(-.030,.081,.047)
const MARK:=4.12
var actor:Speaker
var glasses:Node3D
var palm:Hand
var upper:Node3D
var lower:Node3D
var last_fingers:=Vector2(-1.,-1.)

func fit(person:Speaker)->void:
	actor=person
	person.add_child(self)
	glasses=G.pivot(self)
	# Обод, обе линзы и заушники исходной головы сохраняют общий
	# ноль. Расстояние от переносицы задаёт толщина упоров.
	for part in actor.head.get_children():
		if part is MeshInstance3D:
			if part.mesh is QuadMesh or part.mesh.surface_get_material(0)==G.pigment(G.STEEL):
				part.reparent(glasses,false)
	_ends()
	_sleeve()
	palm=Hand.make(self,-1.,actor.fabric)
	palm.arm.hide()

func _ends()->void:
	var shoe:=G.new()
	for s in [-1.,1.]:
		var hinge:=HINGE*Vector3(-s,1.,1.)
		var tip:=TIP*Vector3(s,1.,1.)
		var dark:=Color("#422e29")
		# В профиль видны торцы перемычки и внутренние упоры на носу.
		var bridge:=Vector3(.0081*s,.101,.0906)
		shoe.tube(Vector3(.008*s,.101,.087),bridge,.00153,.00159,G.BRASS,9)
		var pad:=bridge+Vector3(.004*s,-.013,-.001)
		shoe.tube(bridge,pad,.00084,.00082,dark,8)
		shoe.round_part(pad,Vector3(.0019,.004,.002),
			Color("#9c8060"),9,6)
		shoe.box(hinge,Vector3(.008,.006,.007),dark)
		shoe.drum(hinge,.0021,.007,G.BRASS,9)
		var bend:=Vector3(s*.079,.104,.0)
		shoe.tube(Vector3(.068*s,.1,.078),bend,.00215,.00214,Color("#4f382c"),12)
		shoe.tube(Vector3(.076*s,.103,.022),bend,.0021,.0029,dark,10)
		shoe.tube(bend,tip,.0029,.0031,dark,10)
		shoe.round_part(tip,Vector3.ONE*.0031,dark,11,7)
	shoe.join(glasses,G.PAINT,false)

func _sleeve()->void:
	upper=G.pivot(self,SHOULDER)
	lower=G.pivot(self)
	var cloth:=G.new()
	cloth.loft([[-.078,.014,.021],[-.059,.063,.071],[-.036,.084,.093],
		[.03,.095,.102],[.096,.084,.091],[.19,.073,.079],[.243,.077,.083],
		[.29,.068,.078],[.322,.056,.059],[.345,.031,.038]],actor.fabric,26,.0055)
	cloth.join(upper,G.CLOTH)
	cloth=G.new()
	cloth.loft([[-.056,.032,.038],[-.038,.059,.061],[.0,.07,.073],
		[.043,.071,.074],[.078,.06,.065],[.09,.068,.069],[.119,.068,.069],
		[.182,.058,.06],[.203,.049,.051],[.213,.051,.05],[.219,.041,.045]],
		actor.fabric,23,.0047)
	cloth.loft([[.206,.05,.051],[.216,.05,.049],[.249,.04,.038],
		[.26,.039,.037],[.264,.037,.036]],actor.fabric.darkened(.16),24,.0017)
	for j in 35:
		var a:=TAU*j/35.
		var n:=Vector3(cos(a),0.,sin(a))
		cloth.tube(Y*.219+n*.048,Y*.26+n*.038,.0012,.001,
			actor.fabric.lightened(.029),6)
	cloth.join(lower,G.CLOTH)

func _elbow(lift:float)->void:
	var delta:=palm.position-SHOULDER
	var n:=delta.normalized()
	var l:=clampf(delta.length(),.052,UPPER+FOREARM-.0001)
	var projection:=(l*l+UPPER*UPPER-FOREARM*FOREARM)/(2.*l)
	var pole:=Vector3(-.48-.44*lift,-1.,.17+.34*lift).slide(n).normalized()
	var elbow:=SHOULDER+n*projection+pole*sqrt(maxf(.0,UPPER*UPPER-projection*projection))
	upper.basis=Basis(Quaternion(Y,(elbow-SHOULDER).normalized()))
	lower.position=elbow
	lower.basis=Basis(Quaternion(Y,(palm.position-elbow).normalized()))

func _pinch(closed:float,roll:float)->void:
	if last_fingers==Vector2(closed,roll):return
	last_fingers=Vector2(closed,roll)
	var open:=1.-closed
	for j in 4:
		var f:=Vector3(.89,1.31,.91)*(.93+.062*j)-Vector3(.146,.137,.134)*open
		if j==0:f=Vector3(.59,1.177,.963)-Vector3(.093,.226,.221)*open
		var finger:Array=palm.fingers[j]
		for i in 3:
			finger[i].basis=Basis(X,f[i])
	palm._opposition(Vector3(-.031,.06687-.00135*roll,.047)+Vector3(-.007,-.013,.002)*open,
		-Y,Vector3(-.91,-.12,.8))
	palm.bones.update_pose()

func brow(t:float)->Vector3:
	var x:=-.036+.0052*sin((t-MARK)*13.41)
	var u:=(-x-.015)/.0424
	var y:=.113+.0026*sin(PI*u)-.006*u
	var arch:=actor.head.brows[0]
	return actor.head.transform*(arch.transform*Vector3(x+.032,y-.1104,actor.head._z(x,y)+.0051))

func sample(t:float)->void:
	# Сначала вывести обе дужки вперёд, обойти скулу по дуге, две
	# короткие проводки по брови, затем увести оправу вниз от лица.
	var rise:=smoothstep(.804,1.997,t)
	var closed:=smoothstep(1.878,2.139,t)
	var slide:=smoothstep(2.166,2.953,t)
	var turn:=smoothstep(2.793,3.682,t)
	var touch:=smoothstep(3.49,3.842,t)*(1.-smoothstep(4.446,4.737,t))
	var down:=smoothstep(4.658,5.519,t)
	var head:=actor.head.transform
	var rot:=head.basis*Basis(Y,-1.046*turn)*Basis(X,.267*turn)*Basis(Z,.095*turn-.54*down)
	var out:=TIP+Z*.0024+Vector3(.0,.009,.165)*slide
	var target:=(head*out).lerp(brow(t)+head.basis*Z*.076,turn)
	target=target.lerp(brow(t),touch)
	target+=Vector3(-.063,-.526,.077)*down+Z*.051*sin(down*PI)
	glasses.transform=Transform3D(rot,target-rot*TIP)
	var joint:=glasses.transform*HINGE
	var grip:=Vector3(-.036,-.018,.283).lerp(joint,rise)
	grip+=Vector3(-.058,.0,.165)*sin(PI*rise)
	var angle:=Basis(Y,2.61)*Basis(Z,.21)*Basis(X,-.049)
	var resting:=Basis(X,1.56)*Basis(Y,2.4)*Basis(Z,.865)
	var roll:=turn*(1.-down)
	palm.basis=resting.slerp(Basis(X,-.831*roll+.29*down)*rot*angle,rise)
	palm.position=grip-palm.basis*(GRASP+Y*(.00085*(1.-roll)))
	_pinch(closed,roll)
	_elbow(rise)
