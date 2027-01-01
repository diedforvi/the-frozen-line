extends SceneTree
## Каждый этап запускается в новом процессе с рабочими звуковыми дорожками.
## Готовых сохранений в начале нет. Используются обычные слоты и обработчик
## закрытия окна. Выход по лимиту кадров пропустил бы этот обработчик.
const NOTE="user://reopen_probe.dat"
var scene
var mode:=""
var checks:=0

func _initialize()->void:
	var path:=OS.get_user_data_dir().replace("\\","/")
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" or not "/.cache/qa-" in path or not "/chapter_reopen_" in path or args.size()!=1 or args[0] not in ["speak","resume","ice","finish"]:
		printerr("Требуется новый тестовый профиль --isolated chapter_reopen_… и режим проверки")
		quit(2)
		return
	mode=args[0]
	call_deferred("_probe")

func _check(value:bool,reason:String)->bool:
	checks+=1
	if not value:
		printerr("Ошибка при повторном входе · ",mode," · ",reason)
		quit(3)
	return value

func _snapshot()->Dictionary:
	var c=scene.chapter
	var d:Dictionary=scene.run.d
	return {"id":mode,"shot":c.shot if c.cinematic else "","time":c.now if c.cinematic else 0.,
		"line":c.caption if c.cinematic else [],"elapsed":d.elapsed,"money":d.money,
		"bag":d.bag,"radio":d.chapter.radio,"cursor":d.chapter.cursor,"film":d.chapter.film}

func _exit()->void:
	var f:=FileAccess.open(NOTE,FileAccess.WRITE)
	f.store_var(_snapshot())
	f.close()
	print("Сеанс ",mode," · время плана ",scene.chapter.now," · в игре ",scene.run.d.elapsed)
	if mode=="finish":scene.menu_command("quit")
	else:scene.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	if not _check(scene.pause_lock and scene.audio.disabled,"закрытие"):return
	if not _check(scene.slots.latest().size()==1,"один маршрут"):return
	print("Проверок ",checks," · выход со звуком")
	await create_timer(2.).timeout
	_check(false,"выход не завершился")

func _silent()->bool:
	var sound=scene.chapter.sound
	for code in sound.saved:
		if code=="broken" or (code.begins_with("v") and code.substr(1).is_valid_int()):return false
	for j in [0,1]:
		if sound.pools[j].playing or sound.pools[j].stream!=null:return false
	return true

func _start()->void:
	if not _check(scene.slots.latest().is_empty() and not FileAccess.file_exists(NOTE),"нужно свободное место для проверки"):return
	scene.menu_command("new")
	if not _check(scene.chapter.cinematic and scene.chapter.shot=="hood","вступление"):return
	for t in 3300:
		await process_frame
		if scene.chapter.shot=="stairs" and scene.chapter.now>=1.65:break
	var bed=scene.chapter.sound.beds
	if not _check(bed.playing and _silent() and scene.chapter.now<2.1,"фон без голоса при закрытии"):return
	if not _check(scene.chapter.caption.size()==5 and scene.chapter.caption[4]=="v37","субтитры в момент закрытия"):return
	print("Позиция фона перед закрытием ",bed.get_playback_position())
	await _exit()

func _load()->void:
	if not _check(scene.slots.latest().size()==1 and FileAccess.file_exists(NOTE),"ожидается прежний маршрут"):return
	var f:=FileAccess.open(NOTE,FileAccess.READ)
	var before:Dictionary=f.get_var()
	f.close()
	if not _check(before.id=={"resume":"speak","ice":"resume","finish":"ice"}[mode],"порядок запусков"):return
	scene.menu_command("load")
	var c=scene.chapter
	if not _check(scene.playing and not scene.run.from_backup,"основное сохранение"):return
	var after:=_snapshot()
	for k in before:
		if k!="id" and not _check(before[k]==after[k],"расхождение "+k):return
	if mode=="finish":
		if not _check(not c.cinematic and scene.ui.page=="" and scene.run.d.chapter.introduced,"возврат к двери"):return
		if not _check(scene.run.d.chapter.skipped==["intro"],"единственный пропуск"):return
		for i in 12:await process_frame
		if not _check(scene.run.d.elapsed>before.elapsed,"ход времени"):return
		await _exit()
		return
	if not _check(c.cinematic and c.paused and c.loaded and c.shot=="stairs","пауза в нужном плане"):return
	for i in 25:await process_frame
	if not _check(_snapshot()==after and _silent(),"пауза реплики и экономики"):return
	scene.menu_command("resume")
	for i in 8:await process_frame
	if not _check(c.cinematic and not c.paused and c.now>before.time,"продолжение"):return
	var player=c.sound.beds
	if not _check(player.playing and _silent() and c.caption==before.line,"продолжение той же реплики без голоса"):return
	var position:float=player.get_playback_position()
	var error:float=absf(position-fposmod(c.now*player.pitch_scale,player.stream.get_length()))
	print("Продолжение фона ",position," · ошибка ",error)
	if not _check(position>.5 and error<.19,"фон должен идти с прежнего места"):return
	if mode=="resume":
		scene.menu_command("pause")
		for i in 8:await process_frame
		if not _check(c.paused and player.stream_paused,"паузу принял микшер"):return
	else:
		scene.menu_command("skip")
		for i in 45:await process_frame
		if not _check(not c.cinematic and scene.ui.page=="" and scene.run.d.elapsed>.0,"игра после пропуска"):return
	await _exit()

func _probe()->void:
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	for i in 15:await process_frame
	if not _check(scene.ui.page=="title" and not scene.audio.disabled and not scene.test_mode,"обычный запуск"):return
	if mode=="speak":await _start()
	else:await _load()
