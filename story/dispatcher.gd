extends RefCounted
## Рабочее радио. Открывается только по собственной команде игрока.
## Замена меню мира не управляет ни добычей, ни списанием ресурсов.
const Ch=preload("res://core/chapter.gd")
const R=Ch.RouteLine
const W=Ch.LineWork
const Text=preload("res://story/line_text.gd")
const Jobs=preload("res://core/work_orders.gd")
# После работы у борта можно вернуться с бригадой к верстаку внутри.
const JOBS_AFTER:={2:3,3:4,5:6}
const C=preload("res://core/catalog.gd")
var game
var mode:=""
var message:=""
var last:=-1
var timer:=.0
var ping:=.0
var review:=-1
var page:=0
var dial:=.0
var pressing:=false
var back_to:=""
var quick:=false
var flash:=.0
var filed:=-1
var notice:=""
var model:Dictionary={}
var replaying:=false
var task:=-1
var parallel:=false
var foley:=preload("res://story/line_foley.gd").new()
var projector:=preload("res://story/line_projector.gd").new()
var back_drop:=""
var dragging:=false
var cursor:=Vector2.ZERO
var clip:=Rect2()
var seeking:=-1.
var stop_after:=-1.
var path:=[]
var sheet:=0
var chosen:=-1
var slide:=.0

func install(host)->void:
	game=host
	foley.bind(game.audio)

func reset()->void:
	mode=""
	message=""
	last=-1
	timer=.0
	ping=.0
	dial=.0
	pressing=false
	back_to=""
	review=-1
	model={}
	task=-1
	notice=""
	replaying=false
	filed=-1
	parallel=false
	foley.stop()
	projector.clear()
	dragging=false
	clip=Rect2()
	slide=0.

func data()->Dictionary:
	return game.run.d

func state()->Dictionary:
	return game.run.d.chapter.line

func vehicle()->int:
	var v:Dictionary=data().chapter
	if v.return_to<0 or v.parked<0 or data().riding>=0:return -1
	return game.parked_for_case()

func destination()->int:
	var d:=data()
	if not d.chapter.exchange:return Ch.target(d)
	return R.next(d)

func known(i:int)->bool:
	var d:=data()
	# Визит на место уже идущих работ доступен даже при ранней
	# отправке бригады. Пустую точку на карте только отмечаем.
	return game.can_travel(i) or d.progress.get(i,.0)>0.

# Наряд не выбирается сам. Нужны оба вскрытых прибора и доступная стоянка.
# Уже взятый наряд имеет приоритет. Наличие фотокопии не заменяет осмотр в салоне.
func inside_job()->int:
	if mode not in ["call","result"]:return -1
	var d:=data()
	var n:int=d.assignment
	if n<0:
		if mode=="result":n=JOBS_AFTER.find_key(filed) if filed in JOBS_AFTER.values() else -1
		else:n=C.zone(C.index_at(game.player.position.z))
	if not JOBS_AFTER.has(n) or R.step(d)<=JOBS_AFTER[n]:return -1
	var spots:Array=Jobs.TASKS[n].at
	var picks:Array=spots.duplicate()
	if n==5:picks.reverse()
	for i in picks:
		if not state().pieces.has(i):return -1
	for i in picks:
		if not Jobs.has_site(d,i):return i if known(i) else -1
	return -1

func visit_shop(i:int)->void:
	if i<0 or i!=inside_job():return
	data().assignment=Jobs.order(i)
	data().chapter.resume_order=-1
	if data().riding<0 and game._in_saloon(i):
		game.close_menu()
		return
	visit(i,true)

func present()->bool:
	return data().chapter.return_to>=0 and data().riding<0

