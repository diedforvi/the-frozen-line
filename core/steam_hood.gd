extends RefCounted
## Местный паровой кожух. Под продольной магистралью четыре пары
## сопел на вагон. Срабатывает только та пара, под которой в этот такт
## прошёл приёмник. Масса и выплаты всегда приходят из обычной выемки.
const C=preload("res://core/catalog.gd")
const Ch=preload("res://core/chapter.gd")
const HALLS=[[108,125],[151,170],[209,215],[270,280],[306,317],[373,378]]
const WITH_MOUNTAIN=HALLS+[[422,430],[455,459]]
const NOTICE:=83.
const NOSE:=10.4
const PITCH:=5.
const WIDE:=Vector3(4.46,4.65,5.50)
const NARROW:=Vector3(10.47,10.36,4.94)
const THICK:=1.80
var info:={}
var active:=false
var latched:=false
var cruise:=.0
var charge:=.0
var section:=-1
var wide_kg:=.0
var deep_kg:=.0
var total:=.0
var shots:=0
var _kg:=.0
var _hiss:=.0
var _skipped:=-1
var _flash:=.0
var _down:=false
var _deep:=false

static func halls(d:Dictionary)->Array:
	return WITH_MOUNTAIN if d.has("halts") and d.halts.has(6) and d.halts[6].get("done",false) else HALLS

static func zone(i:int,d:Dictionary={})->int:
	return _zone(i,halls(d))

static func _zone(i:int,blocks:Array)->int:
	for h in blocks.size():
		if i<blocks[h][0]:return -1
		if i<=blocks[h][1]:return h
	return -1

static func dense(i:int)->bool:
	return C.thickness(i)>=THICK

static func nozzle_z(i:int,j:int)->float:
	return -i*C.STEP+10.-(j+.5)*PITCH

static func contact(v:Dictionary)->float:
	return v.pos.z-NOSE*(1. if cos(v.rot)>=.0 else -1.)

static func _approach(head:float,dir:int,blocks:Array=HALLS)->int:
	if head> -blocks[0][0]*C.STEP+NOTICE+10. or head< -blocks[-1][1]*C.STEP-NOTICE-10.:return -1
	var room:=_zone(C.index_at(head),blocks)
	if room>=0:return room
	return _zone(C.index_at(head-dir*NOTICE),blocks)

static func locked(d:Dictionary,i:int)->bool:
	return Ch.locked(d,i)

func reset()->void:
	section=-1
	active=false
	latched=false
	_down=false
	_deep=false
	charge=.0
	_kg=.0
	_skipped=-1
	_flash=.0
	info={}

# Предупреждение даётся по геометрии оболочки, до входа в плотный
# участок. После первого прохода максимум нужен и для редких остатков.
func _profile(run,dir:int,head:float,a:int,b:int)->Dictionary:
	var ahead:=INF
	var thick:=INF
	var stop:=-1
	var current:=-1
	var count:=0
	var left:=0
	var bars:=PackedFloat32Array()
	var fraction:=.0
	var plane:=-1
	var hard:=false
	for car in range(a,b+dir,dir):
		var done:bool=run.clear_fraction(car)>=1.
		if not done:left+=1
		var distance:float=(head+C.STEP*car)*dir
		var part:=C.thickness(car)
		var behind:=distance< -7.5
		bars.append(-part if done else part)
		if distance>=-10. and current<0:
			current=car
			fraction=clampf((10.-distance)/C.STEP,.0,1.)
		if done or behind:continue
		count+=1
		var gap:=maxf(.0,distance-7.5)
		if plane<0:
			plane=car
			ahead=gap
			hard=part>=THICK
		if part>=THICK and stop<0:
			stop=car
			thick=gap
	return {"bars":bars,"count":count,"left":left,"start":a,"last":b,"car":current,
		"fraction":fraction,"next":plane,"thick":thick,"first_heavy":stop,"hard":hard,"ahead":ahead}

