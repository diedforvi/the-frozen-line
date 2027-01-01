extends Node

const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
const Settings=preload("res://core/settings.gd")
const Route=preload("res://world/route.gd")
const Player=preload("res://core/player.gd")
const Logistics=preload("res://core/logistics.gd")
const Industry=preload("res://world/industry.gd")
const Mixer=preload("res://audio/mixer.gd")
const Menus=preload("res://ui/menus.gd")
const SnowMail=preload("res://world/snow_mail.gd")
const Line=preload("res://core/service_line.gd")
const Unload=preload("res://core/unload.gd")
const Slots=preload("res://core/slots.gd")
var conversation:=preload("res://station/stops/conversation.gd").new()
var slots
var run:=S.new()
var prefs:=Settings.new()
var route
var player
var fleet
var logistics
var audio:=Mixer.new()
var ui:=Menus.new()
var view:=Camera3D.new()
var layer:=CanvasLayer.new()
var playing:=false
var test_mode:=false
var placement:=-1
var source:=-1
var mark:=Vector3.ZERO
var mark_ok:=false
var autosaved:=0.
var paused_from:=""
var film_time:=0.
const Departure=preload("res://world/departure.gd")
var departure:Departure
var title_time:=0.
const Journey=preload("res://world/journey.gd")
var journey
var pause_lock:=false
var events:Dictionary={}
var ticking:=false
var next_music:=0.
var stats:Dictionary={}
const AUTOSAVE_INTERVAL:=75.
const AUTOSAVE_RETRY:=30.
const SaveFailure=preload("res://ui/save_failure.gd")
var save_timer:=0.
var save_failure:SaveFailure
var last_location:=0
var frame_idx:=0
var rebuilt:=false
const Director=preload("res://story/director.gd")
var chapter:=Director.new()
var dispatch:=preload("res://story/dispatcher.gd").new()
var draisine:=preload("res://station/stops/draisine.gd").new()

func _ready() -> void:
	get_tree().auto_accept_quit=false
	if test_mode: prefs.save_path="user://preferences_test.cfg"
	prefs.load_options()
	if test_mode:
		set_process_input(false)
		prefs.save_path="user://preferences_test.cfg"
		run.save_path="user://railway_integration.sav"
		prefs.opts.fullscreen=false
		prefs.opts.autosave=false
	slots=Slots.new(run.save_path)
	if not test_mode:
		var existing:Array=slots.latest()
		if not existing.is_empty(): run.save_path=existing.front().path
	prefs.apply(get_viewport())
	add_child(audio)
	audio.setup(prefs.opts,test_mode or OS.get_cmdline_user_args().has("--silent"))
	run.sound.connect(audio.cue)
	add_child(chapter)
	chapter.install(self)
	dispatch.install(self)
	add_child(view)
	view.far=496.
	view.current=true
	layer.layer=6
	add_child(layer)
	layer.add_child(ui)
	ui.setup(self)
	_show_title()

func _world() -> void:
	route=Route.new()
	add_child(route)
	route.setup(run)
	route.settings(prefs.opts.quality,prefs.opts.snow,bool(prefs.opts.motion))

func _clear_world() -> void:
	draisine.stop_ride(self)
	draisine.fade=.0
	chapter.reset()
	dispatch.reset()
	for e in events.values(): e.queue_free()
	events.clear()
	logistics=null
	for node in [player,fleet,route,journey]:
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	player=null
	journey=null
	fleet=null
	route=null

func _show_title() -> void:
	playing=false
	_clear_world()
	run.reset()
	journey=Journey.new()
	add_child(journey)
	journey.install(view,prefs.opts)
	title_time=0.
	_titles(0.)
	ui.show_page("title")
	if not test_mode: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _titles(dt:float) -> void:
	title_time+=dt
	journey.tick(dt)
	audio.set_train_motion(1. if journey.motion else 0.)
	audio.tick(dt,.23,false,-1.,0.,0.,false)

func begin(restore:bool=false,prologue:bool=false) -> bool:
	if restore:
		if not run.load_save():
			run.notify("Не удалось открыть сохранение","warn")
			return false
	else:
		if not test_mode: run.save_path=slots.file_for(slots.next_free())
		run.reset()
	var before_iney:bool=restore and not run.d.get("outposts",{}).has(0)
	if not test_mode: slots.watch(run.save_path)
	audio.set_train_motion(0.)
	_clear_world()
	_world()
	player=Player.new()
	add_child(player)
	player.setup(self)
	route.sync(player.position,.16,true)
	logistics=Logistics.new(run,route)
	fleet=Industry.new()
	add_child(fleet)
	fleet.setup(self)
	if restore and run.d.riding<0 and route.land.halt:
		route.land.halt.restore_clearance(player)
	if restore and run.d.riding<0 and route.land.station and player.position.x>10.9:
		# В 1.2.3 на месте палаток была площадка. Переносится только
		# капсула между новыми стенами, вне пересечения поза сохраняется.
		if before_iney or (run.d.chapter.legacy and player.position.z>13.):
			route.land.station.restore_clearance(player,route.land.rescue)
	if run.d.riding>=0:
		var old_yaw:float=run.d.yaw
		var old_pitch:float=run.d.pitch
		fleet.mount(run.d.riding)
		player.yaw=old_yaw
		player.pitch=old_pitch
	playing=true
	placement=-1
	source=-1
	save_timer=0.
	paused_from=""
	ui.clear_receipts()
	close_menu()
	var note=run.d.get("conversation")
	run.d.erase("conversation")
	if restore and not run.d.chapter.film.is_empty():
		chapter.resume()
	elif restore and run.d.chapter.line.offline:
		dispatch.open("",true)
	elif restore and _first_departure_pending():
		# В файле, записанном у ключа, пуск уже принят. При обрыве
		# процесса досматриваем поездку, не затирая резервную копию.
		_start_departure()
	elif restore and note!=null:
		conversation.resume(self,note)
	elif not restore and prologue:
		chapter.start("intro")
	elif not restore:
		# Старт с линии для прямого входа в сцену (в т. ч. замеров).
		# Дело и обе точки взаимодействия остаются доступны.
		run.d.chapter.introduced=true
		run.d.chapter.skipped.append("intro")
	return true

func configure() -> void:
	if not test_mode: prefs.save_options()
	prefs.apply(get_viewport())
	if route: route.settings(prefs.opts.quality,prefs.opts.snow,bool(prefs.opts.motion))
	if journey:journey.configure(prefs.opts)
	if player: player.camera.fov=prefs.opts.fov

func save_game() -> bool:
	if not playing or not player or ui.page=="cinema": return false
	return _write_game()

