extends "res://tests/halts_run.gd"
## Два процесса, второй с -- resume. Сохраняем личные встречи в 42
## отдельных слотах. Общий профиль для одного размера окна. Дополнительно
## во всех восьми дворах закрываем игру на середине разговора на ходу.
const Voices=preload("res://station/stops/yard_talk.gd")
var snapshots:={}
var faces:=0
var ambient:=0
var devices:=0
var local:
	get:return game.route.local

func _go()->void:
	resume=args.has("resume")
	var tag:="%dx%d"%[root.size.x,root.size.y] if render else "logic"
	profile="user://halt_conversation/"+tag+"/"
	folder="res://.cache/halt_conversation/"+tag+("/again/" if resume else "/first/")
	for p in [folder,profile]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(p))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.sound=.0
	game.prefs.opts.caption_scale=1.35
	game.configure()
	var record:=profile+"pictures.dat"
	if resume:
		var file=FileAccess.open(record,FileAccess.READ)
		if not expect(file!=null,"Нужен первый запуск"):
			quit(2)
			return
		snapshots=file.get_var()
		file.close()
	else:
		expect(game.begin(),"Начало")
		await step(4)
	for n in 8:
		if failures:break
		if not resume:
			game.travel(H.SPOTS[n],-1,true)
			await step(5)
			_bind()
			await _overheard(n)
		else:await _again("yard%d"%n)
		for id in H.ROSTER[n]:
			if failures:break
			if resume:await _again(id)
			else:await _hello(id)
		if not failures:await _device(n)
	if not resume and not failures:
		var file=FileAccess.open(record,FileAccess.WRITE)
		file.store_var(snapshots)
		file.close()
	if not failures:await _incorrect()
	expect(faces==42 and ambient==8 and devices==8 and snapshots.size()==58,"Полный комплект встреч")
	if failures>0:await shot("failure")
	print("HALT_CONVERSATION resume=",resume," mode=",tag," actors=",faces," pairs=",ambient," devices=",devices," checks=",checks," errors=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _frozen()->Array:
	return [run.d.bag,run.d.ledger,run.d.money,run.d.earned,run.d.mined,run.d.hits,run.d.elapsed,run.d.clock,player.position]

func _overheard(n:int)->void:
	var rows:Array=Voices.EXCHANGES[n][0]
	halt.conversation=Voices.new()
	var speaker:String=rows[0][0]
	if not await focus(speaker):return
	await step(48)
	var talk=halt.conversation
	if not expect(talk.current()==rows[0],"Встреча на ходу "+speaker):return
	if rows.size()>1 and n%2==1:
		await step(ceili(60.*talk.delay)+5)
		expect(talk.current()==rows[1],"Следующий говорящий")
	var name:="yard%d"%n
	run.save_path=profile+name+".sav"
	snapshots[name]=[talk.current(),talk.index,talk.delay,run.d.money,talk.heard.duplicate()]
	ambient+=1
	expect(game.save_game(),"Запись разговора рядом "+name)
	expect(not run.d.has("conversation"),"Временная запись не осталась в партии")

func _hello(id:String)->void:
	await open(id)
	if failures:return
	if id=="sonya":await answer("milk")
	elif id=="egor":await answer("tip")
	elif id in H.CONTACTS[halt.zone]:await answer("story")
	if failures:return
	var starting:=_frozen().duplicate(true)
	var person=halt.residents[id].person
	var joints:Vector3=person.head.rotation
	var feet:Transform3D=person.global_transform
	_key(KEY_DOWN)
	await step(24)
	expect(starting==_frozen() and feet==person.global_transform,"Мир стоит "+id)
	expect(joints.distance_to(person.head.rotation)>.005,"Кивок собеседника "+id)
	run.save_path=profile+id+".sav"
	snapshots[id]=[local.card.duplicate(true),game.ui.choice,starting,halt.state.duplicate(true),game.conversation.beat]
	game.prefs.bind("save",KEY_KP_MULTIPLY if id=="egor" else KEY_F5)
	game.ui.save_flash=.0
	_key(game.prefs.keys.save)
	expect(game.ui.save_flash>.0 and FileAccess.file_exists(run.save_path) and not run.d.has("conversation"),"Закладка "+id)
	if render and id in H.CONTACTS[halt.zone]:await shot(id)
	faces+=1
	game.close_menu()

func _again(id:String)->void:
	run.save_path=profile+id+".sav"
	if not expect(game.begin(true) and not run.from_backup,"Чтение "+id):return
	_bind()
	var old:Array=snapshots[id]
	if id.begins_with("yard"):
		var talk=halt.conversation
		if not expect(game.ui.page=="" and talk.current()==old[0] and talk.index==old[1] and talk.heard==old[4],"Говоривший на ходу "+id):return
		expect(is_equal_approx(talk.delay,maxf(1.35,old[2])) and run.d.money==old[3],"Время строки "+id)
		await step(3)
		expect(talk.current()==old[0] and talk.delay<maxf(1.35,old[2]),"Ход реплики "+id)
		if render:await shot(id)
		ambient+=1
		return
	if not expect(game.ui.page=="dialogue" and local.actor==id and local.object==id,"Открыта беседа "+id):return
	var current:Dictionary=local.card.duplicate(true)
	var previous:int=old[0].ticket
	expect(current.ticket!=previous and not halt.reply("leave",previous),"Старый экран недействителен "+id)
	current.ticket=previous
	expect(current==old[0] and game.ui.choice==old[1],"Слова и фокус "+id)
	if _frozen()!=old[2]:
		for i in old[2].size():
			if _frozen()[i]!=old[2][i]:print("Данные ",id," ",i," ",old[2][i]," / ",_frozen()[i])
	if halt.state!=old[3]:
		for key in halt.state:
			if halt.state[key]!=old[3][key]:
				if key=="crew":
					for j in halt.state.crew:
						if halt.state.crew[j]!=old[3].crew[j]:print("Смена ",j," ",old[3].crew[j]," / ",halt.state.crew[j])
				else:print("Разница ",id," ",key," ",old[3][key]," / ",halt.state[key])
	expect(_frozen()==old[2] and halt.state==old[3],"Без повторного посещения "+id)
	expect(is_equal_approx(game.conversation.beat,old[4]),"Время паузы "+id)
	if failures:return
	game.prefs.opts.motion=false
	await step(2)
	var head=halt.residents[id].person.head
	var still:Vector3=head.rotation
	await step(13)
	expect(still==head.rotation and _frozen()==old[2],"Ограничение движения "+id)
	game.prefs.opts.motion=true
	if render and id in H.CONTACTS[halt.zone]:await shot(id)
	if id in H.CONTACTS[halt.zone]:
		await answer("back")
		expect(local.card.get("halt",-1)==halt.zone,"Вернуться в разговор "+id)
		if id=="sonya":expect(not str(local.card.rows).contains("milk"),"Без повторного знакомства")
		if id=="egor":expect(halt.state.help==1,"Не показали решение")
	await answer("leave")
	expect(game.ui.page=="" and local.actor=="" and not run.d.has("conversation"),"Выход "+id)
	faces+=1

func _device(n:int)->void:
	var name:="device%d"%n
	var id:String=["chute","bench","bus","winch","feed","panorama","vents","lens"][n]
	run.save_path=profile+name+".sav"
	if resume:
		if not expect(game.begin(true) and not run.from_backup,"Прибор "+id):return
		_bind()
		if not expect(game.ui.page=="dialogue" and local.object==id and local.actor=="","Открыт "+id):return
		var before:Array=snapshots[name]
		var current:Dictionary=local.card.duplicate(true)
		current.erase("ticket")
		expect(current==before[0] and halt.state==before[1],"Тот же экран прибора "+id)
		if current.name in ["Решение","Наводка"]:await answer("back")
		await answer("leave")
	else:
		await open(id)
		if failures:return
		if n==4:await answer("flip1")
		if n==6:
			await answer("tip")
			await answer("solution")
		if n==2:await answer("tip")
		var current:Dictionary=local.card.duplicate(true)
		current.erase("ticket")
		snapshots[name]=[current,halt.state.duplicate(true)]
		game.ui.save_flash=.0
		if render:
			var b:=[]
			await step(2)
			for item in game.ui.buttons:
				if item[1]=="talk_save":b=item
			if not expect(not b.is_empty(),"Кнопка записи"):return
			game.prefs.bind("save",-MOUSE_BUTTON_LEFT)
			var e:=InputEventMouseButton.new()
			e.position=b[0].get_center()
			e.button_index=MOUSE_BUTTON_LEFT
			e.pressed=true
			game._input(e)
			e.pressed=false
			game._input(e)
			game.prefs.defaults()
			game.prefs.opts.caption_scale=1.35
			game.prefs.opts.sound=.0
			game.prefs.opts.autosave=false
		else:_key(KEY_F5)
		expect(game.ui.save_flash>.0 and FileAccess.file_exists(run.save_path),"Запись прибора "+id)
		if render:await shot(name)
		game.close_menu()
	devices+=1

func _incorrect()->void:
	# Дополнительный устаревший или повреждённый ключ не лишает всей партии.
	var mark=preload("res://station/stops/conversation.gd").new()
	var stock:=_frozen().duplicate(true)
	for value in [false,"-",{},{"actor":false},{"actor":"arkady","card":{}},{"zone":"wrong"},{"scene":-1,"row":12,"zone":7,"left":1.}]:
		mark.resume(game,value)
		expect(game.ui.page=="" and _frozen()==stock,"Отказ от устаревшей ссылки")
	run.save_path=profile+"end.sav"
	expect(game.save_game() and game.begin(true) and game.ui.page=="","Беседа закрыта до сохранения")
