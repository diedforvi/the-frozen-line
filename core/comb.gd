extends RefCounted
## Механическая гребёнка на мосту, в тоннеле и на озере. Зубья входят
## в зацепление по мере движения, в том числе задним ходом. В покое
## плунжеры не двигаются. Пропущенный зуб не выдаёт лёд за свой участок.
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

static func limit(v:Dictionary)->float:
	return 14.2 if v.kind==4 else 21.6

func reset()->void:
	section=-1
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
	var band:=-1 if v.kind<4 or fleet.pilot.active() or fleet.run.d.cleared==C.COUNT else approach(neck,direction)
	var spent:=command and (guard or held) and band<0
	if band!=section:
		reset()
		section=band
	pulse=maxf(.0,pulse-dt)
	feedback=maxf(.0,feedback-dt)
	guard=spent
	held=band>=0 and command
	steam=held and Input.is_action_pressed("sprint") and fleet.run.enabled("heat_reserve") and fleet.logic.heat.stored(v)>=COST
	engaged=held and absf(fleet.speed)<=limit(v)+1.2 and absf(absf(v.pos.x)-position(band,neck))<=width()

func width()->float:
	return LANES[section][2]+(.75 if steam else .0)

func report(v:Dictionary,heading:int)->Dictionary:
	if section<0:return {}
	var x:float=absf(v.pos.x)
	var path:=position(section,v.pos.z-heading*HEAD)
	var delta:float=signf(v.pos.x)*heading
	var next:=position(section,v.pos.z-heading*HEAD-direction*16.)
	return {"track":path,"x":x,"delta":delta,"aim":(path-x)*delta,
		"width":width(),"lead":next,"held":held,"linked":engaged,"steam":steam,
		"pulse":pulse,"feedback":feedback,"limit":limit(v),"last":LANES[section][1 if direction>0 else 0]}

func advance(fleet,v:Dictionary,old:Vector3)->void:
	if not held or absf(fleet.speed)>limit(v)+1.2 or absf(v.pos.z-old.z)<.00001:return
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
	if fleet.run.clear_fraction(k)>=1.:return
	if offset>width():
		feedback=.63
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
	feedback=.0
	work+=amount
	fleet.run.d.comb_kg+=amount
	# Лёд вылетает из бокового сопла перед кабиной. Центр выемки
	# остаётся на оси вагона. Цвет и масса приходят от реального реза.
	var outlet:=Vector3(signf(v.pos.x)*(3.53+.25*C.thickness(k)),2.03,z)
	var car:Dictionary=fleet.vehicles[v.kind]
	car.model.cut_at(car.node.to_local(outlet),amount)
	fleet.game.audio.play("steam",1.+q*.07,-18.)

