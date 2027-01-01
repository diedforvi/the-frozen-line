extends "res://ui/episode.gd"
const PHASE={"permit":"Ждёт проверки линии","work":"Работает","unload":"Везёт лёд","waiting":"Ждёт груз","travel":"В пути","done":"Зона чиста","blocked":"Нет приёмника","collect":"Забирает груз"}
var menu_focus:=preload("res://ui/menu_focus.gd").new()
var capture:=""
var was:=""
var settings_tab:=0
var drag:Dictionary={}
var help_index:=0
var clue:Dictionary={}
var clue_key:=-1
var routes:=[]
var route_info:={}
const Collection=preload("res://core/collection.gd")

func show_page(which:String,focus:int=-1) -> void:
	_close_stand()
	reading_item=false
	reading_scroll=0.
	talk_error_until=.0
	talk_success_until=.0
	was=page
	choice=-1
	page=which
	menu_focus.page_changed(which)
	# Полноэкранный планшет закрывает мир. Не отправляем всю долину
	# на GPU в паузе. У витрины свой независимый трёхмерный SubViewport.
	# При беседе и короткой паузе человек и окружение остаются в кадре.
	get_viewport().disable_3d=SCOPE.has(which) or which in ["episode","line"]
	buttons.clear()
	capture=""
	offset=0
	group=0
	selected=0
	drag={}
	if which=="workbench":bench_id=focus
	if which=="orders":_open_order(focus)
	if which=="casebook":_open_case(focus)
	if which=="station_book":
		group=2
		_show_notebook(-1)
	if which=="docket":work_id=focus
	if which=="upgrades":
		_first_focus()
	if which=="tools":
		ice_sample=C.sort_id(C.index_at(run.d.player.z))
		selected=clampi(run.d.tool+1,0,9)
		for j in range(10):
			if j not in run.d.tools:
				selected=j
				break
	if not run.d.wish.is_empty() and run.d.wish.page==which and not S.Wish.finished(run,run.d.wish):
		if which=="upgrades":_pin_tech(run.d.wish.key)
		elif which=="orders":
			if focus<0 and run.d.assignment<0:work_page=run.d.wish.key
		else:selected=run.d.wish.key
	if which=="network":
		selected=0
		for k in range(run.d.stations.size()):
			if run.d.stations[k].id==focus: selected=k
		offset=clampi(selected-3,0,maxi(0,run.d.stations.size()-8))
	if which in ["map","archive"]:
		marker=C.index_at(run.d.player.z)
		if which=="map" and run.d.riding>=0 and game.fleet.pilot.active():marker=game.fleet.pilot.status().target
		selected_zone=C.zone(marker)
	if which=="map":
		notebook=-1
		stop_index=selected_zone
		stop_people=false
	if which=="map" and run.d.quarry.active:
		q_shape=run.d.quarry.shape
		q_kind=run.d.quarry.kind
	if which=="routes":
		routes=game.slots.latest()
		route_info={}
		_load_slot_cards()
	if which=="archive":
		exhibit=run.d.get("last_relic",0)
		clue_key=-1
	if which=="pack":
		selected=run.d.tool
		lines_from=0
		parcel_selected=-1
		bag_from=0
	if which=="settings": settings_tab=0
	if which=="help": help_index=0
	if which=="title":
		file_found=run.has_save()
		resume={}
		if file_found:
			var slot=S.new()
			slot.save_path=run.save_path
			if slot.load_save(): resume={"player":slot.d.player,"money":slot.d.money}
	if which!="" and was=="": notes.clear()
	# В депо подтверждаем выбор сразу. На линии ту же цель показывает
	# закреплённая цена. Подтверждение сохраняем при скрытых подсказках.
	if which=="" and was!="" and prefs.opts.hints and run.d.objective:
		for n in notes.duplicate():
			if n.tone=="pin":notes.erase(n)
	if which=="title": notes.clear()
	queue_redraw()

func _process(dt:float) -> void:
	super(dt)
	if not game: return
	_line_tick(dt)
	if page=="casebook" and call_page==-3 and film_running:
		film_time=minf(8.,film_time+dt)
		if film_time>=8.:film_running=false
	if page=="tools" and sample_stand:
		preview.focus("",0)
		sample_stand.prepare(game,selected,ice_sample)
		sample_stand.animate(dt)
	else:
		preview.focus(page,selected,game)
		preview.update(dt if prefs.opts.motion else 0.)

