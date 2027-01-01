extends "res://tests/end_to_end.gd"
## Поездка с пропусками. Нужны копии из end_to_end mixedChapter forks
## и его варианта detour в тестовом user://. Параметр fresh использует
## first_vehicle.sav, снятый перед первым вагоном. Участки не отмечаются
## выполненными вручную. Перед дальним перегоном ставим имеющийся
## комбайн за один вагон до цели. Дальше работают обычные действия.
const RouteLine=S.Chapter.RouteLine
const Buttons=preload("res://tests/line_input.gd")
var mode:=""
var checks:=0
var snapshots:=[]
var results:=[]
var cash_start:=.0
var q
var d:Dictionary:
	get:return session.d
var line:Dictionary:
	get:return session.d.chapter.line

func _fail(reason:String)->void:
	if failed!="":return
	failed=reason
	_release()
	Input.action_release("primary")
	Input.action_release("south")
	printerr("СБОЙ ",mode,"   ",reason)
	if player:
		printerr("Положение ",player.position,"   прицел ",scene.prompt(),"   меню ",scene.ui.page,"/",q.mode,"   этап ",crossing.stage())

func _ok(yes:bool,note:String)->bool:
	checks+=1
	if not yes:_fail(note)
	return yes and failed==""

func _stage_done(message:String)->void:
	if failed!="":return
	_inventory()
	_ok(absf((d.money-d.earned)-cash_start)<.001,"касса за время объезда")
	_ok(not d.won and not scene.departure,"пуск на неполной линии")
	_ok(crossing.book_ticks==0,"самопроизвольный журнал")
	_ok(S.Chapter.valid(d.chapter),"недопустимое состояние дела")
	var history:=[]
	for unit in line.visits:history.append(unit.stage)
	snapshots.append({"test":message,"number":C.index_at(player.position.z)+1,"step":crossing.stage(),"car":d.riding,
		"solved":history,"cleared":d.cleared,"remaining":line.held.keys(),"view":q.mode,"task":q.kind(),
		"gate":line.doors,"answer":line.call_done,"cash":d.money,"mined":d.mined,"sold":d.sold,"time":d.elapsed})
	print(message,"   № %03d   "%(C.index_at(player.position.z)+1),d.cleared,"/500    ответов ",history,"    добыто %.3f кг"%d.mined)

func _load_again(note:String)->void:
	if failed!="":return
	# Сохраняем назначаемой клавишей и при работе с прибором, и на ходу.
	var before:Dictionary=line.duplicate(true)
	var old_mode:String=q.mode
	var kind:String=q.kind()
	var page:String=scene.ui.page
	var old_car:int=d.riding
	var initial:Dictionary=_now()
	var stock:=[d.production.duplicate(),d.processed.duplicate(),d.bag.duplicate(),d.vehicles.duplicate(true)]
	_press("save")
	if not _ok(scene.begin(true) and not session.from_backup,"не прочитана основная запись "+note):return
	player=scene.player
	smelter=d.stations[0]
	q=scene.dispatch
	_check_restored(initial)
	for key in ["board","rescue","call_done","doors","held","visits","pieces","first","base","posts","done","drive"]:
		if not _ok(before[key]==line[key],"после загрузки потеряно "+key+" · "+note):return
	_ok(old_car==d.riding and stock==[d.production,d.processed,d.bag,d.vehicles],"машина и груз при загрузке")
	_ok(old_mode==q.mode and q.kind()==kind and scene.ui.page==page,"другая страница "+note+" · "+old_mode+" → "+q.mode)
	checkpoint+=1
	await _advance(20)
	_stage_done("Загрузка · "+note)

func _hold(seconds:float)->void:
	if failed!="":return
	Buttons.press(scene,"interact",true)
	await _advance(ceili(seconds*60.))
	Buttons.press(scene,"interact",false)
	await _advance(3)

func _drive(i:int)->void:
	if not _ok(d.riding==machine and scene.ui.page=="","нужна кабина перед перегоном"):return
	# Переставляем только действующую машину. Игровая сессия сама
	# создаёт поле, проводит осмотр, начисляет вес и открывает район.
	var v:Dictionary=session.vehicle(machine)
	v.pos=Vector3(8.15,0.,24.-C.STEP*i)
	scene.fleet.mount(machine)
	scene.route.sync(v.pos,.15,true)
	await _advance(15)
	await _approach(i)
	await _advance(69)
	_ok(C.index_at(player.position.z)==i and absf(scene.fleet.speed)<.001,"остановка перед работой № %03d"%(i+1))

