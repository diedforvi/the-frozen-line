extends RefCounted
## Контур «Гейзер». В кузове лежит тот же лёд, что и у остальной логистики.
## Единственное новое поле машины — heat, секунды запаса данного двигателя.
## Плавку, продажу, начисление солей и фактическую выемку выполняет игра.
const Session=preload("res://core/session.gd")
const Spool=preload("res://works/thermal.gd")
const EPS=.000001
const STEAM_REACH=12.
const STEAM_PERIOD=.32
const STEAM_COST=.40
const BURST_PERIOD=.51
const STEAM_SHAPE=Vector3(.62,.78,.85)
const BOOST_COST=[0.,0.,0.,1.30,1.08,.94]
const BOOST=1.35
const MOBILE=Session.MOBILE_SLOT
var run
# Доли текущего такта, занятые подключением к стороннему котлу.
var _used:Dictionary={}
# Короткие импульсы для изображения. Сохранению подлежит только запас.
var signals:Dictionary={}

func _init(session) -> void:
	run=session

func capacity() -> float:
	return run.amount("heat_reserve") if run.enabled("geyser") else 0.

func stored(v:Dictionary) -> float:
	if v.is_empty() or v.kind<1: return 0.
	var seconds=v.get("heat",0.)
	if typeof(seconds) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(seconds): return 0.
	return clampf(seconds,0.,capacity())

func _parked(v:Dictionary) -> bool:
	return v.kind>0 and v.kind!=run.d.riding and v.active and absf(v.get("drive",0.))<.001

func _pulse(v:Dictionary,what:String,span:float,aim:=Vector3.ZERO) -> void:
	if not signals.has(v.kind): signals[v.kind]={}
	var mark:Dictionary=signals[v.kind]
	mark[what]=span
	mark[what+"_at"]=aim
	mark[what+"_until"]=run.d.elapsed+span+.025

func _room(v:Dictionary) -> float:
	return run.intake_space(v)

func _feed(where:Vector3) -> void:
	if run.d.riding>=0 or not run.enabled("heat_pipes") or Session.weight(run.d.bag)<EPS: return
	var best:Dictionary={}
	var distance:float=run.amount("heat_pipes")
	for v in run.d.vehicles:
		if not _parked(v) or where.x*v.pos.x<0.: continue
		var gap:float=v.pos.distance_to(where)
		if gap>distance or _room(v)<EPS: continue
		best=v
		distance=gap
	if best.is_empty(): return
	var kg:=Session.move_stock(run.d.bag,best.stock,_room(best))
	if kg>EPS: _pulse(best,"feed",.57,where+Vector3.UP*.86)

## Вызов перед плавкой приёмника. multiplier — уже имеющиеся ускорения
## станции. Один мотор подключается к одному котлу, надбавка до 100%.
## Если последние кг прошли бы за обычный такт, пар не тратится.
func grid(s:Dictionary,dt:float,multiplier:float=1.) -> float:
	if dt<=0. or multiplier<=0. or not run.enabled("heat_grid") or not run.enabled("geyser"): return 1.
	if s.kind!=0 or not s.active or s.has("vehicle"): return 1.
	var kg:float=minf(Session.weight(s.stock),run.value("tank")-s.water)
	var need:float=minf(dt,kg/(run.value("melt")*multiplier)-dt)
	if need<EPS: return 1.
	var best:Dictionary={}
	var distance:float=run.amount("heat_grid")
	for v in run.d.vehicles:
		if not _parked(v) or v.pos.x*s.pos.x<0. or _used.has(v.kind) or stored(v)<EPS: continue
		var gap:float=v.pos.distance_to(s.pos)
		if gap>distance: continue
		distance=gap
		best=v
	if best.is_empty(): return 1.
	var spent:=minf(need,stored(best))
	best.heat=maxf(0.,stored(best)-spent)
	_used[best.kind]=spent
	# Точка съёма на металлической раме обращена к припаркованному мотору.
	var towards:Vector3=(best.pos-s.pos).rotated(Vector3.UP,-s.rot)
	var axis:=Vector3(0.,0.,signf(towards.z))
	var socket:=Vector3(-.69,.258,.907*axis.z)
	if absf(towards.x)>absf(towards.z):
		axis=Vector3(signf(towards.x),0.,0.)
		socket=Vector3(1.174*axis.x,.252,.24)
	_pulse(best,"grid",dt+.17,s.pos+socket.rotated(Vector3.UP,s.rot))
	signals[best.kind].outlet=axis.rotated(Vector3.UP,s.rot)
	return 1.+spent/dt

func _engine(v:Dictionary,dt:float,geysers:bool) -> void:
	# У двух тяжёлых машин есть собственная печь даже до «Гейзера».
	var factor:=1. if v.kind>=4 else 0.
	if geysers and v.kind>0 and v.active:
		var duty:Dictionary=run.d.get("shift",{})
		var driving:bool=v.kind==run.d.riding or (duty.get("kind",-1)==v.kind and absf(duty.get("speed",.0))>.01)
		var drive:float=clampf(v.get("drive",0.),0.,1.) if driving else 0.
		var limit:=capacity()
		if drive>EPS:
			factor+=drive*run.amount("heat_drive")
			if limit>0.: v.heat=minf(limit,stored(v)+drive*dt)
		elif limit>0. and run.enabled("heat_idle") and stored(v)>EPS:
			var kg:float=minf(Session.weight(v.stock),run.value("tank")-v.water)
			# Встроенная печь выполняет свою часть бесплатно. Остаток
			# секунды после сетевого отбора можно пустить на свой кузов.
			var extra:float=minf(dt-_used.get(v.kind,0.),kg/(.75*run.value("melt"))-factor*dt)
			var spent:=minf(stored(v),extra)
			if spent>EPS:
				v.heat=maxf(0.,stored(v)-spent)
				factor+=spent/dt
				_pulse(v,"idle",dt+.12)
	if factor>0.: run.melt(v,dt,factor)

