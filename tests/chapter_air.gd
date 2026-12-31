extends "res://tests/chapter_flow.gd"
## Очередь рации на сохранении и повтор записи. События здесь подаются
## напрямую, от первого проданного литра до эфира проверяет chapter_play.
func _play_for(t:float)->void:
	var limit:=ceili(t*60)
	await frames(limit)

func go():
	_setup("air"+str(root.size.y))
	scene.prefs.opts.music=.0
	if AudioServer.get_driver_name()=="Dummy":scene.audio.setup(scene.prefs.opts,false)
	scene.begin()
	await frames(9)
	var channel=m.channel
	var v:Dictionary=run.d.chapter
	Ch.offer(run.d,"water")
	await _play_for(3.21)
	var elapsed:float=v.cursor
	check(elapsed>1.91 and channel.current=="water","идёт разговор о воде")
	channel.reprioritize(run.d,"far")
	await _play_for(.63)
	check(v.radio==["far","water"] and v.pending.water==elapsed,"радио сохранено при новом вызове")
	var saved:Dictionary=v.duplicate(true)
	check(scene.save_game() and scene.begin(true),"сохранение в эфире")
	v=run.d.chapter
	check(saved==v and Ch.valid(v),"сохранены позиции")
	for j in 400:
		if channel.current=="water":break
		await process_frame
	print("Прерывание %.3f, продолжение %.3f, %s"%[elapsed,v.cursor,channel.current])
	check(channel.current=="water" and v.cursor>elapsed and v.cursor<elapsed+.06,"продолжение с той же фразы")
	_key(KEY_J)
	await frames(7)
	check(ui.page=="casebook" and v.echoes==["far"],"до окончания второй разговор не показываем")
	if graphic:await see("first")
	saved=v.duplicate(true)
	var clock:float=run.d.elapsed
	var cash:float=run.d.money
	await action("case_air",0)
	await action("case_listen","far")
	await _play_for(1.38)
	check(m.readback=="far" and m.listen_at>1.,"чтение в журнале")
	if graphic:await see("far")
	check(cash==run.d.money and v==saved and run.d.elapsed==clock,"эфир без последствий")
	_key(KEY_J)
	await frames(11)
	check(ui.page=="" and m.readback=="" and v.cursor>saved.cursor,"вернулись к прерванной беседе")
	await _play_for(11.45)
	check(v.echoes==["far","water"] and v.radio.is_empty(),"два события")
	_key(KEY_J)
	await action("case_air",1)
	await action("case_listen","water")
	await _play_for(2.78)
	if graphic:await see("water")
	check(m.readback=="water","можно послушать оплату")
	await action("case_air",0)
	check(m.readback=="" and ui.call_page==0,"остановка на смене записи")
	await action("case_pick",0)
	check(ui.call_page<0 and ui.case_index==0,"вернулись к делу")
	_key(KEY_J)
	check(scene.save_game() and scene.begin(true),"сохранение после прослушивания")
	await frames(4)
	check(run.d.chapter.echoes==["far","water"] and run.d.chapter.radio.is_empty(),"история не повторяет сообщения")
	Ch.offer(run.d,"water")
	check(run.d.chapter.radio.is_empty(),"первый перевод не повторяется")
	# Dummy обслуживается по системному времени. При ускоренном --fixed-fps
	# восемь графических тактов могут закончиться раньше блока аудиодрайвера.
	scene.set_process(false)
	scene.set_physics_process(false)
	scene.audio.disabled=true
	m.sound.hush()
	for player in scene.audio.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	var released:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-released<130:await process_frame
	await _end_run()