func click(e:InputEvent) -> void:
	if page=="episode":
		game.chapter.event(e)
		return
	if sample_stand and (e is InputEventKey or e is InputEventAction or (e is InputEventMouseButton and sample_box.has_point(e.position))):
		if e.is_action_pressed("primary") or e.is_action_pressed("secondary"):
			sample_stand.strike(e.is_action_pressed("secondary"))
			return
	if capture!="":
		var key:=0
		if e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode==KEY_ESCAPE:
				capture=""
				return
			key=e.physical_keycode
			if key>=KEY_0 and key<=KEY_9:
				run.notify("Цифры 1–0 заняты переключением инструментов","warn")
				return
		elif e is InputEventMouseButton and e.pressed and e.button_index not in [4,5]: key=-e.button_index
		if key!=0:
			prefs.assign(capture,key)
			capture=""
		return
	if page=="upgrades" and _map_event(e):return
	if e is InputEventKey and e.pressed and not e.echo:
		if page=="casebook" and call_page==-3:
			if e.physical_keycode in [KEY_LEFT,KEY_RIGHT]:
				_film_select(film_no+(-1 if e.physical_keycode==KEY_LEFT else 1))
				return
			if e.physical_keycode in [KEY_ENTER,KEY_KP_ENTER]:
				_film_toggle()
				return
		if page=="dialogue" and _talk_key(e.physical_keycode if e.physical_keycode else e.keycode):return
		if page=="upgrades" and _nav_key(e.physical_keycode):return
		if e.physical_keycode in [KEY_ENTER,KEY_KP_ENTER]:
			if sample_stand:
				sample_stand.strike(false)
				return
			for b in buttons:
				if b[1] in ["equip","call","place","level","buy_kit","invest"] and page in ["tools","vehicles","factory","upgrades"]:
					_action(b[1],b[2])
					return
		if page in ["tools","vehicles","factory"]:
			if e.physical_keycode in [KEY_LEFT,KEY_RIGHT]:
				_action("step",1 if e.physical_keycode==KEY_RIGHT else -1)
			elif e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_9:
				var number:int=9 if e.physical_keycode==KEY_0 else e.physical_keycode-KEY_1
				if number<_catalog().size(): _action("select",number)
		elif page=="pack" and group in [3,4] and e.physical_keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			var step:=-1 if e.physical_keycode in [KEY_UP,KEY_LEFT] else 1
			if group==3:_scroll_receipts(step)
			else:_bag_turn(step)
		elif page=="archive" and group==0 and e.physical_keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			var step:int={KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-8,KEY_DOWN:8}[e.physical_keycode]
			_action("exhibit",posmod(exhibit+step,C.RELICS.size()))
		elif page=="map" and group==4:
			if e.physical_keycode in [KEY_UP,KEY_DOWN]:
				_action("stop_index",posmod(stop_index+(1 if e.physical_keycode==KEY_DOWN else -1),8))
			elif e.physical_keycode in [KEY_LEFT,KEY_RIGHT]:_action("stop_people",e.physical_keycode==KEY_RIGHT)
			elif e.physical_keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8]:
				var k:int=e.physical_keycode-KEY_1
				var items:Array=Stops.CONTACTS[stop_index] if stop_people else Stops.DEVICES[stop_index]
				if k<items.size():_action("stop_pin",items[k])
		elif page=="map" and group==1 and not run.d.quarry.active and e.physical_keycode in [KEY_LEFT,KEY_RIGHT]:
			q_shape=posmod(q_shape+(1 if e.physical_keycode==KEY_RIGHT else -1),5)
		elif page=="map" and group in [0,3] and e.physical_keycode in [KEY_LEFT,KEY_RIGHT]:
			_action("map_aim",clampi(marker+(1 if e.physical_keycode==KEY_RIGHT else -1),0,499))
	if e is InputEventMouseMotion:
		if e.relative.length_squared()>1.: menu_focus.visible=false
		if page=="dialogue" and e.relative.length_squared()>1. and choice>=0:
			for button in buttons:
				if button[1]=="answer" and button[0].has_point(e.position):
					choice=-1
					break
		if preview.held: preview.rotate_view(e.relative)
		elif not drag.is_empty(): _slider_value(drag,e.position.x)
	if e is InputEventMouseButton:
		if e.pressed: menu_focus.visible=false
		if not e.pressed:
			preview.held=false
			drag={}
			return
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var step:=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			if page=="dialogue" and reading_item:scroll_item(step)
			elif page=="network": offset=clampi(offset+step,0,maxi(0,run.d.stations.size()-8))
			elif page=="routes": _action("routes_scroll",offset+step)
			elif page in ["tools","vehicles","factory"]: _action("step",step)
			elif page=="orders": _action("order_pick",posmod(work_page+step,8))
			elif page=="pack" and group==3:_scroll_receipts(step)
			elif page=="pack" and group==4:_bag_turn(step)
			elif page in ["map","station_book"] and group==2 and notebook>=0:_action("notebook_shift",step)
			elif page=="archive" and group==0: _action("exhibit",posmod(exhibit+step,C.RELICS.size()))
			elif page=="map" and group==1 and not run.d.quarry.active: q_shape=posmod(q_shape+step,5)
			elif page=="map" and group==4:_action("stop_index",posmod(stop_index+step,8))
			elif page=="map" and group in [0,3]:
				marker=clampi(marker+step,0,499)
				selected_zone=C.zone(marker)
			return
		if e.button_index!=MOUSE_BUTTON_LEFT or (page=="dialogue" and e.double_click): return
		var m:Vector2=e.position
		mouse=m
		for i in range(buttons.size()-1,-1,-1):
			var b=buttons[i]
			if b[0].has_point(m):
				# Между щелчками одна и та же кнопка может сменить
				# вопрос на готовый ответ. Для него нужен новый запрос.
				if e.double_click and b[1] in ["line_help","case_help","case_answer","case_hide"]:return
				menu_focus.remember(page,b)
				_action(b[1],b[2])
				return
		if page in ["tools","vehicles","factory"] and hero.has_point(m): preview.held=true