func controls(fleet,v:Dictionary,dt:float,command:bool,dir:int,enabled:bool)->void:
	var fresh:=command and not _down
	_down=command
	if not Input.is_action_pressed("secondary") or Input.is_action_pressed("primary"):latched=false
	_flash=maxf(.0,_flash-dt)
	_hiss=maxf(.0,_hiss-dt)
	var z:=contact(v)
	var blocks:=halls(fleet.run.d)
	var index:=_approach(z,dir,blocks) if enabled else -1
	# Белая риска уже прошла последнюю пару сопел, когда водитель видит
	# остаток. Даём развернуть подачу тем же рычагом в пределах табло.
	if enabled and index<0 and active and _skipped>=0 and section>=0 and section<blocks.size():
		var low_z:float=-C.STEP*blocks[section][1]-10.
		var high_z:float=-C.STEP*blocks[section][0]+10.
		if z>=low_z-NOTICE and z<=high_z+NOTICE:index=section
	if index!=section:
		section=index
		active=false
		charge=.0
		_kg=.0
		_skipped=-1
		_flash=.0
	if section<0:
		active=false
		info={}
		return
	var a:int=blocks[section][0 if dir>0 else 1]
	var b:int=blocks[section][1 if dir>0 else 0]
	var data:=_profile(fleet.run,dir,z,a,b)
	if _skipped>=0 and fleet.run.clear_fraction(_skipped)>=1.:_skipped=-1
	if data.left==0 and not active:
		info={}
		return
	var player=fleet.game.player
	var probe:Dictionary=player.probe
	# Луч камеры длиннее рабочего вылета головки. Лёд в двадцати
	# метрах впереди не должен мешать подаче пара. Режим крыши над
	# текущим вагоном оставляем при точном прицеливании резцом.
	var aiming:bool=not probe.is_empty() and is_instance_valid(probe.get("collider")) \
		and probe.collider.get_meta("ice_id",-1)==C.index_at(v.pos.z) and probe.position.distance_to(v.pos)<14.
	var facing:bool=absf(player.camera.global_basis.z.z)>.64 and not aiming
	var blocked:bool=data.next>=0 and locked(fleet.run.d,data.next)
	var max_speed:float=C.VEHICLES[v.kind][3]*fleet.run.value("speed")
	var fast:=minf(32. if v.kind==5 else 18.5,max_speed)
	var low:=minf(13.5 if v.kind==5 else 9.2,fast)
	var brake:=maxf(1.,fleet.run.amount("pilot_brake"))
	var speed:float=absf(fleet.speed)
	var ready:bool=data.next>=0 and facing and not blocked
	if not command:active=false
	elif active and (blocked or (data.next<0 and _skipped<0)):
		active=false
	elif fresh and not latched and data.next>=0 and facing:
		latched=true
		active=ready
		if active:fleet.game.audio.cue("switch")
	_deep=active and Input.is_action_pressed("sprint")
	cruise=low if _deep else fast
	# Открывая вторую половину форсунок, водитель сбрасывает ход.
	# При высокой скорости пар успевает обработать лишь часть сечения.
	var weight:=1.-smoothstep(low+1.,fast,speed) if _deep else .0
	charge=move_toward(charge,weight,dt*4.5)
	var stopping:=maxf(.0,(speed*speed-low*low)/(2.*brake))
	var warn:=maxf(14.,stopping+speed*.63+3.)
	# На коротком прогале нет смысла сначала разгоняться и тут же
	# тормозить. Пока рычаг нажат, показываем следующий длинный прогал.
	if _deep:warn=maxf(warn,35.)
	var ask:bool=data.first_heavy>=0 and data.thick<=warn
	if data.next<0 and _skipped<0:
		info={}
		return
	data.merge({"ready":ready,"locked":blocked,"facing":facing,"engaged":active,
		"ask":ask,"slow":_deep,"pressure":charge,"limit":cruise,"kg":_kg,"blink":_flash,
		"skipped":_skipped,"full":fleet.run.intake_space(v)<.001,
		"entry":maxf(.0,(z+C.STEP*a)*dir-10.),"dir":dir})
	info=data

func advance(fleet,v:Dictionary,old:Vector3)->void:
	if not active or is_zero_approx(v.pos.z-old.z):return
	var z:=contact(v)
	var before:float=z+old.z-v.pos.z
	var center:=(before+z)*.5
	var i:=C.index_at(center)
	if zone(i,fleet.run.d)!=section or fleet.run.clear_fraction(i)>=1. or locked(fleet.run.d,i):return
	var j:=clampi(floori((10.-C.STEP*i-center)/PITCH),0,3)
	var here:=nozzle_z(i,j)
	if minf(before,z)>here or maxf(before,z)<=here:return
	var depth:=charge
	var shape:=WIDE.lerp(NARROW,depth)
	var hit:=Vector3(.0,lerpf(2.85,3.55,depth),here)
	# Используем тот же загрузчик машины, что и у обычной головки.
	# Для этого скола поворачивается сопло кожуха, собственный ротор убран.
	var kg:float=fleet.extract(v,i,hit,shape,1.,true,false)
	if kg>.0:
		_kg+=kg
		total+=kg
		shots+=1
		if depth>.46:deep_kg+=kg
		else:wide_kg+=kg
		if _hiss<=.0:
			_hiss=.25 if depth>.3 else .29
			fleet.game.audio.play("steam",lerpf(1.34,.83,depth),lerpf(-17.,-13.,depth))
		if DisplayServer.get_name()!="headless":fleet.route.winch.steam_hit(here,depth,v.pos.x)
	if (j==3 if z<before else j==0) and fleet.run.clear_fraction(i)<1.:
		_flash=1.2
		if _skipped<0:_skipped=i
