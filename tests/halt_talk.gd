extends "res://tests/halts_run.gd"
## Жители двора, новые вопросы и видимость. Отдельный профиль,
## постановочный ракурс. Включение, чтение и уход — в самой игре.
const Voices=preload("res://station/stops/yard_talk.gd")
var groups:=0
var count_names:=0

func _go()->void:
	var name:="%dx%d"%[root.size.x,root.size.y] if render else "logic"
	profile="user://halt_talk/"+name+"/"
	folder="res://.cache/halt_talk/"+name+"/"
	for k in [profile,folder]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(k))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.scale=1.
	game.configure()
	run.save_path=profile+"talk.sav"
	expect(game.begin(false),"Начало")
	await step(12)
	for n in 8:
		game.travel(H.SPOTS[n],-1,true)
		await step(6)
		_bind()
		_check_words(n)
		for j in Voices.EXCHANGES[n].size():
			await _listen(n,j)
		if n==1:await _block()
		if failures:break
	expect(count_names==13,"Три основных и десять второстепенных жителей")
	if not failures:_questions()
	if failures>0:await shot("failure")
	print("HALT_TALK mode=",name," checks=",checks," groups=",groups," failures=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _check_words(n:int)->void:
	for who in H.CONTACTS[n]:
		count_names+=1
		expect(who in H.roster(n),"Списки жителей "+who)
		if who not in ["timur","vera"]:expect(not Places.question(who,halt.state,run.d).is_empty(),"Есть вопрос "+who)
	for group in Voices.EXCHANGES[n]+[Voices.SECOND[n]]:
		for row in group:
			expect(row[0] in H.ROSTER[n] and not row[1].is_empty(),"Собеседник "+row[0])
			expect(game.ui.length(row[1],18,game.ui.heavy)<game.ui.size.x*.62,"Ширина реплики "+row[0])
	for who in H.ROSTER[n]:
		var background:bool=who not in H.CONTACTS[n]
		expect(background==Places.LOCAL.has(who),"Верная роль "+who)
		if background:
			game.ui.page="map"
			game.ui.group=4
			game.ui.stop_index=n
			game.ui._action("stop_pin",who)
			expect(run.d.halt_pin.is_empty(),"Фоновый житель не становится обязательной целью")
			game.ui.page=""

func _listen(n:int,j:int)->void:
	if failures:return
	var lines:Array=Voices.EXCHANGES[n][j]
	var talk=Voices.new()
	halt.conversation=talk
	for k in Voices.EXCHANGES[n].size():
		if k!=j:talk.heard[k]=true
	var who:String=lines[0][0]
	game.prefs.opts.hints=n%2==0
	run.d.objective=n%4<2
	if not await focus(who):return
	var book:Dictionary=halt.state.seen.duplicate(true)
	var old:float=run.d.earned
	await step(43)
	if not expect(talk.current()==lines[0],"Видна реплика "+who+" из "+str(player.position-halt.global_position)+" · "+str(talk.current())):return
	if render:
		await shot("%d_%s"%[n,who])
		var area:Rect2=game.ui.caption_area
		expect(area.has_area() and area.end.y<game.ui.size.y-123. and area.position.x>0.,"Реплика выше действия")
	if n==1 and j==0:
		press("hint")
		game.prefs.opts.hints=true
		await step(3)
		expect(not run.d.objective and talk.current()==lines[0],"Клавиша подсказок не выключает субтитры")
		press("map")
		var delay:float=talk.delay
		await step(36)
		expect(game.ui.page=="map" and delay==talk.delay,"Карта останавливает беседу")
		game.close_menu()
		await step(ceili(delay*60.)+4)
		expect(talk.current()==lines[1],"Ответ собеседника")
	expect(book==halt.state.seen and old==run.d.earned,"Случайный разговор не меняет дело или кассу")
	if n==0:
		if not await focus(who):return
		press("interact")
		await process_frame
		expect(talk.current().is_empty() and game.ui.page=="dialogue","Ручной разговор важнее фонового")
		await answer("leave")
	else:
		player.warp(halt.global_position+Vector3(8.,.06,2.),.0,.0)
		await step(3)
		expect(talk.current().is_empty(),"Разговор не уезжает с игроком")
	game.prefs.opts.hints=true
	run.d.objective=true
	groups+=1

func _block()->void:
	if failures:return
	var talk=Voices.new()
	halt.conversation=talk
	if not await focus("cook"):return
	var person=halt.residents.cook.person
	var group:=[["cook",""]]
	expect(talk._visible(group,halt,player),"До преграды")
	var wall:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(.34,.34,.34)
	wall.add_child(shape)
	game.add_child(wall)
	wall.global_position=(person.head.global_position+player.camera.global_position)*.5
	await step(2)
	expect(not talk._visible(group,halt,player),"Сквозь стену диалог не начинается")
	wall.queue_free()
	await step(2)
	expect(talk._visible(group,halt,player),"После преграды")
	run.d.chapter.line.offline=true
	run.d.chapter.line.screen="gates"
	await step(44)
	expect(talk.current().is_empty() and H.quiet(run.d),"Пауза местных реплик")
	run.d.chapter.line.offline=false
	run.d.chapter.line.screen=""

func _questions()->void:
	var local=game.route.local
	var old:Dictionary=run.d.chapter.duplicate(true)
	for stage in [0,1,2,3,6]:
		run.d.chapter.line.done=stage
		for who in ["vera","timur"]:
			var condition:bool=stage>=(1 if who=="vera" else 2)
			local.open(who)
			expect(local.reply("return_question")==condition,"Вопрос только после знакомства с фактом "+str(stage)+" "+who)
			if condition:
				expect(local.reply("again"),"Разговор можно продолжить")
			expect(local.reply("leave"),"Разговор можно закончить")
	run.d.chapter=old
