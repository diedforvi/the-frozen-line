extends Node3D
## Два спасателя в проёме почтового вагона. Носилки задают общую
## горизонтальную ось. Ступни в фазе опоры остаются на одной ступени.
const A=preload("res://story/switchboard/performer.gd")
const G=preload("res://story/reels/props.gd")
const Step=preload("res://train/ramp.gd")
const U=Vector3.UP
const R=Vector3.RIGHT
const Z=Vector3.BACK
const HALF=1.078
const RAIL=.309
const TENT=Color("#b5482b")
const TAPE=Color("#f8f3d9")
const FOLD=Color("#81341e")
const SUIT=Color("#264960")
const COAT=Color("#30465a")
const TALL=1.069
var rescue:Array[A]=[]
var stretcher:Node3D
var permit:=true
var boots:=[]
var holds:=[]

func _ready():
	stretcher=G.pivot(self)
	_net()
	for i in 2:
		var actor:=A.new()
		add_child(actor)
		actor.make("timur")
		rescue.append(actor)
		_clothes(actor,i)
		boots.append([Vector3.ZERO,Vector3.ZERO])
		holds.append([Vector3.ZERO,Vector3.ZERO])
	G.omni(self,Vector3(1.34,2.78,5.67),Color("#ffb261"),1.84,3.8)
	G.omni(self,Vector3(4.05,2.34,7.88),Color("#d1e8ff"),.34,4.6)
	var proof:=G.new()
	proof.tube(Vector3(2.84,.008,6.98),Vector3(2.84,1.42,6.98),.013,.013,COAT,12)
	proof.box(Vector3(2.841,1.307,7.109),Vector3(.017,.168,.26),Color("#2b75af"))
	proof.box(Vector3(2.854,1.307,7.109),Vector3(.017,.027,.207),TAPE)
	proof.join(self,G.CLOTH)

func _clothes(a:A,i:int):
	var human:=a.person
	for item in human.head.get_children():
		if item is MeshInstance3D and item!=human.portrait.face and not item in human.portrait.eyes:
			item.hide()
	human.glove=Color("#333739")
	var hat:=G.new()
	var hard:=Color("#e4712b") if i==0 else TAPE
	hat.loft([[-.036,.087,.09,-.006],[.046,.102,.127,-.016],[.053,.098,.127,-.017],[.073,.089,.092,-.008]],SUIT,27,.002)
	hat.loft([[.101,.092,.102],[.14,.112,.127],[.199,.102,.116],[.232,.057,.068],[.243,.025,.036]],hard,27,.002)
	hat.loft([[.113,.113,.132,-.016],[.124,.113,.132,-.016],[.14,.102,.12]],hard.darkened(.07),31,.002)
	hat.loft([[.146,.115,.132],[.16,.113,.129]],TAPE if i==0 else TENT,28,.002)
	for side in [-1,1]:
		var rot:=Basis(U,-side*.37)
		var center:=Vector3(.045*side,.093,-.092)
		hat.round_part(center,Vector3(.056,.037,.021),COAT,17,9,rot)
		hat.round_part(center+rot.z*-.012,Vector3(.051,.031,.013),Color("#213033"),20,10,rot)
		hat.rod(center+rot.z*-.023+U*.015,center+rot.x*side*.029+U*.012-rot.z*.021,.0032,Color("#82aebd"))
		hat.round_part(Vector3(.092*side,.061,.009),Vector3(.024,.068,.084),SUIT)
	hat.slab(Vector3(0.,.157,-.13),Vector3(.086,.042,.026),.008,G.IRON)
	hat.disc(Vector3(.0,.157,-.148),.016,.005,Color("#fff4d1"))
	hat.join(human.head,G.PAINT)
	var vest:=G.new()
	vest.loft([[-.137,.206,.158],[.121,.221,.161],[.349,.228,.178],[.436,.225,.174],[.493,.19,.148]],TENT,24,.005)
	for y in [.16,.357]:
		vest.loft([[y-.021,.228,.18],[y+.021,.232,.18]],TAPE,23,.002)
	for s in [-1,1]:
		var p:=Vector3(s*.121,.296,.147)
		vest.rod(p+Vector3(.0,-.294,-.026),p+Vector3(.0,.167,-.004),.026,G.IRON)
		vest.box(Vector3(.121*s,.245,-.149),Vector3(.124,.107,.041),FOLD)
		vest.box(Vector3(.121*s,.285,-.177),Vector3(.124,.019,.016),TAPE)
	vest.slab(Vector3(.0,.287,.172),Vector3(.216,.135,.026),.012,SUIT)
	vest.box(Vector3(.0,.286,.187),Vector3(.167,.028,.017),TAPE)
	vest.box(Vector3(.0,.286,.187),Vector3(.029,.098,.017),TAPE)
	vest.join(human.bust,G.CLOTH)
	for sleeve in human.arm:
		var arm:=G.new()
		arm.loft([[-.341,.069,.089,.008],[-.264,.088,.096,.011],[-.146,.086,.102],[-.079,.092,.107],[.008,.087,.103],[.049,.074,.081]],SUIT,19,.003)
		arm.loft([[-.161,.094,.108],[-.136,.093,.108]],TAPE,19,.002)
		arm.join(sleeve[0],G.CLOTH)
		var wrist:=G.new()
		wrist.loft([[-.244,.066,.074],[-.213,.069,.083],[-.135,.076,.085],[-.064,.079,.095],[.024,.072,.089]],SUIT,19,.002)
		wrist.loft([[-.162,.078,.089],[-.135,.078,.09]],TENT,19,.002)
		wrist.join(sleeve[1],G.CLOTH)

