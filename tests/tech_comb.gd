extends "res://tests/tech_ride.gd"
## Контроль гребёнки. Решения по бортовому прибору с запаздыванием
## 200–267 мс. Управление только назначенными действиями.
var route:int
var direction:=1
var next_turn:=0
var steer:=""
var linked:=0
var missed:=0
var pulses:=0
var warned:=false
var shown:=false
var changed:=0
var caution:=0
var track:={}
var approach_ticks:=0
var passed:=.0
var approach_speed:=.0

func _steer(command:String)->void:
	if steer==command:return
	if steer!="":_key(steer,false)
	steer=command
	if steer!="":_key(steer,true)

func _regulate(data:Dictionary,tick:int)->void:
	next_turn-=1
	if next_turn>0:return
	next_turn=12+((tick+7)%5)
	var action:=""
	var diff:=.0
	if not data.is_empty():
		# На приборе светлый кончик на отметке через 16 м.
		diff=data.aim+(data.lead-data.track)*data.delta*.21
	if absf(diff)>.35:action="east" if diff>.0 else "west"
	if "straight" in flags:action=""
	_steer(action)

func _glance(meter:Dictionary)->void:
	if not "look" in flags:return
	var p=game.player
	var e:=InputEventMouseMotion.new()
	var yaw:=.35 if not meter.is_empty() and meter.held else .0
	e.relative=Vector2(p.yaw-yaw,p.pitch-.014).limit_length(.024)/(game.prefs.opts.sensitivity*.011)
	game._input(e)

func _run()->void:
	route=Combs.zone(first)
	direction=-1 if "backward" in flags else 1
	if not _ok(route>=0 and Combs.LANES[route][0]==first and Combs.LANES[route][1]==last,"вся длина рейки"):return
	var departure:float=-C.STEP*first+10.
	var far:float=-C.STEP*last-10.
	var finish:float=far-Combs.HEAD if direction==1 else departure+12.
	if direction<0:await _move(far-17.,1.,true)
	elif origin<first and "rolling" not in flags:await _move(departure+65.,1.,true)
	if faults:return
	_record("01_approach",true)
	var drive:="north" if direction>0 else "south"
	var parked:=false
	var reloaded:=false
	var next_seen:=-1
	var before:float=run.d.comb_kg
	var began:=frames
	for tick in 6100:
		if faults:return
		var reading:Dictionary=fleet.reading()
		var meter:Dictionary=reading.comb
		if meter.get("first",first)!=(first if direction==1 else last):meter={}
		var sign_info:Dictionary=fleet.comb.sign_ahead()
		if sign_info.get("first",first)!=first:sign_info={}
		if not sign_info.is_empty():
			if not warned:approach_speed=fleet.speed
			approach_ticks+=1
			if not warned:_record("02_forecast",true)
			warned=true
			var slow:float=sign_info.brake+absf(fleet.speed)*.63+5.
			if sign_info.distance<slow:caution+=1
		var z:float=v.pos.z-Combs.HEAD
		var off:float=(v.pos.z-finish)*direction-fleet.speed*fleet.speed/(2.*run.amount("pilot_brake"))
		if off<.3:parked=true
		_key(drive,not parked)
		if parked and absf(fleet.speed)<.001:break
		if not meter.is_empty() and not shown:
			shown=true
			_record("03_engage",true)
		if Input.is_action_pressed("secondary") and (z-(far if direction==1 else departure))*direction<.0:
			_key("secondary",false)
			_key("jump",false)
		elif not meter.is_empty() and (z-(far if direction==1 else departure))*direction>=.0:
			_key("jump",true)
			_key("secondary",true)
		elif not sign_info.is_empty() and approach_ticks>=21 and sign_info.ready and "late" not in flags:
			_key("jump",true)
			_key("secondary",true)
		_regulate(meter,tick)
		_glance(meter)
		if not meter.is_empty():
			if meter.held and meter.ahead>Combs.SAFE_GAP:
				passed=maxf(passed,meter.ahead)
				_ok(run.d.mined==at_start.mined,"раннее включение до рейки не скалывает лёд")
			if meter.linked:linked+=1
			if meter.turn!=.0 and meter.metres<=32:
				if changed==0:_record("04_turn",true)
				changed+=1
			if meter.feedback>.0:
				if missed==0:_record("05_skip",true)
				missed+=1
			if meter.car>=0 and meter.marks>0:
				track[meter.car]=int(track.get(meter.car,0))|int(meter.marks)
				if next_seen!=meter.car:
					next_seen=meter.car
					if next_seen in [first,first+2,last-2]:_record("06_n%03d"%(next_seen+1),true)
		if "mid" in flags and not reloaded and (first+2)*C.STEP+v.pos.z<.1 and direction==1:
			reloaded=true
			_steer("")
			await _reload("рейка на ходу")
			_record("07_resume",true)
			next_turn=0
			continue
		var mass:float=run.d.comb_kg
		await _step()
		if run.d.comb_kg>mass:pulses+=1
	_release()
	_record("08_stop",true)
	_ok(shown and linked>0,"прибор, попадание в полосу")
	_ok(pulses>0 and run.d.comb_kg>before,"полезное зацепление")
	_ok(run.d.rail_kg==at_start.rail_kg,"рама не участвовала")
	_ok(absf(v.pos.z-finish)<1.6,"место остановки")
	if "rolling" in flags:
		_ok(approach_speed>43.4 and warned,"предупреждение на полном ходу")
		if "late" not in flags:_ok(passed>60. and run.d.cleared==origin+last-first+1,"раннее удержание и полный участок")
		else:_ok(passed<=.0 and missed>0,"отмечен пропуск при включении на скорости")
	if "partial" not in flags:_ok(missed==0 or run.d.cleared==origin+last-first+1,"нет пропущенных вагонов")
	if "straight" in flags and "partial" in flags:_ok(missed>0 and run.d.cleared<origin+last-first+1,"без руления остался реальный лёд")
	if "mid" in flags:_ok(reloaded,"восстановлена рейка")
	outcome={"pulses":pulses,"linked_s":linked/60.,"missed_s":missed/60.,"turn_warn_s":changed/60.,"observed":track,
		"forecast":warned,"prearmed":passed,"approach_ms":approach_speed,"brake_s":caution/60.,"during":(frames-began)/60.}
	print("Рейка · ",outcome)
