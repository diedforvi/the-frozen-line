extends "res://tests/end_to_end.gd"
## Перенос настоящих записей 1.4.0, снятых на ограждении у локомотива.
## Файлы user://earlier/ создаются копированием. В этих пробах запись
## идёт только в другой слот. Не используем журнал и тестовые выплаты.
const SLOTS:={"before":0,"hold":0,"switch":1,"phone":2,"exchange":3,"freed":3,"won":3}
var checks:=0
var rows:=[]
var history:=[]
var feed:=-1
var old_slot:=""

func _fail(reason:String)->void:
	# Файл может отсутствовать ещё до первой загрузки игрока.
	if failed=="":failed=reason

func require(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:_fail(old_slot+" · "+msg)
	return ok

func _read(which:String)->Dictionary:
	var file:=FileAccess.open("user://earlier/"+which+".sav",FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="FRZN":return {}
	return file.get_var(false)

func _take(which:String)->void:
	if failed!="":return
	old_slot=which
	var origin:=_read(which)
	if not require(not origin.is_empty() and not origin.chapter.has("line"),"нужна копия 1.4.0"):return
	session.save_path="user://earlier/"+which+".sav"
	if not require(scene.begin(true) and not session.from_backup,"не прочитана основная запись"):return
	session.save_path="user://transit_"+which+".sav"
	player=scene.player
	smelter=session.d.stations[0]
	if session.d.riding>=0:machine=session.d.riding
	else:machine=5
	var d:Dictionary=session.d
	for key in ["money","sold","mined","production","processed","melted","earned","riding","trips","progress","lit","cleared","won","ride_played","vehicles","bag","tools"]:
		if not require(d[key]==origin[key],"изменено "+key):return
	for key in ["answer","ribbon","panel","exchange","receiver","return_to","parked","first_log","skipped","trace"]:
		if not require(d.chapter[key]==origin.chapter[key],"потерян прежний ответ "+key):return
	_inventory()
	var stage:int=crossing.stage()
	if not require(stage==SLOTS[which] and S.Chapter.valid(d.chapter),"этап при переносе"):return
	if not require(S.Chapter.may_start(d)==d.won,"сохранение прежней победы"):return
	if not require(scene.ui.page=="" and not scene.chapter.cinematic,"внезапный запуск меню"):return
	for i in crossing.api.RouteLine.OBJECTS:
		if origin.progress.get(i,.0)>=1.:
			require(d.chapter.line.pieces.has(i),"не перенесён предмет с № %03d"%(i+1))
	await _advance(20)
	await _check_save()
	if failed!="":return
	if not require(_read(which)==origin,"перезаписан исходный файл"):return
	rows.append({"slot":which,"cleared":d.cleared,"step":stage,"before":d.chapter.return_to,
		"hold":d.chapter.crew_hold,"waiting":crossing.api.waiting(session.d,499),
		"cab":d.riding,"earned":d.earned,"mined":d.mined,"pieces":d.chapter.line.pieces.size()})
	print("Перенос ",which,"   ",session.d.cleared,"/500    этап ",stage,"   прицел ",player.position)

func _try_edge()->void:
	if failed!="":return
	var stage:int=crossing.stage()
	await _approach(499)
	if failed!="":return
	var initial:float=session.d.mined
	var frames_count:int=await crossing.push(499)
	if failed!="":return
	var kg:float=session.d.mined-initial
	require(kg>.001,"не удалось снять доступную часть")
	require(crossing.api.waiting(session.d,499),"оставшаяся защита")
	require(session.d.cleared==499 and not session.d.won,"обход линии")
	require(crossing.stage()==stage and session.d.riding==machine,"самопроизвольное переключение")
	await _check_save()
	if failed!="":return
	require(crossing.api.waiting(session.d,499),"защита потерялась при загрузке")
	var guard:float=session.d.mined
	Input.action_press("primary")
	await _advance(80)
	Input.action_release("primary")
	require(absf(session.d.mined-guard)<.001 and session.d.cleared==499,"потеря защиты при повторном ударе")
	print("Повторная попытка   ",frames_count," тактов    ",kg," кг    защита после загрузки")

func _restore_driver()->void:
	if session.d.chapter.return_to<0 or failed!="":return
	await crossing._open("line_back")
	if failed!="":return
	if not require(C.index_at(player.position.z)==499 and session.d.chapter.return_to==-1,"нет возврата по старому адресу"):return
	if session.d.riding<0:await _case_mount()
	require(session.d.riding==machine,"не вернулись в машину у № 500")

func _gate_first()->void:
	if failed!="":return
	if not require(session.d.cleared==500 and crossing.stage()==3,"нет старого доступа к кабине"):return
	# Игрок старой версии идёт прямо к уже расчищенному ключу. Это
	# первое действие в новой партии, без предварительного вызова по C.
	if session.d.riding>=0:
		_press("interact")
		await _advance(20)
	_press("map")
	await _advance(10)
	scene.ui._action("map_aim",499)
	scene.ui._action("move",499)
	await _advance(25)
	await _case_inside(499)
	if failed!="":return
	var base:=Vector3(0.,0.,-499.*C.STEP)
	await _walk_inside(base+Vector3(.0,.94,-6.44))
	await _aim(base+L.IGNITION)
	await _advance(20)
	_press("interact")
	await _advance(5)
	if not require(not session.d.won and scene.ui.page=="line" and scene.dispatch.mode=="gates","поворот ключа мимо ворот"):return
	await crossing.play("gates")
	if failed!="":return
	if not require(crossing.stage()==3 and session.d.chapter.line.call_done and session.d.chapter.line.doors,"отдельная перекличка"):return
	await _check_save()
	if failed!="":return
	await _aim(base+L.IGNITION)
	await _advance(20)
	_press("interact")
	await _advance(5)
	if not require(not session.d.won and scene.ui.page=="line" and crossing.stage()==3,"пуск без оставшихся ответов"):return
	scene.menu_command("line_close")
	await _advance(4)
	await _leave_car(499)

func _finish()->void:
	if failed!="" or session.d.won:return
	await _restore_driver()
	if failed!="":return
	if session.d.cleared==499:
		await _all()
	else:
		while failed=="" and crossing.ready():
			await crossing.contact("после переноса")
	if failed!="":return
	if not require(crossing.stage()==10 and session.d.cleared==500 and session.d.chapter.return_to<0,"линия до ключа"):return
	await _cabin()
	if failed!="":return
	if not require(session.d.won and session.d.ride_played and not session.from_backup,"нет свободной игры"):return
	# В старой партии первые шаги уже могли состояться. История после
	# обновления содержит только оставшиеся ответы, без повторных выплат.
	var line:Dictionary=session.d.chapter.line
	feed=line.first
	for item in line.visits:history.append(item.stage)
	var expected:=range(SLOTS[old_slot],10)
	if "gate_first" in OS.get_cmdline_user_args():
		expected.erase(7)
		expected.push_front(7)
	require(history==expected,"последовательность ответов после переноса")
	require(feed==(1 if "right" in OS.get_cmdline_user_args() else 0),"выбор фидера после загрузки")
	require(line.call_done and line.doors and line.credits and line.held.is_empty(),"линия, ворота и эпилог после загрузки")
	require(crossing.book_ticks==0 and story_jumps==0,"непредвиденный переход через журнал")

func go()->void:
	graphical=false
	folder="user://through_return/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	session=scene.run
	scene.prefs.save_path="user://through_return.cfg"
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	goal=9
	var args:=OS.get_cmdline_user_args()
	var plan:="check" if args.is_empty() else args[0]
	if plan=="check":
		for which in SLOTS:
			await _take(which)
			if failed!="":break
	elif plan=="cable":
		await _take("before")
		await _try_edge()
	elif plan=="gate_first":
		await _take("freed")
		await _gate_first()
		await _finish()
	elif plan in SLOTS:
		await _take(plan)
		await _finish()
	else:_fail("Ожидается check, cable, gate_first или имя стадии 1.4")
	_release()
	Input.action_release("primary")
	var result:={"mode":plan,"checks":checks,"loads":checkpoint,"inventory":verifications,"max_error":balance_err,"water_error":water_error,
		"slots":rows,"history":history,"feed":feed,"actions":crossing.events,"journal_frames":crossing.book_ticks,"line_entries":crossing.panel_entries,"jumps":story_jumps,"movement":line_midpoint,"error":failed}
	if plan.is_valid_identifier():
		var file:=FileAccess.open(folder+plan+".json",FileAccess.WRITE)
		file.store_string(JSON.stringify(result,"\t"))
		file.close()
	print("Перенос 1.4   ",checks," условий   ",checkpoint," загрузок    ",verifications," сверок сортов    ",balance_err)
	if failed!="":printerr("СБОЙ ",failed)
	quit(0 if failed.is_empty() else 1)
