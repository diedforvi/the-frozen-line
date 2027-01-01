extends RefCounted
## Рабочие жесты зафиксированы у предмета. От мест захвата определяются
## плечо, локоть и пальцы. Две поверхности на человека меняются у границ
## занятий, кадры внутри одного жеста используют общую сетку.
const Performer=preload("res://story/switchboard/performer.gd")
const Grip=preload("res://station/grasp.gd")
const Gear=preload("res://station/stops/wardrobe_tools.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var actor:Performer
var host:Node3D
var props:Array[MeshInstance3D]=[]
var key:String
var stature:float
var clock:float
var looking:=Vector3.INF
var used:=0
var held:=0

func install(person:Node3D,skeleton:Performer,id:String)->void:
	host=person
	actor=skeleton
	key=id
	stature=actor.person.length
	for i in 2:
		var obj:=MeshInstance3D.new()
		obj.visibility_range_end=34.
		obj.hide()
		host.add_child(obj)
		props.append(obj)

func _object(index:int,kind:String,at:Vector3,basis:=Basis.IDENTITY)->void:
	var tool:=props[index]
	var surface:=Gear.mesh(kind)
	if tool.mesh!=surface:tool.mesh=surface
	tool.transform=Transform3D(basis,at)
	used|=1<<index

func _arm(which:int,target:Vector3)->void:
	var s:=2.*which-1.
	actor.reach(which,target,Vector3(s*.581,-1.,.51))

func _hold(which:int,target:Vector3,axis:Vector3,mm:=12)->Vector3:
	_arm(which,target)
	actor.close_on(which,axis,mm)
	held|=1<<which
	return actor.grip[which]

func _pair(kind:String,at:Vector3,turn:Basis,width:float,axis:Vector3)->void:
	for j in 2:_hold(j,at+turn.x*(j*2.-1.)*width,turn*axis)
	_object(0,kind,(actor.grip[0]+actor.grip[1])*.5,turn)
	looking=at

func _board(writing:bool)->void:
	var b:=Basis(X,.494+.037*sin(clock*1.73))
	_arm(0,Vector3(-.129,1.173+.014*sin(clock*1.57),-.39)*stature)
	var body:=actor.person
	var wrist:=host.to_local(body.arm[0][2].global_position)
	var center:=wrist-b*Grip.BOOK_WRIST
	_object(0,"paper",center,b)
	var palm:=body.fists[0]
	var glove:=Grip.board(body.glove)
	if palm.mesh!=glove:palm.mesh=glove
	palm.global_transform=props[0].global_transform
	palm.show()
	body.resting[0].hide()
	held|=1
	if writing:
		var t:=fposmod(clock*.41,1.)
		var mark:=center+b*Vector3(.108*t-.071,.024,.021+.004*sin(clock*28.)+.017*floorf(fposmod(clock*.41,4.)))
		var dir:=b*Vector3(.496,.866,-.071).normalized()
		var grip:=_hold(1,mark-dir*Gear.MARK.y,dir,8)
		_object(1,"pencil",grip,Basis(Quaternion(Y,dir)))
		looking=mark
	else:
		_arm(1,center+b*Vector3(.124,-.026,.061))
		looking=center

func _mug(sit:bool,attentive:bool)->void:
	var t:=fposmod(clock,6.17)
	var sip:=smoothstep(1.48,2.4,t)*(1.-smoothstep(3.41,4.35,t)) if not attentive else .0
	# Наблюдательница считает порывы и всякий раз останавливается.
	if key=="observer":sip=minf(.64,sip)
	var h:=actor.person.pelvis.position.y
	var lip:=Vector3(.0,h+.661*stature,-.128*stature)
	var turn:=Basis(X,sip*.651)
	var low:=Vector3(.168,h+.225+.016*sin(clock*1.47),-.315)
	if sit:low.y+=.084
	var at:=low.lerp(lip-turn*Vector3(-.094,.056,.059),sip)
	at.z-=.105*sin(sip*PI)
	var mug:=_hold(1,at,turn.y,11)
	_object(1,"cup" if key in ["stoker","sawyer","marat","stacker2"] else "tea",mug,turn)
	_arm(0,at+turn*Vector3(-.157,-.063,.0))
	looking=Vector3(.0,h+.553,-.76)

func _broom()->void:
	var height:=.296 if key=="driver" else .0
	var depth:=-.665 if key=="driver" else -.63
	var bottom:=Vector3(.311*sin(clock*2.7),height+.009,depth)
	var dir:=(Vector3(.184,1.471*stature,-.242)-bottom).normalized()
	var turn:=Basis(Quaternion(Y,dir))
	bottom.y+=absf(turn.x.y)*.154
	for i in 2:
		var height_m:=(.948+i*.246)*stature
		_hold(i,bottom+dir*((height_m-bottom.y)/dir.y),dir)
	_object(0,"broom",bottom,turn)
	looking=bottom+Vector3(.0,.211,-.75)

func _paint()->void:
	var t:=clock*3.41
	if key=="keeper":
		var wipe:=Vector3(.116+.188*sin(t),1.36+.157*cos(t),-.571)
		_arm(1,wipe+Z*.034)
		_object(1,"cloth",wipe,Basis(Z,.376*sin(t)))
		looking=wipe
		return
	var edge:=Vector3(.136+.093*sin(t),1.38+.027*cos(t),-.58) if key=="asya" else Vector3(.107+.064*cos(t),1.17+.176*sin(t),-.671)
	var angle:=Basis(X,-1.47+.147*sin(t))*Basis(Y,.39 if key=="asya" else -.66)
	var at:=_hold(1,edge-angle.y*.213,angle.y)
	_object(1,"paint" if key=="asya" else "brush",at,angle)
	looking=edge

func _case(phase:float,speed:float)->void:
	var rot:=Basis(X,-.259-.052*sin(phase)*speed)
	var y:=.043-(rot*Gear.WHEEL).y
	var at:=_hold(1,Vector3(.375,y,.164+.043*speed*sin(phase)),rot.x)
	_object(1,"case",at,rot)

func _work()->void:
	var stroke:=sin(clock*3.2)
	match key:
		"egor":
			var rot:=Basis(X,-1.54-.364*stroke)*Basis(Y,PI*.5)
			var grip:=_hold(1,Vector3(.156,1.03+.086*stroke,-.475),rot.y)
			_object(1,"hammer",grip,rot)
			_arm(0,Vector3(-.143,.977,-.466))
		"cook":
			var rot:=Basis(X,.356+.151*stroke)
			var at:=_hold(1,Vector3(.136+.083*stroke,1.22,-.397+.061*cos(clock*3.2)),rot.y)
			_object(1,"ladle",at,rot)
		"chef":
			_pair("tray",Vector3(.0,1.079,-.44),Basis.IDENTITY,.236,Z)
		"boatman","dock2":
			var rot:=Basis(Vector3.BACK,.31*stroke)
			_pair("line",Vector3(.056*stroke,1.13+.037*stroke,-.427)*stature,rot,.18,X)
		"zoya","seamstress","lida":
			var p:=Vector3(-.063,1.132+.012*stroke,-.412)*stature
			_arm(0,p)
			_arm(1,p+Vector3(.123+.072*stroke,.041,.013))
			_object(0,"mitten",actor.grip[0]+X*.056,Basis(Z,-.147*stroke))
		"miner1","miner2":
			var position:=Vector3(.124+.116*stroke,.891,-.515)*stature
			_arm(1,position)
			_object(1,"scrub",actor.grip[1]-Y*.025)
			_arm(0,Vector3(-.12,.911,-.42)*stature)
		"keeper","stoker","marat":
			for i in 2:
				var p:=Vector3((i*2.-1.)*.174+.032*stroke,1.017+.027*sin(clock*2.4+i),-.47+.033*stroke)
				_arm(i,p*stature)
		"asya":_paint()
		"radio","electric","trucker","anton","rescue2","driver":
			var rot:=Basis(Z,.507*stroke)*Basis(X,-.901)
			var at:=_hold(1,Vector3(.116+.048*stroke,1.056,-.41)*stature,rot.y)
			_object(1,"key",at,rot)
			_arm(0,Vector3(-.109,1.16,-.453)*stature)
		_:
			for i in 2:_arm(i,Vector3((i*2.-1.)*.147,1.027+.071*sin(clock*3.1+i),-.41)*stature)
	looking=Vector3(.0,1.095,-.682)*stature

func _bench()->void:
	var u:=smoothstep(.41,1.18,fposmod(clock,5.1))*(1.-smoothstep(2.46,3.54,fposmod(clock,5.1)))
	_arm(0,Vector3(-.171,.693,-.293))
	# Сначала поднять руку над краем доски, затем потянуться к клетке.
	var hand:=Vector3(.204,.68,-.284).lerp(Vector3(.096,.91,-.559),u)
	hand.y=.68+.23*smoothstep(.0,.32,u)+.056*sin(PI*u)
	actor.reach(1,hand,Vector3(.581,-1.,.51).lerp(Vector3(1.,-.12,.31),smoothstep(.0,.49,u)))
	looking=Vector3(.0,.798,-.86)

func _pull(t:float)->void:
	if key in ["stacker1","stacker2"]:
		# Общая фаза с вагонеткой. Первый толчок, отдача, ожидание
		# и приготовление к следующему касанию.
		var phase:=fposmod(t+(5. if key=="stacker2" else .0),10.)
		var ready:=smoothstep(9.5,10.,phase)+1.-smoothstep(.9,1.49,phase)
		var z:=-.58-.14*smoothstep(.6,.9,phase)
		for j in 2:
			var side:=2.*j-1.
			var at:=Vector3(side*.2,1.05,z)
			var start:=Vector3(side*.273,.773,-.129)*stature
			_arm(j,start.lerp(at,ready))
			if ready>.975 and phase<.92:
				actor.close_on(j,X,12)
				held|=1<<j
		looking=Vector3(.0,1.05,-1.25)
	elif key in ["dock1","dock2","welder","rescue1","rescue2","tech"]:
		var p:=Vector3(.014*sin(clock*2.8),1.047+.066*cos(clock*2.6),-.433)*stature
		var b:=Basis(Y,.175*sin(clock*2.6))*Basis(Z,.137*cos(clock*2.6))
		_pair("wire" if key in ["welder","tech"] else "line",p,b,.177,X)
	else:
		for i in 2:_arm(i,Vector3(.186*(2.*i-1.),1.073,-.412-.107*sin(clock*2.8+PI*i))*stature)

func _wave()->void:
	var swing:=sin(clock*5.61)
	var at:=Vector3(.31+.11*swing,1.658-.036*swing*swing,-.236)*stature
	actor.reach(1,at,Vector3(1.,-.91,.16))
	var hand:Node3D=actor.person.arm[1][2]
	# Открытая перчатка той же формы, что у хвата. Точка вращения
	# на запястье, большой палец с внутренней стороны поднятой руки.
	var turn:=Basis(Z,-.463*swing)*Basis(X,-.213)*Basis(-Y,-X,-Z)
	var glove:=host.global_basis*turn*stature
	actor.person.clutch(1,Transform3D(glove,hand.global_position-glove*Grip.wrist(8)),8,1.)
	held|=2

func pose(t:float,local_time:float,job:String,phase:float,speed:float,face:bool)->Vector3:
	clock=local_time
	looking=Vector3.INF
	used=0
	held=0
	match job:
		"measure":
			var b:=Basis(Z,.084*sin(clock*2.12))*Basis(Y,.146*cos(clock*1.15))
			var at:=Vector3(.0,1.097+.088*sin(clock*1.59),-.454)*stature
			_pair("ruler",at,b,.205,X)
		"paint":_paint()
		"read","write":_board(job=="write")
		"sweep":_broom()
		"wave":_wave()
		"work":_work()
		"drink":_mug(false,face)
		"pull":_pull(t)
		"sit":
			if key in ["crane","foreman"]:_bench()
			elif key in ["egor","sawyer","stacker2"]:_mug(true,face)
			else:
				for i in 2:_arm(i,Vector3((2.*i-1.)*.156,.657,-.279))
		"watch":
			if key=="tamara":
				var t2:=fposmod(clock,6.41)
				var lift:=smoothstep(2.24,2.93,t2)*(1.-smoothstep(4.21,4.94,t2)) if not face else .0
				var at:=Vector3(0.,1.126,-.362).lerp(Vector3(0.,1.515,-.208),lift)
				_pair("camera",at,Basis.IDENTITY,.119,Y)
				looking=Vector3(.0,1.73,-3.74)
		"carry":
			if key=="chef":_pair("tray",Vector3(.0,1.11,-.447),Basis.IDENTITY,.236,Z)
			elif key!="porter":_pair("bag",Vector3(.0,1.046,-.384)*stature,Basis.IDENTITY,.217,Y)
		"warm":
			for i in 2:
				var s:=i*2.-1.
				_arm(i,Vector3(.041*s,1.114+s*.033*sin(clock*10.4),-.364-.017*s*cos(clock*10.4))*stature)
			looking=Vector3(.0,1.17,-.712)*stature
		"talk":
			var open:=.5+.5*sin(clock*2.017)
			_arm(1,Vector3(.264-.116*open,.81+.288*open,-.231-.16*open)*stature)
	if key=="porter" and job in ["walk","carry","watch","talk"]:_case(phase,speed)
	if key=="chef" and job=="walk":_pair("tray",Vector3(.0,1.083,-.417),Basis.IDENTITY,.236,Z)
	for i in 2:
		var bit:=1<<i
		if (held&bit)==0 and actor.person.fists[i].visible:actor.person.relax(i)
		var use:bool=bool(used&bit)
		if props[i].visible!=use:props[i].visible=use
	return looking