func _write_game()->bool:
	route.store()
	dispatch.bookmark()
	run.d.player=player.position
	run.d.yaw=player.yaw
	run.d.pitch=player.pitch
	conversation.store(self)
	var ok:bool=run.write_save() if test_mode else slots.save(run)
	run.d.erase("conversation")
	if ok:
		if not test_mode and slots.forked:
			run.notify("Другой сеанс изменил файл. Сохранено как маршрут № %02d"%slots.chosen,"warn")
		ui.file_found=true
		ui.save_flash=1.6
		save_timer=0.
	else:
		# Время считается только во время игры. Ручная запись доступна сразу.
		save_timer=AUTOSAVE_INTERVAL-AUTOSAVE_RETRY
		run.notify("Ошибка сохранения · проверьте место и доступ к папке","warn")
	return ok

func return_to_track() -> void:
	if run.d.riding>=0: fleet.dismount()
	var i:=C.index_at(player.position.z)
	var p:=safe_spot(i)
	player.warp(p,PI*.49,.0)
	run.d.player=p
	close_menu()

func safe_spot(i:int,station_side:=false) -> Vector3:
	var z:float=-20.*i+6.
	var x:float=maxf(4.5,2.74+C.thickness(i)*1.6)
	for side in ([x,8.6,-x] if station_side else [x,-x]):
		for off in [0.,-3.,-6.,-9.,-12.,-15.]:
			var p:=Vector3(side,.24,z+off)
			if logistics.nearest(p,[0,1,2],2.65).is_empty() and logistics.cargo(p,3.3).is_empty():
				return p
	return Vector3(8.,2.8,z)

func can_travel(i:int) -> bool:
	return i>=0 and i<500 and (i<=run.d.best or i==0 or run.d.mods.has("post") or run.d.cleared==500)

# Возвращаемся в кабину только по явной команде. Если за время
# вылазки этой машине поручили смену, оставляем её на маршруте.
func parked_for_case() -> int:
	var v:Dictionary=run.d.chapter
	var k:int=v.get("parked",-1)
	if k<0 or v.return_to<0 or run.d.riding>=0:return -1
	var car:Dictionary=run.vehicle(k)
	if car.is_empty() or not car.active or fleet.pilot.shift.assigned(k):return -1
	if C.index_at(car.pos.z)!=v.return_to:return -1
	return k

# Узловая станция видит машину, даже когда ближайший участок
# выгружен. Сам транспорт не телепортируется и не принимает груз.
func beacon_vehicle()->Dictionary:
	var v:Dictionary=run.d.chapter
	var k:int=v.get("beacon",-1)
	if k<0 or run.d.riding>=0 or not v.exchange:return {}
	var car:Dictionary=run.vehicle(k)
	if car.is_empty() or not car.active or fleet.pilot.shift.assigned(k):return {}
	if not can_travel(C.index_at(car.pos.z)):return {}
	return car

func return_by_beacon()->void:
	var car:=beacon_vehicle()
	if car.is_empty():return
	if car.kind==parked_for_case():
		run.d.chapter.return_to=-1
		run.d.chapter.parked=-1
	travel(C.index_at(car.pos.z),car.kind)

func travel(i:int,board:int=-1,on_duty:=false,from_station_card:=false) -> void:
	if i<0 or i>=500:return
	if not can_travel(i) and not on_duty:
		run.d.marker=i
		close_menu()
		run.notify("Вагон отмечен на пути")
		return
	if run.d.riding>=0: fleet.dismount()
	var n:int=S.Halts.SPOTS.find(i) if from_station_card and board<0 else -1
	var p:=safe_spot(i,n>=0)
	if board>=0:p=run.vehicle(board).pos
	if C.index_at(player.position.z)!=i:ui.leave_receiver()
	var yaw:=signf(p.x)*1.49
	if n>=0 and p.x>0.:
		var toward:Vector2=S.Halts.APPROACH[n]-Vector2(p.x,p.z+C.STEP*i)
		yaw=atan2(-toward.x,-toward.y)
	player.warp(p,yaw,.0)
	route.sync(p,.15,true)
	run.d.player=p
	run.visit(i)
	close_menu()
	fleet.refresh()
	if board>=0:fleet.mount(board)

func visit_quarry(shape:int=-1,kind:int=-1) -> bool:
	if not playing or not run.d.won: return false
	var q:Dictionary=run.d.quarry
	if not q.active:
		# Старые сохранения могут содержать постройки на новой площадке.
		for s in run.d.stations+run.d.vehicles:
			var p:Vector3=s.pos if s.has("vehicle") else s.anchor
			if absf(p.x)<6.31 and p.z>9.6:
				run.notify("Освободите полигон за первым вагоном","warn")
				return false
		if not run.order_ice(shape,kind): return false
	if run.d.riding>=0: fleet.dismount()
	var place:=Vector3(0.,.05,10.36)
	var angle:float=PI
	for side in [1.,-1.]:
		for z in [19.9,17.,15.,12.,23.,26.]:
			var test:=Vector3(side*5.87,.05,z)
			if not logistics.nearest(test,[0,1],1.9).is_empty() or not logistics.cargo(test,3.8).is_empty(): continue
			place=test
			angle=1.57*side
			break
		if place.x!=0.: break
	player.warp(place,angle,.17)
	route.sync(place,.10,true)
	run.d.player=place
	close_menu()
	fleet.refresh()
	return true

func open_menu(which:String,focus:int=-1) -> void:
	if route and which in ["cinema","draisine"]:route.air.leave_route_mood()
	if ui.page=="line" and which!="line":dispatch.left()
	if which in ["settings","help"] and ui.page in ["pause","title"]: paused_from=ui.page
	if playing and ui.page=="": paused_from=""
	if ui.page=="dialogue" and which!="dialogue":_leave_talk()
	if player:
		player.anchor.pause(true)
		player.hands.show_hands(false)
		player.miner.cancel()
		player.step_buffer=0.
	if not test_mode: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if fleet: fleet.ghost.visible=false
	if route and route.land.halt:route.land.halt.set_decor_context(true,bool(prefs.opts.motion))
	ui.show_page(which,focus)
	if which=="dialogue":_conversation_view()

func close_menu() -> void:
	if ui.page=="line" and not dispatch.mode.is_empty():dispatch.left()
	if not playing:
		ui.show_page("title")
		return
	if ui.page=="dialogue":_leave_talk()
	ui.show_page("")
	player.camera.current=true
	player.hands.show_hands(run.d.riding<0 and placement<0)
	player.anchor.pause(false)
	player.guard_actions()
	if fleet and run.d.riding>=0:fleet.guard_actions()
	if not test_mode: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	paused_from=""

