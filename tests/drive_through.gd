extends "res://tests/end_to_end.gd"
## Один и тот же водитель и запас воды от начала до конца. В отличие от
## пар tech_compare не возвращаемся к образцу перед каждым разгоном.
## Заряд, скорость и положение после предыдущей рейки наследуются.
const Rack=preload("res://core/comb.gd")
const Arm=preload("res://core/rail_frame.gd")
var spans:=[]
var rewards:={}
var twists:=0
var first_drive:=-1
var tools_used:=0
var brake_ticks:=0

# Флаг tactics включает дополнительные паровые участки. Без него
# работа с двумя прежними приводами и формат сведений остаются прежними.
var hood_map:Script
var hood_mass:=.0
var hood_shots:=0
var valves:=0
const Pair=preload("res://core/twin_head.gd")
var duet:=false
var double_strokes:=0
var double_amount:=.0

func _couple(first:int,last:int)->void:
	var v:Dictionary=session.vehicle(machine)
	var target:float=-C.STEP*last-5.3
	var line=scene.fleet.tandem
	var strokes:int=line.runs
	var both:int=line.pairs
	var initial:float=line.amount
	var drag:float=session.amount("pilot_brake")
	var parked:=false
	var previous:=-1
	var pulse:=0
	var gas:=true
	# Едем на средней скорости. Смотрим на шкалу в кабине с
	# интервалом в несколько кадров. Ранний контакт выгоднее позднего.
	for t in 3600:
		if failed!="":return
		_pan(player.camera.global_position+Vector3(-.64,.55,-4.6))
		var meter:Dictionary=line.info
		var speed:float=scene.fleet.speed
		if t%7==0 and not meter.is_empty() and meter.inside and not meter.working and meter.base!=previous and meter.left+meter.right<2.:
			pulse=6
			previous=meter.base
		if speed>=23.5:gas=false
		elif speed<18.:gas=true
		if v.pos.z-target-speed*speed/(2.*drag)<.31:parked=true
		_drive("north",not parked and gas)
		_drive("primary",pulse>0)
		_drive("secondary",pulse>0)
		pulse-=1
		if parked and absf(speed)<.001 and session.d.tandem.is_empty():break
		if t%60==0:_inventory()
		await _ticks()
	_neutral()
	double_strokes+=line.runs-strokes
	double_amount+=line.amount-initial
	if line.pairs-both!=(last+1-first)/2 or absf(v.pos.z-target)>1.9:
		_fail("Подача над сцепками № %03d · %d замыканий, %d пар, %.2f м"%[first+1,line.runs-strokes,line.pairs-both,v.pos.z-target])

func _hood(first:int,last:int)->void:
	var v:Dictionary=session.vehicle(machine)
	var stop:float=-C.STEP*last-6.4
	var gate:float=-C.STEP*first+21.4
	if v.pos.z<gate-2.7:await _park_over(gate,false)
	if failed!="":return
	var line=scene.fleet.comb.hood
	var initial:float=line.total
	var pulses:int=line.shots
	var begun:=false
	var parked:=false
	var adjust:=0
	var cost:float=session.amount("pilot_brake")
	for t in 3600:
		if failed!="":return
		_pan(player.camera.global_position+Vector3(-1.3 if begun else -.10,.33,-4.6))
		var meter:Dictionary=line.info
		var speed:float=scene.fleet.speed
		if not meter.is_empty() and meter.start==first:
			if meter.locked:
				_fail("Кожух до допуска у № %03d"%(first+1))
				return
			if meter.ready and not begun:
				begun=true
				_drive("jump",true)
				_drive("secondary",true)
			if begun and adjust<=0:
				if meter.ask!=Input.is_action_pressed("sprint"):valves+=1
				_drive("sprint",meter.ask)
				adjust=12+(t+7)%5
			adjust-=1
		if v.pos.z-stop-speed*speed/(2.*cost)<.3:parked=true
		_drive("north",not parked and (begun or v.pos.z>gate+10.))
		if parked and absf(speed)<.001:break
		if not begun and t>240:
			_fail("Нет кожуха № %03d · %s"%[first+1,meter])
			return
		if t%60==0:_inventory()
		await _ticks()
	_neutral()
	hood_mass+=line.total-initial
	hood_shots+=line.shots-pulses
	if line.total<=initial or absf(v.pos.z-stop)>1.9:_fail("Съезд из кожуха № %03d"%(first+1))

