extends RefCounted
## Отдельная смена каждого жителя. Координаты и оставшаяся часть пути
## хранятся в партии. При загрузке он продолжает прежнюю работу.
const Resident=preload("res://station/resident.gd")
const Channel=preload("res://story/channel.gd")
const Pickup=preload("res://story/pickup.gd")
var pickup:Pickup
const Course=preload("res://station/course.gd")
const OUT=Vector3(11.25,0.,.85)
const IN=Vector3(13.757,.05,.85)
const CORNER=Vector3(13.814,.05,2.894)
const TURN=Vector3(16.727,.05,2.896)
const DESK=Vector3(16.422,.05,-.206)
const RADIO=Vector3(16.45,.05,1.14)
const POST=Vector3(11.183,0.,-8.37)
const CART=Vector3(11.931,0.,7.498)
const MECH=Vector3(16.628,.049,-12.156)
const WHEEL=Vector3(18.47,.049,-12.087)
const SIDE=Vector3(11.22,.0,-3.471)
const ORDERS=Vector3(16.817,.05,-3.518)
var course
var state:Dictionary
var who:Dictionary
var person:=Resident.new()
var key:=""
var hall
var is_clerk:=false
var through:=false
var last_visible:=false
var paused_for_player:=false

func install(parent:Node3D,local,id:String,station_hall) -> void:
	key=id
	course=local
	state=course.state
	is_clerk=key=="vera"
	hall=station_hall
	if not state.actors.has(key):state.actors[key]={}
	who=state.actors[key]
	who.merge({"pos":CART if is_clerk else MECH,"yaw":1.814 if is_clerk else -.214,
		"idle_yaw":1.814 if is_clerk else -.214,"timer":24. if is_clerk else 6.27,
		"job":"watch" if is_clerk else "work","path":[],"next":"","duration":0.,
		"heading":0.,"angle":0.,"stride":0.,"laps":0,"elapsed":0.,"light_seen":false},false)
	parent.add_child(person)
	person.setup(key)
	through=bool(who.path.size()) and absf(who.pos.x-hall.door_x)<1.02 and absf(who.pos.z-hall.door_z)<.51
	_place(Vector3.ZERO,.0,true)
	if who.job=="paper" and is_clerk:wait_for_strip(true)

func wait_for_strip(resume:=false)->void:
	if pickup or not is_clerk:return
	if not resume:
		who.job="paper"
		who.path=[]
		who.timer=-1.
		who.pos=Pickup.START
		who.yaw=Pickup.YAW
		who.idle_yaw=Pickup.YAW
	pickup=Pickup.new()
	person.get_parent().add_child(pickup)
	pickup.join_clerk(person)
	pickup.catch_edge(who.timer,who.elapsed,course.run.d.player+Vector3.UP*1.57)
	_reply()

func _by_door(dt:float,p:Vector3)->bool:
	if not pickup:return false
	if course.run.d.chapter.ribbon and who.timer<.0:who.timer=.0
	elif who.timer>=.0:who.timer+=dt
	var left:bool=who.timer<.0 and (who.elapsed>=28. or p.distance_squared_to(who.pos)>58.)
	if not left and who.timer<Pickup.LAST:
		pickup.catch_edge(who.timer,who.elapsed,p+Vector3.UP*1.57)
		_reply()
		return true
	pickup.restore_body()
	pickup=null
	_order([Vector3(3.21,0.,8.186),Vector3(9.137,.0,7.823),CART],"watch",6.,1.814)
	return false

func _order(points:Array,job:String,seconds:float,heading:float) -> void:
	who.next=job
	who.duration=seconds
	who.heading=heading
	who.path=points.duplicate()
	who.job="carry" if is_clerk and ("verify"==job or state.patrol!=0.) else "walk"
	if who.path.is_empty():_arrive()

func _arrive() -> void:
	who.job=who.next
	who.timer=who.duration
	who.idle_yaw=who.heading
	if who.job=="verify":state.patrol=3.
	if who.job=="log" and state.patrol>3.:state.patrol=0.

