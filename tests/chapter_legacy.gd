extends "res://tests/end_to_end.gd"
## В изолированный каталог user:// передать копии контрольных маршрутов
## версии 1.2.3 с префиксом prior_. Исходники открываются только на чтение.
const CASE_SAVE:="user://chapter_migrated.sav"
var assertions:=0
var movies:=0

func _require(test:bool,what:String):
	assertions+=1
	if not test:
		print("Расхождение ",what)
		_fail(what)

func _read(which:String)->Dictionary:
	var input:=FileAccess.open("user://prior_"+which+".sav",FileAccess.READ)
	if not input or input.get_buffer(4).get_string_from_ascii()!="FRZN":
		_fail("Нужна отдельная копия prior_"+which+".sav")
		return {}
	var raw:Dictionary=input.get_var(false)
	input.close()
	return raw

func _balance(a:Dictionary,b:Dictionary):
	for key in ["money","sold","mined","melted","earned","tool","tools","levels","mods","cleared","progress","riding","vehicles","bag","ledger","won","ride_played","processed","production","best"]:
		_require(a[key]==b[key],"перенос "+key)
	_require(a.stations.size()==b.stations.size(),"устройства")
	for j in a.stations.size():
		var dev:Dictionary=a.stations[j].duplicate(true)
		dev.erase("aim")
		_require(dev==b.stations[j],"устройство "+str(j))

func _take_file(which:String)->void:
	var raw:=_read(which)
	if raw.is_empty():return
	_require(not raw.has("chapter"),"подлинная версия до начала главы")
	session.save_path=CASE_SAVE
	var address:=ProjectSettings.globalize_path(CASE_SAVE)
	if not DirAccess.copy_absolute(ProjectSettings.globalize_path("user://prior_"+which+".sav"),address)==OK:
		_fail("нет копии");return
	if not scene.begin(true):_fail("загрузка "+which);return
	player=scene.player
	smelter=session.d.stations[0]
	var d:Dictionary=session.d
	var v:Dictionary=d.chapter
	_require(not session.from_backup,"основной файл")
	_require(v.legacy and v.introduced and v.skipped==["intro"],"перенос вступления")
	_require(not scene.chapter.cinematic and scene.ui.page=="","возврат в игру")
	_require(not v.panel and not v.answer,"личные действия")
	_require(not d.won or S.Chapter.may_start(d) and not S.Chapter.held(d),"выигранный путь")
	if d.cleared>=3:_require(v.ribbon and v.helped,"сохранность улики")
	if d.riding>=0:_require(not scene.chapter.cinematic and scene.player.position.distance_to(d.player)<1.5,"посадка в кабине")
	_balance(raw,d)
	_inventory()
	print("Перенос ",which,"   ",d.cleared,"/500     ",d.riding,"   ",d.money," ₽   Победа ",d.won)
	if failed!="":return
	await _advance(32)
	_require(not scene.chapter.cinematic,"без автозапуска")
	await _check_save()
	_require(_read(which)==raw,"оригинал маршрута не изменён")

