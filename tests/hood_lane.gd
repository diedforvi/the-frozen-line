extends "res://tests/tech_ride.gd"
## Один и тот же слот. «direct» повторяет обычные остановки. Во всех
## вариантах кожуха решение принимается по прибору через 12–16 тактов.
const H=preload("res://core/steam_hood.gd")
var dir:=1
var controls:=0
var switches:=0
var fast_ticks:=0
var deep_ticks:=0
var seen:=0
var peak_speed:=.0
var jets:=0
var worked:=.0
var wide:=.0
var deep_mass:=.0
var save_count:=0
var picked:=[]
var order:=0

func _look()->void:
	var e:=InputEventMouseMotion.new()
	e.relative=Vector2(game.player.yaw-.284,game.player.pitch-.086).limit_length(.035)/(game.prefs.opts.sensitivity*.011)
	game._input(e)

func _mode(slow:bool)->void:
	if Input.is_action_pressed("sprint")==slow:return
	_key("sprint",slow)
	var info:Dictionary=fleet.comb.hood.info
	var part:int=info.get("car",-1)
	switches+=1
	picked.append({"time":frames/60.,"slow":slow,"at":part+1,"speed":fleet.speed,"head":H.contact(v)})
	print("Передача · ",picked.back())

func _snapshot(time:float)->void:
	if not view:return
	if order==0 and time>.42:
		_record("02_pressure",true)
		order=1
	elif order==1 and fast_ticks>31 and fleet.comb.hood.charge<.21:
		_record("03_fast",true)
		order=2
	elif order==2 and deep_ticks>65 and fleet.comb.hood.charge>.85:
		_record("04_dense",true)
		order=3
	elif order==3 and fleet.comb.hood.info.get("ask",false) and fleet.comb.hood.charge<.13:
		_record("05_change",true)
		order=4
	elif order==4 and fleet.comb.hood.charge>.85:
		_record("06_jet",true)
		order=5

func _drive_hall()->void:
	var end:=(-C.STEP*last-6.4) if dir==1 else (-C.STEP*first+23.4)
	var key:="north" if dir>0 else "south"
	var parked:=false
	var halted:=false
	var next_reply:=0
	var start:=frames
	var before:float=run.d.mined
	if "abort" in flags:
		var t=fleet.comb.hood
		_key("jump",true)
		_key("secondary",true)
		await _step(72)
		_ok(run.d.mined==before and t.shots==0,"стоя на месте не снимаем")
		_release()
		await _step(6)
		_ok(not t.active and not t.latched,"выключен после отпускания")
	for tick in 6100:
		if faults:return
		var engine=fleet.comb.hood
		var meter:Dictionary=engine.info
		var gap:float=(v.pos.z-end)*dir
		var brake:float=fleet.speed*fleet.speed/(2.*run.amount("pilot_brake"))
		if gap-brake<.3:parked=true
		_key(key,not parked)
		if parked and absf(fleet.speed)<.001:break
		if not meter.is_empty() and not meter.locked:
			seen+=1
			if seen==1:_record("01_profile",true)
			if not engine.latched and (meter.ready or dir<0):
				controls+=1
				_key("jump",true)
				_key("secondary",true)
			if next_reply<=0:
				next_reply=12+(tick+7)%5
				var heavy:bool=meter.ask
				if "fast" in flags:heavy=false
				if "deep" in flags:heavy=true
				if "late" in flags:heavy=meter.hard and meter.ahead<.1
				_mode(heavy)
			next_reply-=1
			if engine.active:
				if meter.slow:deep_ticks+=1
				else:fast_ticks+=1
				peak_speed=maxf(peak_speed,absf(fleet.speed))
		_look()
		var now:float=run.d.mined
		var last_count:int=engine.shots
		await _step()
		if engine.shots!=last_count:
			if view and engine.shots in [2,8,13]:
				_record("nozzle_%d"%engine.shots,true)
			_ok(engine.shots==last_count+1 and run.d.mined>now,"один настоящий паровой рез")
		_snapshot((frames-start)/60.)
		if "mid" in flags and not halted and engine.shots>7:
			halted=true
			_release()
			var stationary:float=run.d.elapsed
			_press("map")
			for q in 54:await physics_frame
			_ok(run.d.elapsed==stationary,"пауза при открытом кожухе")
			_press("map")
			_capture(engine)
			await _reload("проезд под кожухом")
			save_count+=1
			_ok(not fleet.comb.hood.active,"загрузка без самопуска")
			next_reply=0
			await _step(2)
		if parked and tick>6050:_ok(false,"не удалось остановиться")
	_release()
	_capture(fleet.comb.hood)
	_ok(seen>0 and controls>0,"прибор и управление")
	_ok(absf(v.pos.z-end)<1.9,"последняя остановка "+str(v.pos))
	_ok(jets>0 and worked>.0,"работа кожуха")
	_ok(absf(run.d.mined-before-worked)<.001,"нет сторонних срезов")
	_ok(run.d.rail_kg==at_start.rail_kg and run.d.comb_kg==at_start.comb_kg,"другие участки не задействованы")
	if "mid" in flags:_ok(save_count>0,"загрузка на ходу")
	if "fast" in flags:_ok(deep_mass<.001,"только широкая струя")
	outcome={"time":(frames-start)/60.,"jets":jets,"wide":wide,"deep":deep_mass,"switches":picked,
		"wide_s":fast_ticks/60.,"deep_s":deep_ticks/60.,"peak":peak_speed,"activations":controls}
	print("Кожух · ",outcome)

func _capture(engine)->void:
	jets+=engine.shots
	worked+=engine.total
	wide+=engine.wide_kg
	deep_mass+=engine.deep_kg

func _run()->void:
	if "quiet" in flags:
		game.prefs.opts.hints=false
		if run.d.objective:_press("hint")
		await _step(3)
		_ok(not game.prefs.opts.hints,"панель при отключённых подсказках")
	if method=="direct":
		await super()
		return
	var section:=H.zone(first)
	if not _ok(section>=0 and H.HALLS[section]==[first,last],"границы участка"):return
	dir=-1 if "backward" in flags else 1
	_look()
	if dir<0:await _move(-C.STEP*last-18.,.98,true)
	await _drive_hall()

func _finish()->void:
	await super()
	if faults or "partial" in flags or "nosale" in flags:return
	var state:Dictionary=run.d.duplicate(true)
	var expected:=.0
	for k in 6:
		expected+=(state.production[k]-state.processed[k])*run.price_per_litre(k)
	for tick in 2500:
		if faults or absf(run.d.mined-run.d.sold)<.001:break
		await _step()
	var delay:float=run.d.elapsed-state.elapsed
	var income:float=run.d.money-state.money
	var all_cash:float=run.d.money-at_start.money
	_ok(absf(income-expected)<.01,"выручка за остаток")
	_ok(state.mined==run.d.mined and state.cleared==run.d.cleared,"за стоянку новых наград нет")
	_ok(absf(run.d.mined-run.d.sold)<.001,"продажа остатков")
	await _reload("после продажи")
	var bill:={"seconds":run.d.elapsed-at_start.elapsed,"money":all_cash,"delay":delay,"income":income,
		"stock":maxf(.0,state.mined-state.sold),"loads":loads,"faults":faults,"balance_error":balance}
	var log:=FileAccess.open(folder+"settled.json",FileAccess.WRITE)
	if _ok(log!=null,"запись после погашения"):
		log.store_string(JSON.stringify(bill,"\t"))
		log.close()
	print("Расчёт · ",bill)