func _return_to_desk() -> void:
	var path:=[OUT,IN,CORNER,TURN,DESK]
	if who.pos.z>4.:path.push_front(Vector3(11.008,0.,6.421))
	_order(path,"log",14.1,PI*.5)

func _outside() -> bool:
	return who.pos.x<12.5

func _patrol() -> void:
	state.patrol=2.
	if _outside():
		_order([OUT,SIDE,POST],"verify",4.422,-1.143)
	else:
		_order([TURN,CORNER,IN,OUT,SIDE,POST],"verify",4.422,-1.143)

func _schedule_clerk(p:Vector3) -> void:
	if not state.greeted and ((p.z>7.72 and p.x>4.67 and p.x<10.36 and p.z<12.61) or p.distance_to(CART)<3.78):
		state.greeted=true
		if _outside() and who.pos.z>4. and state.patrol<1.:
			course.run.sound.emit("station")
			_order([],"invite",5.5,2.017)
	if not who.path.is_empty():return
	if is_equal_approx(state.patrol,1.):
		_patrol()
		return
	if who.job=="verify" and who.timer<=0.:
		state.patrol=4.
		_return_to_desk()
		return
	if who.job in ["log","orders","check"] and course.run.d.clock>=Course.MOMENT-.103 and course.run.d.clock<Course.MOMENT:
		_order([RADIO],"radio",maxf(4.5,(Course.MOMENT-course.run.d.clock)/.0185+4.),PI*.5)
		return
	if who.timer>0.:return
	match who.job:
		"watch":_order([],"boxes",5.4,-1.701)
		"invite":_order([],"boxes",7.94,-1.694)
		"boxes":_return_to_desk()
		"radio","orders","check":_order([DESK],"log",15.6,PI*.5)
		"log":
			who.laps+=1
			if state.grid and not who.light_seen:
				who.light_seen=true
				_order([TURN,CORNER,Vector3(13.893,.05,-2.899),Vector3(14.707,.05,-3.65)],"panel",3.76,-.029)
			elif who.laps%3==0:_order([ORDERS],"orders",6.4,.09)
			else:_order([RADIO],"check",3.71,PI*.5)
		"panel":_order([Vector3(13.86,.05,-2.91),CORNER,TURN,DESK],"log",12.3,PI*.5)

func _schedule_mechanic(p:Vector3) -> void:
	# Посетитель входит сбоку и смотрит на реле между двумя станками.
	# Тимур остаётся у ближнего станка, не пересекая линию взгляда.
	# Пространство отсчитывается в локальных осях развёрнутой мастерской.
	var visitor:=p.x>13.27 and p.x<20.35 and p.z> -13.69 and p.z< -8.16 and p.y<2.7
	if visitor:
		var right:bool=who.pos.x>Course.Plan.BENCH.x
		var dest:=WHEEL if right else MECH
		var task:="grind" if right and course.fixed() else ("check" if right else "work")
		var facing:=-.32 if right else -.143
		if not who.path.is_empty():
			if who.path.size()!=1 or who.path[0]!=dest:
				_order([dest],task,4.7,facing)
		elif who.pos.distance_to(dest)>.025:
			_order([dest],task,4.7,facing)
		elif who.timer<=0.:
			_order([],"check" if who.job==task else task,3.8 if who.job==task else 6.5,facing)
		return
	if not who.path.is_empty() or who.timer>0.:return
	if who.job=="work":
		who.laps+=1
		if course.fixed() and who.laps%3!=0:_order([WHEEL],"grind",6.5,-.32)
		elif who.laps%2==0:_order([Vector3(16.93,.049,-11.325),Vector3(18.694,.049,-11.234)],"tools",3.67,-PI*.5)
		else:_order([],"check",2.5,-.06)
	else:
		var list:=[MECH]
		if who.job=="tools":list.push_front(Vector3(17.88,.049,-11.517))
		_order(list,"work",8.7 if course.fixed() else 11.8,-.143)