func _action(act:String,data:Variant) -> void:
	if _work_action(act,data) or _bag_button(act,data) or _station_action(act,data):return
	match act:
		"talk_save":save_talk()
		"inspect":inspect_item()
		"inspect_scroll":scroll_item(data)
		"case_film","case_splice":_film_select(data)
		"case_seek":
			if page=="casebook" and call_page==-3:
				film_time=clampf(8.*(mouse.x-data.position.x)/data.size.x,0.,8.)
				film_running=false
		"case_toggle":_film_toggle()
		"case_help","case_answer","case_hide":_request_help(act,data)
		"case_branch":
			if data in [52,65]:
				run.d.chapter.pick=data
				S.Chapter.track(run.d,true)
				if run.d.marker in [52,65]:run.d.marker=data
				buttons.clear()
		"case_pick":
			case_index=data
			call_page=-1
			game.chapter.stop_readback()
		"case_air":
			call_page=data
			game.chapter.stop_readback()
			buttons.clear()
		"case_listen":game.chapter.play_readback(data)
		"tab": game.open_menu(data)
		"answer":_answer(data)
		"station_tab":
			_show_notebook(-1)
			if data==8:
				if Stops.quiet(run.d):return
				if group!=4:stop_index=selected_zone
				group=4
			else:group=2 if data==1 else (1 if data==2 and run.d.won else (3 if data>=2 else 0))
			buttons.clear()
		"stop_index":stop_index=data; buttons.clear()
		"stop_people":stop_people=data; buttons.clear()
		"draisine":game.draisine.board(game)
		"stop_pin":
			var pin:=[stop_index,data]
			if page!="map" or group!=4 or not Stops.valid_pin(pin) or Stops.quiet(run.d):return
			if data not in Stops.CONTACTS[stop_index] and data not in Stops.DEVICES[stop_index]:return
			run.d.halt_pin=[] if run.d.halt_pin==pin else pin
			game.close_menu()
		"stop_rail":
			_action("map_aim",Stops.SPOTS[stop_index])
			group=0
			buttons.clear()
		"station_mark":
			var local=game.route.local
			local.follow(-1 if local.state.selected==data else data)
			if local.state.selected!=-1:game.close_menu()
			buttons.clear()
		"wish": S.Wish.toggle(run,data[0],data[1])
		"cashbook":
			if page!="pack":game.open_menu("pack")
			group=3
			lines_from=0
			buttons.clear()
		"cash_step":_scroll_receipts(data)
		"select": selected=data; buttons.clear()
		"sample": ice_sample=(ice_sample+1)%C.ICE.size()
		"try_tool":_open_stand()
		"stand_back":_close_stand()
		"test_strike":
			if sample_stand:sample_stand.strike(data==1)
		"sample_hand":
			if sample_stand:
				selected=data
				sample_stand.prepare(game,selected,ice_sample,int(sample_stand.alt))
				buttons.clear()
		"restore_view": preview.manual=false; preview.turn=0.; preview.roll=0.
		"step": selected=posmod(selected+data,_catalog().size()); buttons.clear()
		"inspect": game.open_menu("tools"); selected=data
		"panel_turn":
			if page=="workbench" and game._in_saloon(bench_id):
				if Cabinet.play(run,bench_id,data[0],data[1]):game.route.refresh_car(bench_id)
				buttons.clear()
		"exhibit": exhibit=data; buttons.clear()
		"relic_map":
			game.open_menu("map")
			_action("map_aim",data)
		"missing":
			for j in range(1,33):
				var i:int=(exhibit+j)%32
				if not run.d.relics.has(i):
					exhibit=i
					break
		"open_station": game.open_menu("network",data)
		"tech_jump": game.open_menu("upgrades"); _pin_tech(data)
		"group":
			if page=="upgrades": _branch_to(data)
			else: group=data
			buttons.clear()
		"zone":
			selected_zone=data
			marker=C.START[data]
		"q_shape": q_shape=data
		"q_ice": q_kind=data
		"q_order": game.visit_quarry(q_shape,q_kind)
		"map_aim":
			marker=data
			selected_zone=C.zone(marker)
		"mark":
			run.d.marker=marker
			game.close_menu()
		"pilot_next":
			marker=C.COUNT-1
			for i in C.COUNT:
				if run.clear_fraction(i)<1.:
					marker=i
					break
			selected_zone=C.zone(marker)
			buttons.clear()
		"pilot_go":
			if page=="map" and game.fleet.pilot.start(data[0],data[1]):game.close_menu()
		"pilot_stop":
			if page=="map":
				game.fleet.pilot.stop("Маршрут отменён")
				game.close_menu()
		"move": game.travel(data,-1,false,page=="map" and group==4)
		"equip":
			if run.equip(data):
				game.player.switch()
				game.close_menu()
		"level": run.improve(data); S.Wish.check(run)
		"buy_kit": run.prototype(data); S.Wish.check(run)
		"tech_node": _pin_tech(data)
		"branch": _branch_to(data)
		"directory":directory=not directory;buttons.clear()
		"fit_atlas":atlas.reset()
		"scale_atlas":_atlas_zoom(board.get_center(),data)
		"return_branch":_return_branch()
		"affordable":_follow_cash()
		"review_trips":_try_advice()
		"more_cash":list_offset=data;buttons.clear()
		"noop":pass
		"group_back": group=_category(data); _pin_tech(data)
		"overview_node": group=data[0]; _pin_tech(data[1])
		"invest": run.invest(data); S.Wish.check(run)
		"switch_part": run.toggle_part(data)
		"drone_menu","dispatch":
			if page!="upgrades": game.open_menu("upgrades")
			_branch_to(SWIFT_PAGE if act=="drone_menu" else CONTROL_PAGE)
		"swift_setting": run.d.swift[data]=not run.d.swift.get(data,true)
		"threshold": run.d.swift.threshold=data
		"batch":
			for s in run.d.stations:
				if s.kind==data[0] and run.enabled("dispatch"):s.active=data[1]
			game.logistics.net.index()
		"sort":
			game.logistics.net.toggle(run.station(data[0]),data[1])
		"standby":
			var line:Dictionary=run.station(data[0])
			if game.logistics.net.standby(line)!=data[1]:game.logistics.net.set_standby(line)
		"reclaim":
			game.logistics.net.reclaim(run.station(data))
			game.logistics.net.index()
		"line_page":network_page=data
		"remote_link":
			if not run.enabled("line_remote"):return
			if data<0 and link_from<0:_branch_to(10)
			elif data<0 or link_from<0:link_from=data
			elif game.logistics.link(link_from,data):link_from=-1
			network_page=0
		"swift_toggle": run.d.swift.active=not run.d.swift.active
		"swift_destination": run.d.swift.chosen=-1 if run.d.swift.chosen==data else data
		"relay": data.extend=not data.get("extend",false)
		"call": game.fleet.call_vehicle(data)
		"mount":
			game.fleet.mount(data)
			if run.d.riding>=0: game.close_menu()
		"place": game.begin_place(data)
		"toggle":
			data.active=not data.active
			if data.active and data.phase=="done":data.phase="work"
			game.logistics.net.index()
		"relocate": game.logistics.relocate(data,game.player.position)
		"sale": run.sell(data)
		"transfer": game.logistics.unload(data)
		"take": game.logistics.take(data)
		"range": game.logistics.set_zone(data[0],data[1],data[2])
		"remove":
			game.logistics.dismantle(data)
			selected=clampi(selected,0,run.d.stations.size()-1)
			offset=mini(offset,maxi(0,run.d.stations.size()-8))
		"scroll": offset=data
		"routes_scroll":
			offset=clampi(data,0,maxi(0,routes.size()-4))
			buttons.clear()
			_load_slot_cards()
		"cfg_tab":
			settings_tab=data
			offset=0
		"skip_intro":
			if page=="pause" and game.playing and S.Power.graduate(run,false,true):
				buttons.clear()
				game.close_menu()
		"bind": capture=data
		"reset": prefs.defaults(); prefs.save_options()
		"slide": drag=data; _slider_value(data,mouse.x)
		"bool": prefs.opts[data]=not prefs.opts[data]; game.configure()
		"limit":
			if not prefs.opts.vsync and data in prefs.LIMITS:
				prefs.opts.limit=data
				game.configure()
		"quality":
			prefs.opts.quality=data
			prefs.opts.scale=[.72,.92,1.][data]
			game.configure()
		"help_page": help_index=data
		_: game.menu_command(act,data)

func _slider_value(item:Dictionary,mx:float) -> void:
	var v:float=clampf((mx-item.x)/item.w,0.,1.)
	prefs.opts[item.key]=snappedf(lerpf(item.lo,item.hi,v),item.step)
	game.configure()

func _draw() -> void:
	if not game: return
	begin()
	if page=="draisine":
		game.draisine.draw(self)
		return
	if page=="line":
		link_panel.draw(self,game.dispatch)
		menu_focus.draw(self)
		return
	if page=="episode":
		_movie()
		return
	if page=="":
		draw_hud()
		_on_line()
		if game.draisine.fade>.0:draw_rect(Rect2(Vector2.ZERO,size),Color("#14201f",game.draisine.fade*.92))
	elif page=="evidence":_read_letter()
	elif page=="title": draw_title()
	elif page=="routes": _saved_routes()
	elif page=="dialogue": _talk_panel()
	elif page=="cinema": draw_cinema()
	elif page in ["pause","confirm","victory"]: _popup()
	else: _frame()
	if page!="dialogue":draw_notes()
	menu_focus.draw(self)