## Ровно один раз после прохода стационарных печей в такте логистики.
func tick(where:Vector3,dt:float) -> void:
	if dt<=0.: return
	var geysers:bool=run.enabled("geyser")
	if geysers: _feed(where)
	for v in run.d.vehicles: _engine(v,dt,geysers)
	_used.clear()

func boost(v:Dictionary,sprint:bool) -> float:
	if not sprint or not run.enabled("heat_boost") or not run.enabled("geyser"): return 1.
	if v.kind<3 or v.kind>=BOOST_COST.size() or (v.kind!=run.d.riding and v.kind!=run.d.get("shift",{}).get("kind",-1)) or not v.active: return 1.
	return BOOST if stored(v)+EPS>=BOOST_COST[v.kind] else 1.

## Вызывать только после положительной выемки усиленным орудием.
func burst(v:Dictionary,aim:Vector3) -> void:
	if boost(v,true)<=1.: return
	v.heat=maxf(0.,stored(v)-BOOST_COST[v.kind])
	_pulse(v,"burst",BURST_PERIOD,aim)

func _blocked(fleet,notify:bool,message:String) -> bool:
	fleet.cooldown=.14
	if notify: run.notify(message,"warn")
	return true

## Только снегоходы. Лёд в прицеле проверяем свежим лучом в физическом
## кадре, чтобы при повороте камеры не добыть случайный соседний вагон.
func nozzle(fleet,v:Dictionary,notify:bool=false) -> bool:
	if v.kind not in [1,2] or run.d.riding!=v.kind or not v.active: return false
	if not run.enabled("geyser") or run.tier("heat_nozzle")==0: return false
	if fleet.cooldown>0.: return true
	if not run.enabled("heat_nozzle"):return _blocked(fleet,notify,"Сопло пара отключено")
	if stored(v)+EPS<STEAM_COST: return _blocked(fleet,notify,"Нужен пар · разгонитесь для зарядки")
	if run.intake_space(v)<.001: return _blocked(fleet,notify,"Кузов полон · разгрузите лёд")
	var player=fleet.game.player
	var hit:Dictionary=player.look_ray(STEAM_REACH)
	if hit.is_empty() or not is_instance_valid(hit.collider) or not hit.collider.has_meta("ice_id"):
		return _blocked(fleet,notify,"Наведите сопло на лёд в пределах 12 м")
	var i:int=hit.collider.get_meta("ice_id")
	var aim:Vector3=hit.position
	var amount:float=fleet.route.mine(i,aim,STEAM_SHAPE,run.intake_space(v),"machine",hit.normal)
	if amount<=0.: return _blocked(fleet,false,"")
	var kind:int=run.ice_kind(i)
	v.stock[kind]+=amount
	v.heat=maxf(0.,stored(v)-STEAM_COST)
	fleet.cooldown=STEAM_PERIOD
	fleet.target=aim
	_pulse(v,"jet",STEAM_PERIOD,aim)
	player.hit_time=.77
	player.hit_amount=amount
	player.hit_kind=kind
	fleet.game.audio.hit(7,amount,kind,false)
	return true

func hint(id:int,primary:String,sprint:String,show_meter:bool=true) -> String:
	if id<=0 or not run.enabled("geyser"):return ""
	var text:=""
	if id<=2 and run.enabled("heat_nozzle"): text+="     "+primary+"  Пар"
	elif id>=3 and run.enabled("heat_boost"): text+="     "+sprint+"  Разгон"
	if show_meter and capacity()>0.:
		text+=("     Тепло %.1f с"%stored(run.vehicle(id))).replace(".",",")
	return text

func sync(car:Dictionary,v:Dictionary,here:bool,dt:float) -> void:
	if v.kind==0 or not run.enabled("geyser"): return
	if not car.has("thermal") or not is_instance_valid(car.thermal):
		car.thermal=Spool.new()
		car.node.add_child(car.thermal)
		car.thermal.setup(v.kind)
	var signal_state:Dictionary=signals.get(v.kind,{})
	# Если игрок уехал, за пределами дальности отрисовки эффекты тоже стареют.
	for key in ["feed","grid","idle","burst","jet"]:
		if signal_state.get(key,0.)>0. and run.d.elapsed>signal_state[key+"_until"]:
			signal_state[key]=0.
	var ratio:=stored(v)/maxf(.001,capacity())
	car.thermal.sync(run,v,here,dt,ratio,signal_state)
	if dt>0.:
		for key in ["feed","grid","idle","burst","jet"]:
			if signal_state.has(key):
				signal_state[key]=maxf(0.,signal_state[key]-dt)

## Малая ветвь на боковые сопла направляющей. Вызывается после
## результативного зацепления, при наличии пара на один зуб.
func bleed(v:Dictionary,seconds:float,aim:Vector3)->void:
	v.heat=maxf(.0,stored(v)-seconds)
	_pulse(v,"burst",BURST_PERIOD,aim)