# В разговоре используем положение глаз игрока. Второй объектив держит
# собеседника слева от карточки. Углы и поле зрения партии не меняются.
func _conversation_view() -> void:
	var local=route.local
	if local.actor.is_empty():return
	var district=route.land.halt if local.card.has("halt") else route.land.station
	if not district or not district.residents.has(local.actor):return
	var person=district.residents[local.actor].person
	conversation.start(person,local.actor)
	var eye:Vector3=player.camera.global_position
	var focus:Vector3=person.head.global_position+Vector3.UP*.027
	var dist:=eye.distance_to(focus)
	if dist<.33 or Vector2(eye.x-focus.x,eye.z-focus.z).length()<.226:return
	var aspect:=get_viewport().get_visible_rect().size.aspect()
	var extent:=clampf(1.116/dist,.286,1.09)
	view.fov=rad_to_deg(2.*atan(extent*.5))
	view.near=.04
	view.look_at_from_position(eye,focus-Vector3.UP*minf(.109,dist*.142),Vector3.UP)
	# В широком или узком окне оставляем лицо на трети экрана.
	view.rotate_object_local(Vector3.UP,-atan(extent*aspect*.177))
	view.current=true

func _leave_talk() -> void:
	conversation.finish()
	if route:
		route.local.card.clear()
		route.local.actor=""
		route.local.object=""
	if player:player.camera.current=true

func _save_for_exit()->bool:
	if not playing:return true
	if ui.page!="cinema":return save_game()
	if not departure:return false
	# Штатное закрытие во время поездки оставляет закладку у следующего
	# экрана. Готовим только данные. До успешной записи и поезд, и камера
	# остаются на месте, чтобы «Остаться» вернуло ровно этот кадр.
	var line:Dictionary=run.d.chapter.line
	var played:bool=run.d.ride_played
	run.d.chapter.line=line.duplicate(true)
	run.d.ride_played=true
	if not _show_victory_after_ride():
		run.d.chapter.line.offline=true
		run.d.chapter.line.screen="last"
		run.d.chapter.line.still=.0
	var ok:=_write_game()
	run.d.chapter.line=line
	run.d.ride_played=played
	if ok:finish_ride(false)
	return ok

func _request_exit(to_menu:bool)->void:
	if pause_lock or save_failure:return
	if _save_for_exit():
		_finish_exit(to_menu)
		return
	save_failure=SaveFailure.new()
	layer.add_child(save_failure)
	save_failure.stay_requested.connect(_dismiss_save_failure)
	save_failure.retry_requested.connect(_retry_exit.bind(to_menu))
	save_failure.discard_requested.connect(_finish_exit.bind(to_menu))
	save_failure.present(to_menu,prefs.opts.caption_scale,ui)

func _dismiss_save_failure()->void:
	if save_failure:
		save_failure.dismiss()
		save_failure=null

func _retry_exit(to_menu:bool)->void:
	if _save_for_exit():_finish_exit(to_menu)
	else:save_failure.failed_again()

func _finish_exit(to_menu:bool)->void:
	_dismiss_save_failure()
	if to_menu:_show_title()
	else:_exit_clean()

func menu_command(act:String,_data:Variant=null) -> void:
	if save_failure:return
	if act in ["quit","home"]:
		_request_exit(act=="home")
		return
	if chapter.cinematic:
		chapter.command(act)
		return
	if act=="connect":
		dispatch.open()
		return
	if ui.page=="line":
		if act=="back":dispatch.close()
		elif act.begins_with("line_"):dispatch.cmd(act,_data)
		return
	match act:
		"casebook":open_menu("casebook")
		"watch":chapter.start(_data,true)
		"case_note":chapter.examine()
		"return_vehicle":return_by_beacon()
		"case_pin":
			S.Chapter.track(run.d,not run.d.chapter.pinned or run.d.assignment>=0)
			if run.d.chapter.pinned:close_menu()
		"case_travel":
			var target:=S.Chapter.target(run.d)
			if target<0:return
			S.Chapter.track(run.d,true)
			if can_travel(target) and ui.page=="casebook":
				dispatch.visit(target)
				return
			var origin:=C.index_at(player.position.z)
			var back:int=run.d.chapter.return_to
			# К очередной улике можно поехать с предыдущей. Обратный
			# адрес остаётся у места работы, включая припаркованную машину.
			if can_travel(target) and (run.d.riding>=0 or origin!=target and (back==origin or not can_travel(back))):
				run.d.chapter.return_to=origin
				run.d.chapter.parked=run.d.riding
			travel(target)
		"case_return":
			if not run.d.chapter.line.base.is_empty() and dispatch.present():
				dispatch.back()
				return
			var previous:int=run.d.chapter.return_to
			if can_travel(previous) and run.d.riding<0:
				var board:=parked_for_case()
				run.d.chapter.return_to=-1
				run.d.chapter.parked=-1
				travel(previous,board)
		"new":
			if run.has_save(): open_menu("confirm")
			else: begin(false,true)
		"restart": begin(false,true)
		"routes": open_menu("routes")
		"load_route":
			if playing: return
			var prev:String=run.save_path
			run.save_path=slots.file_for(_data)
			if not begin(true): run.save_path=prev
		"load": begin(true)
		"save":
			if save_game(): run.notify("Маршрут сохранён","good")
		"back":
			if ui.page=="dialogue" and ui.reading_item:ui.inspect_item()
			elif ui.page=="cinema": finish_ride()
			elif ui.page=="title": return
			elif paused_from=="pause" and ui.page!="pause":
				paused_from=""
				open_menu("pause")
			else: close_menu()
		"settings","help": open_menu(act)
		"rescue": return_to_track()
		"quarry":
			open_menu("map")
			ui.group=1
		"next_ice":
			for i in range(C.COUNT):
				if run.d.progress.get(i,0.)<1.:
					travel(i)
					return
			travel(499)
		"weather":
			if run.d.discoveries.has(489) and _data in [0,1,2,3]:
				run.d.clock=[10.4,22.6,15.2,8.][int(_data)]
				run.d.weather=[1,1,2,3][int(_data)]
				run.d.sky_timer=220.
				route.air.update_sky(run.d.clock,run.d.weather)
				close_menu()
		"rest":
			run.d.clock=8.1
			run.d.weather=1
			run.d.sky_timer=165.
			route.air.update_sky(run.d.clock,1)
			close_menu()

