extends RefCounted
## Личный маршрут поверх обычной добычи. Ввод диспетчерской и кабинный
## прицел проходят через main.tscn, состояние главы читает сама игра.
## Индексы в данных нулевые, в журнале контрольного заезда номера с 001.
const S=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
const VISITS:=[0,31,99]
const CAPS:=[6,43,107,151,209,255,320,369,433,487,500]
const READY:=[1,32,100,127,203,250,285,344,383,462]
var host
var api:Script=S.Chapter
var dialogue:Script
var enabled:=false
var events:=[]
var interruptions:=0
var checks:=0
var book_ticks:=0
var panel_entries:=0
var seen_line:=false
var d:Dictionary:
	get:return host.session.d

func _init(tree)->void:
	host=tree
	# Выпуск 1.4 по-прежнему можно проверить из внешнего набора тестов.
	enabled=api.has_method("step") and api.has_method("limit") and api.has_method("waiting")
	if enabled:host.physics_frame.connect(_observe)

func _observe()->void:
	if not is_instance_valid(host.scene) or not is_instance_valid(host.scene.ui):return
	var page:String=host.scene.ui.page
	if page=="casebook":book_ticks+=1
	if page=="line" and not seen_line:panel_entries+=1
	seen_line=page=="line"

func stage()->int:
	return api.step(d) if enabled else -1

func gate()->int:
	return api.limit(d) if enabled else C.COUNT

func locked(index:int)->bool:
	return enabled and api.locked(d,index)

func ready()->bool:
	return enabled and stage()>=3 and stage()<10 and api.RouteLine.ready(d)

func _require(test:bool,note:String)->bool:
	checks+=1
	if not test:host._fail("Связь · "+note)
	return test

func _car(kind:int)->Dictionary:
	return host.session.vehicle(kind) if kind>=0 else {}

func _open(action:String)->void:
	if host.failed!="":return
	if not _require(host.scene.ui.page=="","перед вызовом открыто меню "+host.scene.ui.page):return
	host._press("dispatch")
	interruptions+=1
	await host._advance(12)
	if not _require(host.scene.ui.page=="line","не открылась рация перед "+action):return
	host.scene.menu_command(action)
	await host._advance(25)
	_require(host.scene.ui.page=="","не закрылась рация после "+action)

func _visit(index:int)->void:
	# Фиксируем машину до команды. Водитель сам вызывает рацию из кабины.
	var kind:int=d.riding
	var at:=C.index_at(host.player.position.z)
	var origin:Vector3=_car(kind).pos if kind>=0 else host.player.position
	var first_amount:float=d.mined
	var direction:=Vector2(host.player.yaw,host.player.pitch)
	if not _require(api.target(d)==index,"нет подсказки к № %03d"%(index+1)):return
	await _open("line_visit")
	if host.failed!="":return
	if not _require(d.riding<0 and C.index_at(host.player.position.z)==index,"связист не высадил у нужной двери"):return
	if not _require(d.chapter.return_to==at,"изменился адрес машины до посещения"):return
	await host._case_inside(index)
	await host._case_action(index)
	if host.failed!="":return
	if not _require(d.chapter.return_to==at,"изменился адрес машины после посещения"):return
	await host._check_save()
	if host.failed!="":return
	if not _require(d.chapter.return_to==at,"потерян адрес машины после загрузки"):return
	# В этой контрольной точке игрок ещё в салоне. Можно проверить возврат
	# к первоначальной машине независимо от последующих глав.
	if host.forks and host.session.save_path=="user://route_detour_test.sav":
		var path:=ProjectSettings.globalize_path("user://detour_return_%03d.sav"%(index+1))
		var file:=ProjectSettings.globalize_path(host.session.save_path)
		if not _require(DirAccess.copy_absolute(file,path)==OK,"сохранение выхода из салона"):return
	await host._leave_car(index)
	if kind>=0 and not _require(_car(kind).pos.distance_to(origin)<.02,"сдвинулась оставленная машина"):return
	await _open("line_back")
	if host.failed!="":return
	_require(d.chapter.return_to==-1 and C.index_at(host.player.position.z)==at,"возврат в другой участок")
	_require(d.riding==kind,"возврат в другую кабину")
	if not host.scene.fleet.pilot.active() and not host.scene.fleet.pilot.shift_active():
		_require(absf(d.mined-first_amount)<.001,"личный осмотр начислил добычу")
		if kind>=0:
			_require(_car(kind).pos.distance_to(origin)<.02,"возврат не на место стоянки")
			_require(absf(angle_difference(direction.x,host.player.yaw))<.055 and absf(direction.y-host.player.pitch)<.055,"потеря направления обзора")

func _air()->void:
	if not _require(ready() and api.RouteLine.missing(d).is_empty(),"пропущены улики "+str(api.RouteLine.missing(d))):return
	await play("solve")

