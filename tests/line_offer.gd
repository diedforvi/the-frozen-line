extends "res://tests/chapter_play.gd"
## Игрок сменил место после первой неполной сдачи. Вся дорога проходит
## с обычной лопаткой. Не выдаём деньги, прогресс и разрешения стенда.
const Desk=preload("res://ui/dispatcher.gd")

func open_line()->void:
	var key:=KEY_U if args.has("custom") else KEY_C
	ripple(key,true)
	ripple(key,false)
	await _advance(5)

func normal():
	await film()
	await _advance(20)
	if not check(session.d.hits==0 and not Desk.invite(session.d,1),"выезд не перекрывает первый совет"):return
	await cut()
	await cut()
	if not check(_tag()=="door","доступ к ручке"):return
	_press("interact")
	await _advance(40)
	await _walk(Vector3(3.41,0.,6.57))
	await batch("first")
	if not check(session.d.trips==1 and not Desk.invite(session.d,0),"у двери сохранено наведение"):return
	await _walk(location(1))
	await _aim(Vector3(1.95,1.35,-14.2))
	await cut()
	await _advance(310)
	if not check(C.index_at(player.position.z)==1 and Desk.invite(session.d,1),"за первым грузом видна связь"):return
	if not check(not scene.logistics.port_station(0).is_empty() and not S.Power.on(session.d,0),"в Инее есть приёмник, нет света"):return
	if args.has("custom"):scene.prefs.assign("dispatch",KEY_U)
	await state("invitation")
	var bag:Array=session.d.bag.duplicate()
	if not check(S.weight(bag)>.001,"несём лёд"):return
	await open_line()
	if not check(scene.ui.page=="line" and scene.dispatch.destination()==0,"по клавише открывается путевой лист"):return
	await _snap("offer")
	var t:float=session.d.elapsed
	await _advance(50)
	if not check(t==session.d.elapsed,"на листе время остановлено"):return
	scene.ui._action("line_visit",0)
	await _advance(8)
	if not check(C.index_at(player.position.z)==0 and scene.dispatch.present() and not Desk.invite(session.d,1),"выезд к двери"):return
	await reload_game()
	if not check(bag==session.d.bag and session.d.chapter.return_to==1,"помнит и место, и груз"):return
	await open_line()
	if not check(scene.ui.page=="line","связь после загрузки"):return
	scene.ui._action("line_back",null)
	await _advance(10)
	await reload_game()
	if not check(C.index_at(player.position.z)==1 and not scene.dispatch.present() and bag==session.d.bag,"обратно к тому же вагону с тем же грузом"):return
	await state("returned")
	check(session.d.tools==[0] and session.d.hits==3 and session.d.trips==1,"покупки и сдачи не подставлялись")