func _before_mail()->void:
	if failed!="":return
	if session.d.riding>=0:
		_press("interact")
		await _advance(42)
	_require(scene.can_travel(31),"возврат в № 032")
	_press("map")
	await _advance(12)
	_require(scene.ui.page=="map","карта")
	scene.ui._action("move",31)
	await _advance(40)
	await _case_inside(31)
	if failed!="":return
	await _walk_inside(Vector3(.01,.94,-625.94))
	await _aim(scene.route.services[31].clue.far_point())
	await _advance(20)
	_press("interact")
	await _advance(50)
	var v:Dictionary=session.d.chapter
	_require(not scene.chapter.cinematic and v.visited and not v.answer and ("early" in v.radio or v.heard.has("early")),"ресторан раньше почтамта")
	await _check_save()
	if failed!="":return
	_require(session.d.chapter.visited and S.Chapter.target(session.d)==0,"путь назад")
	await _case_jump(0)
	await _case_inside(0)
	if failed!="":return
	await _aim(scene.route.cars[0].breaker_pos())
	var old:Dictionary=session.d.cars[0].duplicate(true)
	var paid:float=session.d.earned
	await _case_id("switch")
	if failed!="":return
	if old.get("switched",false):
		_require(absf(paid-session.d.earned)<.00001,"щиток не оплачен дважды")
	await _check_save()
	await _case_jump(31)
	await _case_inside(31)
	if failed!="":return
	await _walk_inside(Vector3(.01,.94,-625.94))
	await _aim(scene.route.services[31].clue.far_point())
	await _case_id("phone")
	if failed!="":return
	await _check_save()
	_require(S.Chapter.may_start(session.d) and session.d.chapter.answer,"разрешение после повторного визита")
	var stored:=session.d.chapter.duplicate(true) as Dictionary
	var money:float=session.d.money
	var mined:float=session.d.mined
	for id in ["intro","switch","phone"]:
		_press("worklog")
		await _advance(8)
		if scene.ui.page!="casebook":scene.ui._action("casebook",null)
		await _advance(6)
		scene.menu_command("watch",id)
		await _advance(12)
		_require(scene.chapter.cinematic and scene.chapter.f.replay,"доступен повтор "+id)
		scene.menu_command("skip")
		await _advance(12)
		_require(scene.ui.page=="casebook" and session.d.chapter==stored,"повтор без выдачи "+id)
		movies+=1
		scene.close_menu()
		stored=session.d.chapter.duplicate(true)
	_require(absf(mined-session.d.mined)<.01 and absf(money-session.d.money)<.00001,"масса и валюты после повторов")

# Отдельные искусственные позиции, где до постройки лагеря был снег.
func _former_snow()->void:
	if failed!="":return
	for p in [Vector3(16.24,0.,18.72),Vector3(17.79,0.,25.392),Vector3(12.97,.0,16.371),Vector3(11.25,.0,20.52)]:
		var old:=_read("expedition_mixedRelease")
		old.player=p
		var file:=FileAccess.open(CASE_SAVE,FileAccess.WRITE)
		file.store_buffer("FRZN".to_ascii_buffer())
		file.store_var(old)
		file.close()
		_require(scene.begin(true) and not session.from_backup,"вход в старый лагерь")
		player=scene.player
		smelter=session.d.stations[0]
		var moved:float=p.distance_to(player.position)
		print("Снег ",p,"   ",player.position,"   ",moved)
		if p.x>12.:_require(moved>.25 and moved<4.32,"ближняя площадка у палаток")
		else:_require(moved<.0001,"вне палатки остаётся на месте")
		_inventory()
		if failed!="":return
		await _advance(32)
		var prev:Vector3=player.position
		await _check_save()
		_require(player.position.distance_to(prev)<.03,"устойчивая позиция при повторной загрузке")

func _broken_film():
	if failed!="":return
	if not scene.save_game():_fail("нет резервной записи");return
	var loc:=ProjectSettings.globalize_path(CASE_SAVE)
	if DirAccess.copy_absolute(loc,loc+".bak")!=OK:_fail("контрольный файл");return
	var d:Dictionary=session.d.duplicate(true)
	d.chapter.film={"id":"switch","shot":450,"time":.1,"dial":true,"fast":false,"replay":true}
	var file:=FileAccess.open(loc,FileAccess.WRITE)
	file.store_buffer("FRZN".to_ascii_buffer())
	file.store_var(d)
	file.close()
	_require(scene.begin(true) and session.from_backup,"восстановление при повреждённой сцене")
	_require(session.d.chapter.answer and session.d.chapter.film.is_empty(),"прогресс из копии")
	_inventory()