func open(which:="",restore:=false)->void:
	if not game.playing or game.chapter.cinematic:return
	var a:=state()
	var d:=data()
	back_to=game.ui.page if game.ui.page in ["casebook","pause","victory"] else ""
	var wanted:=which
	if wanted.is_empty() and restore:wanted=a.get("screen","")
	if wanted.is_empty():
		wanted="call"
		if R.step(d)>=3 and R.ready(d) and not present():wanted="solve"
		if R.step(d)==R.LAST and not a.doors and gate_power():wanted="gates"
		if d.won and a.ending>0 and not a.credits:wanted="last"
	game.open_menu("line")
	a.offline=true
	review=-1
	replaying=false
	_show(wanted)
	if mode=="solve":start(R.step(d))
	if mode=="contact":start(7)
	if restore and a.get("review",-1)>=0:review=a.review
	if mode=="replay":
		if restore and not a.retake.is_empty():
			replaying=true
			parallel=false
			_place(a.retake.duplicate(true))
		else:_show("archive")
	if mode=="last":ending(false)
	if mode=="record" and review<0:_show("archive")
	if mode=="sample" and not a.pieces.has(a.get("sample",-1)):_show("call")
	if restore and kind() in W.TIMED_PAGES and a.still>.0:
		_resume_projection(a.still)
	if mode in ["solve","last","contact"] and not active_board():_show("call")
	if mode=="route":scan_route(restore)
	if mode=="result":filed=a.get("result",R.step(d)-1)
	a.received=-1
	a.shown=100+R.step(d) if R.step(d)>=3 and R.ready(d) else R.step(d)
	a.pending=-1

func bookmark()->void:
	if game.ui.page!="line":return
	var a:=state()
	a.still=minf(9.5,timer) if kind() in W.TIMED_PAGES else .0
	a.retake=model.duplicate(true) if mode=="replay" and replaying else {}
	a.review=review

func _show(which:String)->void:
	mode=which
	state().screen=which
	pressing=false
	dial=.0
	timer=.0
	message=""
	flash=.0
	foley.stop()
	if not active_board() or kind() not in ["sign","motion","rewind","thanks"]:projector.clear()
	dragging=false
	clip=Rect2()
	game.ui.buttons.clear()
	game.ui.queue_redraw()

func left()->void:
	if game.run.d.has("chapter"):
		if mode=="last" and not state().credits and kind() in W.TIMED_PAGES:
			# В поле можно открыть другую страницу связи. Позиция этой
			# плёнки хранится вместе с её ручкой, независимо от экрана.
			model.paused_at=minf(9.5,timer)
		state().offline=false
		state().review=-1
		state().retake={}
		state().still=.0
		if data().won and state().ending>0 and not state().credits:state().screen="last"
	foley.stop()
	projector.clear()
	dragging=false
	pressing=false
	review=-1
	replaying=false
	back_to=""
	mode=""

func close()->void:
	var back:=back_to
	var paused_viewing:=mode=="last" and not replaying
	if replaying:
		replaying=false
		_show("archive")
		return
	if back!="":game.open_menu(back)
	else:game.close_menu()
	if paused_viewing:
		game.run.notify(game.prefs.label("dispatch")+"    Продолжить просмотр")
		_store()

func visit(index:int=-1,worksite:=false)->void:
	if game.ui.page not in ["line","casebook"]:return
	var d:=data()
	var v:Dictionary=d.chapter
	var a:=state()
	var i:=destination() if index<0 else index
	if i<0 or i>499:return
	if worksite and i!=inside_job():return
	if not worksite and i!=destination() and i not in R.missing(d) and not (i in [52,65] and v.answer and not v.exchange) and i not in [249,499]:return
	if not known(i):
		d.marker=i
		a.focus=i
		if i in [52,65]:v.pick=i
		game.close_menu()
		game.run.notify("Путь к № %03d отмечен"%(i+1))
		return
	var current:=C.index_at(game.player.position.z)
	var k:int=d.riding
	if k>=0 or (current!=i and (v.return_to<0 or v.return_to==current)):
		v.return_to=current
		v.parked=k
		a.base={"car":current,"vehicle":k,"yaw":game.player.yaw,"pitch":game.player.pitch}
		if k>=0:
			a.base.position=game.run.vehicle(k).pos
			if game.fleet.pilot.active():
				a.base.route={"target":d.pilot.target,"clearing":d.pilot.clearing}
	a.at=i
	if i in R.OBJECTS:a.focus=i
	game.travel(i,-1,true)
	if worksite:game.run.notify("Наряд в салоне № %03d   ·   "%(i+1)+Jobs.SITES[i][0])
	else:game.run.notify("Выезд к № %03d   ·   %s   Связь с бригадой"%[i+1,game.prefs.label("dispatch")])

