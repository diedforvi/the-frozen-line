extends "res://tests/dockets.gd"
## Из старого рейса 1.4.0 на 499-й отметке. Подход к столам по полам
## и ступеням. Сами рабочие выезды выбираются в разделе связи.
const Steps=preload("res://tests/line_input.gd")
const SITES_BY_PAGE={3:[109,126],4:[179,202],6:[284,257]}
var q
var vehicle_key:=-1
var vehicle_at:=Vector3.ZERO
var baseline:=.0

func _fail(reason:String)->void:
	if failed.is_empty():failed=reason

func _shot(id:String,n:int=3)->void:
	if not graphical or not failed.is_empty():return
	for k in n:await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	expect(pic.save_jpg(folder+id+".jpg",.9)==OK,"снимок")
	for b in ui.buttons:
		expect(Rect2(Vector2.ZERO,ui.size).encloses(b[0]),"обрезанная кнопка "+str(b[1]))

func line_key()->void:
	if ui.page=="":_press("dispatch")
	await _advance(4)
	expect(ui.page=="line","связь")

func to_site(index:int)->void:
	await line_key()
	if failed!="":return
	expect(q.inside_job()==index,"не тот наряд, "+str(q.inside_job())+" вместо "+str(index)+" экран "+q.mode)
	var target:int=session.d.assignment
	var money:float=session.d.money
	var timer:float=session.d.elapsed
	scene.menu_command("line_shop",index+1)
	expect(ui.page=="line" and session.d.assignment==target and session.d.money==money,"чужой адрес не принимается")
	await _shot("visit_%d"%(index+1))
	expect(session.d.elapsed==timer,"время на осмотр")
	await tap("line_shop",index)
	if failed!="":return
	await _advance(7)
	expect(C.index_at(player.position.z)==index and session.d.riding==-1,"вышли у точки")
	expect(session.d.assignment==J.order(index) and ui.page=="","активно задание в вагоне")
	expect(q.present() and q.vehicle()==vehicle_key,"второй выезд не меняет место возврата")
	await restore()
	_press("worklog")
	await _advance(3)
	expect(ui.page=="orders" and ui.work_page==J.order(index),"в выезде с закреплённым нарядом журнал открывает нужное задание")
	_press("worklog")
	await _advance(3)
	expect(ui.page=="" and q.vehicle()==vehicle_key,"закрыли наряд, осталась кабина")

func _page(n:int)->void:
	title="Этап %d"%n
	await line_key()
	if q.mode=="call":await tap("line_start")
	if failed!="":return
	expect(q.mode=="solve" and q.task==n,"участок дела "+str(q.task)+" "+q.mode)
	for t in 15:
		if failed!="" or q.mode!="solve":break
		var issue:=await Steps.one(self,scene)
		expect(issue=="",issue)
	expect(q.mode=="result" and q.filed==n,"результат")
	if n not in SITES_BY_PAGE:
		await tap("line_close")
		return
	if failed!="":return
	for point in SITES_BY_PAGE[n]:
		if failed!="":return
		title="Наряд № %03d"%(point+1)
		await visit_point(point)
		expect(session.d.mined==baseline,"лишняя добыча")
		expect(session.d.crystals==start_gems+free_gems,"проверка кристаллов")
		expect(absf(credit-fees+session.d.earned-seed_earn-session.d.money)<.0001,"проверка оплаты")
		_inventory()
	if failed!="":return
	await line_key()
	expect(q.inside_job()<0 and session.d.assignment==-1,"автоматическое снятие только законченного наряда")
	await tap("line_back")
	await _advance(12)
	expect(session.d.riding==vehicle_key and vehicle_at.distance_to(session.vehicle(vehicle_key).pos)<.08,"возврат в кабину")
	expect(not q.present(),"старый выезд закрыт")
	await restore()
	_inventory()

func go():
	graphical=DisplayServer.get_name()!="headless"
	Engine.max_fps=0
	folder="user://workshop/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	ui=scene.ui
	session=scene.run
	session.save_path="user://earlier/exchange.sav"
	started=Time.get_ticks_msec()
	if not scene.begin(true):
		printerr("Требуется исходное сохранение 1.4.0 после узловой почты")
		quit(2)
		return
	session.save_path="user://workshop.sav"
	player=scene.player
	smelter=session.d.stations[0]
	q=scene.dispatch
	await _advance(18)
	tick_sec=1./Engine.physics_ticks_per_second
	if q.present():
		await line_key()
		await tap("line_back")
		await _advance(18)
	if session.d.riding<0:
		scene.open_menu("map")
		await tap("return_vehicle")
		await _advance(18)
	vehicle_key=session.d.riding
	print("Старт ",vehicle_key," ",session.d.cleared," готово, наряды ",session.d.orders)
	expect(session.d.cleared==499 and vehicle_key>=4,"старт в комбайне")
	if failed=="":
		vehicle_at=session.vehicle(vehicle_key).pos
		credit=session.d.money
		seed_earn=session.d.earned
		start_gems=session.d.crystals
		baseline=session.d.mined
		for part in ["cargo","speed","pilot","pilot_cruise","pilot_brake","pilot_scan","pilot_roof","pilot_blade","sonar"]:purchase(part)
		for n in range(3,7):
			if failed!="":break
			await _page(n)
		expect(completed==[2,3,5],"три наряда")
		_inventory()
	_release()
	var data=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	data.store_string(JSON.stringify({"checks":checks,"clicks":bench_clicks,"loads":loads,"completed":completed,"gems":free_gems,"fees":fees,"cash":session.d.money,"error":failed,"steps":frames,"metres":walked,"stock_checks":verifications,"mass":balance_err,"water":water_error},"\t"))
	data.close()
	print("НАРЯДЫ С ЛИНИИ   ",checks,"   загрузок ",loads,"  нажатий ",bench_clicks,"   ошибок ",int(failed!=""))
	if failed!="":printerr("НЕВЕРНО ",failed," ",player.position," ",scene.prompt()," ",ui.page)
	scene.queue_free()
	for k in 6:await process_frame
	quit(0 if failed.is_empty() else 2)