func _cut(i:int,protected:=false)->void:
	if failed!="":return
	await _drive(i)
	if failed!="":return
	var before:float=d.mined
	if not _ok(protected==crossing.locked(i),"неожиданный допуск у № %03d"%(i+1)):return
	if protected:
		await crossing.push(i)
		_ok(crossing.api.waiting(d,i) and session.clear_fraction(i)<1.,"обход кабеля")
	else:
		var start:=frames
		Input.action_press("primary")
		while failed=="" and session.clear_fraction(i)<1.:
			await _ticks()
			if frames-start>2050:_fail("машина не довела участок до конца "+str(i+1))
		Input.action_release("primary")
	await _advance(48)
	if not _ok(d.mined>before,"нет фактической выемки № %03d"%(i+1)):return
	_stage_done("Под напряжением" if protected else "Вагон освобождён")

func _out(i:int)->void:
	if failed!="":return
	var v:Dictionary=session.vehicle(machine)
	var size:Vector3=scene.fleet.vehicles[machine].size
	_press("interact")
	await _advance(24)
	if not _ok(d.riding<0,"выход из машины"):return
	var z:float=v.pos.z+size.z*.5+1.05
	await _walk_inside(Vector3(player.position.x,.0,z))
	await _walk_inside(Vector3(v.pos.x-size.x*.5-1.,.0,z))
	_ok(C.index_at(player.position.z)==i,"выход к другой двери")

func _post(i:int)->void:
	if not _ok(line.pieces.has(i),"контакт остался подо льдом"):return
	var target:=RouteLine.at(i)
	await _walk_inside(Vector3(3.60,.0,target.z))
	await _aim(target)
	await _advance(12)
	if not _ok(not player.cross.is_empty() and player.cross.collider.get_meta("action","")=="line_post" and player.cross.collider.get_meta("device_id",-1)==i,"луч не нашёл крышку № %03d"%(i+1)):return
	_press("interact")
	await _advance(4)
	_ok(scene.ui.page=="line","прибор не открыл связь")

func _key()->void:
	if failed!="":return
	var base:=Vector3(0.,0.,-499.*C.STEP)
	if not scene._in_saloon(499):await _case_inside(499)
	if failed!="":return
	await _walk_inside(base+Vector3(.0,.94,-6.44))
	await _aim(base+L.IGNITION)
	await _advance(16)
	if not _ok(not player.cross.is_empty() and player.cross.collider.get_meta("action","")=="ignition","нет ключа под прицелом"):return
	_press("interact")
	await _advance(8)
	_ok(not d.won and not scene.departure,"ключ дал ход при пропуске вагонов")

func _no_power()->void:
	if not _ok(q.mode=="gates" and not q.gate_power(),"привод получил питание без второй точки"):return
	await _hold(1.05)
	if not _ok(q.mode=="gates" and not line.doors and not line.call_done,"один контакт открыл ворота"):return
	await _load_again("отсутствует второй контакт")

func _open_gate()->void:
	if not _ok(q.mode=="gates" and q.gate_power() and not line.call_done and not line.doors,"второй контакт не дал доступа к приводу"):return
	var playing:float=d.elapsed
	scene.menu_command("line_rescue")
	await _advance(3)
	if not _ok(q.kind()=="lift" and q.mode=="contact","нет раннего вызова"):return
	for step in 3:
		var reason:String=await Buttons.one(self,scene)
		if not _ok(reason=="",reason):return
	if not _ok(q.kind()=="join","ранний вызов прервался"):return
	scene.menu_command("line_pick",0)
	await _load_again("один конец провода")
	if not _ok(q.model.a==0 and q.model.b==-1 and not line.call_done,"потерян выбранный конец"):return
	var fault:String=await Buttons.solve(self,scene)
	if not _ok(fault=="",fault):return
	if not _ok(line.call_done and not line.doors and q.mode=="gates","положение после переклички"):return
	await _hold(.24)
	if not _ok(not line.doors,"короткое касание открыло привод"):return
	await _hold(1.12)
	if not _ok(line.doors and q.mode=="rescued" and not d.won,"открытие ворот"):return
	if not _ok(playing==d.elapsed,"игровое время на планшете"):return
	await _load_again("ворота открыты")
	scene.menu_command("line_close")
	await _advance(5)
	_stage_done("Открыты ворота без пуска")

func _covered(i:int)->void:
	if not _ok(d.riding<0 and d.tool==9 and not line.pieces.has(i),"нужна свежая крышка и ротор"):return
	var target:=RouteLine.at(i)
	var weight:float=d.mined
	await _aim(target)
	await _advance(14)
	_press("primary")
	await _advance(72)
	if not _ok(line.pieces.has(i) and d.mined>weight,"крышка не открылась от ротора № %03d"%(i+1)):return
	if not _ok(session.clear_fraction(i)<1.,"освобождён весь вагон взамен контакта"):return
	_stage_done("Снято у крышки вручную")
	await _post(i)