func back()->void:
	if not present():return
	var d:=data()
	var v:Dictionary=d.chapter
	var home:int=v.return_to
	var a:=state()
	var book:Dictionary=a.base.duplicate(true)
	var k:=vehicle()
	var intact:bool=k>=0 and book.get("vehicle",-1)==k and book.get("position",Vector3.INF).distance_to(game.run.vehicle(k).pos)<.08
	a.at=-1
	a.base={}
	v.return_to=-1
	v.parked=-1
	game.travel(home,k,true)
	if intact and d.riding==k:
		if book.has("route"):
			var route:Dictionary=book.route
			game.fleet.pilot.start(route.target,route.clearing)
		game.player.yaw=book.yaw
		game.player.pitch=book.pitch
	elif k<0 and book.get("vehicle",-1)>=0:
		game.run.notify("Стоянка изменилась   ·   Возврат на рабочий участок")

func highest_wait()->int:
	var d:=data()
	for i in state().held:
		if R.waiting(d,i):return i
	return -1

func line_needed()->bool:
	var n:=R.step(data())
	if data().won:return false
	if n>=R.LAST:return false
	var i:=C.index_at(game.player.position.z)
	return i>=R.limit(data()) or highest_wait()>=0 or data().cleared>=R.limit(data())

func gate_power()->bool:
	var d:=data()
	return state().drive and state().pieces.has(249) and not state().doors and not d.won

func has_gate()->bool:
	return state().drive or state().early or state().doors

func check_gates()->void:
	var a:=state()
	a.drive=true
	if not a.doors:a.early=R.step(data())<7
	open("gates")

func on_target(i:int)->void:
	if i==499:
		check_gates()
		return
	if i not in R.OBJECTS:return
	var a:=state()
	if not a.pieces.has(i):
		game.run.notify("У прибора ещё лёд")
		return
	if i==249 and not a.doors and a.drive:open("gates")
	elif i==235 and a.done>=3:open("feed")
	elif i in R.PARTS[R.step(data())] and R.ready(data()):open("solve")
	else:
		a.sample=i
		open("sample")

func _ping(text:String)->void:
	notice=text
	ping=6.5
	if game.chapter.channel.caption.is_empty():game.audio.cue("radio")

func tick(delta:float)->void:
	if not game.playing:return
	var d:=data()
	var a:=state()
	var n:=R.step(d)
	if game.ui.page=="line":
		timer+=delta
		flash=maxf(.0,flash-delta)
		if mode=="gates":_hold(delta)
		if mode in ["solve","contact","last","result","replay","rescued","gates"]:_animate(delta)
		return
	if game.ui.page!="":return
	if ping>0.:ping=maxf(0.,ping-delta)
	if d.won:return
	var location:=C.index_at(game.player.position.z)
	if not a.drive and (d.progress.get(499,.0)>=1. or (location==499 and game._in_saloon(499))):
		a.drive=true
	if last!=n:
		last=n
		ping=.0
		notice=""
	if n==R.LAST or d.chapter.reaction>0.:return
	var parcel:int=a.get("received",-1)
	if parcel>=0 and a.pieces.has(parcel):
		a.received=-1
		if not R.ready(d) or parcel not in R.PARTS[n]:
			_ping("Получено   ·   № %03d"%(parcel+1))
			if parcel in R.PARTS[n]:
				a.shown=n
				a.pending=-1
			return
	if a.pending==n and a.shown!=n:
		var header:="Связь с бригадой"
		if n>=3 and R.ready(d):header=R.TITLES[n]
		elif n>=3:header="Передали находку"
		elif R.ready(d):header=R.TITLES[n]
		_ping(header)
		a.shown=100+n if n>=3 and R.ready(d) else n
		a.pending=-1
	elif n>=3 and R.ready(d) and a.shown!=100+n and not present():
		a.shown=100+n
		_ping(R.TITLES[n])

