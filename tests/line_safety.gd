extends "res://tests/frame_trip.gd"
## Длинный рукав, пауза и отъезд настоящим задним ходом. Между тактами
## отдельно проверяются два синтетических ограничения свободного места.
var safety:=0

func expect(ok:bool,what:String)->void:
	safety+=1
	if not ok:_fail(what)

func checkpoint_at(label:String,shot:=false)->void:
	await super(label,shot)
	if label!="05_проход" or failed!="":return
	await _return_to_vehicle()
	if failed!="":return
	# Машина с игроком уезжает в сторону от начала магистрали.
	Input.action_press("south")
	for t in 350:
		if session.d.rail_frame.get("phase","")=="away":break
		await _wait_ticks(1)
	Input.action_release("south")
	await _wait_ticks(96)
	var paused:Dictionary=session.d.rail_frame.duplicate(true)
	expect(paused.get("phase","")=="away","Не снялось давление после отъезда")
	if failed!="":return
	var kg:float=session.d.mined
	var cut:int=session.d.cleared
	var paid_count:=paid.size()
	await _check_save()
	await _wait_ticks(24)
	expect(session.d.rail_frame==paused and session.d.mined==kg and paid.size()==paid_count,"Срез в отсоединённую машину после загрузки")
	if graphical:await _snap("05_отсоединение")
	Input.action_press("north")
	for t in 450:
		if session.d.rail_frame.get("phase","")=="work":break
		await _wait_ticks(1)
	Input.action_release("north")
	expect(session.d.rail_frame.get("phase","")=="work","Не присоединилась")
	if failed!="":return
	_limits()
	await _wait_ticks(80)
	expect(session.d.mined>kg and session.d.cleared>=cut,"Привод не возобновился")
	_inventory()
	print("Рукав и резерв · ",safety," проверок, отъезд на № ",paused.base+1+paused.step,", отдано ",session.d.rail_kg-initial_kg," кг")

func _limits()->void:
	var v:Dictionary=session.vehicle(5)
	var real_stock:Array=v.stock.duplicate()
	var old:Dictionary=session.d.swift.duplicate(true)
	var upgrades:Dictionary=session.d.research.duplicate(true)
	var a:Dictionary=session.d.rail_frame
	var before:Array=[a.kg,a.left,a.step,a.slice,a.pos,session.d.mined,session.d.earned,session.d.progress.duplicate()]
	# Подставной груз не проходит через плавку или запись на диск.
	v.stock[0]+=session.room(v)
	scene.route.rails.tick(scene,tick_sec)
	expect(a.phase=="stock","Полный кузов")
	v.stock[0]-=25.
	session.d.research.swift_dock=1
	session.d.swift.phase="to_station"
	session.d.swift.delivery=S.MOBILE_SLOT-5
	session.d.swift.stock=[5.,4.,3.,5.,4.,4.]
	expect(absf(session.room(v)-25.)<.001 and session.intake_space(v)<.001,"Резерв перевозчика")
	scene.route.rails.tick(scene,tick_sec)
	expect(a.phase=="stock","Занято курьером")
	expect(before==[a.kg,a.left,a.step,a.slice,a.pos,session.d.mined,session.d.earned,session.d.progress],"Выемка в заполненный кузов")
	session.d.research=upgrades
	session.d.swift=old
	v.stock=real_stock
	_inventory()

