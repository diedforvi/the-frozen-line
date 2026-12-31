extends "res://tests/end_to_end.gd"
## Один и тот же маршрут после термопики. Все участники сначала оплачивают
## один список модулей, затем различается только выбор инструмента.
## Перед запуском пройти tests/expedition.gd -- mixedStem 7 1.22.
var branch:=""
var bills:=[]
var initial:={}
var common:={}
var controls:={}
var master:="mixedStem"

func go()->void:
	await controlled_route()

func controlled_route(extras:bool=false)->void:
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in (["work","work_hand","guide","regular","long"] if extras else ["cab","echo","tools"]):
		printerr("Выберите cab, echo или tools")
		quit(2)
		return
	branch=args[0]
	if args.size()>1 and args[1].is_valid_identifier():master=args[1]
	tag="choice_"+branch
	folder="user://"+tag+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	goal=9
	graphical=false
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.run.save_path="user://expedition_"+master+".sav"
	if not scene.begin(true) or scene.run.d.tool!=7 or scene.run.d.tools.size()!=8:
		printerr("Нужна точка сразу после покупки термопики")
		quit(2)
		return
	session=scene.run
	session.save_path="user://"+tag+".sav"
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	speed_scale=1.22
	base_elapsed=session.d.elapsed
	Engine.max_fps=0
	initial=_now()
	print("Начало  ",branch," ",initial)
	await _advance(32)
	cursor_z=player.position.z-4.
	aim_count=4
	await _same_supplies()
	if failed=="":await _check_save()
	common=_now()
	controls=session.d.levels.duplicate()
	_stage_done("Единый комплект снаряжения")
	if branch in ["echo","tools","work_hand"] and failed=="":
		await _step_to(8)
		if failed=="":_stage_done("Куплено «Эхо»")
	if branch in ["tools","work_hand"] and failed=="":
		await _step_to(9)
		if failed=="":_stage_done("Куплен «Тайфун»")
	if failed=="":
		await _check_save()
		targets.clear()
		await _earn()
	if failed=="":await _all()
	if failed=="":await _cabin()
	_release()
	Input.action_release("primary")
	_trace()
	var data={"branch":branch,"start":initial,"common":common,"shared":controls,"payments":bills,"levels":session.d.levels,"tools":session.d.tools,"mods":session.d.mods,"earned":session.d.earned,"spent":session.d.earned-session.d.money,"error":failed}
	FileAccess.open(folder+"equipment.json",FileAccess.WRITE).store_string(JSON.stringify(data,"\t"))
	if not failed.is_empty():printerr("НЕУДАЧА ",failed," ",_now())
	else:print("ФИНИШ ",branch,"  ",session.d.cleared," за ",session.d.elapsed," с, всего ",session.d.trips," сдач · ",session.d.money," ₽")
	quit(0 if failed.is_empty() else 2)

func _same_supplies()->void:
	for item in MIXED[8]+MIXED[9]:
		var quote:int=session.upgrade_cost(item)
		if quote<=0:_fail("Недоступен модуль "+item);return
		while session.d.money+EPS<quote and failed=="":
			await _manual()
			if failed=="":await _sales(quote)
		if failed!="":return
		scene.open_menu("upgrades")
		await _advance(ceili(224.*speed_scale))
		if not session.improve(item):_fail("Нет покупки "+item);return
		bills.append([item,quote])
		scene.close_menu()
		await _advance(4)