func _popup() -> void:
	if page=="victory" and run.d.chapter.line.credits:
		preload("res://ui/line_titles.gd").credits(self)
		return
	panel(0.,0.,size.x,size.y,Color("#081614ad"),0)
	var tx:=center.x-265.
	var ty:=center.y-266.
	if page!="pause":
		panel(tx,ty,530.,532.,Color("#142423fc"),22,LINE)
		emblem(Vector2(center.x,ty+61.),30.,AMBER)
	if page=="pause":
		var x:=center.x-437.
		var y:=center.y-288.
		panel(x,y,874.,576.,DARK,20,LINE)
		_paper(x+18.,y+18.,365.,540.)
		txt(x+44.,y+65.,"ПУТЕВОЙ ЛИСТ",16,PATINA,heavy)
		hatch(x+282.,y+50.,8,PATINA)
		var i:=C.index_at(run.d.player.z)
		txt(x+43.,y+128.,C.NAMES[C.zone(i)],24,INK,title,312.)
		txt(x+45.,y+164.,"Вагон № %03d   ·   %s км" % [i+1,decimal(i*.02)],17,PATINA,heavy)
		tile("tools",run.d.tool,Rect2(x+73.,y+188.,262.,174.))
		txt(x+43.,y+412.,"Расчищено   %d / 500" % run.d.cleared,18,INK,heavy)
		bar(x+43.,y+430.,307.,run.d.train*.002,PATINA,6.,Color("#bfae90"))
		if run.d.get("tutorial","")=="":
			btn(x+43.,y+466.,310.,48.,"Пропустить обучение","skip_intro",null,"",17)
		else:lines(x+43.,y+480.,game.current_goal(),302.,17,INK,23.,heavy)
		txt(x+430.,y+77.,"Пауза",35,PAPER,title)
		var entries=[["Продолжить","back"],["Дело Ильи","casebook"],["Сохранить","save"],["Настройки","settings"],["Как играть","help"],["Вернуться к пути","rescue"],["В главное меню","home"]]
		for i_btn in range(entries.size()):
			btn(x+429.,y+102.+i_btn*58.,401.,48.,entries[i_btn][0],entries[i_btn][1],null,"amber" if i_btn==0 else "")
		txt(x+431.,y+537.,"При выходе в меню игра сохранится",16,SUB)
	elif page=="confirm":
		middle(tx,ty+134.,530.,"Новая игра",32,PAPER,title)
		lines(tx+61.,ty+186.,"Начать главу «Свет в окнах»? Новый маршрут получит отдельное сохранение. Вы сможете вернуться к прежнему в главном меню.",412.,21,SUB,31.)
		btn(tx+58.,ty+333.,414.,52.,"Создать маршрут","restart",null,"amber")
		btn(tx+58.,ty+399.,414.,52.,"Отмена","back")
	else:
		middle(tx,ty+130.,530.,"Первый рейс",32,PAPER,title)
		middle(tx,ty+160.,530.,"500 вагонов свободны   ·   "+C.mass(run.d.mined)+" льда",18,AMBER,heavy)
		_finish_sheet(tx+58.,ty+173.,414.,PAPER,BRASS)
		btn(tx+58.,ty+365.,414.,54.,"Открыть полигон","quarry",null,"focus")
		btn(tx+58.,ty+434.,414.,54.,"Вернуться на линию","back")

func _frame() -> void:
	if page!="upgrades":_navigation()
	match page:
		"workbench":_bench()
		"orders":_orders()
		"casebook":_casebook()
		"station_book":_station_page(game.route.local)
		"docket":_docket()
		"pack": _pack()
		"tools","vehicles","factory": _showroom()
		"upgrades": _improve()
		"map": _map()
		"archive": _archive()
		"stats": _stats()
		"settings": _preferences()
		"network": _network()
		"help": _help()
	_hover()

func _archive() -> void:
	_tabs(["Находки   ·   %d / 32" % run.d.relics.size(),"Журнал поезда   ·   %d / 8" % run.d.pages.size(),"Достижения"],group)
	var y:=by+3.
	if group==0:
		_gallery(y)
	elif group==1:
		for i in range(8):
			btn(bx,y+i*77.,355.,65.,C.NAMES[i],"zone",i,"selected" if i==selected_zone else "")
			icon("ok" if run.d.pages.has(i) else "lock",Vector2(bx+31.,y+i*77.+32.),LIGHT if run.d.pages.has(i) else DIM)
		var x:=bx+378.
		_paper(x,y,909.,604.,false)
		hatch(x+38.,y+37.,12,PATINA,5.,18.)
		emblem(Vector2(x+822.,y+83.),39.,PATINA)
		draw_circle(Vector2(x+822.,y+83.),55.,Color(PATINA,.42),false,2.,true)
		txt(x+38.,y+126.,"Письмо %02d   /   %s"%[selected_zone+1,C.NAMES[selected_zone]],27,INK,title,687.)
		for i in range(8): rule(x+45.,y+222.+i*41.,806.,Color(PATINA,.25))
		var content:String=C.LETTERS[selected_zone] if run.d.pages.has(selected_zone) else "Откройте чемодан в любом вагоне этого участка, чтобы прочитать письмо."
		lines(x+46.,y+212.,content,786.,24,INK,41.)
		txt(x+45.,y+562.,"ИЗ АРХИВА «ПОЛЯРНОЙ СТРЕЛЫ»",15,PATINA,heavy)
		right(x+475.,y+562.,377.,"СЕВЕРНАЯ МАГИСТРАЛЬ   /   07",15,PATINA,heavy)
	else:
		var list:Array=[["Большой замах","Купите скребок",1 in run.d.tools],["Ледяное окно","Найдите первый чемодан",run.d.finds>0],["Путеец","Освободите 10 вагонов",run.d.cleared>=10],["Без рук","Доверьте роботам 100 т",run.d.auto_kg>=100000.],["Восемь огней","Зажгите все маяки",run.d.beacons.size()==8],["Почтальон","Соберите все письма",run.d.pages.size()==8],["Хранитель","Найдите все 32 предмета",run.d.relics.size()==32],["Первый рейс","Запустите локомотив",run.d.won]]
		for j in range(list.size()):
			var xx:=bx+(j%2)*652.
			var yy:=y+floorf(j/2.)*156.
			panel(xx,yy,635.,141.,PANEL,12)
			var pos:=Vector2(xx+77.,yy+70.)
			draw_circle(pos,47.,DARK,true,-1.,true)
			var key:String=["steel","survey","boots","robot","relay","post","filter","speed"][j]
			_pict(key,Rect2(pos-Vector2(35.,34.),Vector2(70.,68.)),list[j][2])
			txt(xx+148.,yy+58.,list[j][0],21,PAPER,title)
			txt(xx+148.,yy+99.,list[j][1],18,SILVER)
			icon("ok" if list[j][2] else "lock",Vector2(xx+592.,yy+45.),LIGHT if list[j][2] else DIM)


