extends "res://tests/chapter_flow.gd"
## Монтаж для проверки движений и звука. Ключи кадров через --.
## Проигрывание средствами игры на реальной скорости либо --write-movie.
func go():
	_setup("sample")
	scene.prefs.opts.autosave=false
	scene.prefs.opts.music=.0
	scene.prefs.opts.quality=2
	check(AudioServer.get_driver_name()=="Dummy" or OS.has_feature("movie"),"внутреннее устройство")
	if bad:
		await _end_run()
		return
	scene.audio.setup(scene.prefs.opts,false)
	scene.audio.music.stop()
	scene.begin()
	if args.has("carved"):
		args.erase("carved")
		var file=FileAccess.open("user://chapter_play_mine_film_64.sav",FileAccess.READ)
		if not file:
			printerr("Сначала выполните chapter_play в тестовом профиле")
			quit(2)
			return
		file.seek(4)
		var prev:Dictionary=file.get_var(false)
		run.d.best=31
		scene.travel(31)
		run.d.ice[0]=prev.ice[0]
		run.d.progress[0]=prev.progress[0]
		print("Использована выемка ",run.d.progress[0])
	var v:Dictionary=run.d.chapter
	v.ribbon=true
	Ch.finish(run.d,"switch",false)
	for i in [6,20,52]:Ch.expose(run.d,i,"bot")
	Ch.finish(run.d,"phone",false)
	run.d.chapter.receiver=1
	Ch.finish(run.d,"exchange",false)
	v.radio=[]
	await frames(9)
	var original:float=run.d.elapsed
	var current:=""
	var stamp:=Time.get_ticks_usec()
	var prev:=Engine.get_process_frames()
	var clip:=Engine.get_process_frames()
	var missing:=0
	var seen_frames:=0
	for shot in args:
		var film:=""
		for id in Cuts.FILMS:
			if shot in Cuts.FILMS[id]:film=id
		if film=="":
			check(false,"нет такого плана "+shot)
			continue
		if not m.cinematic or current!=film:
			m.reset()
			v.film={}
			m.start(film,true)
			current=film
		if m.shot!=shot:m._take(Cuts.FILMS[current].find(shot))
		print("План ",shot,"   ",Engine.get_process_frames(),"   ",Time.get_ticks_usec()-stamp)
		var prev_t:float=m.now
		while m.cinematic and m.shot==shot:
			await process_frame
			if m.cinematic and m.shot==shot and m.now-prev_t>.051:missing+=1
			seen_frames+=1
			prev_t=m.now
		check(Engine.get_process_frames()>prev+3,shot+" отыгран")
		prev=Engine.get_process_frames()
	print("Стоп ",Engine.get_process_frames(),"    ",Time.get_ticks_usec()-stamp," мкс   ",prev-clip," кадров, из них длинных ",missing)
	check(absf(run.d.elapsed-original)<.22,"время в повторах")
	check(seen_frames>0,"отрендерены кадры")
	await _end_run()