func key(e:InputEvent)->bool:
	if game.ui.page!="line":return false
	if mode=="route":
		if e.is_action_pressed("west") or e.is_action_pressed("east"):
			cmd("line_group",1 if e.is_action_pressed("east") else -1)
			return true
	if mode=="gates" and gate_power() and state().call_done:
		if e.is_action_pressed("interact"):
			pressing=true
			return true
		if e.is_action_released("interact"):
			pressing=false
			return true
	if e.is_action_pressed("save"):
		if game.save_game():message="Маршрут сохранён"
		return true
	return board_key(e)

func cmd(act:String,p:Variant=null)->void:
	if game.ui.page!="line":return
	match act:
		"line_visit":visit(p if p is int else -1)
		"line_shop":
			if p is int:visit_shop(p)
		"line_back":back()
		"line_close":close()
		"line_skip_ending":
			if mode=="last" and not replaying:finish_end()
		"line_start":start(R.step(data()))
		"line_last":
			if mode=="call" and data().won and R.step(data())==R.LAST and state().old_run and not state().credits:ending(false)
		"line_call":
			if mode=="last":return
			replaying=false
			_show("call")
		"line_sample":
			if p is int and p in R.OBJECTS and p in state().pieces and not replaying and mode!="last":
				state().sample=p
				_show("sample")
				game.audio.cue("radio")
		"line_archive":_show("archive")
		"line_route":scan_route()
		"line_group":
			if mode=="route" and p is int:
				sheet=clampi(sheet+p,0,maxi(0,ceili(path.size()/6.)-1))
				state().route_page=sheet
		"line_select":
			if mode=="route" and p is int and p in path:
				chosen=p
				state().route_choice=p
		"line_mark","line_pilot","line_finish":
			if mode!="route" or chosen<0 or chosen not in path:return
			if act=="line_mark":
				data().marker=chosen
				game.close_menu()
				game.run.notify("Остаток льда   ·   № %03d"%(chosen+1))
			elif data().riding>=0 and game.fleet.pilot.start(chosen,act=="line_finish"):game.close_menu()
		"line_log":
			game.open_menu("casebook")
		"line_gate":_show("gates")
		"line_rescue":
			if mode=="gates" and gate_power() and not state().call_done:start(7)
		"line_drive":
			if mode=="gates" and gate_power() and state().call_done:pressing=true
		_:handle(act,p)

func scan_route(restore:=false)->void:
	if R.step(data())<4:return
	_show("route")
	path=R.gaps(data())
	var pos:=C.index_at(game.player.position.z)
	chosen=-1
	sheet=0
	var a:=state()
	if restore and a.get("route_choice",-1) in path:
		chosen=a.route_choice
		sheet=clampi(a.get("route_page",floori(path.find(chosen)/6.)),0,maxi(0,ceili(path.size()/6.)-1))
		return
	var distance:=501
	for j in path.size():
		var dx:=absi(path[j]-pos)
		if dx<distance:
			distance=dx
			chosen=path[j]
			sheet=floori(j/6.)
	a.route_choice=chosen
	a.route_page=sheet

func _hold(dt:float)->void:
	if not pressing:return
	dial=minf(1.,dial+dt*1.35)
	if dial>=1.:
		pressing=false
		if not gate_power() or not state().call_done:return
		state().early=R.step(data())<7
		state().doors=true
		state().gate_memory=R.gate_memory(state())
		game.audio.cue("door")
		_show("rescued")
		if game.prefs.opts.autosave:game.save_game()

func active_board()->bool:
	return mode in ["solve","last","contact","replay"] and not model.is_empty()

func kind()->String:
	return W.part(model) if active_board() else ""

func help()->int:
	if not active_board():return 0
	return state().stage_help.get(W.stage(model),0)

