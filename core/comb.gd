extends RefCounted
## Механическая гребёнка на мосту, в тоннеле и на озере. Зубья входят
## в зацепление по мере движения, в том числе задним ходом. В покое
## плунжеры не двигаются. Пропущенный зуб не выдаёт лёд за свой участок.
const Selector=preload("res://fleet/selector.gd")
const Hood=preload("res://core/steam_hood.gd")
const Ch=preload("res://core/chapter.gd")
const C=preload("res://core/catalog.gd")
# Индекс первой секции, последней и ширина контакта с рейкой.
# Положения колеи заданы в метрах от оси пути через несколько вагонов.
const LANES=[
	[175,184,.74,[7.95,7.95,9.12]],
	[191,201,.70,[9.06,7.92,9.12]],
	[320,331,.68,[7.94,9.11,7.94,9.11]],
	[335,345,.65,[9.12,7.92,9.12]],
	[381,394,.63,[7.91,9.14,9.14,7.91]],
	[433,452,.59,[9.12,7.92,9.12,7.92,7.92,9.12]],
	[487,496,.59,[7.95,9.12,7.95,9.12]]
]
const CUT:=Vector3(10.65,10.48,4.52)
const TEETH:=5
const PITCH:=C.STEP/TEETH
const COST:=.24
const SAFE_GAP:=22.8
const NOTICE:=83.
const HEAD:=6.45
var section:=-1
var held:=false
var engaged:=false
var pulse:=.0
var work:=.0
var steam:=false
var direction:=1
var guard:=false
var feedback:=.0
var selector:=Selector.new()
var hood:=Hood.new()
var _shadow:={}
var _chord:=false
var _line_kg:=.0
var _index:=-1
var _marks:=0
var _missed:=0
var _missed_cars:Array[int]=[]
var _too_fast:=false
var _forecast:={}
var _forecast_car:=-1
var _forecast_done:=-1
var _forecast_dir:=0

static func zone(i:int)->int:
	if i<175:return -1
	for k in LANES.size():
		if i<LANES[k][0]:return -1
		if i<=LANES[k][1]:return k
	return -1

static func approach(z:float,dir:int)->int:
	var index:=zone(C.index_at(z))
	if index>=0:return index
	if z> -3400.:return -1
	return zone(C.index_at(z-dir*SAFE_GAP))

static func position(k:int,z:float)->float:
	var line:Array=LANES[k]
	var loc:Array=line[3]
	var start:float=line[0]*C.STEP-10.
	var length_m:float=(line[1]-line[0]+1)*C.STEP
	var dist:float=clampf(-z-start,.0,length_m-.001)
	var period:=length_m/loc.size()
	var n:=floori(dist/period)
	var x:float=loc[n]
	var next:float=loc[mini(n+1,loc.size()-1)]
	# Стрелка начинает уходить вбок за 30 метров до нового положения.
	return lerpf(x,next,smoothstep(maxf(.0,period-30.),period,dist-period*n))

static func tooth(i:int,q:int)->float:
	return -i*C.STEP+10.-(q+.5)*PITCH

func limit(v:Dictionary)->float:
	if hood.active:return hood.cruise
	return 14.2 if v.kind==4 else 21.6

func reset()->void:
	selector.reset()
	hood.reset()
	_chord=false
	section=-1
	_shadow={}
	_forecast={}
	_forecast_car=-1
	_forecast_done=-1
	_line_kg=.0
	_index=-1
	_marks=0
	_missed=0
	_missed_cars.clear()
	_too_fast=false
	held=false
	engaged=false
	steam=false
	pulse=.0
	feedback=.0
	guard=false