func _network() -> void:
	var all:Array=run.d.stations
	if all.is_empty(): return
	selected=clampi(selected,0,all.size()-1)
	for j in range(offset,mini(all.size(),offset+8)):
		var it:Dictionary=all[j]
		var y:=by+4.+(j-offset)*63.
		var r:=Rect2(bx,y,342.,56.)
		var h:=clickable(r,"select",j)
		slab(r,SELECTED if selected==j else (OVER if h else PANEL),10,BRASS if selected==j else Color.TRANSPARENT)
		draw_circle(Vector2(bx+19.,y+28.),6.,LIGHT if it.active else DIM)
		txt(bx+38.,y+24.,"%s · %02d" % [C.BUILD[it.kind][0],it.id],16,PAPER,heavy,279.)
		txt(bx+38.,y+44.,"№ %03d   ·   %.0f м   ·   %s" % [C.index_at(it.pos.z)+1,it.pos.distance_to(game.player.position),C.mass(S.weight(it.stock))],14,SUB)
	btn(bx,by+516.,163.,39.,"Выше","scroll",offset-1,"" if offset>0 else "muted",15)
	btn(bx+177.,by+516.,165.,39.,"Ниже","scroll",offset+1,"" if offset+8<all.size() else "muted",15)
	if run.enabled("dispatch"):
		btn(bx,by+573.,167.,48.,"Добавить","tab","factory","",16)
		btn(bx+177.,by+573.,165.,48.,"Диспетчер","dispatch",null,"focus",16)
	else:btn(bx,by+573.,342.,48.,"Новое оборудование","tab","factory","focus")
	var s:Dictionary=all[selected]
	var sx:=bx+362.
	var sy:=by+4.
	_paper(sx,sy,324.,274.)
	tile("factory",s.kind,Rect2(sx+22.,sy+23.,277.,219.))
	_cargo_control(s,sx,sy+288.)
	var x:=bx+706.
	var y:=by+4.
	var kg:=S.weight(s.stock)
	var cap:float=kg+run.room(s)
	var near:bool=game.player.position.distance_to(s.pos)<5.
	panel(x,y,580.,616.)
	txt(x+23.,y+47.,"%s   /   %02d" % [C.BUILD[s.kind][0],s.id],23,PAPER,title,526.)
	var phase:String=game.logistics.net.status(s)
	pill(x+24.,y+66.,phase,BRASS if s.active else AMBER)
	right(x+289.,y+85.,261.,"Вагон № %03d"% (C.index_at(s.pos.z)+1),17,SUB,heavy)
	if s.kind==2:
		_route_card(s,x,y)
	else:
		txt(x+24.,y+141.,"Запас  %s  /  %s" % [C.mass(kg),C.mass(cap)],18,PAPER,heavy)
		bar(x+24.,y+160.,524.,kg/maxf(cap,.1))
		if s.kind==0:
			var factor:float=game.logistics.net.multiplier(s)
			if S.Power.nearby(run.d,s.pos,4):factor*=1.25
			if run.d.discoveries.has(185):factor*=1.12
			txt(x+24.,y+204.,"Вода %s л   ·   %s/с   ·   %d %s" % [decimal(s.water,1),C.mass(run.value("melt")*factor),int(game.logistics.net.multiplier(s)),"котла" if game.logistics.net.multiplier(s)>1. else "котёл"],17,SUB,heavy,519.)
			txt(x+24.,y+247.,"К продаже   "+S.Ledger.rub(s.bill,false),20,AMBER,heavy)
			btn(x+24.,y+277.,527.,46.,"Продать воду","sale",s,"focus" if (near or run.value("auto")>0.) and s.bill>0. else "muted")
		if s.kind==1:
			_store_card(s,x,y)
		if s.kind in [0,1]:
			var car:Dictionary=game.logistics.cargo(s.pos,8.5) if run.d.riding<0 else run.vehicle(run.d.riding)
			var has_source:bool=S.weight(run.d.bag)>.001 or (not car.is_empty() and S.weight(car.stock)>.001)
			btn(x+24.,y+337.,253.,48.,"Разгрузить","transfer",s,"" if near and has_source and run.room(s)>.001 else "muted")
			btn(x+293.,y+337.,258.,48.,"Взять лёд","take",s,"" if near and kg>.001 and run.value("bag")-S.weight(run.d.bag)>.001 else "muted")
			if run.d.mods.has("swift"):
				var linked:bool=run.d.swift.chosen==s.id
				btn(x+24.,y+400.,527.,43.,"«Стриж» доставляет сюда   ·   Отменить" if linked else "Принимать груз «Стрижа»","swift_destination",s.id,"selected" if linked else "",16)
			elif not near: txt(x+24.,y+426.,"Для переноса груза подойдите ближе.",16,SUB)
		elif s.kind>=3:
			var region:String="Полигон у станции «Иней»" if s.zone==-1 else "Зона   № %03d   —   %03d" % [s.zone+1,s.zone+s.reach]
			txt(x+24.,y+206.,region+"    ·    Рейсы %d"%s.trips,18,PAPER,heavy)
			var planned:int=s.get("plan_length",s.reach)
			btn(x+24.,y+226.,117.,42.,"− 1","range",[s,s.zone-1,planned])
			btn(x+147.,y+226.,117.,42.,"+ 1","range",[s,s.zone+1,planned])
			btn(x+277.,y+226.,279.,42.,"От текущего вагона","range",[s,C.index_at(game.player.position.z),planned])
			var plan_text:="Длина зоны в вагонах"
			if planned!=s.reach:
				plan_text="Длина при следующем назначении"
				if s.zone+s.reach==C.COUNT:plan_text="Длина зоны   ·   до конца состава осталось %d"%s.reach
			txt(x+24.,y+302.,plan_text,16,SUB)
			for j in range(6):
				var count:int=game.logistics.ZONES[j]
				btn(x+24.+j*89.,y+318.,84.,39.,str(count),"range",[s,s.zone,count],"selected" if planned==count else "")
			if s.kind!=4 and run.d.quarry.active:
				btn(x+24.,y+392.,527.,48.,"Полигон   ·   В работе" if s.zone==-1 and s.active else "Назначить на полигон","range",[s,-1,0],"selected" if s.zone==-1 and s.active else "")
			elif run.d.mods.has("relay") and s.kind!=4:
				var active:bool=s.get("extend",false)
				btn(x+24.,y+392.,527.,48.,"«Эстафета»   ·   Включена" if active else "Включить «Эстафету»","relay",s,"selected" if active else "")
			elif s.kind==4 and run.enabled("dispatch"):
				lines(x+24.,y+392.,"Отметьте сорта слева. Перехвачено у работающих машин   "+C.mass(s.get("intercepted",0.))+".",508.,16,BRASS,23.)
			else: lines(x+24.,y+395.,"Курьер забирает грузы из зоны. Бур и «Паук» отвозят каждую партию сами.",506.,16,SUB,24.)
	btn(x+24.,y+469.,248.,49.,"Остановить" if s.active else "Запустить","toggle",s)
	if s.kind!=2:
		var can_relocate:bool=(s.id!=0 or run.can_relocate()) and kg<.001 and s.bill<.001 and not game.logistics.has_links(s.id)
		var message:="Переместить ко мне"
		if not can_relocate:
			if game.logistics.has_links(s.id): message="Снимите ленты"
			elif s.bill>.001 or kg>.001: message="Нужна разгрузка"
			else: message="Платформа закрыта"
		btn(x+287.,y+469.,264.,49.,message,"relocate",s.id,"" if can_relocate else "muted",16)
	if s.id!=0:
		var can_remove:bool=kg<.0001 and s.bill<.0001 and not game.logistics.has_links(s.id)
		btn(x+24.,y+543.,528.,46.,"Демонтаж   ·   вернуть 80%" if can_remove else "Сначала освободите оборудование","remove",s.id,"danger" if can_remove else "muted",16)
	else:
		lines(x+24.,y+559.,("Вдали от станции нажмите "+prefs.label("transfer")+" с полным рюкзаком. Плавильня должна быть пустой." if run.can_relocate() else "Продайте 2 600 л воды или освободите вагон. После этого пустую плавильню можно передвигать."),525.,16,SUB,23.)