func start(n:int)->void:
	var d:=data()
	var a:=state()
	if n<3 or n>=R.LAST:return
	if n==7 and a.call_done:return
	parallel=n==7 and R.step(d)!=7
	if parallel and not gate_power():return
	if not parallel and (n!=R.step(d) or not R.ready(d)):return
	replaying=false
	var trial:Dictionary=a.rescue if n==7 else a.board
	if trial.get("n",-1)!=n:trial=W.new_board(n)
	task=n
	_place(trial)

func _place(b:Dictionary)->void:
	var a:=state()
	model=b
	page=model.page
	task=model.n
	if replaying:
		_show("replay")
	elif task==10:
		a.ending=page+1
		a.board=b
		_show("last")
	elif task==7:
		a.rescue=b
		_show("contact" if parallel else "solve")
	else:
		a.board=b
		_show("solve")
	var scene:=kind()
	if replaying and scene=="feed" and a.first>=0:
		# В старой закладке пересмотра мог остаться чужой выбор.
		# Подключение второго ввода в игре не меняет запись о первом.
		model.a=a.first
	if not replaying and R.REPLIES.has(scene):
		if not a.has("replies"):a.replies={}
		if not a.replies.has(scene):a.replies[scene]=Text.wording(self,scene)
	slide=0.
	seeking=-1.
	stop_after=-1.
	projector.enter(self)
	_cues(kind())

func _store()->void:
	if game.prefs.opts.autosave and not replaying:game.save_game()

func ending(restart:bool)->void:
	if not data().won:return
	replaying=restart
	parallel=false
	var a:=state()
	var b:Dictionary=a.board
	if restart or b.get("n",0)!=10:b=W.new_board(10)
	var stopped_at:float=b.get("paused_at",.0)
	b.erase("paused_at")
	_place(b)
	if stopped_at>0.:_resume_projection(stopped_at)

func _resume_projection(position:float)->void:
	timer=position
	if kind()=="notebook":return
	projector.refresh(self)
	foley.resume_motion(timer,kind())

func finish_end()->void:
	var a:=state()
	if not data().won or a.credits and not replaying:return
	if replaying:
		replaying=false
		_show("archive")
		return
	a.credits=true
	a.ending=W.ORDER[10].size()
	a.board={}
	game.open_menu("victory")
	game.save_game()

func _review(n:int)->void:
	if not W.ORDER.has(n):return
	if n==10:
		if state().credits:ending(true)
		return
	if R.step(data())<=n and not (n==7 and state().call_done):return
	replaying=true
	parallel=false
	_place(W.new_board(n))

func _file()->void:
	if replaying:
		replaying=false
		_show("archive")
		return
	var d:=data()
	var a:=state()
	if task==10:
		finish_end()
		return
	if task==7:
		a.call_done=true
		a.rescue={}
		if parallel:
			# Разговор перед открытием ворот не выталкивает другую
			# работу с планшета. К ней можно вернуться в прежней точке.
			R.record(d,7)
			parallel=false
			_show("gates")
			_store()
			return
	if task!=R.step(d) or not R.ready(d):return
	a.board={}
	a.done+=1
	filed=task
	if R.step(d)==7 and a.call_done:a.done+=1
	R.record(d,task)
	game.route.release_head()
	game.audio.cue("switch")
	_show("result")
	a.result=filed
	_store()

func _go(step:int=1)->void:
	if not active_board():return
	var next:int=page+step
	var count:int=W.ORDER[task].size()
	if next>=count:
		_file()
		return
	if next>=0:
		var b:=W.new_board(task,next)
		if kind()=="rewind":b.frame=model.x
		_place(b)

func _skip()->void:
	if not active_board():return
	if task==10 and not replaying:return
	var i:=W.skip_to(model)
	if i>page:_go(i-page)
	elif kind() not in W.TRACKS and kind() not in W.FIXED:_go()