func controls(fleet,v:Dictionary,dt:float,command:bool)->void:
	var dir:=1 if cos(v.rot)>=0. else -1
	var back:bool=Input.is_action_pressed("south") or fleet.speed<-.1
	direction=-dir if back else dir
	var neck:float=v.pos.z-HEAD*dir
	var manual:bool=v.kind>=4 and not fleet.pilot.active() and fleet.run.d.cleared<C.COUNT
	var band:=-1 if not manual else approach(neck,direction)
	hood.controls(fleet,v,dt,command,direction,manual and band<0 and section<0)
	if hood.latched or hood.active:
		guard=true
		held=hood.active
		engaged=held
		steam=false
		_chord=command
		_shadow={}
		return
	var sign_info:={}
	if manual and band<0 and neck< -3380. and hood.info.is_empty():
		sign_info=_warning(fleet,v,dir,neck)
		# Водитель сам выбирает раннее зацепление. Если он уже
		# держит обычную рукоять крыши, не перехватываем нажатие.
		if command and not sign_info.is_empty():
			if (held and section==sign_info.band) or (not _chord and sign_info.ready):
				band=sign_info.band
				sign_info={}
	var spent:=command and (guard or held) and band<0
	if band!=section:
		reset()
		section=band
	_chord=command
	_shadow=sign_info
	pulse=maxf(.0,pulse-dt)
	feedback=maxf(.0,feedback-dt)
	guard=spent
	if band<0 and v.kind>=4:
		if selector.control(fleet,v,dt,command):guard=true
	elif band>=0:
		_forecast_at(fleet.run,band,neck)
		while not _missed_cars.is_empty() and fleet.run.clear_fraction(_missed_cars[0])>=1.:
			_missed_cars.pop_front()
	var live:bool=band>=0 and _forecast.get("locked",false)
	if live and command:guard=true
	held=band>=0 and command and not live
	steam=held and Input.is_action_pressed("sprint") and fleet.run.enabled("heat_reserve") and fleet.logic.heat.stored(v)>=COST
	engaged=held and absf(fleet.speed)<=limit(v)+1.2 and absf(absf(v.pos.x)-position(band,neck))<=width()

func width()->float:
	return LANES[section][2]+(.75 if steam else .0)

# Прибор заранее подсказывает только незаконченные участки. Пересчёт
# нужен при смене вагона, направления либо числа законченных вагонов.
func _forecast_at(run,band:int,z:float)->Dictionary:
	var k:=C.index_at(z)
	var a:int=LANES[band][0 if direction>0 else 1]
	var b:int=LANES[band][1 if direction>0 else 0]
	var border:=Ch.limit(run.d)
	if not _forecast.is_empty() and _forecast.border==border and _forecast.band==band and _forecast_car==k and _forecast_done==run.d.cleared and _forecast_dir==direction:
		return _forecast
	_forecast_dir=direction
	_forecast_car=k
	_forecast_done=run.d.cleared
	var n:=0
	var live:=false
	var count:=0
	for i in range(a,b+direction,direction):
		if run.clear_fraction(i)>=1.:continue
		n+=1
		if (i-k)*direction>=0:
			if count==0:live=Ch.locked(run.d,i)
			count+=1
	_forecast={"border":border,"locked":live,"band":band,"start":a,"last":b,"count":count,"left":n}
	return _forecast

func _warning(fleet,v:Dictionary,dir:int,neck:float)->Dictionary:
	var next:=zone(C.index_at(neck-direction*NOTICE))
	if next<0:return {}
	var entry:float=-C.STEP*LANES[next][0 if direction>0 else 1]+direction*10.
	var distance:float=(neck-entry)*direction
	if distance<=SAFE_GAP-.1 or distance>NOTICE+.1:return {}
	var todo:=_forecast_at(fleet.run,next,neck)
	if todo.count<=0:return {}
	var player=fleet.game.player
	var probe:Dictionary=player.probe
	var aiming:bool=not probe.is_empty() and is_instance_valid(probe.get("collider")) and probe.collider.has_meta("ice_id")
	var ahead:bool=absf(player.camera.global_basis.z.z)>.845 and not aiming
	var brake:float=(fleet.speed*fleet.speed-limit(v)*limit(v))/(2.*maxf(1.,fleet.run.amount("pilot_brake")))
	return {"locked":todo.locked,"distance":distance,"brake":maxf(.0,brake),"band":next,"ready":ahead,
		"guide":position(next,entry),"delta":(position(next,entry)-absf(v.pos.x))*signf(v.pos.x)*dir,
		"first":todo.start,"last":todo.last,"count":todo.count}