func _follow(dt:float,p:Vector3) -> float:
	var goal:Vector3=who.path[0]
	var dir:Vector3=goal-who.pos
	var diff:=dir.length()
	var a:=atan2(-dir.x,-dir.z)
	who.yaw=rotate_toward(who.yaw,a,dt*4.98)
	var speed:=1.284 if is_clerk else 1.118
	if absf(angle_difference(who.yaw,a))>.831:return 0.
	var move:=minf(speed*dt,diff)
	var dest:Vector3=who.pos+dir.normalized()*move
	# Сотрудник ждёт открытия полотна, не проходит сквозь него.
	if is_clerk and absf(dest.z-hall.door_z)<1.12 and absf(dest.x-hall.door_x)<.56 and hall.slide<.963:return 0.
	# Уступить разговорившемуся игроку. Модель не имеет твёрдой
	# коллизии и не может запереть игрока между стойкой и дверью.
	var d:=Vector2(dest.x-p.x,dest.z-p.z)
	var old:=Vector2(who.pos.x-p.x,who.pos.z-p.z)
	paused_for_player=d.length_squared()<.4225 and d.length_squared()<old.length_squared() and p.y<1.82
	if paused_for_player:return 0.
	who.stride=fposmod(who.stride+move*TAU/1.285,TAU)
	who.pos=dest
	if diff-move<.014:
		who.pos=goal
		who.path.pop_front()
		if who.path.is_empty():_arrive()
	return 1.

func _place(p:Vector3,dt:float,initial:bool=false,speed:float=0.) -> void:
	var visible_range:bool=p.distance_squared_to(who.pos)<44.*44.
	person.visible=visible_range
	person.position=who.pos
	person.rotation.y=who.yaw
	if visible_range:
		var facing:=false
		if who.job not in ["verify","radio","walk","carry"]:
			facing=see(p)
		person.pose(dt,who.elapsed,who.job,who.stride,speed,(p if is_clerk else Course.Plan.SHOP*p)+Vector3.UP*1.6,facing,initial or not last_visible)
		if is_clerk:_reply()
	last_visible=visible_range

# Голос может запоздать, пока звучит предыдущее сообщение. Для
# обеих реакций берём те же часы, что у реплики и субтитров, в том
# числе когда громкость убрана или Вера уже отошла от вагона.
func _reply()->void:
	var chapter:Dictionary=course.run.d.get("chapter",{})
	var queue:Array=chapter.get("radio",[])
	if queue.is_empty() or queue[0] not in ["safe","catch"]:return
	var t:float=chapter.get("cursor",.0)
	var row:=Channel.sentence(Channel.LINES[queue[0]],t)
	if row.size()>=5:person.portrait.say(Pickup.aperture(row[4],t-row[0]))

func see(p:Vector3) -> bool:
	if who.pos.distance_squared_to(p)>3.14*3.14:return false
	if is_clerk and hall.inside(p)!=hall.inside(who.pos):return false
	if not is_clerk and p.x<14.2:return false
	return true

func face(p:Vector3) -> void:
	if pickup:
		pickup.focus(who.elapsed,p+Vector3.UP*1.61,.0)
		_reply()
		return
	var d:Vector3=(p if is_clerk else Course.Plan.local(p))-who.pos
	person.rotation.y=atan2(-d.x,-d.z)
	person.pose(0.,who.elapsed,"talk",who.stride,0.,p+Vector3.UP*1.62,true,true)
	if is_clerk:_reply()

func tick(dt:float,p:Vector3) -> void:
	var speed:=0.
	who.elapsed+=dt
	if pickup and _by_door(dt,p):return
	if who.path.is_empty():who.timer=maxf(0.,who.timer-dt)
	if is_clerk:_schedule_clerk(p)
	else:_schedule_mechanic(p)
	var at_door:bool=absf(who.pos.z-hall.door_z)<.656 and absf(who.pos.x-hall.door_x)<1.259
	through=is_clerk and not who.path.is_empty() and at_door
	if not who.path.is_empty():speed=_follow(dt,p)
	else:
		var to:Vector3=p-who.pos
		var alt:bool=see(p) and who.job not in ["radio","verify"]
		var angle:float=atan2(-to.x,-to.z) if alt else who.idle_yaw
		who.yaw=rotate_toward(who.yaw,angle,dt*3.55)
	_place(p,dt,false,speed)