func _slider(x:float,y:float,key:String,label:String,lo:float,hi:float,step:float) -> void:
	var value:float=prefs.opts[key]
	txt(x,y+21.,label,16,PAPER,heavy)
	var n:String="%d%%" % roundi(value*100.)
	if key=="sensitivity": n=decimal(value)
	if key=="fov": n="%d°"%roundi(value)
	right(x+253.,y+21.,116.,n,17,BRASS,heavy)
	var t:=inverse_lerp(lo,hi,value)
	bar(x,y+41.,369.,t,BRASS,6.)
	draw_circle(Vector2(x+369.*t,y+44.),8.,PAPER,true,-1.,true)
	clickable(Rect2(x-8.,y+28.,385.,31.),"slide",{"x":x,"w":369.,"key":key,"lo":lo,"hi":hi,"step":step})

func _preferences() -> void:
	_tabs(["Изображение и звук","Управление"],settings_tab,"cfg_tab")
	var x:=bx
	var y:=by+62.
	if settings_tab==1:
		var list:Array=prefs.INPUT.keys()
		var rows:=ceili(list.size()*.5)
		for j in list.size():
			var key:String=list[j]
			var xx:=x+651.*floori(j/float(rows))
			var yy:=by+float(j%rows)*51.
			panel(xx,yy,636.,46.,PANEL,8)
			txt(xx+22.,yy+30.,prefs.INPUT[key][0],18,PAPER,heavy,319.)
			btn(xx+354.,yy+5.,268.,36.,"Нажмите клавишу…" if capture==key else prefs.label(key),"bind",key,"selected" if capture==key else "",17)
		txt(x+5.,by+603.,"Выберите действие и нажмите клавишу или кнопку мыши. Esc отменяет назначение.",17,SUB,heavy,936.)
		btn(x+982.,by+571.,305.,48.,"По умолчанию","reset")
		return
	y=by
	for k in range(3):
		var dx:=x+k*433.
		panel(dx,y,421.,622.,PANEL,13)
		txt(dx+25.,y+48.,["Изображение","Управление","Звук"][k],21,PAPER,title)
		rule(dx+25.,y+71.,371.)
	x+=26.
	y+=94.
	txt(x,y+17.,"Качество графики",18,PAPER,heavy)
	for k in range(3):
		btn(x+126.*k,y+37.,119.,42.,["Низкое","Среднее","Высокое"][k],"quality",k,"selected" if prefs.opts.quality==k else "",15)
	_slider(x,y+111.,"scale","Масштаб 3D",.5,1.,.02)
	_slider(x,y+199.,"fov","Угол обзора",60.,100.,1.)
	_slider(x+433.,y+3.,"sensitivity","Чувствительность мыши",.03,.54,.01)
	_slider(x+866.,y+3.,"sound","Эффекты",0.,1.,.01)
	_slider(x+866.,y+99.,"music","Музыка",0.,1.,.01)
	_slider(x+866.,y+195.,"ambient","Окружение",0.,1.,.01)
	var pairs:=[["fullscreen","На весь экран"],["vsync","Вертикальная синхронизация"],["snow","Снегопад"],["fps","Показывать частоту кадров"],["motion","Движение камеры и меню"],["inverse","Инверсия по вертикали"],["autosave","Автосохранение"],["hints","Подсказки"],["large_hud","Крупный интерфейс"]]
	for k in pairs.size():
		var pair:Array=pairs[k]
		var xx:=x if k<4 else x+433.
		var yy:=y+(267.+49.*k if k<4 else 87.+(k-4)*62.)
		txt(xx,yy+26.,pair[1],16,PAPER,heavy,282.)
		var enabled:bool=prefs.opts[pair[0]]
		var toggle:=Rect2(xx+305.,yy+6.,60.,30.)
		var hover:=clickable(toggle.grow(6.),"bool",pair[0])
		slab(toggle,BRASS if enabled else (LINE if hover else DARK),15)
		draw_circle(toggle.position+Vector2(45. if enabled else 15.,15.),10.,DARK if enabled else DIM,true,-1.,true)
	if prefs.opts.vsync:
		middle(x,y+493.,369.,"Лимит по частоте экрана",17,BRASS,heavy)
	else:
		txt(x,y+491.,"Лимит, кадр/с",16,PAPER,heavy,147.)
		for j in prefs.LIMITS.size():
			var fps:int=prefs.LIMITS[j]
			btn(x+150.+j*75.,y+462.,68.,42.,str(fps),"limit",fps,"selected" if prefs.opts.limit==fps else "",16)
	btn(x+432.,y+396.,369.,50.,"Назначить клавиши","cfg_tab",1)
	lines(x+434.,y+480.,"Во время работы с этим меню игра приостановлена.",354.,16,SUB,23.)
	_slider(x+866.,y+291.,"caption_scale","Размер субтитров",1.,1.35,.05)
	rule(x+866.,y+374.,369.)
	middle(x+867.,y+411.,369.,"ВЕРА    /    РАЦИЯ",16,BRASS,heavy)
	middle(x+867.,y+457.,369.,"Как слышно, Илья?",roundi(23.*prefs.opts.caption_scale),PAPER,heavy)