func _receipt(row:Dictionary)->void:
	if row.kind!="clear":return
	if rewards.has(row.car):_fail("Повторная премия № %03d"%(row.car+1))
	rewards[row.car]=row.amount

func _drive(key:String,value:bool)->void:
	if Input.is_action_pressed(key)==value:return
	if value:
		if key in ["east","west"]:twists+=1
		if key=="primary":tools_used+=1
		Input.action_press(key)
	else:Input.action_release(key)

func _neutral()->void:
	for key in ["east","west","jump","north","south","secondary","primary"]:_drive(key,false)
	if hood_map:_drive("sprint",false)

func _park_over(z:float,allow_motion:bool)->void:
	var v:Dictionary=session.vehicle(machine)
	for t in 2650:
		if not failed.is_empty():return
		var gap:float=v.pos.z-z
		var speed:float=scene.fleet.speed
		if absf(gap)<.91 and absf(speed)<.05 and (not allow_motion or session.d.rail_frame.is_empty()):
			_neutral()
			return
		var aim:float=gap-speed*absf(speed)/(2.*session.amount("pilot_brake"))
		_drive("north",aim>.48)
		_drive("south",aim<-.48)
		if allow_motion:
			_pan(player.camera.global_position+Vector3(-1.6,.37,-4.6))
			if absf(gap)<.91 and absf(speed)<.05:brake_ticks+=1
		if t%60==0:_inventory()
		await _ticks()
	_fail("Подача и остановка у рамы "+str(z))

func _control_panel(i:int)->void:
	await _park_over(-i*C.STEP+8.2,false)
	var pos:Vector3=Arm.plate(i,1)
	var old:float=session.d.rail_kg
	var delay:=0
	for tick in 520:
		if failed!="":return
		_pan(pos)
		var state:String=scene.fleet.comb.selector.info.get("state","")
		if state=="ready" and Arm.lever_at(player.probe,i)==1:break
		if delay<=0 and tick>=28 and state in ["ice","blocked"] and scene.fleet.cooldown<=.001:
			_drive("primary",true)
			delay=43
		if delay<42:_drive("primary",false)
		delay-=1
		await _ticks()
	_drive("primary",false)
	if session.d.rail_kg!=old or Arm.lever_at(player.probe,i)!=1:
		_fail("Рычаг № %03d · %s"%[i+1,scene.fleet.comb.selector.info]);return
	_drive("jump",true)
	_drive("secondary",true)
	for frame in 130:
		if not session.d.rail_frame.is_empty():break
		_pan(pos)
		await _ticks()
	_neutral()
	if session.d.rail_frame.is_empty() or session.d.rail_frame.mode!=9 or session.d.rail_frame.base!=i:
		_fail("Шток № %03d · %s"%[i+1,scene.fleet.comb.selector.info]);return
	await _park_over(-C.STEP*(i+Arm.reach(i,9)),true)
	if session.d.rail_kg<=old:_fail("Рама не взяла лёд № %03d"%(i+1))

func _rack(first:int,last:int)->void:
	var v:Dictionary=session.vehicle(machine)
	var stop:float=-C.STEP*last-10.-Rack.HEAD
	var rules:float=session.amount("pilot_brake")
	var original:float=session.d.comb_kg
	var parked:=false
	var next_turn:=0
	for t in 5900:
		if failed!="":return
		var info:Dictionary=scene.fleet.reading().comb
		var speed:float=scene.fleet.speed
		if v.pos.z-stop-speed*speed/(2.*rules)<.3:parked=true
		_drive("north",not parked)
		if parked and absf(speed)<.001:break
		if not info.is_empty() and info.first==first and v.pos.z-Rack.HEAD>=-C.STEP*last-10.:
			_drive("jump",true)
			_drive("secondary",true)
		else:
			_drive("secondary",false)
			_drive("jump",false)
		next_turn-=1
		if next_turn<=0:
			var diff:float=0. if info.is_empty() else info.aim+(info.lead-info.track)*info.delta*.21
			_drive("west",diff<-.35)
			_drive("east",diff>.35)
			next_turn=12+((t+7)%5)
		if t%60==0:_inventory()
		await _ticks()
	_neutral()
	if session.d.comb_kg<=original or absf(v.pos.z-stop)>1.7:_fail("Съезд с рейки № %03d"%(first+1))