## Предельный случай, отсутствующий в контрольной пятёрке. В отдельной
## копии старой победы снимаем только два признака поездки. Лёд остаётся
## полностью убранным, поэтому проверяем блокировку именно у ключа.
func _before_ignition()->void:
	var old:=_read("route_all_test")
	if failed!="":return
	_require(old.won and old.cleared==500 and not old.has("chapter"),"победа старой версии")
	var sample:Dictionary=old.duplicate(true)
	sample.won=false
	sample.ride_played=false
	session.save_path="user://chapter_waiting.sav"
	var file:=FileAccess.open(session.save_path,FileAccess.WRITE)
	file.store_buffer("FRZN".to_ascii_buffer())
	file.store_var(sample)
	file.close()
	if not scene.begin(true) or session.from_backup:
		_fail("загрузка копии перед первым рейсом")
		return
	player=scene.player
	smelter=session.d.stations[0]
	_balance(sample,session.d)
	_require(session.d.cleared==500 and not S.Chapter.may_start(session.d),"пуск ожидает дела")
	_require(not scene.visit_quarry() and not S.Chapter.held(session.d),"уже снятый лёд не возвращается")
	await _advance(20)
	_press("map")
	await _advance(8)
	scene.ui._action("move",499)
	await _advance(38)
	await _case_inside(499)
	if failed!="":return
	await _walk_inside(Vector3(.0,.94,-9986.44))
	await _aim(Vector3(.0,.0,-9980.)+L.IGNITION)
	await _advance(18)
	if player.cross.is_empty() or player.cross.collider.get_meta("action","")!="ignition":
		_fail("не виден ключ локомотива")
		return
	_press("interact")
	await _advance(20)
	_require(not session.d.won and not scene.departure and session.d.chapter.pinned,"нажатие у ключа направляет в дело")
	scene.launch()
	_require(not session.d.won and not scene.departure,"повторная проверка в обработчике отправления")
	await _check_save()
	await _case_jump(0)
	await _case_inside(0)
	if failed!="":return
	await _aim(scene.route.cars[0].breaker_pos())
	await _case_id("switch")
	_require(not S.Chapter.may_start(session.d),"одного щитка недостаточно")
	await _check_save()
	await _case_jump(31)
	await _case_inside(31)
	if failed!="":return
	await _walk_inside(Vector3(.01,.94,-625.94))
	await _aim(scene.route.services[31].clue.far_point())
	await _case_id("phone")
	if failed!="":return
	_require(session.d.chapter.return_to==499 and S.Chapter.may_start(session.d),"обратная точка осталась у ключа")
	await _check_save()
	await _case_jump(499,true)
	_require(session.d.cleared==500 and session.d.mined==old.mined,"без повторной расчистки и прироста льда")
	await _case_inside(499)
	if failed!="":return
	await _walk_inside(Vector3(.0,.94,-9986.44))
	await _aim(Vector3(.0,.0,-9980.)+L.IGNITION)
	await _advance(22)
	_press("interact")
	await _advance(30)
	_require(session.d.won and scene.ui.page=="cinema","пуск в кабине после завершения главы")
	await _advance(790)
	_require(session.d.ride_played and scene.ui.page=="victory","завершение поездки")
	scene.menu_command("back")
	await _advance(12)
	await _check_save()
	_require(session.d.ride_played and session.d.won and scene.ui.page=="","свободная игра после загрузки")
	var ramp_payment:=0. if old.first_ramp else 25.
	_require(session.d.first_ramp and is_equal_approx(session.d.money-old.money,ramp_payment),"только ранее не полученная выплата за трап")
	_require(old==_read("route_all_test"),"оригинал победы остался прежним")

func go():
	graphical=DisplayServer.get_name()!="headless"
	folder="user://chapter_migration/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	session=scene.run
	session.save_path=CASE_SAVE
	scene.prefs.save_path="user://chapter_migrated.cfg"
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	speed_scale=1.22
	Engine.max_fps=0
	goal=9
	if "waiting" in OS.get_cmdline_user_args():
		await _before_ignition()
	else:
		for which in ["expedition_mixedRelease","crossing_003","crossing_499","route_all_test","crossing_138"]:
			await _take_file(which)
			if failed!="":break
		await _before_mail()
		_broken_film()
		await _former_snow()
	_release()
	scene.queue_free()
	await process_frame
	await process_frame
	print("Проверок ",assertions,"   загрузок ",checkpoint,"   повторов ",movies,"   сверок сортов ",verifications,"   ошибка ",balance_err,"   ",failed)
	quit(0 if failed.is_empty() else 1)