func _help() -> void:
	_tabs(["Первые шаги","Инструменты","Логистика","Вагоны","Проекты","Наряды","Иней","На линии","Связь"],help_index,"help_page")
	var groups:Array=[
		[["Снимите корку","Подойдите к бирюзовому льду. Цельтесь в разные точки. Оранжевый прицел означает, что инструмент достаёт до льда."],
		["Сдайте лёд","У жаровни нажмите %s. Готовую воду можно продать при следующей сдаче. После включения света в № 001 поищите приёмный рукав у второго вагона."%prefs.label("transfer")],
		["Купите скребок","Накопите %s, откройте магазин клавишей %s. Лезвием удобно снимать широкие полосы перед дверью."%[C.money(C.TOOLS[1][1]),prefs.label("store")]],
		["Рюкзак и счёт","Клавиша %s открывает рюкзак. Загляните в «Счёт», чтобы узнать, за что вам заплатили. Чем больше воды продано, тем прочнее рама рюкзака."%prefs.label("pack")]],
		[["Работа","%s — основной удар, %s — особый приём. Взмах запоминает один следующий удар. В улучшениях открывается работа при удержании."%[prefs.label("primary"),prefs.label("secondary")]],
		["Смена","Колесо мыши и цифры от 1 до 0 меняют купленные инструменты. В рюкзаке можно посмотреть подсказки для каждого вида льда."],
		["Доступ к крыше","Вырубите ступени дополнительным режимом лопаты. Пружинные кошки увеличат высоту прыжка. Для последних участков купите сканер."],
		["Крошка и сколы","Мелкие осколки осыпаются при ударе. Если видите блеск на краю ступени, осмотрите её поближе. Отдельный осколок можно подобрать."]],
		[["Машины","%s вызывает машину, %s — сесть и выйти. Белые деления показывают лёд, красная черта — ваше положение. Держите %s на ходу, чтобы снимать больше за проезд."%[prefs.label("tech"),prefs.label("interact"),prefs.label("jump")]],
		["Перегрузка","У машины %s грузит лёд. После продажи 2 600 л или расчистки вагона этой же кнопкой можно подтянуть пустую плавильню с расстояния 18 м."%prefs.label("transfer")],
		["Линия","Установите контейнер, затем плавильню. Выберите ленту, укажите по очереди источник и приёмник на одной стороне пути. Текущая длина — до %d м."%run.amount("line_span")],
		["Роботы","Задайте начало и длину зоны в разделе «Управление». Рабочий радиус сейчас %d м. Курьер доставляет лёд из контейнера на плавильню."%run.amount("relay_link")]],
		[["Двери","Отколите лёд с жёлтой ручки. Нажмите %s. Уберите лёд под дверью по отметкам. Когда выедут ступеньки, очистите проём до плеч и выше."%prefs.label("interact")],
		["Тайники","Включите фонарь клавишей %s. Загляните за мебель и поищите маленький рычаг на перегородке. Находки приносят кристаллы и детали."%prefs.label("light")],
		["Станции на карте","Откройте карту клавишей %s. В «Станциях» выберите жителя или предмет, чтобы поставить метку. У прибора можно попросить наводку, затем решение. После отъезда загляните ещё раз."%prefs.label("map")],
		["Запуск","Ведите дело Ильи через путевую связь (%s). Для пуска нужны ответ бригады, открытые ворота и 500 чистых вагонов. Ключ в кабине № 500. После рейса можно вернуться."%prefs.label("dispatch")]],
		[["Дрон «Стриж»","Улучшите рюкзак и ботинки. Укажите дрону приёмник в разделе «Цех». Сначала он забирает полный рюкзак. Потом можно менять порог и запускать целое звено."],
		["Лебёдка «Якорь»","Наведитесь на лёд и нажмите %s. Чтобы отцепиться, нажмите ещё раз. Развивайте трос, чтобы попасть на крышу, закрепиться у уступа или перелететь на соседний вагон."%prefs.label("winch")],
		["Контур «Гейзер»","Мотор плавит лёд в дороге. Накопите пар и включите разгон. Удерживайте %s при работе захватом, чтобы увеличить выемку."%prefs.label("sprint")],
		["Узел «Север»","Выберите ленту в диспетчерской и задайте сорта льда. С развилками можно отправить груз в разные печи. Назначьте резерв на случай переполнения."]],
		[["Местные работы","Клавиша %s открывает журнал. Выберите наряд и нажмите «Вести к заданию». Если освободили вагон заранее, просто вернитесь к его двери."%prefs.label("worklog")],
		["Автопилот","Сядьте в машину с «Проводником». На карте укажите вагон и нажмите «Ехать». С автозахватом тяжёлая машина сможет ещё и расчищать путь."],
		["Самостоятельный рейс","У оранжереи № 053 отправьте «Борей» на пробную смену через карту. Для заказов по всей линии выполните «Вахту на мосту» и установите «Вторую смену»."],
		["Свободная игра","После запуска выберите форму и сорт льда на карте полигона. Чередуйте ручную работу, машины и роботов. Печи и коллекции остаются с вами."]],
		[["У первого вагона","На окне почтового вагона висит сумка. Очистите крепления и снимите её. Внутри найдётся кое-что для рюкзака и след потерянного груза."],
		["В посёлке","Вера дежурит у вокзальных часов. Тимур работает во дворе за вокзалом. Подойдите и нажмите %s. Можно прийти после расчистки."%prefs.label("interact")],
		["Записи","В журнале (%s) и на карте (%s) есть «Иней». Загляните в записи нужного дела. Подсказки открываются по одной. Только третья показывает следующий шаг."%[prefs.label("worklog"),prefs.label("map")]],
		["Вещи с собой","Нажмите %s и выберите «Вещи». Находку можно показать жителю. Запечатанную почту можно передать лично или отправить через рабочий лоток."%prefs.label("pack")]],
		[["Рамы на карте","Знак П отмечает пульт. Оставьте «Борей» или «Вихрь» справа от поезда. Освободите один из двух рычагов и нажмите %s. Рама отправит лёд в кузов."%prefs.label("interact")],
		["Два привода","Пустите раму с «Эхом» в руках, чтобы добраться дальше. Тут же возьмите «Тайфун» и ещё раз нажмите %s на том же рычаге для ускорения."%prefs.label("interact")],
		["Гребёнка","У моста найдите зубцы. На ходу держите %s и %s. Подруливайте, удерживая белую черту в полосе. За пропущенным льдом можно вернуться задним ходом."%[prefs.label("jump"),prefs.label("secondary")]],
		["Ручная работа","Нажмите %s «Эхом» по металлу обшивки. Звук найдёт лёд за стенкой. На крыше «Тайфун» тем же приёмом отгружает срез прямо в кузов рядом."%prefs.label("secondary")]],
		[["Путевая связь","Нажмите %s, чтобы выйти к бригаде или вернуться в машину. В разделе «Материалы» остаются находки, с которыми уже можно работать."%prefs.label("dispatch")],
		["Кабель под током","Вдоль поезда идёт линия связи. Перед сцепкой оставьте лёд у красного флажка. После проверки следующей секции техника продолжит работу."],
		["Паровой кожух","У жёлтых стоек с № 109 держите %s и %s. Езжайте под соплами. Для толстого льда зажмите %s у янтарных делений, на тонком отпустите."%[prefs.label("jump"),prefs.label("secondary"),prefs.label("sprint")]],
		["Парная скоба","Впереди табличка с двумя номерами? Сбавьте газ. В середине полосы нажмите одновременно %s и %s. Следующая скоба потребует нового пуска."%[prefs.label("primary"),prefs.label("secondary")]]]
	]
	var illustrations:Array=[
		[["tools",0],["factory",0],["tools",1],["tech","bag"]],
		[["tools",4],["tools",5],["tech","winch"],["tools",6]],
		[["vehicles",4],["vehicles",2],["factory",2],["factory",5]],
		[["tools",1],["tech","survey"],["tech","post"],["tech","relay"]],
		[["tech","swift"],["tech","winch"],["tech","geyser"],["tech","dispatch"]],
		[["tech","post"],["tech","pilot"],["tech","pilot_blade"],["vehicles",5]],
		[["item",-1],["item",-4],["item",-2],["item",7]],
		[["vehicles",4],["tools",8],["vehicles",5],["tools",9]],
		[["tech","post"],["tech","relay"],["vehicles",4],["vehicles",5]]
	]
	for j in range(4):
		var x:=bx+j%2*652.
		var y:=by+floorf(j/2.)*318.
		var info:Array=groups[help_index][j]
		var pic:Array=illustrations[help_index][j]
		panel(x,y,635.,303.,PANEL,13)
		txt(x+24.,y+49.,"%02d"%(j+1),18,BRASS,title)
		txt(x+78.,y+50.,info[0],22,PAPER,title,522.)
		rule(x+25.,y+80.,583.)
		var area:=Rect2(x+30.,y+104.,157.,157.)
		if pic[0]=="tech": _pict(pic[1],area)
		elif pic[0]=="item": _object_icon(pic[1],area)
		else: tile(pic[0],pic[1],area)
		lines(x+213.,y+123.,info[1],393.,18,SILVER,26.)