func _use()->void:
	if not active_board():return
	var a:=state()
	var err:=W.judge(model)
	if err!="":
		var idx:=W.stage(model)
		if not replaying:a.mistakes[idx]=int(a.mistakes.get(idx,0))+1
		message=err
		flash=.46
		game.audio.cue("close")
		game.ui.queue_redraw()
		return
	var k:=kind()
	if k=="notebook":
		model.erase("notebook")
		_place(model)
		return
	if k=="feed" and not replaying:
		if a.first<0:
			a.first=1 if model.a==1 else 0
			a.side=a.first
			R.flush(data())
			game.route.refresh_car(235)
		game.audio.cue("switch")
	if k=="years" and not replaying:R.flush(data(),true)
	if k in ["unplug","control","flip","join","folder"]:game.audio.cue("switch")
	if k=="rewind":game.audio.cue("close")
	_go()
	if k in ["feed","join","control","bolts","years"]:_store()

func board_key(e:InputEvent)->bool:
	if not active_board():return false
	if e.is_action_pressed("interact"):
		_use()
		return true
	for item in [["west",-1],["east",1],["north",-2],["south",2]]:
		if e.is_action_pressed(item[0],true):
			handle("line_move",item[1])
			return true
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if not e.pressed:dragging=false
		elif clip.has_point(e.position) and kind() in ["tracing","bolts","horn","kettle","edge","rewind"]:
			dragging=true
			cursor=e.position
			return true
	if e is InputEventMouseMotion and dragging:
		if not e.button_mask&MOUSE_BUTTON_MASK_LEFT:
			dragging=false
			return true
		var distance:Vector2=e.position-cursor
		var cell:=24. if kind() in ["tracing","bolts"] else 28.
		while absf(distance.x)>=cell*.75:
			var dx:=signi(roundi(distance.x))
			handle("line_move",dx)
			cursor.x+=dx*cell
			distance.x-=dx*cell
		while absf(distance.y)>=cell*.75 and kind() in ["tracing","bolts"]:
			var dy:=signi(roundi(distance.y))
			handle("line_move",dy*2)
			cursor.y+=dy*cell
			distance.y-=dy*cell
		return true
	return false

func handle(act:String,p:Variant)->void:
	if act=="line_review" and p is int and mode in ["archive","record"]:
		_review(p)
		return
	if act=="line_note" and p is int and mode in ["archive","record"] and p>=0 and (p<R.step(data()) or p==10 and state().credits or p==7 and state().call_done):
		review=p
		_show("record")
		return
	if act=="line_other" and state().first>=0 and state().side!=2 and mode in ["call","feed","sample","result"]:
		state().side=2
		game.route.refresh_car(235)
		game.audio.cue("switch")
		_show("feed")
		_store()
		return
	if not active_board():return
	match act:
		"line_move":
			if p is int and W.move(model,p):
				foley.stop()
				if kind()=="rewind":foley.step(p)
				else:game.audio.cue("click")
				message=""
				seeking=-1.
		"line_pick":
			if replaying and kind()=="feed" and state().first>=0:return
			var old_x:int=model.x
			if p is int and W.choose(model,p):
				if kind()=="rewind" and old_x!=p:foley.step(p-old_x)
				elif kind() in ["telegraph","knock"] and p in [0,1]:foley.press(kind(),p)
				else:
					foley.stop()
					game.audio.cue("click")
				message=""
		"line_again":
			if kind()=="motion":_place(model)
		"line_audio":
			_cues(kind(),true)
			model.heard=true
		"line_help":
			var idx:=W.stage(model)
			if not replaying and kind() in W.TRACKS and p is int and help()==p and p<3:
				state().stage_help[idx]=p+1
				message=""
		"line_next":_use()
		"line_skip":_skip()
	game.ui.queue_redraw()

func _cues(k:String,repeat:=false)->void:
	foley.play(k,int(model.get("x",0)),repeat)
	if k in ["horn","kettle"]:
		seeking=timer
		stop_after=3.55

func _animate(dt:float)->void:
	slide+=dt
	if projector.active():projector.refresh(self)
	if seeking>=0. and timer-seeking>=stop_after:seeking=-1.