func play(method:String)->void:
	if not dialogue:
		if not FileAccess.file_exists("res://tests/line_input.gd"):
			host._fail("Нужен сценарий tests/line_input.gd")
			return
		dialogue=load("res://tests/line_input.gd")
	if not _require(dialogue!=null and dialogue.has_method(method),"нет сценария ответа "+method):return
	var frame0:=Engine.get_physics_frames()
	var counting:int=host.frames
	interruptions+=1
	var error:String=await dialogue.call(method,host,host.scene)
	# Сценарий ввода может ждать физику напрямую. Учитываем её ровно раз.
	host.frames=counting+Engine.get_physics_frames()-frame0
	if error!="":host._fail(error)

func contact(reason:String,index:int=-1)->void:
	if host.failed!="":return
	var order:=stage()
	if not _require(order>=0 and order<10 and gate()==CAPS[order],"неожиданный предел этапа "+str(order)):return
	var kind:int=d.riding
	var score:int=d.cleared
	var location:=C.index_at(host.player.position.z)
	var entered:int=host.frames
	var when:float=d.elapsed
	var start_kg:float=d.mined
	var cabin:bool=host.scene.fleet.pilot.active()
	var crew:bool=host.scene.fleet.pilot.shift_active()
	var target:int=d.pilot.target if cabin else (d.shift.target if crew else -1)
	var before_inputs:=interruptions
	var locked_at:=index>=0 and locked(index)
	var fraction:float=host.session.clear_fraction(index) if index>=0 else 0.
	if locked_at:
		if not _require(fraction<1.,"пройдена защита до ответа"):return
		if not _require(api.waiting(d,index),"попытка ответа до входа в защищённый участок"):return
		if not _require(host.scene.dispatch.line_needed(),"нет сигнала о необходимости проверки"):return
		await host._check_save()
		if host.failed!="":return
		if not _require(stage()==order and api.waiting(d,index),"после загрузки потеряна защита"):return
	# После досрочной переклички у ворот повторять её не требуется.
	var after:=8 if order==6 and d.chapter.line.call_done else order+1
	if order<3:await _visit(VISITS[order])
	else:await _air()
	if host.failed!="":return
	if not _require(stage()==after and gate()==CAPS[after],"неверный этап после ответа "+str(order)):return
	if not _require(host.scene.ui.page=="" and not host.scene.chapter.cinematic,"связь осталась на экране"):return
	_require(d.riding==kind,"изменена машина")
	if not cabin and not crew:
		_require(C.index_at(host.player.position.z)==location,"после просмотра не вернулись к работе")
		_require(d.cleared==score and absf(d.mined-start_kg)<.001,"добыча при остановленной машине")
	if cabin:_require(host.scene.fleet.pilot.active() and d.pilot.target==target,"забыт маршрут водителя")
	if crew:_require(host.scene.fleet.pilot.shift_active() and d.shift.target==target,"забыт заказ второй смены")
	if host.failed!="":return
	host._inventory()
	var duration:float=(host.frames-entered)*host.tick_sec
	var elapsed:float=d.elapsed-when
	host.story_seconds+=duration
	host.story_in_play+=elapsed
	var event:={"episode":order,"reason":reason,"start":score,"limit":CAPS[order],"at":location+1,
		"attempted":index+1,"fraction":fraction,"guard":locked_at,"inputs":interruptions-before_inputs,
		"elapsed":elapsed,"seconds":duration,"machine":kind,"pilot":cabin,"shift":crew,
		"destination":target+1,"after":d.cleared,"mined":d.mined-start_kg}
	events.append(event)
	host._stage_done("Связь %02d   %s   %.2f с"%( [order+1,reason,duration] ))

func early()->void:
	# Проверяем также перед уже обработанным номером. На одной рейке можно
	# пройти несколько вагонов и раскрыть обе улики за один манёвр.
	if not enabled:return
	while host.failed=="" and ready():
		await contact("по пути")

func push(index:int)->int:
	# Реальная попытка пройти дальше при непрерывной работе резца.
	# Рацию вызывает водитель только после самостоятельного отпускания.
	var started:int=host.frames
	Input.action_press("primary")
	while host.failed=="" and not api.waiting(d,index):
		await host._ticks()
		if not _require(d.riding==host.machine and host.scene.ui.page=="" and not host.scene.chapter.cinematic,"вмешательство во время удара"):break
		if not _require(host.session.clear_fraction(index)<1.,"проход мимо ограждения"):break
		if host.frames-started>1450:host._fail("Нет ожидания у № %03d"%(index+1));break
	for unused in 24:
		if host.failed!="":break
		await host._ticks()
		if not _require(d.riding==host.machine and host.scene.ui.page=="" and not host.scene.chapter.cinematic,"рация отняла управление"):break
		if not _require(host.session.clear_fraction(index)<1.,"резец полностью снял защищённую часть"):break
	Input.action_release("primary")
	return host.frames-started