func _detour(i:int)->bool:
	if first_drive<0:
		first_drive=session.d.cleared
		session.transaction.connect(_receipt)
		duet="duet" in OS.get_cmdline_user_args()
		if "tactics" in OS.get_cmdline_user_args():
			hood_map=load("res://core/steam_hood.gd")
			if not hood_map:_fail("Нет модуля кожуха");return false
	if machine!=5 or i<100:return false
	var piece:=Rack.zone(i)
	var guide:bool=piece>=0 and Rack.LANES[piece][0]==i
	var hall:int=hood_map.zone(i) if hood_map else -1
	var steam:bool=hall>=0 and hood_map.HALLS[hall][0]==i
	var twin:=Pair.zone(i)
	var paired:bool=duet and twin>=0 and Pair.SECTORS[twin][0]==i
	if not paired and not steam and not guide and i not in Arm.POSTS:return false
	var last:int=i
	if paired:last=Pair.SECTORS[twin][1]
	elif steam:last=hood_map.HALLS[hall][1]
	elif guide:last=Rack.LANES[piece][1]
	else:last=i+Arm.reach(i,9)
	var strokes:=hood_shots
	var shifts:=valves
	var start:=frames
	var before:float=session.d.mined
	var sales:float=session.d.sold
	var funds:float=session.d.money
	var initial:=rewards.size()
	var initial_wheel:=twists
	var cuts:=tools_used
	var delay:=brake_ticks
	_neutral()
	if paired:await _couple(i,last)
	elif steam:await _hood(i,last)
	elif guide:await _rack(i,last)
	else:await _control_panel(i)
	_neutral()
	_inventory()
	if failed!="":return true
	var remaining:=[]
	for k in range(i,last+1):
		if session.clear_fraction(k)<1.:remaining.append(k+1)
	var label:="Кожух" if steam else ("Рейка" if guide else "Рама")
	if paired:label="Скоба"
	if not remaining.is_empty():
		# Остаток требует остановки у самого вагона с обычной головкой.
		_stage_done("Требуют доводки "+str(remaining))
	spans.append({"type":label,"first":i+1,"last":last+1,"mine":session.d.mined-before,"sold":session.d.sold-sales,
		"cash":session.d.money-funds,"seconds":(frames-start)*tick_sec,"manual":remaining,"premiums":rewards.size()-initial,
		"stock":session.d.mined-session.d.sold,"turns":twists-initial_wheel,"cuts":tools_used-cuts,"wait":(brake_ticks-delay)*tick_sec})
	if steam:
		spans.back().jets=hood_shots-strokes
		spans.back().changes=valves-shifts
	_stage_done(label+" · %03d–%03d"%[i+1,last+1])
	for k in range(i,last+1):
		if (k+1)%50==0:await _check_save()
		if k%12==6:await _mods()
	return session.clear_fraction(i)>=1.

func _cabin()->void:
	var expected:=14
	if hood_map:expected+=hood_map.HALLS.size()
	if duet:expected+=Pair.SECTORS.size()
	if rewards.size()!=C.COUNT-first_drive or spans.size()!=expected:
		_fail("Число премий и участков "+str([rewards.size(),first_drive,spans.size()]));return
	await super()

func _trace()->void:
	super()
	var f:=FileAccess.open(folder+"drives.json",FileAccess.WRITE)
	var summary:={"sections":spans,"premiums":rewards.size(),"first":first_drive,
		"rack_kg":session.d.comb_kg,"arm_kg":session.d.rail_kg,"fault":failed}
	if hood_map:summary.merge({"hood_kg":hood_mass,"jets":hood_shots,"changes":valves})
	if duet:summary.merge({"coupled_kg":double_amount,"pairs":double_strokes})
	f.store_string(JSON.stringify(summary,"\t"))
	f.close()
