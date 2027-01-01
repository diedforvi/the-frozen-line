extends "res://tests/halts_run.gd"
## Беседы о соседях. Доход, счётчик дел, доступ к ответу и положение
## механизмов не зависят от того, кто попался игроку во дворе.
const Voices=preload("res://station/stops/yard_talk.gd")
const VISITS:=[
	[0,"stoker","lida"],[1,"stacker1","egor"],[2,"vendor","sonya"],
	[2,"granny","raya"],[2,"boy","anton"],[3,"welder","grisha"],
	[4,"crane","asya"],[4,"miner1","marat"],[5,"observer","tamara"],
	[6,"seamstress","zoya"],[7,"boatman","arkady"]]
var total:=0
var local:
	get:return game.route.local

func _go()->void:
	resume=args.has("resume")
	var tag:="%dx%d"%[root.size.x,root.size.y] if render else "logic"
	profile="user://halt_neighbours/"+tag+"/"
	folder="res://.cache/halt_neighbours/"+tag+("/again/" if resume else "/first/")
	for p in [profile,folder]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(p))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.caption_scale=1.35
	game.prefs.opts.sound=.0
	game.configure()
	if not resume:
		expect(game.begin(),"Начало")
		await _listen()
	for i in VISITS.size():
		if failures:break
		await _pair(i)
	if not failures:
		await _by_ear()
		_invalid()
	if failures>0:await shot("failure")
	print("HALT_NEIGHBOURS resume=",resume," mode=",tag," pairs=",total," checks=",checks," errors=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 or total!=VISITS.size() else 0)

func _listen()->void:
	game.travel(65,-1,true)
	await step(9)
	_bind()
	var voice=Voices.new()
	halt.conversation=voice
	voice.heard[1]=true
	if not await focus("cook"):return
	await step(46)
	if not expect(voice.current()==Voices.EXCHANGES[1][0][0],"Начало под навесом"):return
	player.warp(halt.global_position+Vector3(8.,.06,2.),.0,.0)
	await step(3)
	expect(voice.current().is_empty() and not voice.heard.has(0),"Пока не дослушал")
	expect(Places.neighbours("egor",halt.state).is_empty(),"Не прочитал строку")
	if not await focus("cook"):return
	await step(412)
	if not expect(voice.current()==Voices.EXCHANGES[1][0][0],"Снова у навеса"):return
	run.save_path=profile+"line.sav"
	expect(game.save_game(),"На середине фразы")
	# Для остальных пар исходное знакомство должно быть личным.
	voice.silence()
	voice.heard[0]=true

func _inventory()->Array:
	return [run.d.bag.duplicate(),run.d.money,run.d.earned,run.d.mined,run.d.sold,
			run.d.hits,run.d.cleared,H.completed(run.d),halt.state.help,halt.state.misses]

func _card(key:String)->bool:
	for row in local.card.rows:
		if row[1]==key:return true
	return false

func _layout(label:String)->void:
	await step(2)
	_check_talk_card()
	if not render:return
	await shot(label)
	var ui=game.ui
	var found:=0
	var last:=.0
	for b in ui.buttons:
		if b[1] not in ["answer","talk_save"]:continue
		expect(Rect2(Vector2.ZERO,ui.size).encloses(b[0]) and b[0].position.y>last,"Размеры вариантов "+label)
		if b[1]=="answer":found+=1
		last=b[0].end.y
	expect(found==local.card.rows.size(),"Число кнопок "+label)

func _pair(i:int)->void:
	var v:Array=VISITS[i]
	var n:int=v[0]
	var other:String=v[1]
	var actor:String=v[2]
	run.save_path=profile+actor+".sav"
	if not resume:
		game.travel(H.SPOTS[n],-1,true)
		await step(9)
		_bind()
		# В Ольховой ответы о семье и о носильщике связаны. В этом
		# порядке вопросов достаточно своих встреч с разными людьми.
		expect(Places.neighbours(actor,halt.state).is_empty(),"До встречи "+actor)
		await open(other)
		if failures:return
		expect(not _card("neighbours") and not _card("tip"),"Фоновая роль "+other)
		await answer("leave")
		await open(actor)
		if failures:return
	else:
		if not expect(game.begin(true) and not run.from_backup,"Чтение "+actor):return
		_bind()
		expect(game.ui.page=="dialogue" and local.actor==actor,"Текущая беседа "+actor)
	var reply:=Places.neighbours(actor,halt.state)
	if not expect(reply.size()==2 and halt.state.seen.has(other),"О ком спрашиваем "+actor):return
	var stock:=_inventory()
	if not resume or i%2==0:
		expect(_card("neighbours"),"Появился вопрос "+actor)
		await _layout(actor+"-question")
		if not resume and i%2==0:expect(game.save_game(),"Запись вопроса "+actor)
		await answer("neighbours")
		if failures:return
	if not resume and i%2==1:expect(game.save_game(),"Запись ответа "+actor)
	expect(local.card.body==reply[1] and _card("back") and not _card("solution"),"Реплика "+actor)
	await _layout(actor+"-reply")
	await answer("back")
	expect(_card("neighbours") and _card("story"),"К началу разговора "+actor)
	await answer("neighbours")
	expect(local.card.body==reply[1] and _inventory()==stock,"Повтор без оплаты "+actor)
	await answer("leave")
	total+=1

func _by_ear()->void:
	run.save_path=profile+"line.sav"
	if not expect(game.begin(true) and not run.from_backup,"Чтение на ходу"):return
	_bind()
	var voice=halt.conversation
	var s:Dictionary=halt.state
	var before:=_inventory()
	if not expect(voice.index==0 and not s.has("overheard"),"Та же реплика"):return
	await step(ceili(voice.delay*60.)+4)
	expect(voice.index==1 and s.get("overheard",{}).has("cook") and s.seen.is_empty(),"Услышал, лично не знаком")
	if voice.index!=1:return
	await step(ceili(voice.delay*60.)+4)
	expect(voice.index<0 and voice.heard.has(0) and s.overheard.has("sawyer"),"Дочитал ответ")
	expect(H.valid(run.d.halts) and _inventory()==before,"Беседа не меняет дело")
	run.save_path=profile+"heard.sav"
	expect(game.save_game() and game.begin(true),"Продолжение после встречи")
	await step(7)
	_bind()
	await open("egor")
	if failures:return
	expect(_card("neighbours") and not halt.state.seen.has("cook"),"Вопрос после перерыва")
	await answer("neighbours")
	expect(local.card.body.contains("воскресенье") and _inventory()==before,"Личный ответ")
	await _layout("cook")
	await answer("leave")

func _invalid()->void:
	var s:=H.fresh(1)
	expect(H.valid({1:s}),"Старый двор без поля услышанного")
	for value in [7,{"egor":true},{"boy":true},{"cook":"да"}]:
		s.overheard=value
		expect(not H.valid({1:s}),"Недопустимый собеседник")

