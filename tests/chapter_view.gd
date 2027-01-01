extends "res://tests/ui_game.gd"
## Просмотр контрольных кадров через живой интерфейс. Задаёт время
## и флаги, не служит доказательством самостоятельного прохождения.
const Cuts=preload("res://story/sequence.gd")
const Ch=preload("res://core/chapter.gd")
var m
var args:=OS.get_cmdline_user_args()

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()!="headless":DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	go.call_deferred()

func go():
	var where:="take"
	for a in args:
		if a.begins_with("out="):where=a.substr(4).validate_filename()
	folder="res://.cache/contact140/views/"+where+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	m=scene.chapter
	run.save_path="user://chapter_take.sav"
	scene.prefs.opts.motion=not args.has("still")
	scene.prefs.opts.quality=2
	if args.has("low"):scene.prefs.opts.quality=0
	scene.prefs.apply(root)
	await frames(4)
	scene.begin()
	run.d.chapter=Ch.fresh()
	scene.set_process(false)
	var d:Dictionary=run.d
	var v:Dictionary=d.chapter
	# Для сопоставимых планов можно взять форму первой выемки из испытания.
	if "carved" in args:
		var file=FileAccess.open("user://chapter_play_mine_film_64.sav",FileAccess.READ)
		if not file:quit(2);return
		file.seek(4)
		var prev:Dictionary=file.get_var(false)
		d.best=31
		scene.travel(31)
		d.ice[0]=prev.ice[0]
		d.progress[0]=prev.progress[0]
		print("Выемка ",d.progress[0])
	elif "clean" in args:d.progress[0]=1.
	print("Окно ",root.size,"   холст ",ui.size,"   ",RenderingServer.get_video_adapter_name())
	for a in args:
		if "@" not in a:continue
		var id:=a.get_slice("@",0)
		var percentage:=int(a.get_slice("@",1))
		var slug:="%s_%03d"%[id,percentage]
		if id=="hud" or id=="book":
			m.reset()
			v=Ch.fresh()
			d.chapter=v
			v.introduced=true
			if percentage>=1:v.ribbon=true
			if percentage>=2:Ch.finish(run.d,"switch",false)
			if percentage>=3:
				for n in [6,20]:Ch.expose(d,n,"bot")
				Ch.finish(d,"phone",false)
			if percentage>=4:
				Ch.expose(d,65,"bot")
				v.receiver=1
				Ch.finish(d,"exchange",false)
			if id=="book":scene.open_menu("casebook",percentage-1)
			else:
				scene.close_menu()
				if percentage==2:m.channel.caption=m.channel.LINES.water[1]
				scene.route.sync(scene.player.position,.1,true)
			await snap(slug)
			continue
		var which:=""
		for key in Cuts.FILMS:
			if id in Cuts.FILMS[key]:which=key
		if which=="":continue
		if not m.cinematic or which!=m.f.id:
			m.reset()
			v.film={}
			v.introduced=true
			v.ribbon=true
			if which!="intro":Ch.finish(d,"switch",false)
			if which in ["phone","exchange"]:
				for n in [6,20,52]:Ch.expose(d,n,"bot")
				Ch.finish(d,"phone",false)
			if which=="exchange":
				v.receiver=1
				Ch.finish(d,"exchange",false)
			m.start(which,true)
		if not m.cinematic:
			check(false,"нет сцены "+which)
			continue
		m._take(Cuts.FILMS[which].find(id),Cuts.TIME[id]*percentage*.01)
		for j in 5:
			m.update(.0)
			await frames(1)
		check(m.screen!=null and m.screen.world_3d!=scene.route.get_world_3d(),"независимая сцена")
		if DisplayServer.get_name()!="headless":
			await snap(slug)
			check(ui.caption_area.end.y<=ui.size.y-.06*ui.size.y,"текст помещается "+slug)
		print(slug," ",m.screen.size," ",m.now," ",ui.caption_area," ",ui.buttons.size())
	scene.queue_free()
	await frames(8)
	print("Снимков ",screenshot_count,"    Проверок ",good,"    Ошибок ",bad)
	quit(0 if bad==0 else 1)
