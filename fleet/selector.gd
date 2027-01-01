extends RefCounted
## Наблюдение с рабочего места. Самостоятельно не двигает машину
## и не запускает отбойник. Только удержание на реальном рычаге
## передаёт усилие из кабины и занимает путевую магистраль.
const C=preload("res://core/catalog.gd")
const Rail=preload("res://core/rail_frame.gd")
const Pusher=preload("res://fleet/pusher.gd")
const NOTICE:=83.
const TRAVEL:=.63
const PRESS:=.36
var info:={}
var _caught:=0
var _button:=false
var _time:=.0
var _latch:=false
var _ready:=false

func reset()->void:
	info={}
	_caught=0
	_button=false
	_latch=false
	_ready=false
	_time=.0

static func _ray_gap(eye:Vector3,aim:Vector3,p:Vector3)->float:
	var to:=p-eye
	return aim.cross(to).length() if aim.dot(to)>.0 else INF

# Проверка с места шарнира. Даже если водитель видит рычаг сверху,
# под штангой может оставаться выступ или стоять другой приёмник.
static func reachable(car,lever:Vector3,id:int,dir:int)->bool:
	var start:=Pusher.joint(car.model)
	var cast:=PhysicsRayQueryParameters3D.create(start,lever+Vector3.LEFT*.135,11)
	cast.hit_from_inside=true
	var obstacle:Dictionary=car.model.get_world_3d().direct_space_state.intersect_ray(cast)
	return obstacle.is_empty() or Rail.lever_at(obstacle,id)==dir

func _observe(fleet,v:Dictionary)->Dictionary:
	var run=fleet.run
	if v.kind<4 or v.pos.x<=.0 or fleet.pilot.active() or run.d.cleared==C.COUNT:return {}
	var at:=C.index_at(v.pos.z)
	if at<100:return {}
	var base:=Rail.owner(at)
	if base<100 or not run.d.rail_frame.is_empty():return {}
	var z:float=v.pos.z+base*C.STEP
	if absf(z)>NOTICE:return {}
	var rails=fleet.route.rails
	var mode:int=rails.cab_mode()
	var plus:int=rails.needs(base,1,mode)
	var minus:int=rails.needs(base,-1,mode)
	if maxi(plus,minus)==0:return {}
	var dir:=1 if plus>0 and (minus==0 or z>=-.01) else -1
	var cam:Camera3D=fleet.game.player.camera
	var eye:=cam.global_position
	var sight:=-cam.global_basis.z
	var front:=Rail.plate(base,1)
	var back:=Rail.plate(base,-1)
	var forward:=_ray_gap(eye,sight,front)
	var reverse:=_ray_gap(eye,sight,back)
	var point:=0
	var focused:=false
	var hit:={}
	var near:=minf(eye.distance_to(front),eye.distance_to(back))<=Rail.CAB_REACH+.15
	if near:
		hit=fleet.game.player.look_ray(Rail.CAB_REACH)
		point=Rail.lever_at(hit,base)
		if point!=0:
			dir=point
			focused=true
		elif minf(forward,reverse)<.69:
			dir=1 if forward<reverse else -1
			focused=true
	var lever:=Rail.plate(base,dir)
	var remaining:int=plus if dir==1 else minus
	var end:=base+dir*Rail.reach(base,mode)
	var open:int=rails.permitted(base,dir,mode)
	var state:="approach"
	var dist:=eye.distance_to(lever)
	var brake:float=fleet.speed*fleet.speed/(2.*maxf(run.amount("pilot_brake"),1.))
	if open<=0 and remaining>0:state="live"
	elif not v.active:state="off"
	elif run.intake_space(v)<.001:state="full"
	elif remaining==0:state="empty"
	elif not near or dist>Rail.CAB_REACH+.15:
		if absf(z)<brake+6.+absf(fleet.speed)*.26:state="brake"
	elif not fleet.route.detailed.has(base):state="approach"
	elif fleet.route.fields[base].is_rebuilding():state="loading"
	elif rails.blocker(fleet.route,base,dir)!=Vector3.ZERO:state="ice" if at==base else "approach"
	elif point!=dir:
		if focused and not hit.is_empty() and hit.collider.get_meta("ice_id",-1)==base and at==base:state="ice"
		else:state="aim"
	elif absf(fleet.speed)>.26:state="stop"
	elif not reachable(fleet.vehicles[v.kind],Rail.tip(base,dir),base,dir):state="blocked"
	else:state="ready"
	return {"home":base,"last":end,"mode":mode,"direction":dir,"ahead":plus,"behind":minus,
		"count":open,"waits":remaining>open,"state":state,"point":lever,"focused":focused,"near":near,"z":z,"distance":dist,
		"brake":brake,"progress":.0,"seconds":(Rail.reach(base,mode)*C.STEP+16.)/Rail.rate({"mode":mode})}

func control(fleet,v:Dictionary,dt:float,command:bool)->bool:
	var fresh:bool=command and (not _button or fleet.request_roof)
	_button=command
	if not command and not Input.is_action_pressed("secondary"):
		_latch=false
		_caught=0
		_ready=false
	info=_observe(fleet,v)
	if fresh and not _latch and info.get("focused",false):
		_caught=info.home*info.direction
		_ready=true
		_latch=true
	if _caught==0 or not command or info.is_empty() or not info.focused or info.home*info.direction!=_caught:
		_time=.0
		_ready=false
		return _latch
	if info.state!="ready":
		_time=.0
		return _latch
	if not _ready:
		info.state="release"
		return _latch
	var rails=fleet.route.rails
	var dir:int=info.direction
	var id:int=info.home
	_time+=dt
	var distance:float=info.distance
	var travel:=TRAVEL*clampf(distance/8.,.70,1.42)
	var reach:=smoothstep(.0,travel,_time)
	var press:=smoothstep(travel,travel+PRESS,_time)
	var goal:=Rail.tip(id,dir,press)
	if not reachable(fleet.vehicles[v.kind],goal,id,dir):
		_time=.0
		_ready=false
		info.state="blocked"
		return true
	fleet.vehicles[v.kind].model.push_plate(goal,reach)
	rails.press_lever(id,dir,press)
	info.progress=clampf(_time/(travel+PRESS),.0,1.)
	info.state="push"
	if _time>=travel+PRESS:
		_time=.0
		_ready=false
		if rails.launch_from_cab(fleet.game,id,dir):info={}
		else:info.state="release"
	return true