func _net():
	var poles:=G.new()
	var fabric:=G.new()
	for side in [-1,1]:
		var rail:=Vector3(0.,.0,RAIL*side)
		poles.tube(rail-R*1.193,rail+R*1.193,.016,.016,Color("#bcc5bf"),12)
		for edge in [-1,1]:
			var p:=rail+R*float(edge)*HALF
			poles.tube(p-R*.098,p+R*.098,.018,.018,SUIT,16)
			poles.tube(p+R*float(edge)*.09,p+R*float(edge)*.112,.022,.022,COAT,16)
			poles.tube(rail+R*float(edge)*.941,rail+R*float(edge)*.974,.025,.025,G.SILVER)
			poles.box(rail+R*float(edge)*.718-U*.053,Vector3(.13,.105,.032),TENT)
		poles.tube(rail+U*.039-R*.809,rail+U*.039+R*.809,.009,.009,SUIT)
		for j in 17:
			var p:=rail+R*(.1*j-.8)
			fabric.tube(p-R*.031,p+R*.031,.022,.022,Color("#bc8d55"),9)
			fabric.rod(p,p+U*.04,.005,FOLD)
	for i in range(-9,10):
		var p:=R*.097*i
		var b:=Color("#b2ad8f").darkened(.023*cos(i*2.7))
		var cover:=COAT if abs(i)==5 else b
		for side in [-1,1]:
			fabric.box(p+Vector3(.0,-.023,.151*side),Vector3(.098,.021,.31),cover,Basis(R,-side*.155))
		if i in [-8,0,8]:
			poles.tube(p-Z*RAIL-U*.073,p+Z*RAIL-U*.073,.012,.012,COAT,10)
	poles.join(stretcher,G.STEEL)
	fabric.slab(Vector3(-.616,.045,.0),Vector3(.293,.143,.481),.055,Color("#a8a585"))
	for edge in [-1,1]:fabric.box(Vector3(-.616+.078*edge,.118,.0),Vector3(.041,.011,.477),SUIT)
	fabric.join(stretcher,G.CLOTH)

static func _floor(n:int)->float:
	if n<0:return .0
	if n>=Step.COUNT:return Step.RISE
	return Step.tread(5-n).y+Step.TREAD.y*.5

static func _heel(n:int,back:bool)->Vector3:
	var h:=_floor(n) if not back else .0
	return Vector3(3.045-.28*n,h+.092*TALL,.0)

func _shoe(u:float,j:int,k:int)->Vector3:
	# Фаза переноса короче фазы опоры, носок успевает над ступенью.
	var n:=2*floori((u-j)/2.)+j
	var step:=clampf((u-n-.999)/.87,.0,1.)
	var p:=_heel(n,k==1)
	var q:=_heel(n+2,k==1)
	var v:=p.lerp(q,smoothstep(.03,1.,step))
	v.y=lerpf(p.y,q.y,smoothstep(.0,.63,step))+sin(PI*step)*.091
	v.z=-.106*(2*j-1)
	return v

func sample(t:float)->void:
	var u:float=(t-1.11)*2.437 if permit else (t-4.9)*2.437
	var rise:=clampf((u+.122)*.15,.0,Step.RISE)
	var left:=Vector3(3.045-.28*(u-.5),rise,5.8)
	var pitch:float=asin(clampf(-rise/(2.*HALF),-.7,.0))
	var along:=Basis(Z,pitch)
	var at:=left+U*(.837+.011*sin(u*PI))+along.x*HALF
	stretcher.transform=Transform3D(along,at)
	for k in 2:
		var actor:A=rescue[k]
		var rear:bool=k==1
		var local:=left+along.x*(HALF*2.*k)
		var phase:=u if not rear else u+(1.96-2.*HALF*cos(pitch))/.28
		actor.play(t+.301*k,local,PI*.5,Vector3(.0,1.91 if not rear else 1.15,5.8),Vector3(-.097,.013,.024*sin(u*PI)),.0)
		var feet:=[]
		for j in 2:
			var toe:=_shoe(phase,j,k)
			if rear:toe.x+=1.96
			toe.z+=5.8
			boots[k][j]=toe
			feet.append(actor.to_local(to_global(toe)))
		actor.feet(.837*TALL-.018*cos(phase*TAU)-.042*smoothstep(-1.,1.,u)*(1.-k),feet[0],feet[1])
		for j in 2:
			var sign_z:=float(1-2*j)
			var grip:=at+along*Vector3(HALF*(2*k-1),.0,RAIL*sign_z)
			holds[k][j]=grip
			actor.reach(j,grip,Vector3(.91,.02,sign_z*.361))
			actor.close_on(j,-along.x,18,.0,U)