func _input(e:InputEvent) -> void:
	if not ui.game or save_failure: return
	if draisine.active:
		draisine.event(self,e)
		return
	if chapter.cinematic:
		chapter.event(e)
		return
	if ui.capture!="":
		ui.click(e)
		return
	if ui.menu_focus.toggle(ui,e):return
	if e.is_action_pressed("menu") or (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE and not KEY_ESCAPE in prefs.keys.values()):
		if ui.page=="casebook" and ui.call_page==-3:
			ui._action("case_air",-1)
			return
		if ui.page=="":
			if placement>=0: cancel_place()
			else: open_menu("pause")
		else: menu_command("back")
		return
	if ui.menu_focus.handle(ui,e):return
	if playing and ui.page in ["","casebook","pause","line"] and e.is_action_pressed("dispatch"):
		if ui.page=="line":dispatch.close()
		else:dispatch.open()
		return
	if playing and ui.page=="line":
		if not dispatch.key(e):ui.click(e)
		return
	if playing and ui.page=="dialogue" and e.is_action_pressed("save") and not (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
		ui.save_talk()
		return
	if playing and ui.page not in ["cinema","victory","pause","settings","dialogue"]:
		for pair in [["pack","pack"],["store","tools"],["map","map"],["tech","vehicles"],["factory","factory"],["worklog","orders"]]:
			if e.is_action_pressed(pair[0]):
				# Верхняя вкладка закрывает весь раздел. У транспорта и
				# нарядов сохраняется прямой вход с соседних вкладок.
				if ui.page==pair[1] or ui.SCOPE.get(ui.page,ui.page)==pair[1] or (pair[0]=="worklog" and ui.page in ["station_book","casebook"]):close_menu()
				else:
					if pair[0]=="worklog" and (run.d.assignment<0 and (run.d.chapter.return_to>=0 or run.d.chapter.pinned) or
						(C.index_at(player.position.z)==S.Chapter.ENGINE and (run.d.chapter.crew_hold or run.d.cleared==C.COUNT and not S.Chapter.may_start(run.d)))):open_menu("casebook")
					else:open_menu(pair[1])
					if pair[0]=="map":
						var stop:int=ui.stop_access(player)
						if stop>=0:
							ui.group=4
							ui.stop_index=stop
						elif run.d.riding<0 and player.position.x>10. and absf(player.position.z)<48. and route.land.station:
							ui.group=2
							ui._show_notebook(route.local.state.selected)
				return
	if ui.page!="":
		ui.click(e)
		return
	if not playing: return
	if e.is_action_pressed("save"):
		save_game()
	elif e.is_action_pressed("hint"):
		run.d.objective=not run.d.objective
		if run.d.objective:run.notify(current_goal())
	elif e.is_action_pressed("interact"):
		if placement>=0: confirm_place()
		else: interact()
	elif e.is_action_pressed("transfer"): transfer()
	else: player.event(e)

func _notification(what:int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if pause_lock or save_failure:return
		_request_exit(false)
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and playing and not test_mode and not save_failure:
		if draisine.active:draisine.pause(self,true)
		elif chapter.cinematic:chapter.pause(true)
		elif ui.page=="":open_menu("pause")

func begin_place(kind:int) -> void:
	if run.d.riding>=0:
		run.notify("Для постройки выйдите из машины","warn")
		return
	if not 1 in run.d.tools or run.d.money<C.BUILD[kind][1]:
		run.notify("Нужны скребок и средства на установку","warn")
		return
	placement=kind
	source=-1
	close_menu()
	_preview()

func _preview() -> void:
	var hit:Dictionary=player.probe
	mark_ok=false
	if placement==2:
		fleet.ghost.visible=false
		return
	if not hit.is_empty() and hit.collider.get_meta("action","")=="floor" and player.position.distance_to(hit.position)<=13.:
		mark=hit.position
		mark.y=0.
		mark_ok=logistics.valid_position(mark,placement) and player.position.distance_to(mark)>2.01
		fleet.preview(mark,mark_ok)
	else:
		fleet.ghost.visible=false

func confirm_place() -> void:
	if placement==2:
		var hit:Dictionary=player.probe
		if hit.is_empty() or hit.collider.get_meta("action","")!="works":
			run.notify("Наведитесь на оборудование","warn")
			return
		var id:int=hit.collider.get_meta("device_id")
		var s=run.station(id)
		if source<0:
			if s.kind!=1:
				run.notify("Начало ленты · контейнер","warn")
				return
			source=id
			run.notify("Теперь укажите приёмник")
			return
		if logistics.link(source,id): cancel_place()
	elif mark_ok and logistics.build(placement,mark): cancel_place()
	else: run.notify("Наведитесь на свободный участок снега","warn")

func cancel_place() -> void:
	placement=-1
	source=-1
	fleet.ghost.visible=false
	player.hands.show_hands(run.d.riding<0)

func can_call_furnace(hotkey:bool=true) -> bool:
	if not playing or not run.can_relocate() or run.d.riding>=0 or placement>=0: return false
	var s:Dictionary=run.d.stations[0]
	if not s.active or s.bill>.001 or S.weight(s.stock)>.001: return false
	if s.pos.distance_to(player.position)<18. or absf(player.position.x)<1.76: return false
	if not logistics.nearest(player.position,[0],17.9).is_empty() or logistics.has_links(0): return false
	if logistics.swarm.reserved(0): return false
	if not hotkey: return true
	if S.weight(run.d.bag)<.0001: return false
	if not logistics.nearest(player.position,[0,1],5.).is_empty() or not logistics.cargo(player.position,5.5).is_empty(): return false
	if run.d.mods.get("swift",false) and run.d.swift.active:
		if logistics.swarm.in_transit() or run.d.swift.chosen>0 or not logistics.swift_receiver(player.position).is_empty(): return false
	return true

func transfer() -> void:
	Unload.perform(self)

func interact() -> void:
	if run.d.riding>=0:
		fleet.dismount()
		return
	var h:Dictionary=player.cross
	var tag:String=h.collider.get_meta("action","") if not h.is_empty() else ""
	if tag=="halt":
		if route.land.halt and route.land.halt.interact(h.collider,player.camera.global_position):open_menu("dialogue")
		return
	if tag=="line_post":
		dispatch.on_target(h.collider.get_meta("device_id"))
		return
	if tag=="patch_jack":
		chapter.jack(h.collider.get_meta("device_id"))
		return
	if tag=="wire_bay":
		chapter.inspect_bay(h.collider.get_meta("device_id"))
		return
	if tag=="handset":
		chapter.phone(h.collider.get_meta("device_id")==1)
		return
	if tag=="rail_frame":
		route.rails.toggle(self,h.collider.get_meta("device_id"),h.collider.get_meta("dir"))
		return
	if tag in ["door","loot","secret","bonus","ignition","breaker"]:
		var i:int=h.collider.get_meta("car_id")
		var data:Dictionary=run.car_data(i)
		var car=route.cars[i]
		match tag:
			"breaker":
				if not _in_saloon(i):
					run.notify("Войдите в вагон, чтобы включить щиток")
					return
				if i==0 and chapter.interact_board():return
				var switched:=S.Power.switch_on(run,i)
				power_hint(i,switched)
			"door":
				if not data.get("open",false):
					if route.fields[i].has_ice(car.handle_pos()):
						run.notify("Снимите лёд с ручки","warn")
						return
					data.open=true
					if i==0 and not run.d.chapter.ribbon:S.Chapter.note_edge(run.d,true)
					audio.cue("door")
					car.refresh()
					route.check_ramp(i)
					if car.ramp_blocked():
						run.notify(S.Power.RAMP_ICE,"warn")
					elif S.Waybill.first_ramp(run,i): pass
					elif route.fields[i].is_clear() or route.fields[i].is_rebuilding() or player.doorway.passage_free(player,i): run.notify("Дверь открыта")
					elif run.d.tool==1: run.notify(prefs.label("secondary")+" скребка · снимите лёд по краям и над головой")
					else: run.notify("Дверь открыта · освободите весь проём")
					return
				else:
					var z:float=player.position.z+20.*i
					if absf(z-5.8)<1.02 and absf(player.position.x-1.6)<.54:
						run.notify("Отойдите от двери")
						return
					data.open=false
					audio.cue("close")
			"loot","bonus": run.find_in_car(i,tag=="bonus")
			"secret":
				data.secret=true
				audio.cue("secret")
				run.notify("Открыт потайной отсек","good")
			"ignition":
				if i!=499: run.notify("Пусковой ключ в головной кабине № 500")
				elif not run.d.chapter.line.doors and not run.d.won:
					dispatch.check_gates()
				elif not S.Chapter.may_start(run.d):
					S.Chapter.track(run.d,true)
					dispatch.open()
				elif run.d.cleared==C.COUNT: launch()
				else: run.notify("Осталось освободить %d вагонов" % (500-run.d.cleared))
		route.refresh_car(i)
	elif tag=="side_post":
		var i:int=h.collider.get_meta("device_id")
		if route.services.has(i) and route.services[i].side_post and player.position.x>1.55:
			var post=route.services[i].side_post
			if post.interact(route.fields[i]):
				audio.cue("door")
				run.notify(Line.caption(run.d,i),"good")
			elif post.free:run.notify(Line.ready_text(run.d,i))
	elif tag=="station" and route.land.station:
		if route.land.station.interact(h.collider.get_meta("point")):open_menu("dialogue")
	elif tag=="package":
		var i:int=h.collider.get_meta("device_id")
		if route.services.has(i) and route.services[i].package and player.position.x>1.55:
			if route.services[i].package.take(route.fields[i]) and i==3 and Line.usable(run.d,3):
				run.notify("Окно кухни открыто   ·   "+prefs.label("transfer")+"   Сдать лёд","good")
	elif tag=="docket":
		var i:int=h.collider.get_meta("device_id")
		if not _in_saloon(i):run.notify("Зайдите в вагон через дверь")
		elif i in S.Jobs.SITES:
			S.Jobs.read(run,i)
			open_menu("docket",i)
	elif tag=="workbench":
		var i:int=h.collider.get_meta("car_id")
		if not _in_saloon(i):run.notify("Войдите в вагон")
		elif not S.Power.on(run.d,i):run.notify("Подайте питание с щитка у двери")
		else:open_menu("workbench",i)
	elif tag=="mailport":
		if logistics.port_at(player.position)<0:
			run.notify("Для приёма откройте дверь и освободите трап")
		elif not _port_bill() and S.weight(run.d.bag)<=.0001: run.notify("Принесите в лоток лёд")
		else: logistics.post(player.position)
	elif tag=="vehicle": fleet.mount(h.collider.get_meta("device_id"))
	elif tag=="event": _take_event(h.collider.get_meta("device_id"))
	elif tag=="works":
		var s:Dictionary=run.station(h.collider.get_meta("device_id"))
		if s.is_empty(): return
		if s.kind<=1 and s.active:
			if S.weight(run.d.bag)>0. or s.bill>0. or S.weight(s.stock)>0.:
				logistics.unload(s)
			else: open_menu("network",s.id)
		else: open_menu("network",s.id)
	else:
		var s=logistics.nearest(player.position,[0,1],3.2)
		if not s.is_empty(): logistics.unload(s)
		elif not h.is_empty() and h.collider.has_meta("ice_id"):
			run.notify("Сначала освободите ручку")

func power_hint(i:int,switched:bool)->void:
	var hub:int=logistics.port_at(player.position)
	var dst:Dictionary=logistics.port_station(hub)
	var text:=""
	if i==3 and Line.district_heat(run.d,run.station(0).pos):
		text="Тепло дошло до депо   ·   Плавка быстрее на 25%"
	elif hub>=0 and not dst.is_empty() and (switched or i==1):
		ui.show_link(hub,i)
	elif i==1 and hub<0:
		text="Для разгрузки здесь включите щиток в почтовом № 001"
	elif hub>=0 and dst.is_empty():
		text="Лоток № %03d   ·   Нужен приёмник поблизости"%(hub+1)
	elif not switched:text=S.Power.SERVICES[C.car(i)]
	if text!="":run.notify(text,"good" if not dst.is_empty() else "info")

func _port_bill() -> bool:
	var receiver:Dictionary=logistics.port_station(logistics.port_at(player.position))
	return not receiver.is_empty() and receiver.bill>=.001

func _in_saloon(i:int) -> bool:
	var p:Vector3=player.position
	return absf(p.x)<1.52 and absf(p.z+i*20.)<9.46 and p.y>.75 and p.y<2.

func current_goal()->String:
	var line:Dictionary=run.d.chapter.line
	if run.d.won and line.ending>0 and not line.credits:
		return prefs.label("dispatch")+"    Продолжить просмотр"
	if player and player.looking_at_yard() and not S.Halts.quiet(run.d):
		var n:int=route.land.halt.zone
		return S.Halts.NAMES[n]+"   ·   "+prefs.label("map")+"   Станции"
	var i:=C.index_at(run.d.player.z)
	var ready:=false
	if run.d.finds==0 and route and route.detailed.has(i) and route.fields.has(i) and route.cars.has(i):
		ready=not route.fields[i].has_ice(route.cars[i].handle_pos())
	return run.goal(ready)

func prompt(proposal:Dictionary={}) -> String:
	var e:String=prefs.label("interact")+"   "
	if placement>=0:
		var action:String="Установка · на снег"
		if placement==2: action="Выберите контейнер" if source<0 else "Выберите приёмник"
		return prefs.label("primary")+"   "+action+"     /     "+prefs.label("secondary")+"   Отмена"
	if run.d.riding>=0:
		if fleet.pilot.active():
			var state:Dictionary=fleet.pilot.status()
			if state.hint!="":return state.hint
			return prefs.label("map")+"   Маршрут     "+prefs.label("north")+"   Взять управление"
		var msg:String=e+"Выйти     "+prefs.label("transfer")+"   Груз"
		if fleet.comb.hood.active:
			return prefs.label("jump")+" + "+prefs.label("secondary")+"   Держать кожух     "+prefs.label("sprint")+"   Глубокий рез"
		if fleet.comb.held:
			return prefs.label("west")+"  /  "+prefs.label("east")+"    Ведите по рейке     "+prefs.label("jump")+" + "+prefs.label("secondary")+"    Удерживать"
		if S.Chapter.RouteLine.drop_at(run.d,player.position)>=0 and not logistics.port_station(0).is_empty():msg=e+"Выйти     "+prefs.label("transfer")+"   Почта Заречья"
		if not fleet.tandem.info.is_empty():
			var joint:Dictionary=fleet.tandem.info
			if (joint.working or joint.inside) and absf(fleet.speed)>joint.limit:
				return "Сбавьте скорость   ·   Не хватит длины рукава"
			if joint.working:return "Скоба работает   ·   Держитесь рядом со стыком"
			if joint.inside and (joint.left<1. or joint.right<1.):
				return msg+"     "+prefs.label("primary")+" + "+prefs.label("secondary")+"   Парная скоба"
		if run.d.riding>=3 and S.Chapter.RouteLine.warm(run.d,C.index_at(player.position.z)):return msg+"     "+prefs.label("secondary")+"   Прогрев крыши"
		if run.d.riding>=3: msg+="     "+prefs.label("primary")+"   Расчистка     "+prefs.label("secondary")+"   Крыша"
		msg+=logistics.heat.hint(run.d.riding,prefs.label("primary"),prefs.label("sprint"))
		return msg
	var offer:Dictionary=proposal if not proposal.is_empty() else Unload.resolve(self)
	var supply:int=offer.get("hub",-1) if offer.type=="door" else -1
	var bag:float=S.weight(run.d.bag)
	var full:bool=bag>=run.value("bag")-.002
	var action_name:String=player.cross.collider.get_meta("action","") if not player.cross.is_empty() else ""
	if action_name=="halt" and route.land.halt:
		if S.Halts.quiet(run.d):return ""
		return route.land.halt.label(player.cross.collider.get_meta("point"),prefs,player.camera.global_position.distance_to(player.cross.position))
	if action_name=="rescue_sheet":return "Синим отмечен обход спасателей   ·   Для отправки нужно снять лёд"
	if action_name=="line_post":
		var unit:int=player.cross.collider.get_meta("device_id")
		if not run.d.chapter.line.pieces.has(unit):return "У прибора ещё лёд"
		return e+S.Chapter.RouteLine.OBJECTS[unit]
	if action_name=="patch_jack":
		if not _in_saloon(99):return "Коммутатор внутри почты"
		var socket:int=player.cross.collider.get_meta("device_id")
		if run.d.chapter.exchange:return e+"Прослушать запись"
		if socket in S.Chapter.Wire.TAPE_KEYS:
			var tape:int=S.Chapter.Wire.TAPE_KEYS[socket]
			return e+"Выбрать метку   ·   "+S.Chapter.Wire.tape_label(tape)
		return e+"Гнездо «Иней»   ·   Вставить штекер"
	if action_name=="wire_bay":
		var post:int=player.cross.collider.get_meta("device_id")
		var text:String=S.Chapter.Wire.describe(run.d.chapter,post)
		var load_ice:=Unload.action(self,offer,bag)
		if post in [31,99]:
			if load_ice!="":return load_ice
			if not S.Chapter.Wire.assigned(run.d.chapter,post):return text
			return "Приём открыт   ·   "+prefs.label("transfer")+"   Лёд в почтовый рукав"
		if post in [20,65] and full and load_ice!="":return load_ice+"     "+e+text
		return e+text
	if action_name=="handset":
		if not _in_saloon(31):return "Аппараты внутри ресторана"
		var far:bool=player.cross.collider.get_meta("device_id")==1
		if run.d.chapter.answer and far:return e+"Вспомнить разговор"
		return e+"Снять трубку   ·   "+("Ресторан II" if far else "Ресторан I")
	if action_name=="breaker" and player.cross.collider.get_meta("car_id")==0 and _in_saloon(0) and not run.d.chapter.panel:
		return e+"Проверить аварийный свет"
	var transfer_hint:=Unload.action(self,offer,bag)
	if run.d.tool>=8 and prefs.opts.hints and run.d.objective and action_name=="":
		var special:String=player.miner.special_hint()
		if special!="" and (not full or run.d.tool==9):return special
	if full and transfer_hint!="" and (action_name in ["","works","mailport"] or player.target_ramp or player.doorway.point!=Vector3.ZERO):return transfer_hint
	if offer.type in ["door","side","wire"] and action_name=="" and not player.target_ramp and player.doorway.point==Vector3.ZERO and transfer_hint!="":return transfer_hint
	if prefs.opts.hints and run.d.objective and bag>=run.value("bag")*.86 and offer.type=="haul":
		return transfer_hint
	if prefs.opts.hints and run.d.objective and not full and player.side_focus and is_instance_valid(player.coupling):
		var hatch=player.coupling
		if hatch.index<3 and not hatch.free:
			if player.side_close:return prefs.label("primary")+"   "+("Освободить скобу" if hatch.index==1 else "Освободить маховик")
			if hatch.mark.distance_to(player.camera.global_position)>run.range_of(run.d.tool):return "Подойдите к механизму"
			return "Сколите лёд по метке"
		if hatch.index==3 and Line.usable(run.d,3) and transfer_hint!="":return transfer_hint
	if prefs.opts.hints and run.d.objective and player.foot_of_ramp!=Vector3.ZERO and not player.target_ramp:
		var rel:Vector3=player.foot_of_ramp-player.camera.global_position
		var forward:Vector3=-player.camera.global_basis.z
		if rel.dot(forward)>0. and forward.cross(rel).length()<.17:
			if player.doorway.guide.anchor==Vector3.ZERO:return "Подойдите к трапу сбоку"
			return "Подойдите на шаг к метке" if rel.length()>minf(4.6,run.range_of(run.d.tool)) else "Сместитесь к метке · кромка за выступом"
	if player.target_ramp:
		if full:return "Рюкзак полон   ·   Нужен приёмник"
		if run.d.tool==0:return prefs.label("secondary")+"   Сгрести вдоль ступени"
		return prefs.label("primary")+"   Очистить край трапа"
	if prefs.opts.hints and run.d.objective and player.package_focus and player.package and player.package.visible and S.weight(run.d.bag)<run.value("bag")-.002:
		if player.package_target:return prefs.label("primary")+"   Освободить крепление"
		if player.package.count<6:
			if player.package.mark.distance_to(player.camera.global_position)>run.range_of(run.d.tool):return "Подойдите к окну"
			return "Снимите лёд с отмеченного крепления"
		if player.cross.is_empty() or player.cross.collider.get_meta("action","")!="package":return "Наведитесь на ручку у окна"
	var edge=player.doorway
	if prefs.opts.hints and run.d.objective and edge.point!=Vector3.ZERO and (edge.near or edge.locked or (player.position.x<4.2 and not player.camera.is_position_behind(edge.point))):
		if full:return "Рюкзак полон   ·   Нужен приёмник"
		if edge.locked:
			if run.d.tool==1 and edge.description.contains("края"):return prefs.label("secondary")+"   Снять выступ по вертикали"
			return prefs.label("primary")+"   Сколоть выступ"
		if edge.near or player.cross.is_empty() or player.cross.collider.get_meta("ice_id",-1)==edge.index:
			if edge.guide.anchor==Vector3.ZERO:return edge.description+"   ·   Осмотрите края прохода"
			return edge.description+"   ·   "+("Отступите на шаг" if edge.near and not player.camera.is_position_in_frustum(edge.point) else "Наведитесь на метку")
	var hit:Dictionary=player.cross
	if not hit.is_empty():
		var body=hit.collider
		var id:int=body.get_meta("device_id",-1)
		match body.get_meta("action",""):
			"rail_frame":
				var control:Dictionary=route.rails.status(route,id,body.get_meta("dir"))
				return (e if control.ok else "")+control.label
			"side_post":
				if id==1 and Line.enabled(run.d,id):
					return transfer_hint if transfer_hint!="" else Line.ready_text(run.d,id)
				return e+Line.ready_text(run.d,id)
			"station":return e+route.local.label(body.get_meta("point"),route.land.station!=null and route.land.station.indoor)
			"package":return e+("Взять сумку   ·   +8 кг и 32 ₽" if id==0 else "Забрать груз   ·   +"+C.money(S.Waybill.LOTS[id][1]))
			"workbench":
				if not _in_saloon(id):return "Рабочий стол внутри вагона"
				if not S.Power.on(run.d,id):return "Включите щиток у двери"
				return e+("Посмотреть открытие" if run.d.discoveries.has(id) else "Осмотреть прибор") 
			"mailport":
				if supply<0:return "Откройте дверь и освободите трап"
				if S.weight(run.d.bag)>0.:return e+"Передать лёд на станцию"
				if _port_bill():return e+"Забрать выручку"
				return "Лоток готов к приёму льда"
			"breaker":
				var car_id:int=body.get_meta("car_id")
				if not _in_saloon(car_id):return "Щиток находится внутри"
				var state:Dictionary=run.car_data(car_id)
				if state.get("switched",false):return e+S.Power.SYSTEMS[C.car(car_id)]+"   ·   Как работает"
				if state.get("powered",false):return e+"Подключить пульт"
				return e+"Включить свет"
			"door": return e+("Закрыть дверь" if run.car_data(body.get_meta("car_id")).get("open",false) else "Открыть дверь")
			"secret": return e+"Повернуть рычаг"
			"loot": return e+"Забрать находку"
			"bonus": return e+"Открыть тайник"
			"docket": return e+S.Jobs.label(run.d,id) if _in_saloon(id) else "Войдите в вагон"
			"event": return e+"Поднять потерянную почту"
			"ignition":
				if not run.d.won and not run.d.chapter.line.doors:return e+"Ключ   ·   Первое положение"
				return e+("Повторить отправление" if id==499 and run.d.ride_played else "Ключ   ·   Ход")
			"vehicle": return e+"Сесть     "+prefs.label("transfer")+"   В кузов"
			"works":
				var s=run.station(id)
				if s.is_empty(): return ""
				if s.kind<=1 and s.active: return _station_hint(s,e)
				return e+"Управление   ·   "+C.BUILD[s.kind][0]
		if body.has_meta("ice_id"):
			var unit:int=body.get_meta("ice_id")
			if S.Chapter.locked(run.d,unit) and (S.Chapter.waiting(run.d,unit) or hit.position.z+20.*unit<=S.Chapter.RouteLine.LIMIT):
				return "Кабель под током   ·   "+prefs.label("dispatch")+"   Связь с бригадой"
			if S.weight(run.d.bag)>=run.value("bag")-.002:
				if run.d.mods.get("swift",false) and run.d.swift.active:
					if logistics.swarm.units().size()>1 and logistics.swarm.available()==0: return "Все дроны в пути"
					if run.d.swift.phase=="return": return "«Стриж» возвращается"
					if run.d.swift.phase=="to_station": return "«Стриж» везёт лёд"
					return "Нужен приёмник в пределах %d м"%roundi(logistics.swarm.range_m())
				return "Рюкзак полон   ·   Нужен приёмник"
			if player.camera.global_position.distance_to(hit.position)>run.range_of(run.d.tool):
				return "Подойдите ближе ко льду" if transfer_hint!="" else "Подойдите ближе"
			var car_id:int=body.get_meta("ice_id")
			if prefs.opts.hints and run.d.cars.get(car_id,{}).get("open",false) and absf(hit.position.z+20.*car_id-5.8)<1.55:
				if route.ramp_blocked(car_id): return S.Power.RAMP_ICE
				if run.d.tool==1 and edge.point!=Vector3.ZERO: return prefs.label("secondary")+"   Вертикальный шов   ·   освободите края проёма"
			if prefs.opts.hints and run.d.objective and run.d.hits<3: return prefs.label("primary")+"   Сколоть лёд"
			if prefs.opts.hints and run.d.objective and run.d.tool==1 and run.d.finds==0 and absf(hit.position.z+20.*car_id-5.8)<1.12:
				return prefs.label("secondary")+"   Вертикальный шов"
	if transfer_hint!="" and offer.type in ["station","body"]:return transfer_hint
	var station=logistics.nearest(player.position,[0,1],3.2)
	if not station.is_empty():
		if S.weight(run.d.bag)>0. or station.bill>.001 or S.weight(station.stock)>0.: return _station_hint(station,e)
	return ""

func _station_hint(s:Dictionary,button:String) -> String:
	if s.kind==0 and (S.Power.nearby(run.d,s.pos,4) or Line.district_heat(run.d,s.pos)):
		button+="Тепло кухни  +25%   ·   "
	if S.weight(run.d.bag)>.001:
		if s.bill>.001: return button+"Сдать лёд и забрать "+S.Ledger.rub(s.bill,false)
		return button+"Разгрузить   ·   "+C.BUILD[s.kind][0]
	if s.kind==0:
		var seconds:int=run.seconds_to_water(s)
		if s.bill>.001 and s.water>=run.value("tank")-.001: return button+"Бак полон   ·   Продать за "+S.Ledger.rub(s.bill,false)
		if seconds>0:
			var early:bool=s.bill>=1. and run.value("auto")<=0.
			return "Плавка   ·   %d с" % seconds+("     /     "+button+"Забрать "+S.Ledger.rub(s.bill,false) if early else "")
		if s.bill>.001: return button+"Продать воду   ·   "+S.Ledger.rub(s.bill,false)
	return button+"Управление   ·   "+C.BUILD[s.kind][0]

func _take_event(id:int) -> void:
	var job:=S.Post.take_parcel(run,id)
	if job.is_empty():return
	if events.has(id):
		# В диалоге физика стоит. Сбрасываем оба луча до удаления посылки.
		player.cross={}
		player.probe={}
		events[id].queue_free()
		events.erase(id)
	if route.local.open_parcel(id,logistics.port_at(player.position)):open_menu("dialogue")

func _event_tick(dt:float) -> void:
	run.d.next_event-=dt
	if run.d.next_event<=0.:
		run.d.next_event=randf_range(250.,430.)
		while run.d.events.size()>=4:
			var removed=run.d.events.pop_front()
			if events.has(removed.id):
				events[removed.id].queue_free()
				events.erase(removed.id)
		var point:=SnowMail.spot(self,clampi(C.index_at(player.position.z)+randi_range(0,1),0,499))
		var job={"id":run.d.next_id,"pos":point,"cash":90+run.rank()*run.rank()*85}
		run.d.next_id+=1
		S.Post.address(run.d,job)
		run.d.events.append(job)
		run.notify("Из-под снега показалась почтовая бирка   ·   № %03d" % (job.index+1))
	for job in run.d.events:
		if job.pos.distance_squared_to(player.position)>14400.:
			if events.has(job.id):
				events[job.id].queue_free()
				events.erase(job.id)
			continue
		if not events.has(job.id):
			var node:=SnowMail.new()
			add_child(node)
			node.install(job)
			events[job.id]=node
		events[job.id].tick(run.d.elapsed,not prefs.opts.motion)

func launch() -> void:
	if not playing or run.d.cleared!=C.COUNT or departure or not S.Chapter.may_start(run.d): return
	if not run.d.won and not run.d.chapter.line.doors:
		dispatch.check_gates()
		return
	run.d.won=true
	run.notify("«Полярная стрела» отправляется","good")
	save_game()
	_start_departure()

func _first_departure_pending()->bool:
	var d:Dictionary=run.d
	var line:Dictionary=d.chapter.line
	return d.won and not d.ride_played and d.cleared==C.COUNT and line.doors and not line.old_run and not line.credits and S.Chapter.step(d)==S.Chapter.RouteLine.LAST

func _start_departure()->void:
	open_menu("cinema")
	route.sync(Vector3(0.,0.,-9980.),0.,true,false)
	player.collision_layer=0
	player.collision_mask=0
	film_time=0.
	departure=Departure.new()
	route.train.add_child(departure)
	departure.begin(route,view,prefs.opts)
	audio.cue("door")
	audio.cue("horn")

func _film(dt:float) -> void:
	film_time+=dt
	var power:=departure.frame(film_time,dt)
	audio.set_train_motion(power)
	audio.tick(dt,route.air.wind,false,-1.,0.,0.,route.air.daylight<.38)
	if film_time>=Departure.DURATION: finish_ride()

func _show_victory_after_ride()->bool:
	return run.d.chapter.line.credits or (run.d.chapter.line.old_run and S.Chapter.step(run.d)<S.Chapter.RouteLine.LAST)

func finish_ride(write_progress:=true) -> void:
	if not departure:return
	departure.stop()
	departure=null
	audio.set_train_motion(.0)
	player.collision_layer=4
	player.collision_mask=3
	player.camera.current=true
	run.d.ride_played=true
	if _show_victory_after_ride():open_menu("victory")
	else:dispatch.open("last")
	if write_progress:save_game()

func _physics_process(dt:float) -> void:
	if not playing or ui.page!="": return
	var foot:Vector3=player.position
	player.tick(dt)
	if route.land.halt:route.land.halt.conversation.tick(self,route.land.halt,dt)
	if run.d.riding<0 and not player.hooked:S.Notes.walk(run,foot,player.position)
	fleet.pilot.shift_tick(dt)
	route.rails.tick(self,dt)
	var i:=C.index_at(player.position.z)
	run.visit(i)
	logistics.tick(dt,player.position)
	S.Wish.check(run)
	if placement>=0: _preview()
	run.d.elapsed+=dt
	run.d.clock=fposmod(run.d.clock+dt*.0185,24.)
	if route.local.tick_clock() and player.position.distance_to(route.local.NODES.radio)<14.:
		run.sound.emit("radio")
	run.d.sky_timer-=dt
	if run.d.sky_timer<=0.:
		run.d.weather=[0,0,1,1,1,2,3].pick_random()
		run.d.sky_timer=randf_range(96.,221.)
	_event_tick(dt)
	save_timer+=dt
	if prefs.opts.autosave and save_timer>=AUTOSAVE_INTERVAL: save_game()

func _process(dt:float) -> void:
	if route and route.land.halt:
		route.land.halt.set_decor_context(not playing or ui.page!="" or draisine.active or chapter.cinematic,bool(prefs.opts.motion))
	if not playing:
		if journey:_titles(dt)
		return
	if not route:return
	if draisine.active:
		draisine.tick(self,dt)
		return
	draisine.fade=maxf(.0,draisine.fade-dt*4.8)
	chapter.update(dt)
	dispatch.tick(dt)
	if ui.page=="dialogue":conversation.update(self,dt)
	if ui.page=="cinema":
		_film(dt)
		return
	if ui.page!="": return
	route.sync(player.position,dt)
	fleet.sync(dt)
	var inside:bool=absf(player.position.x)<1.56 or C.zone(route.current)==6 or (route.land.station!=null and route.land.station.indoor) or (route.land.halt!=null and route.land.halt.indoor)
	audio.tick(dt,route.air.wind,inside,fleet.relative,logistics.boiler_gain,logistics.belt_gain,route.air.daylight<.38)


const AUDIO_STOP_MS:=120

func _stop_streams()->bool:
	var attached:=false
	chapter.sound.hush()
	dispatch.foley.stop()
	audio.disabled=true
	for bus in [audio,chapter.sound]:
		for p in bus.get_children():
			if p is AudioStreamPlayer and p.stream!=null:
				attached=true
				p.stop()
				p.stream=null
	return attached

func _exit_tree()->void:
	# При выгрузке сцены извне (включая --quit-after) движок пропускает
	# запрос закрытия окна. Таймер дерева уже не получит следующего кадра.
	if not pause_lock and _stop_streams():OS.delay_msec(AUDIO_STOP_MS)

func _exit_clean() -> void:
	if pause_lock: return
	pause_lock=true
	set_process(false)
	set_physics_process(false)
	if not test_mode: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	_stop_streams()
	# Микшер отдаёт каналы в реальном времени. Ускоренная физика или
	# пропуск рендера успевают завершить игровой таймер раньше аудиопотока.
	var until:=Time.get_ticks_msec()+AUDIO_STOP_MS
	await get_tree().create_timer(AUDIO_STOP_MS*.001,true,false,true).timeout
	while Time.get_ticks_msec()<until:
		OS.delay_msec(2)
		await get_tree().process_frame
	get_tree().quit()

