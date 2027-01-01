extends SceneTree
## Внешний сценарий для --main-pack. Открывает только свой тестовый слот.
## Пользовательский HOME должен быть изолирован. Запускать дважды на том
## же профиле, во второй раз с аргументом resume после --.
var checks:=0
var failures:=0
var game
const N:=[1,66,149,194,236,281,353,500]

func _initialize()->void:
	if not "halts_packaged" in OS.get_user_data_dir().replace("\\","/").split("/") or AudioServer.get_driver_name()!="Dummy":
		printerr("Требуются отдельный HOME с папкой halts_packaged и звуковой драйвер Dummy")
		quit(2)
		return
	_go.call_deferred()

func _test(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		push_error(what)
		failures+=1

func _go()->void:
	var resume:bool="resume" in OS.get_cmdline_user_args()
	if "audit" in OS.get_cmdline_user_args():
		_test(OS.get_user_data_dir().get_file()=="FrozenLine-Audit","Отдельная папка проверки")
	elif "preview" in OS.get_cmdline_user_args():
		_test(OS.get_user_data_dir().get_file()=="FrozenLine-Stations","Отдельная папка пробной версии")
	const TEST_FOLDER:="res://"+"tests/"
	_test(not FileAccess.file_exists(TEST_FOLDER+"halts_packaged.gd"),"Тесты остались снаружи")
	_test(not FileAccess.file_exists(TEST_FOLDER+"scene_sources.res"),"Рабочие фонограммы остались снаружи")
	for i in range(1,58):
		var filename:="broken" if i==57 else "v%02d"%i
		_test(not ResourceLoader.exists("res://audio/chapter/"+filename+".wav"),"Лишний клип "+filename)
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.run.save_path="user://halts_packaged.sav"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.voice=.94
	game.prefs.opts.music=.0
	game.audio.setup(game.prefs.opts,false)
	_test(game.begin(resume) and not game.run.from_backup,"Партия")
	if failures:
		quit(1)
		return
	var d:Dictionary=game.run.d
	if resume:
		_test(d.halts[7].visited and d.halts[7].help==1 and d.best==499,"Прогресс после перезапуска")
	else:
		d.best=499
	var n:=2
	for i in N.size():
		var file:="res://station/models/stop_%03d.scn"%N[i]
		_test(ResourceLoader.exists(file),"Модуль "+file)
		game.travel(N[i]-1)
		for j in 12:await process_frame
		var town=game.route.land.halt
		_test(town!=null and town.zone==i,"Станция %d"%N[i])
		if not town:continue
		n+=town.residents.size()
		_test(town.yard.props.size()>1,"Предметы %d"%i)
		_test(town.residents.size()==[2,6,8,3,7,5,6,5][i],"Смена %d"%i)
		if i==2:
			_test(town.yard._standstill.collision_layer==1,"Дрезина")
		for fx in ["yard_vent0","yard_reverse","yard_hook","yard_test"]:game.audio.cue(fx)
	_test(n==44,"Жители")
	var tape=game.chapter.sound
	tape.frame("hood",2.63,[],true)
	tape.emit("broken")
	tape.emit("v01")
	_test(not tape.saved.has("v01") and not tape.saved.has("broken"),"Исходники голосов не запрашиваются")
	if not resume:
		d.halts[7].visited=true
		d.halts[7].help=1
		_test(game.save_game(),"Запись")
	tape.hush()
	# При ускоренном --fixed-fps поток Dummy доигрывает свой буфер уже
	# за пределами последнего графического кадра. Освобождаем каналы явно.
	game.audio.set_process(false)
	for player in game.audio.pool+game.audio.loops.values()+[game.audio.music,tape.beds]+tape.pools:
		player.stop()
		player.stream=null
	game.queue_free()
	for j in 12:
		await process_frame
		OS.delay_msec(8)
	print("HALTS_PACKAGED · ",checks," проверок · ошибок ",failures," · жителей ",n," · повтор ",resume)
	quit(1 if failures else 0)
