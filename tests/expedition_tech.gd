extends "res://tests/expedition.gd"
## Третья ветвь на тех же рейках, с фактической оплатой проектов.
const SHOP=[
	[],[],["bag","field_bag","melt"],
	["boots","tempo","hold","swift"],
	["auto","swift_speed","swift_range","swift_early","melt"],
	["bag","width","swift_speed","swift_sort"],
	["swift_extra","power","field_bag","boots"],
	["swift_speed","bag","tempo","melt","yield","tank","swift_range"],
	["power","width","swift_extra","boots","tank","tempo"],
	["bag","melt","yield","swift_range","width","power","tempo","tank"]
]
# Одни и те же деньги можно оставить на ротор. До него у компактной
# бригады только два дрона и одна антенна. Проверяем и одиночную доставку.
const LEAN=[
	[],[],["bag","field_bag","melt"],
	["boots","tempo","hold","swift"],
	["auto","swift_speed","melt","width"],
	["bag","power","yield","swift_early","swift_range"],
	["swift_speed","width","tempo","boots","tank"],
	["swift_sort","bag","power","melt","field_bag"],
	["swift_extra","yield","tempo","width","boots","tank"],
	["bag","melt","width","power","tempo","tank"]
]
const P=preload("res://core/projects.gd")
var operations:=[]
var waits:=0.
var next_event_at:=0
var batch_income:=0.

func go() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].begins_with("tech") or not args[0].is_valid_identifier():
		printerr("Требуется имя тестовой партии, например -- techWall 9 1.22")
		quit(2)
		return
	await super()

func _cargo() -> float:
	var result:=0.
	for unit in scene.logistics.swarm.units(): result+=S.weight(unit.stock)
	return result

func _mass() -> void:
	var left:float=session.d.mined-session.d.sold-S.weight(smelter.stock)-smelter.water-S.weight(session.d.bag)-_cargo()
	if absf(left)>.002: _fail("Потери в цепочке %.4f" % left)

func _save_log() -> void:
	super()
	var f:=FileAccess.open(folder+"equipment.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(operations,"\t"))
	f.close()

func _purchase(key:String) -> bool:
	var price:int=session.quote(key)
	if price<0: _fail("Нет цены "+key); return false
	if session.d.money+EPS<price: return false
	var a:float=session.d.money
	var phase:=frames
	scene.open_menu("upgrades")
	await _advance(ceili(224.*speed_scale))
	var ok:bool=session.invest(key) if key in P.DB else (session.improve(key) if key in C.UPGRADES else session.prototype(key))
	if not ok or absf(a-session.d.money-price)>.001: _fail("Ошибка оплаты "+key);return false
	scene.close_menu()
	operations.append({"key":key,"tier":session.tier(key),"price":price,"frame":phase,"balance":session.d.money,"sold":session.d.sold,"position":player.position})
	print("Узел ",key," ×",session.tier(key),"   ",price," ₽ на ",roundi(frames*tick_sec)," c, остаток ",C.money(session.d.money))
	return true

func _fly_with() -> void:
	var range_m:float=scene.logistics.swarm.range_m()
	if smelter.pos.distance_to(player.position)>minf(57.,range_m-8.) and session.can_relocate():
		var before:=frames
		while S.weight(smelter.stock)+_cargo()>.001 and failed.is_empty():
			await _advance()
			if frames-before>2500:_fail("Ожидание перегрузки")
		if smelter.bill>.001:
			var spot:Vector3=player.position
			await _walk(smelter.pos+Vector3(-1.78,0.,-1.89))
			await _aim(smelter.pos+Vector3.UP*1.1)
			_press("transfer")
			await _advance(20)
			await _walk(spot)
		scene.open_menu("network",0)
		await _advance(ceili(268.*speed_scale))
		if not scene.logistics.relocate(0,player.position): _fail("Платформа осталась вдали");return
		moved+=1
		scene.close_menu()
		await _advance(20)
	var limit:=frames+1400
	while S.weight(session.d.bag)>=session.value("bag")-.002 and failed.is_empty():
		waits+=tick_sec
		await _advance()
		if frames>limit:
			_fail("Застряла доставка, дистанция %.2f м"%smelter.pos.distance_to(player.position))
	if failed!="": return
	await _manual(true)
	_mass()
	if session.d.trips>=next_event_at:
		log_items.append(_now())
		next_event_at=session.d.trips+10

func _step_to(next:int) -> void:
	var price:int=C.TOOLS[next][1]
	var plan:Array=SHOP[next].duplicate()
	if tag.begins_with("techLean") or tag.begins_with("techOne"):
		plan=LEAN[next].duplicate()
		if tag.begins_with("techOne"):
			plan.erase("swift_extra")
			plan.erase("swift_sort")
	var paid:=0
	var before:=_now()
	var visits:=moved
	var air:float=waits
	var flights:int=session.d.swift.trips
	if next==1:
		for key in ["seconds","elapsed","frames"]: before[key]=0.
	targets.clear()
	if next>1: cursor_z=last_target.z-.66
	while (session.d.money+EPS<price or not plan.is_empty()) and failed.is_empty():
		if not plan.is_empty() and session.d.money+EPS>=session.quote(plan[0]):
			var upgrade=plan.pop_front()
			var cost:int=session.quote(upgrade)
			if not await _purchase(upgrade): return
			paid+=cost
			continue
		if session.d.mods.has("swift"):
			await _fly_with()
		else:
			await _manual()
			if failed!="":break
			var need:int=price if plan.is_empty() else session.quote(plan[0])
			await _sales(need)
		if frames-before.frames>110000: _fail("Этап вышел за предел наблюдения")
	if not failed.is_empty(): return
	_press("store")
	await _advance(ceili(194.*speed_scale))
	if scene.ui.page!="tools" or scene.ui.selected!=next: _fail("Ошибка витрины");return
	scene.ui._action("equip",next)
	await _advance(27)
	if session.d.tool!=next or scene.ui.page!="": _fail("Ошибка покупки");return
	_mass()
	var after:=_now()
	var row:={"name":C.TOOLS[next][0],"price":price,"extra":paid,"balance":session.d.money,"carry":before.money,"move_station":moved-visits,
			"wagon":C.index_at(last_target.z)+1,"id":next,"path":tag,"flights":session.d.swift.trips-flights,"waiting_swift":waits-air,"cargo":_cargo()}
	for key in ["seconds","elapsed","frames","metres","clicks","hits","skipped","wait","travel","aiming","mined","sold","earned","trips"]:
		row[key]=after[key]-before[key]
	row["minutes"]=row.frames*tick_sec/60.
	row["per_min"]=row.earned/row.minutes
	route_result.append(row)
	print("Покупка %s %d ₽%d +%d %.1f/мин %.2f мин · %d рейсов (%d дрон), %d ударов, %.1f кг, вагон %d" % [tag,next,price,paid,row.per_min,row.minutes,row.trips,row.flights,row.hits,row.sold,row.wagon])
	if not scene.save_game(): _fail("Ошибка записи");return
	var audit:=S.new()
	audit.save_path=session.save_path
	if not audit.load_save() or audit.d!=session.d: _fail("Данные партии изменились");return
	if next==5 or next==8:
		if not scene.begin(true):_fail("Нет загрузки"); return
		player=scene.player
		session=scene.run
		smelter=session.d.stations[0]
		_mass()
	_save_log()