func _held()->void:
	if not _ok(d.riding==machine and C.index_at(player.position.z)==499,"нет машины у № 500"):return
	var before:float=d.mined
	var cleared:int=d.cleared
	Input.action_press("primary")
	await _advance(90)
	Input.action_release("primary")
	_ok(before==d.mined and d.cleared==cleared and session.clear_fraction(499)<1. and RouteLine.waiting(d,499),"снята полоса до остальных ответов")
	_stage_done("90 тактов на защищённом участке")

func _tablet()->void:
	# Настоящий выезд от машины к ещё закрытому прибору. Вызов рации
	# после посещения должен сохранять и ход, и обратный адрес.
	if not _ok(crossing.stage()==3 and missing_first_pair(),"нужна копия после узловой почты"):return
	await _cut(109)
	await _drive(127)
	if failed!="":return
	var parked:Vector3=session.vehicle(machine).pos
	_press("dispatch")
	await _advance(4)
	if not _ok(q.mode=="call" and q.destination()==126 and q.known(126),"нет выезда к № 127"):return
	scene.menu_command("line_visit",126)
	await _advance(30)
	if not _ok(q.vehicle()==machine and d.chapter.return_to==127,"нет обратной метки в № 127"):return
	await _covered(126)
	if not _ok(q.kind()=="meet" and q.mode=="solve","не открылась первая работа"):return
	for step in 3:
		var reason:String=await Buttons.one(self,scene)
		if not _ok(reason=="",reason):return
	if not _ok(q.kind()=="tracing","нет задания с совмещением"):return
	_press("west")
	await _advance(2)
	var draft:Dictionary=line.board.duplicate(true)
	if not _ok(draft.x==1 and draft.y==-1,"не выполнен один шаг на планшете"):return
	await _load_again("шаг на планшете № 127")
	if not _ok(q.model==draft and q.vehicle()==machine,"не продолжился ход у № 127"):return
	_press("dispatch")
	await _advance(5)
	await _load_again("работа отложена")
	await _post(126)
	if not _ok(q.model==draft and q.mode=="solve","ход при повторном касании крышки"):return
	scene.menu_command("line_call")
	await _advance(3)
	await _load_again("доступна сводка с обратным адресом")
	if not _ok(q.present() and q.vehicle()==machine,"сводка забыла машину"):return
	scene.menu_command("line_back")
	await _advance(22)
	if not _ok(d.riding==machine and d.chapter.return_to==-1 and player.position.distance_to(parked)<.01,"нет возврата до конца работы"):return
	await _load_again("в кабине с незавершённой работой")
	_press("dispatch")
	await _advance(4)
	if not _ok(q.mode=="solve" and q.model==draft,"потерян ход при возврате в машину"):return
	_press("dispatch")
	await _advance(3)
	# Вызов на воротах может, в свою очередь, остаться на половине шага.
	await _cut(249,true)
	await _cut(499,true)
	await _out(499)
	await _key()
	await _open_gate()
	if not _ok(line.board==draft and crossing.stage()==3 and line.rescue.is_empty(),"привод забрал работу № 127"):return
	await _load_again("работа № 127 после открытия ворот")
	await _key()
	if not _ok(q.mode=="solve" and q.model==draft,"невозможно продолжить от ключа"):return
	await _load_again("продолжение работы в локомотиве")
	var fault:String=await Buttons.solve(self,scene)
	if not _ok(fault=="",fault):return
	if not _ok(crossing.stage()==4 and line.board.is_empty() and line.doors and line.call_done,"этап после возвращения к схеме"):return
	await _load_again("обе работы завершены")
	_press("dispatch")
	await _advance(3)
	scene.menu_command("line_route")
	await _advance(3)
	if not _ok(q.mode=="route" and 126 in q.path and 109 not in q.path,"неверный список пропущенных вагонов"):return
	var sheet:=floori(q.path.find(126)/6.)
	for step in absi(q.sheet-sheet):_press("west" if q.sheet>sheet else "east")
	await _advance(2)
	if not _ok(sheet==q.sheet,"не найден нужный лист остатков"):return
	scene.menu_command("line_select",126)
	await _advance(3)
	if not _ok(q.chosen==126,"не выбран частично очищенный вагон"):return
	await _load_again("открытый список остатков")
	print("До загрузки № 127  ·  после загрузки № ",q.chosen+1)
	if not _ok(q.chosen==126 and q.sheet==sheet,"потерян выбранный вагон или лист"):return
	scene.menu_command("line_mark")
	await _advance(4)
	await _load_again("отмечен пропуск у № 127")
	_ok(d.marker==126 and scene.ui.page=="","не закреплена метка возврата")