func _gallery(y:float) -> void:
	if clue_key!=exhibit:
		clue=Collection.clue(run.d,exhibit,C.index_at(run.d.player.z))
		clue_key=exhibit
	for i in range(C.RELICS.size()):
		var x:=bx+(i%8)*100.
		var top:=y+floorf(i/8.)*125.
		var found:bool=run.d.relics.has(i)
		var cell:=Rect2(x,top,91.,115.)
		var h:=clickable(cell,"exhibit",i)
		var shade:=PANEL if found else LOCKED
		if h or i==exhibit: shade=OVER
		slab(cell,shade,9,AMBER if i==exhibit else (BRASS if h else (EDGE if found else LINE)),2 if i==exhibit else 1)
		_relic_image(i,Rect2(x+9.,top+12.,73.,70.),found)
		txt(x+11.,top+101.,"%02d"%(i+1),15,AMBER if i==exhibit else (BRASS if found else DIM),heavy)
		if found: right(x+44.,top+101.,36.,"×%d"%run.d.relics[i],14,LIGHT,heavy)
		else: icon("lock",Vector2(x+68.,top+95.),DIM)
	var count:int=run.d.relics.size()
	bar(bx,y+520.,791.,float(count)/32.,LIGHT)
	txt(bx,y+564.,"Предметов в коллекции    %d / 32"%count,20,PAPER,heavy)
	txt(bx,y+598.,"Копии приносят деньги и кристаллы.",17,SUB)
	if count<32: btn(bx+519.,y+548.,272.,52.,"К следующей находке","missing",null,"",17)
	var x:=bx+812.
	var found:bool=run.d.relics.has(exhibit)
	_paper(x,y,477.,309.,false)
	hatch(x+24.,y+24.,7,PATINA)
	right(x+145.,y+38.,308.,"АРХИВ   /   ПРЕДМЕТ  %02d"%(exhibit+1),15,PATINA,heavy)
	_relic_image(exhibit,Rect2(x+38.,y+60.,402.,223.),found)
	if not found:
		draw_circle(Vector2(x+238.,y+170.),26.,DARK,true,-1.,true)
		icon("lock",Vector2(x+238.,y+170.),PAPER)
	var name_text:String=C.RELICS[exhibit] if found else "Неизвестный предмет"
	txt(x+1.,y+364.,name_text,25,PAPER,title,471.)
	if found:
		lines(x+1.,y+405.,Collection.HISTORY[exhibit],465.,18,SILVER,26.)
		if exhibit==7 and run.d.personal.fox!="":
			var note:String={"held":"С собой","kept":"Оставлена себе","sold":"Продана Вере","traded":"Обменяна на компас","settled":"Награда получена"}.get(run.d.personal.fox,"")
			txt(x+1.,y+483.,"№ 001    ·    "+note,17,BRASS,heavy,466.)
	else:
		var where:="потайном отсеке" if clue.get("bonus",false) else "дорожном чемодане"
		lines(x+1.,y+405.,"Ищите в "+where+". На карте можно отметить ближайший вагон с такой находкой.",465.,18,SILVER,26.)
	if not clue.is_empty():
		var i:int=clue.index
		txt(x+1.,y+522.,C.NAMES[C.zone(i)]+"   ·   "+C.CARS[C.car(i)].to_lower()+"   /   "+("тайник" if clue.bonus else "чемодан"),17,BRASS,heavy,473.)
		btn(x,y+544.,477.,58.,"Показать вагон № %03d на карте" % (i+1),"relic_map",i,"" if found else "amber")
	else: txt(x+1.,y+560.,"Найдены все экземпляры",18,LIGHT,heavy)


func _load_slot_cards() -> void:
	for i in range(offset,mini(offset+4,routes.size())):
		if not route_info.has(i): route_info[i]=game.slots.detail(routes[i])

func _saved_routes() -> void:
	panel(0.,0.,size.x,size.y,Color("#071410ab"),0)
	var x:=center.x-506.
	var y:=center.y-367.
	panel(x,y,1012.,734.,DARK,20,LINE)
	txt(x+39.,y+66.,"Маршруты",33,PAPER,title)
	right(x+405.,y+61.,478.,"При выходе маршрут сохраняется автоматически",16,SUB,heavy)
	small_icon(Rect2(x+929.,y+27.,48.,48.),"close","back",null,true,PANEL)
	rule(x+37.,y+94.,937.)
	for i in range(offset,mini(offset+4,routes.size())):
		var s:Dictionary=route_info[i]
		var active:bool=s.path==run.save_path
		var line:float=y+117.+(i-offset)*130.
		panel(x+36.,line,940.,116.,PANEL,12,BRASS if active else LINE)
		if not s.ok:
			txt(x+63.,line+45.,"Маршрут № %02d"%s.slot,20,PAPER,heavy)
			txt(x+63.,line+83.,"Не удалось открыть сохранение и резервную копию",17,WARN)
			continue
		var car_id:=C.index_at(s.player.z)
		tile("tools",s.tool,Rect2(x+51.,line+12.,105.,93.))
		txt(x+180.,line+36.,"№ %02d    ·    %s"%[s.slot,C.NAMES[C.zone(car_id)]],21,PAPER,title,333.)
		txt(x+180.,line+67.,"Вагон %03d   ·   %d ч %02d мин   ·   %s"%[car_id+1,s.elapsed/3600,s.elapsed/60%60,C.money(s.money)],16,SILVER,heavy,357.)
		txt(x+180.,line+93.,game.slots.local_time(s.time)+("   ·   Резерв" if s.backup else ""),15,AMBER if s.backup else SUB,heavy,323.)
		txt(x+563.,line+51.,"Поезд отправлен" if s.won else "Свободно %d / 500"%s.cleared,17,LIGHT if s.won else BRASS,heavy)
		bar(x+563.,line+69.,177.,s.progress/500.,LIGHT)
		btn(x+770.,line+32.,182.,52.,"Продолжить","load_route",s.slot,"focus" if active else "",17)
	if routes.is_empty(): middle(x+38.,y+345.,936.,"Здесь появятся сохранённые маршруты",21,SUB,heavy)
	btn(x+36.,y+649.,290.,53.,"Новая игра","restart",null,"amber")
	if routes.size()>4:
		btn(x+572.,y+649.,155.,53.,"Выше","routes_scroll",offset-1,"" if offset>0 else "muted",16)
		btn(x+738.,y+649.,155.,53.,"Ниже","routes_scroll",offset+1,"" if offset+4<routes.size() else "muted",16)
		right(x+901.,y+682.,73.,"%d / %d"%[offset+4,routes.size()],15,SUB,heavy)