func sign_ahead()->Dictionary:
	return _shadow

func report(v:Dictionary,heading:int)->Dictionary:
	if section<0:return {}
	var x:float=absf(v.pos.x)
	var path:=position(section,v.pos.z-heading*HEAD)
	var delta:float=signf(v.pos.x)*heading
	var z:float=v.pos.z-heading*HEAD
	var next:=position(section,z-direction*16.)
	var turn:=.0
	var metres:=0
	for j in range(4,58,4):
		var future:=position(section,z-direction*j)
		if absf(future-path)>.29:
			turn=(future-path)*delta
			metres=j
			break
	var entry:float=-C.STEP*LANES[section][0 if direction>0 else 1]+direction*10.
	return {"locked":_forecast.get("locked",false),"track":path,"x":x,"delta":delta,"aim":(path-x)*delta,
		"width":width(),"lead":next,"held":held,"linked":engaged,"steam":steam,
		"turn":turn,"metres":metres,"kg":_line_kg,"car":_index,"marks":_marks,"missed":_missed,
		"retake":_missed_cars.front() if not _missed_cars.is_empty() else -1,"fast":_too_fast,
		"ahead":maxf(.0,(z-entry)*direction),"count":_forecast.get("count",0),"left":_forecast.get("left",0),
		"first":LANES[section][0 if direction>0 else 1],
		"pulse":pulse,"feedback":feedback,"limit":limit(v),"last":LANES[section][1 if direction>0 else 0]}

func advance(fleet,v:Dictionary,old:Vector3)->void:
	if hood.active:
		hood.advance(fleet,v,old)
		return
	if not held or absf(v.pos.z-old.z)<.00001:return
	var lead:=HEAD if cos(v.rot)>=0. else -HEAD
	var low:float=minf(old.z,v.pos.z)-lead
	var high:float=maxf(old.z,v.pos.z)-lead
	var k:=C.index_at((low+high)*.5)
	if zone(k)!=section:return
	var q:=clampi(floori((10.-k*C.STEP-(low+high)*.5)/PITCH),0,TEETH-1)
	var z:=tooth(k,q)
	if low>z or high<=z:return
	var x:=absf(lerpf(old.x,v.pos.x,clampf((z+lead-old.z)/(v.pos.z-old.z),.0,1.)))
	var offset:=absf(x-position(section,z))
	if fleet.run.clear_fraction(k)>=1. or Ch.locked(fleet.run.d,k):return
	if k!=_index:
		_index=k
		_marks=0
		_missed=0
	if offset>width() or absf(fleet.speed)>limit(v)+1.2:
		_missed|=1<<q
		if not k in _missed_cars:_missed_cars.append(k)
		_too_fast=absf(fleet.speed)>limit(v)+1.2
		feedback=.82
		return
	if fleet.run.intake_space(v)<.001:
		fleet.run.Notes.add(fleet.run.d,"bed",float(k+1),8.)
		return
	var arm:=Vector3(.0,3.8,z)
	var amount:float=fleet.extract(v,k,arm,CUT,1.,false,false)
	if amount<=.0:return
	# Расширяющие сопла потребляют пар только за полезный скол,
	# который не удалось бы сделать штатной шириной гребёнки.
	if offset>LANES[section][2] and steam:
		fleet.logic.heat.bleed(v,COST,arm)
	fleet.target=arm
	fleet.cooldown=maxf(fleet.cooldown,.14)
	pulse=.15
	if _missed_cars.is_empty():feedback=.0
	work+=amount
	_line_kg+=amount
	_marks|=1<<q
	_missed&=~(1<<q)
	fleet.run.d.comb_kg+=amount
	# Лёд вылетает из бокового сопла перед кабиной. Центр выемки
	# остаётся на оси вагона. Цвет и масса приходят от реального реза.
	var outlet:=Vector3(signf(v.pos.x)*(3.53+.25*C.thickness(k)),2.03,z)
	var car:Dictionary=fleet.vehicles[v.kind]
	car.model.cut_at(car.node.to_local(outlet),amount)
	fleet.game.audio.play("steam",1.+q*.07,-18.)