func missing_first_pair()->bool:
	return not line.pieces.has(109) and not line.pieces.has(126)

func _finish_sparse()->void:
	# Историю можно вести с пропусками, отправление требует всей линии.
	await _cut(99)
	await _cut(65)
	await crossing.contact("лесной обход")
	if not _ok(crossing.stage()==3 and d.chapter.receiver==1 and d.chapter.crew_hold,"восстановление линии до расследования"):return
	# Вагон № 250 уже посещён. Перекличка также состоялась заранее.
	for route in [[126,109],[202,179],[235],[284,257],[382],[461]]:
		for i in route:
			if failed!="":return
			await _cut(i)
		if not _ok(crossing.ready() and not S.Chapter.may_start(d),"материалы для ответа"):return
		await crossing.contact("дальний выезд")
	if failed!="":return
	var order:=[]
	for turn in line.visits:order.append(turn.stage)
	if not _ok(order==[7,0,1,2,3,4,5,6,8,9] and not d.chapter.crew_hold,"повтор переклички"):return
	await _load_again("осталось освободить другие вагоны")
	await _cut(499)
	if failed!="":return
	await _out(499)
	await _key()
	_ok(crossing.stage()==10 and d.cleared<500 and scene.ui.page=="" and not d.won,"отправление в обход оставшегося льда")
	await _load_again("все ответы получены, состав остаётся на месте")

func _engine_first()->void:
	await _cut(499,true)
	await _out(499)
	await _key()
	await _no_power()
	if failed!="":return
	scene.menu_command("line_close")
	await _advance(3)
	await _leave_car(499)
	await _case_mount()
	if failed!="":return
	# Теперь отсылка к № 250 из схемы ворот запоминает кабину.
	var parked:Vector3=session.vehicle(machine).pos
	_press("dispatch")
	await _advance(3)
	scene.menu_command("line_gate")
	await _advance(3)
	if not _ok(q.known(249),"точка № 250 не пройдена по пути"):return
	scene.menu_command("line_visit",249)
	await _advance(30)
	if not _ok(d.riding<0 and C.index_at(player.position.z)==249 and q.vehicle()==machine and d.chapter.return_to==499,"выезд от машины к № 250"):return
	await _covered(249)
	await _open_gate()
	if failed!="":return
	await crossing._open("line_back")
	if not _ok(d.riding==machine and session.vehicle(machine).pos.distance_to(parked)<.01,"потеря машины у № 500"):return
	await _out(499)
	await _key()

func _post_first()->void:
	await _cut(249,true)
	await _out(249)
	await _post(249)
	if failed!="":return
	if not _ok(q.mode=="sample" and line.sample==249 and not line.drive,"у № 250 нужна карточка находки, без ключа локомотива"):return
	scene.menu_command("line_gate")
	await _advance(3)
	await _no_power()
	if failed!="":return
	if not _ok(not q.known(499),"локомотив был открыт раньше"):return
	scene.menu_command("line_visit",499)
	await _advance(12)
	if not _ok(scene.ui.page=="" and d.marker==499 and C.index_at(player.position.z)==249,"незнакомый участок отмечается на карте"):return
	await _case_mount()
	await _cut(499,true)
	await _out(499)
	await _key()
	await _open_gate()
	if failed!="":return
	await _key()

func _icy_mail()->void:
	# На старте с первым комбайном почтовый вагон ещё не закончен.
	# По связи можно вернуться к ручке и самому убрать лёд из-под трапа.
	var parked:Vector3=session.vehicle(machine).pos
	await crossing._open("line_visit")
	if not _ok(d.riding<0 and q.vehicle()==machine and C.index_at(player.position.z)==0,"нет выезда к замёрзшей почте"):return
	await _walk_inside(Vector3(3.43,.0,5.8))
	var unit=scene.route.cars[0]
	await _aim(unit.handle_pos())
	await _advance(14)
	_press("interact")
	await _advance(63)
	if not _ok(d.cars[0].get("open",false),"не открылась первая дверь"):return
	var kg:float=d.mined
	if not _ok(unit.ramp_blocked(),"ожидался лёд под первой ступенью"):return
	for action in 4:
		if failed!="" or not unit.ramp_blocked():break
		var point:Vector3=unit.get_ramp_obstacle()
		if not _ok(point!=Vector3.ZERO,"нет точки зацепа под ступенями"):return
		await _aim(point)
		await _advance(12)
		_press("primary")
		await _advance(71)
	if not _ok(not unit.ramp_blocked() and d.mined>kg,"ротор не освободил ступени"):return
	_stage_done("Освобождён трап у почты")
	await _case_inside(0)
	await _case_action(0)
	await _load_again("первое личное включение")
	await _leave_car(0)
	if failed!="":return
	await crossing._open("line_back")
	_ok(d.riding==machine and parked.distance_to(player.position)<.01,"обратная поездка из почты")

