extends "res://tests/relief.gd"
## Живая ветка № 470 → наряд → приборы → поручение к № 490.
## Для замера скорости копия инвентаря находится на равном плече 60 м.
const Swarm=preload("res://core/swarm.gd")
var cases:=[]
var run_label:=""
var baseline:=.0
var first_pass:=.0

func go()->void:
	var args=OS.get_cmdline_user_args()
	run_label=args[0] if not args.is_empty() else "current"
	graphical=DisplayServer.get_name()!="headless"
	folder="res://.cache/cab/"+run_label+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	session=scene.run
	ui=scene.ui
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	var paths=["base","projector","both"] if not graphical else ["both"]
	for path in paths:
		if failed!="":break
		await drive_leg(path)
	if failed=="" and cases.size()==3:
		expect(cases[0].kg==cases[1].kg and cases[1].kg==cases[2].kg,"масса веток равна")
		expect(cases[1].work<cases[0].work and absf(cases[1].work-cases[2].work)<.13,"привод экономит время без умножения")
		expect(cases[0].swift>cases[1].swift and cases[1].swift==cases[2].swift,"полёт ускоряется единожды")
	FileAccess.open(folder+"comparison.json",FileAccess.WRITE).store_string(JSON.stringify({"cases":cases,"checks":checks,"error":failed,"loads":checkpoint+loads,"max_error":balance_err},"\t"))
	if failed!="":printerr("НЕВЕРНО ",failed)
	else:print("Сравнение ",cases," проверок ",checks)
	quit(2 if failed!="" else 0)

func drive_leg(path:String)->void:
	session.save_path="user://crossing_470.sav"
	if not scene.begin(true):
		printerr("Требуется исходное сохранение № 470")
		quit(2)
		return
	session.save_path="user://boost_"+run_label+path+".sav"
	player=scene.player
	smelter=session.d.stations[0]
	origin=session.d.elapsed
	credit=session.d.money
	seed_earn=session.d.earned
	start_gems=session.d.crystals
	ramp_due=not session.d.first_ramp
	level0=470
	completed.clear()
	fees=.0
	await _advance(20)
	_press("store")
	ui._action("tab","upgrades")
	for key in ["cargo","speed","pilot","pilot_cruise","pilot_brake","pilot_track","pilot_scan","pilot_roof","pilot_blade","swift"]:purchase(key)
	scene.close_menu()
	_press("interact")
	await _advance(24)
	expect(session.d.riding<0,"вышел из машины")
	for i in [179,202]:await workplace(i)
	if failed!="":return
	expect(J.active(session.d,"shift"),"открыта вторая смена")
	if path=="both":
		await workplace(99)
		if failed!="":return
		first_pass=measure_flight()
	if path!="base":await workplace(461)
	if failed!="":return
	await restore()
	var swift:=measure_flight()
	if path=="both":expect(first_pass==swift,"достаточно узловой почты")
	var began:float=session.d.elapsed
	await launch_shift(489)
	await finish_leg(490)
	if failed!="":return
	log_result(path)
	var result={"case":path,"swift":swift,"post_only":first_pass,"work":session.d.elapsed-began,"kg":session.d.shift_kg,"complete":session.d.cleared,"earned":session.d.earned-seed_earn,"fees":fees}
	cases.append(result)
	print("Сводка ",result)
	await restore()

func measure_flight()->float:
	var snap:=S.new()
	snap.d=session.d.duplicate(true)
	snap.d.swift=S.Tech.swift_state()
	snap.d.stations=[S.device(0,Vector3(6.,0.,.0),0)]
	snap.d.vehicles=[]
	var pilot:=Swarm.new(snap)
	var origin_point:=Vector3(6.,0.,-60.)
	for i in 12:pilot.tick(origin_point,1./60.)
	snap.d.bag=[3.,5.,4.,.0,6.,2.]
	expect(pilot.send(origin_point),"вылет с одинаковым грузом")
	for t in range(1200):
		pilot.tick(origin_point,1./60.)
		if snap.d.swift.trips>0 and snap.d.swift.phase=="ready":
			expect(snap.d.stations[0].stock==[3.,5.,4.,.0,6.,2.],"масса по сортам при полёте")
			return (t+1)/60.
	_fail("Круг не закончен")
	return INF
