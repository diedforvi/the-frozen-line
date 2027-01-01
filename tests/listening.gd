extends "res://tests/chapter_flow.gd"
## Монтажные пробы. Синхронно с --write-movie и --fixed-fps 60. Только Dummy.
## Сцена и контакты идут через режиссёра в игре, точки входа заданы.
const SPANS={"hood":4.05,"note":2.46,"level":3.86,"boxes":4.38,"bell":2.05,
	"cabinet":4.92,"dial":4.89,"lid":3.23,"pull":1.66,"lamp":4.28,"meter":2.27,
	"patch":3.25,"tape":6.24,"glass":4.25,"ribbon":6.82,"quiet":13.55,"spool":6.93,"stairs":8.51}
var device:=0
var record:=AudioEffectRecord.new()
var clips:=0

func go()->void:
	if args.size()<2 or not args[0].is_valid_identifier() or AudioServer.get_driver_name()!="Dummy":
		printerr("Только --audio-driver Dummy, затем -- имя_опыта hood note …")
		quit(2)
		return
	_setup("listening")
	var root_dir:="user://listening/"+args[0]+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))
	folder=root_dir
	run.save_path=folder+"listen.sav"
	scene.prefs.save_path=folder+"prefs.cfg"
	scene.prefs.opts.autosave=false
	scene.prefs.opts.music=.0
	if "legacy" in args:scene.prefs.opts.voice=.94
	if "silent" in args:scene.prefs.opts.voice=.0
	scene.audio.setup(scene.prefs.opts,false)
	scene.audio.music.stop()
	scene.begin()
	Engine.max_fps=60
	var v:Dictionary=run.d.chapter
	v.ribbon=true
	Ch.finish(run.d,"switch",false)
	for i in [6,20,52]:Ch.expose(run.d,i,"bot")
	Ch.finish(run.d,"phone",false)
	run.d.chapter.receiver=1
	Ch.finish(run.d,"exchange",false)
	v.radio=[]
	await frames(9)
	device=AudioServer.get_bus_index("Master")
	AudioServer.add_bus_effect(device,record)
	print(ProjectSettings.globalize_path(folder))
	for name_tag in args.slice(1):
		if name_tag in ["silent","legacy"]:continue
		if not SPANS.has(name_tag):
			check(false,"Неизвестный фрагмент "+name_tag)
			break
		await _record(name_tag)
		if bad:break
	print("LISTEN clips=",clips," errors=",bad)
	AudioServer.remove_bus_effect(device,AudioServer.get_bus_effect_count(device)-1)
	await _end_run()

func _record(tag:String)->void:
	var film:=""
	for id in Cuts.FILMS:
		if tag in Cuts.FILMS[id]:film=id
	if m.cinematic:m.skip()
	if ui.page!="":scene.close_menu()
	m.start(film,true)
	if not m.cinematic:
		check(false,"Не запущен повтор "+film)
		return
	m._take(Cuts.FILMS[film].find(tag))
	m.sound.hush()
	m.just_opened=true
	record.set_recording_active(true)
	var start:=Time.get_ticks_msec()
	var step:=0
	for k in 1300:
		await process_frame
		if m.shot!=tag or m.now>=SPANS[tag]:break
		if graphic and "screens" in args[0] and m.now>float(step)*.16:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(folder+tag+"%03d.jpg"%roundi(m.now*100.),.91)
			step+=1
	record.set_recording_active(false)
	var sec:float=(Time.get_ticks_msec()-start)*.001
	await frames(3)
	var wave:=record.get_recording()
	check(wave!=null,"Пустая запись "+tag)
	if wave:
		print(tag," кадр ",m.now," с · время ",sec," с · запись ",wave.get_length()," с")
		check(absf(wave.get_length()-SPANS[tag])<.19,"Звук идёт в темпе игры "+tag)
		check(wave.save_to_wav(ProjectSettings.globalize_path(folder+tag+".wav"))==OK,"Выгрузка микса")
		clips+=1
