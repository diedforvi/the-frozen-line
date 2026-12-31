extends "res://tests/frame_trip.gd"
## Ввод в кабине, сверка с отметками на видимой рейке. Для каждой
## ветки заново берётся контрольная точка исходной игры.
const Comb=preload("res://core/comb.gd")

func _run_path(origin:int,args)->void:
	await follow_track(origin,args)

func follow_track(origin:int,args)->void:
	var v:Dictionary=session.vehicle(5)
	var fleet=scene.fleet
	var band:=Comb.zone(base)
	if band<0:_fail("Нет гребёнки");return
	if "boiler" in args:
		# В этой отдельной ветке только покупки за реальные средства.
		for key in ["geyser","heat_reserve"]:
			if not session.enabled(key):
				scene.open_menu("upgrades")
				scene.ui._action("buy_kit" if key=="geyser" else "invest",key)
				scene.close_menu()
				if not session.enabled(key):_fail("Нужны модули для "+key);return
	var n:=0
	var no_steer:bool="straight" in args
	var backwards:bool="backward" in args
	var low:float=-C.STEP*Comb.LANES[band][0]+10.
	var high:float=-C.STEP*Comb.LANES[band][1]-10.
	var finish:float=low+12. if backwards else high-10.
	var aim:=1 if not backwards else -1
	var released:=false
	var heat:=.0
	var guide_time:=.0
	var initial_mass:float=session.d.comb_kg
	var initial_money:float=session.d.money
	var initial_clock:float=session.d.elapsed
	var visits:=0
	var marks:=[]
	var paused:=false
	if base!=origin or backwards:
		var wait_for:float=high-22. if backwards else low+9.
		while v.pos.z-wait_for>1. and n<3200:
			if v.pos.z-wait_for>fleet.speed*fleet.speed/52.+.21:Input.action_press("north")
			else:Input.action_release("north")
			await _wait_ticks(1)
			n+=1
		Input.action_release("north")
		await _wait_ticks(112)
		if absf(v.pos.z-wait_for)>2.:_fail("Подъезд "+str(v.pos));return
	if "quiet" in args:_press("hint")
	await checkpoint_at("01_подъезд",true)
	var first:float=session.d.elapsed
	var prev:=-1
	var steering:=""
	var held_tick:=0
	var response:=1 if "precise" in args else 12
	var steering_ticks:=0
	for tick in 6500:
		if failed!="":return
		var reading:Dictionary=fleet.reading()
		var meter:Dictionary=reading.comb
		if aim*(v.pos.z-finish)<=fleet.speed*fleet.speed/52.+.33:released=true
		var drive:="north" if aim>0 else "south"
		if released:Input.action_release(drive)
		else:Input.action_press(drive)
		if released and absf(fleet.speed)<.001:break
		if aim*(v.pos.z-Comb.HEAD-(high if not backwards else low))<0.:
			Input.action_release("secondary")
			Input.action_release("jump")
		else:
			Input.action_press("secondary")
			Input.action_press("jump")
			if "boiler" in args:Input.action_press("sprint")
		var wish:=steering
		# Новое решение принимается через 200–267 мс. Разрешены
		# только кнопки A и D, ввод между решениями не меняется.
		if steering_ticks<=0:
			wish=""
			steering_ticks=response if response==1 else response+((tick+7)%5)
			if not meter.is_empty() and not no_steer:
				var gap:float=meter.aim
				if response>1:gap+=(meter.lead-meter.track)*meter.delta*.2
				if absf(gap)>.35:wish="east" if gap>0. else "west"
		steering_ticks-=1
		if steering!=wish:
			if steering!="":Input.action_release(steering)
			if wish!="":Input.action_press(wish)
			steering=wish
			visits+=1
		if fleet.comb.held:held_tick+=1
		if fleet.comb.engaged:guide_time+=tick_sec
		var car:=C.index_at(v.pos.z)
		if car!=prev:
			_inventory()
			if car in [base,base+3,base+6,base+8]:
				await checkpoint_at("02_рейка_%03d"%(car+1),true)
			marks.append([car,v.pos.x,session.d.cleared,session.d.comb_kg,session.d.elapsed-initial_clock])
			prev=car
		if not paused and absf(v.pos.z+C.STEP*(base+2))<.32 and "reload" in args:
			paused=true
			for key in [drive,"secondary","jump","sprint","west","east"]:Input.action_release(key)
			steering=""
			_press("map")
			var copy:=session.d.duplicate(true) as Dictionary
			await _wait_ticks(69)
			if session.d!=copy:_fail("Сдвиг на паузе");return
			await _snap("03_карта")
			_press("map")
			if not scene.save_game() or not scene.begin(true):_fail("Не загружается гребёнка");return
			if session.d.comb_kg!=copy.comb_kg or session.d.vehicles!=copy.vehicles or session.d.money!=copy.money:_fail("Потери при загрузке гребёнки");return
			player=scene.player
			smelter=session.d.stations[0]
			fleet=scene.fleet
			v=session.vehicle(5)
			checkpoint+=1
		var old_heat:float=fleet.logic.heat.stored(v)
		await _wait_ticks(1)
		heat+=maxf(old_heat-fleet.logic.heat.stored(v),.0)
	for action in ["north","south","west","east","jump","secondary","sprint"]:Input.action_release(action)
	await checkpoint_at("04_финиш",true)
	var data={"distance":absf(v.pos.z-initial_values[3]),"time":session.d.elapsed-first,"aligned":guide_time,"held":held_tick*tick_sec,
		"turns":visits,"kg":session.d.comb_kg-initial_mass,"clear":session.d.cleared-origin,
		"earned":session.d.money-initial_money,"x":v.pos.x,"heat":heat,"marks":marks,"miss":[]}
	for j in range(Comb.LANES[band][0],Comb.LANES[band][1]+1):
		if session.clear_fraction(j)<1.:data.miss.append([j+1,session.clear_fraction(j)])
	print("Зацепление ",data)
	FileAccess.open(folder+"comb.json",FileAccess.WRITE).store_string(JSON.stringify(data,"\t"))
	if not data.miss.is_empty() and not no_steer:_fail("Пропуски "+str(data.miss).left(160));return
	if not data.kg>.0:_fail("Гребёнка не начала работу");return
	if absf(v.pos.z-finish)>1.5 or fleet.speed!=0.:_fail("Промах на финише "+str(v.pos));return
	if not no_steer and paid.size()!=Comb.LANES[band][1]+1-Comb.LANES[band][0]:_fail("Не совпадают выплаты");return
	if not no_steer and live_issue(data):_fail("Неверны режимы");return
	await _check_save()

func live_issue(data:Dictionary)->bool:
	return data.aligned<=0. or data.held<=0. or data.aligned>data.held+.001