func _to_mail()->void:
	if failed!="":return
	if not _ok(line.doors and line.call_done and not S.Chapter.may_start(d) and crossing.stage()==0,"ранние ворота сдвинули расследование"):return
	if not _ok(q.mode=="call" and q.destination()==0 and line.visits.size()==1 and line.visits[0].stage==7,"после ключа нужен первый вагон"):return
	scene.menu_command("line_close")
	await _advance(4)
	await _leave_car(499)
	await _case_mount()
	await _held()
	await _load_again("локомотив до встречи в почте")
	if failed!="":return
	if d.cleared==0:await _icy_mail()
	else:await crossing.contact("из кабины № 500",499)
	if failed!="":return
	if not _ok(crossing.stage()==1 and d.chapter.first_log==[0] and d.riding==machine and d.chapter.return_to==-1,"нет возврата из почты"):return
	await _held()
	await _load_again("локомотив после первого выезда")
	await _held()
	if failed!="":return
	# Сначала ресторан, затем две муфты в обратном порядке. Один
	# открытый вагон сам по себе не даёт следующий личный ответ.
	await _cut(31)
	await _cut(20)
	if not _ok(crossing.stage()==1,"преждевременный звонок"):return
	await _cut(6)
	await crossing.contact("обратно в ресторан")
	if not _ok(crossing.stage()==2 and d.chapter.answer and d.riding==machine,"разговор из ресторана и обратная поездка"):return
	await _load_again("расследование продолжается")

func _execute(which:String)->void:
	mode=which
	folder="user://line_detours/"+which+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	session.save_path="user://crossing_108.sav" if which=="tablet" else "user://detour_crossing_003.sav"
	if which!="tablet" and "fresh" in OS.get_cmdline_user_args():session.save_path="user://first_vehicle.sav"
	if not _ok(scene.begin(true) and not session.from_backup,"нужна копия "+session.save_path):return
	session.save_path="user://line_detour_"+which+".sav"
	player=scene.player
	smelter=d.stations[0]
	q=scene.dispatch
	machine=d.riding
	cash_start=d.money-d.earned
	snapshots=[]
	var count_before:=checkpoint
	var checks_before:=checks
	if not _ok(machine>=4 and not d.won and not line.pieces.has(249) and not line.drive,"контрольная копия без ворот"):return
	_stage_done("Начало "+which)
	await _advance(15)
	if which=="tablet":
		await _tablet()
	else:
		if not _ok(d.cleared==(0 if "fresh" in OS.get_cmdline_user_args() else 3),"нужен старт до личных осмотров"):return
		if not _ok(crossing.stage()==0 and line.visits.is_empty() and not d.cars[0].get("open",false),"до первой встречи"):return
		if which=="engine":await _engine_first()
		else:await _post_first()
		await _to_mail()
		if failed=="" and which=="engine":await _finish_sparse()
	results.append({"name":which,"checks":checks-checks_before,"loads":checkpoint-count_before,"snapshots":snapshots,"error":failed})

func go()->void:
	graphical=false
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	goal=9
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.save_path="user://line_detours.cfg"
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	session=scene.run
	var args:=OS.get_cmdline_user_args()
	var plan:="all" if args.is_empty() else args[0]
	if plan not in ["all","engine","post","tablet"]:_fail("Ожидается engine, post, tablet или all")
	for kind in ["post","engine","tablet"]:
		if plan=="all" or plan==kind:await _execute(kind)
		if failed!="":break
	_release()
	Input.action_release("primary")
	var record:={"error":failed,"tests":results,"loads":checkpoint,"inventory":verifications,"checks":checks,"line":crossing.checks,
		"journal":crossing.book_ticks,"max_error":balance_err,"water":water_error}
	if plan.is_valid_identifier():
		var file:=FileAccess.open("user://line_detours_"+plan+("_fresh" if "fresh" in args else "")+".json",FileAccess.WRITE)
		file.store_string(JSON.stringify(record,"\t"))
		file.close()
	print("ОБЪЕЗД   ",checks," условий, ",checkpoint," загрузок, ",verifications," сверок сортов    ",balance_err)
	quit(0 if failed.is_empty() else 1)
