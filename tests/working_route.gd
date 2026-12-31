extends "res://tests/comb_drive.gd"
## Экспедиция с той же точки после «Луча». Отмеченные участки
## проезжаются тем же вводом, что короткие контрольные рейсы.
var sections:=[]
var visits_paid:={}
var active_slot:=""

func go()->void:
	await controlled_route(true)

func _summary_pay(entry:Dictionary)->void:
	if entry.kind=="clear":
		visits_paid[entry.car]=visits_paid.get(entry.car,0)+1
		if visits_paid[entry.car]>1:_fail("Повторная выплата "+str(entry.car+1))
	_ticket(entry)

func _trace()->void:
	super()
	if active_slot=="":return
	var data={"finished":session.finishers(),"beam":session.d.rail_kg,"rack":session.d.comb_kg,
		"sections":sections,"premiums":visits_paid.size(),"tool_ids":session.d.tools}
	FileAccess.open(folder+"sections.json",FileAccess.WRITE).store_string(JSON.stringify(data,"\t"))

func _park(base_index:int,offset:float)->void:
	var v:Dictionary=session.vehicle(5)
	var dest:float=-C.STEP*base_index+offset
	var n:=0
	while failed=="":
		var speed:float=scene.fleet.speed
		var distance:float=v.pos.z-dest
		if absf(distance)<.45 and absf(speed)<.05:break
		if n>600:_fail("Парковка "+str(distance));return
		var lead:float=distance-speed*absf(speed)/(2.*session.amount("pilot_brake"))
		if lead>.29:Input.action_press("north")
		else:Input.action_release("north")
		if lead<-.29:Input.action_press("south")
		else:Input.action_release("south")
		if v.pos.x>8.3:Input.action_press("west")
		else:Input.action_release("west")
		await _ticks()
		n+=1
	for key in ["north","south","west"]:Input.action_release(key)

func _detour(i:int)->bool:
	if active_slot=="":
		active_slot=session.save_path
		session.transaction.connect(_summary_pay)
	if machine!=5:return false
	var kind:=Comb.zone(i)
	var guide:bool=kind>=0 and i==Comb.LANES[kind][0]
	var use_arm:bool=branch!="guide" and i in Rail.POSTS
	if not (guide or use_arm):return false
	var next:int=Comb.LANES[kind][1]+1 if guide else i+1+Rail.reach(i,8)
	var name_text:="Гребёнка" if guide else "Путевая рама"
	var low:float=session.d.elapsed
	var cash:float=session.d.money
	var initial_mass:float=session.d.mined
	if not guide and branch!="regular":
		for item in ([8] if branch=="long" else [8,9]):
			if item not in session.d.tools and session.d.money>=C.TOOLS[item][1]:
				_press("store")
				await _advance(130)
				scene.ui._action("select",item)
				await _advance(76)
				scene.ui._action("equip",item)
				await _advance(12)
				if item not in session.d.tools:_fail("Не удалось купить "+str(item));return true
				_stage_done("У пульта   ·   "+C.TOOLS[item][0])
	if not guide and 8 not in session.d.tools and branch!="regular":return false
	base=i
	sign_dir=1
	chosen=7 if branch=="regular" else 8
	paid.clear()
	notes.clear()
	times.clear()
	initial_values=[session.d.mined,session.d.money,session.d.elapsed,player.position.z,session.d.sold]
	initial_kg=session.d.rail_kg
	_session_inputs_off()
	if guide:
		await _park(i,21.)
		if failed!="":return true
		await follow_track(i,[])
	else:
		await _park(i,7.)
		if failed!="":return true
		trips_end=next
		trial_mode="rail"
		var cues:=["hand","parked"]
		# В толстых наносах термопика прорезает узкий ход. Оставив
		# ручное снаряжение на «Луче», под пультом проходим комбайном.
		if chosen==7 and C.thickness(i)>2.6:cues.erase("hand")
		if 9 in session.d.tools:cues.append("both")
		await frame_step(i,cues)
	_session_inputs_off()
	_inventory()
	sections.append({"type":name_text,"from":i+1,"to":next,"elapsed":session.d.elapsed-low,"cash":session.d.money-cash,
		"kg":session.d.mined-initial_mass,"paid":paid.size(),"gear":session.d.tools.duplicate(),"error":failed})
	if session.d.cleared!=next or paid.size()!=next-i:_fail("Пропуск на отметке "+str(i+1))
	_stage_done(name_text+"   ·   %03d–%03d"%[i+1,next])
	return true

func _session_inputs_off()->void:
	for move in ["primary","secondary","jump","sprint","north","south","east","west"]:Input.action_release(move)

