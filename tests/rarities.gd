extends "res://tests/end_to_end.gd"
## Сквозная проверка от ранее пройденного состава. Каждый прибор проходит
## тем же лучом, что используется в игре. В режиме Metal кликаем по кнопкам.
const R=preload("res://core/rarities.gd")
const EX=preload("res://world/exhibits.gd")
const ANSWERS={
	6:[0,0,-2,-2,2,2],52:[0,1,1,2,2,0,1,2,0,1,1,2,2,0],99:[0,2,2,1,3,1],
	148:[-1,-1,-1,-1,1,1,1,1,1,2,2,2,2],185:[2],
	220:[1,0,4,2,3,5],266:[0,3,4],343:[1,4,4,5,5,8,8],
	382:[0,0,-2,-2,2,2,2],461:[0,5,1,7,2,4,3,6],489:[-1,-1,-2,-2,-3,-3,-3]}
var checks:=0
var title:=""
var ui
var bench_clicks:=0

func expect(value:bool,text:String):
	checks+=1
	if not value:_fail(title+"   "+text)

func _shot(id:String,n:int=3) -> void:
	if not graphical or not failed.is_empty():return
	for k in n:await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	expect(pic.save_png(folder+id+".png")==OK,"снимок")
	for b in ui.buttons:
		expect(Rect2(Vector2.ZERO,ui.size).encloses(b[0]),"обрезанная кнопка "+str(b[1]))

func go() -> void:
	graphical=DisplayServer.get_name()!="headless"
	folder="res://.cache/cabin_%d/"%root.size.y
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.prefs.defaults()
	ui=scene.ui
	session=scene.run
	session.save_path=TEST_SAVE
	started=Time.get_ticks_msec()
	if not scene.begin(true):
		printerr("Нужна итоговая копия end_to_end")
		quit(2)
		return
	session.save_path="user://rare_stand%d.sav"%root.size.y
	player=scene.player
	smelter=session.d.stations[0]
	await _advance(20)
	tick_sec=1./Engine.physics_ticks_per_second
	var cash:float=session.d.money
	var initial:float=session.d.mined
	var gems:int=session.d.crystals
	expect(session.d.lit==500,"свет на всем пройденном маршруте")
	if session.d.riding>=0:_press("interact")
	for index in R.LOTS:
		title="№ %03d"%(index+1)
		if not failed.is_empty():break
		await visit_rare(index)
		gems+=R.LOTS[index][4]
		expect(session.d.crystals==gems,"баланс кристаллов")
	expect(is_equal_approx(cash,session.d.money),"баланс денег")
	expect(is_equal_approx(initial,session.d.mined),"масса")
	expect(session.d.discoveries.size()==R.LOTS.size(),"найдены все особые вагоны")
	expect(is_equal_approx(session.amount("hook_reach"),session.P.value("hook_reach",session.tier("hook_reach"))+8.),"трос")
	expect(is_equal_approx(session.range_of(1),C.TOOLS[1][3]+session.amount("field_gloves")+.35),"заточка")
	expect(is_equal_approx(session.price_per_litre(5)/C.PRICE[5],1.1*session.price_per_litre(0)),"лаборатория")
	_release()
	print("Проверок ",checks,"   участков ",session.d.discoveries.size(),"   нажатий ",bench_clicks)
	if failed!="":printerr("НЕВЕРНО ",failed," ",player.position," ",scene.prompt())
	quit(0 if failed.is_empty() else 2)

func _command(index:int,button:int,signum:int):
	if failed!="":return
	if graphical:
		for k in range(2):await process_frame
		var b:=[]
		for bit in ui.buttons:
			if bit[1]=="panel_turn" and bit[2]==[button,signum]:
				b=bit
				break
		if b.is_empty():
			_fail("Кнопка %d не найдена в №%d"%( [button,index+1] ))
			return
		var e:=InputEventMouseButton.new()
		e.pressed=true
		e.position=b[0].get_center()
		e.button_index=MOUSE_BUTTON_LEFT
		scene._input(e)
		e.pressed=false
		scene._input(e)
		bench_clicks+=1
	else:ui._action("panel_turn",[button,signum])

func prize_balance()->int:
	# На общей трассе может в ту же секунду закончиться проход у другого вагона.
	# Кристаллы за него и за маяк учитываем отдельно от выдачи за прибор.
	return session.d.crystals-session.d.cleared-5*session.d.beacons.size()

func visit_rare(index:int) -> void:
	var base:=Vector3(0.,0.,-20.*index)
	scene.open_menu("map")
	scene.travel(index)
	await _advance(27)
	await _walk_inside(base+Vector3(3.43,0.,5.8))
	await _aim(base+L.HANDLE)
	await _advance(14)
	_press("interact")
	await _advance(58)
	expect(session.d.cars[index].get("open",false),"открытие")
	if failed!="":return
	await _walk_inside(base+Vector3(0.,0.,5.8))
	await _walk_inside(base+Vector3(.0,.0,7.44))
	await _aim(base+EX.HIT)
	await _advance(27)
	if failed!="":return
	await _shot("bench_%03d"%(index+1))
	expect(not player.cross.is_empty() and player.cross.collider.get_meta("action","")=="workbench","прибор не под лучом")
	if failed!="":return
	_press("interact")
	await _advance(3)
	expect(ui.page=="workbench" and ui.bench_id==index,"переход к прибору")
	await _shot("panel_%03d"%(index+1))
	var values:Array=ANSWERS[index]
	var time:float=session.d.elapsed
	var n:=0
	for k in values:
		if failed!="":return
		await _command(index,k if k>=0 else -k-1,1 if k>=0 else -1)
		n+=1
		if n==1 and values.size()>1:
			expect(is_equal_approx(time,session.d.elapsed),"пауза")
			var copy:Dictionary=R.board(session,index).duplicate(true)
			_press("menu")
			expect(scene.save_game() and scene.begin(true),"загрузка")
			player=scene.player
			smelter=session.d.stations[0]
			await _advance(17)
			expect(session.d.boards[index]==copy,"остановка на первом действии")
			_press("interact")
			await _advance(3)
			expect(ui.page=="workbench","возврат к прибору")
	if failed!="":return
	var state:Array=R.board(session,index).state
	expect(R.solved(index,state),"задача не решена "+str(state))
	expect(session.d.discoveries.has(index),"не получена находка")
	await _shot("solved_%03d"%(index+1))
	var before:int=prize_balance()
	ui._action("panel_turn",[0,1])
	expect(prize_balance()==before,"повторная награда")
	scene.close_menu()
	expect(scene.save_game() and scene.begin(true),"чтение")
	player=scene.player
	smelter=session.d.stations[0]
	await _advance(14)
	expect(session.d.discoveries.has(index),"открытие после загрузки")
	_press("interact")
	await _advance(6)
	ui._action("panel_turn",[0,1])
	expect(prize_balance()==before,"повторная награда после загрузки")
	scene.close_menu()
	await _walk_inside(base+Vector3(0.,0.,5.8))
	await _walk_inside(base+Vector3(3.43,0.,5.8))
	await _walk_inside(base+Vector3(9.32,0.,6.81))
	await _aim(base+Vector3(0.,3.389,-.13))
	await _advance(17)
	await _shot("outside_%03d"%(index+1))
	print("Секция %03d · %s · %d крист."%[index+1,R.LOTS[index][0],R.LOTS[index][4]])

