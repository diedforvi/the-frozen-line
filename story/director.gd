extends Node
## Режиссёр не выдаёт денег и не меняет лёд. На паузе сцену можно
## записать в тот же маршрут. Повтор из журнала всегда только для чтения.
const Ch=preload("res://core/chapter.gd")
const Cuts=preload("res://story/sequence.gd")
const Channel=preload("res://story/channel.gd")
const Track=preload("res://story/sound.gd")
const Power=preload("res://core/power.gd")
const Air=preload("res://world/atmosphere.gd")
const PAPER_AT:=4.81
var channel:=Channel.new()
var readback:=""
var listen_at:=.0
var sound:=Track.new()
var game
var screen:SubViewport
var stage
var lens:Camera3D
var set_name:=""
var shot:=""
var caption:Array=[]
var paused:=false
var frozen:=false
var loaded:=false
var pulling:=false
var pointer:=false
var skip_down:=false
var skip_age:=.0
var saved:=.0
var now:=.0
var end_time:=.0
var fade:=.0
var elapsed:=.0
var duration:=.0
var need_redraw:=0
var prep:=0
var f:Dictionary={}
var cinematic:=false
var just_opened:=false

func install(host)->void:
	game=host
	channel.game=game
	channel.sound=sound
	add_child(sound)
	sound.install(host)

func clear_screen()->void:
	stop_readback()
	if screen:
		remove_child(screen)
		screen.queue_free()
	screen=null
	lens=null
	stage=null
	set_name=""
	shot=""
	caption=[]
	cinematic=false
	sound.freeze(false)
	sound.hush()
	now=.0
	paused=false
	reset_input()
	f={}

func reset()->void:
	clear_screen()
	channel.reset()
	saved=.0
	loaded=false

func reset_input()->void:
	pulling=false
	pointer=false
	skip_age=.0
	skip_down=false

func _resize()->void:
	# В режиме canvas_items видимый прямоугольник измеряется в единицах
	# интерфейса. Размер окна задаёт число пикселей итогового изображения.
	var dims:Vector2i=game.get_viewport().size
	if dims.x<2 or dims.y<2:return
	var scale:=1.
	if game.prefs.opts.quality==0:scale=clampf(game.prefs.opts.scale,.5,1.)
	if screen.size==dims and is_equal_approx(screen.scaling_3d_scale,scale):return
	screen.size=dims
	screen.scaling_3d_scale=scale
	# При паузе и ожидании действия старый буфер уже отключён. Даём
	# пересобрать изображение в новом размере без сдвига времени сцены.
	screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	need_redraw=2

func _make_screen()->void:
	screen=SubViewport.new()
	screen.own_world_3d=true
	screen.msaa_3d=Viewport.MSAA_DISABLED
	screen.handle_input_locally=false
	screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(screen)
	_resize()
	lens=Camera3D.new()
	screen.add_child(lens)
	lens.current=true

func _board()->void:
	var needed:=Cuts.stage(shot)
	if needed!=set_name:
		if stage:
			screen.remove_child(stage)
			stage.queue_free()
			lens.environment=null
			lens.attributes=null
			lens.set_perspective(55.,.02,120.)
			lens.h_offset=.0
			lens.v_offset=.0
		set_name=needed
		stage=load("res://story/"+needed+".gd").new()
		screen.add_child(stage)
		if needed=="switchboard" or needed=="platform" and shot=="windows":
			stage.daylight=Air.daylight_at(game.run.d.clock)
		if needed=="platform":
			var cleaned:bool=game.run.clear_fraction(0)>=1.
			var data:Dictionary={}
			if not cleaned and shot=="windows":
				# При повторе из другого района вагон уже мог уйти из памяти.
				# Окна и трап остаются окружены фактической выемкой игрока.
				data=game.run.d.ice.get(0,{})
				if game.route.fields.has(0):data=game.route.fields[0].get_state()
				elif game.route.remote.has(0):data=game.route.remote[0].get_state()
			stage.configure(shot,data,cleaned and shot=="windows")
		stage.install(lens)
		prep=2
		need_redraw=2
	stage.sample(shot,clampf(now/end_time,0.,1.),game.prefs.opts.motion)
	if shot=="boxes" and f.get("read",false) and game.prefs.opts.motion:
		lens.fov*=1.-.058*smoothstep(3.84,PAPER_AT,now)
	caption=Channel.sentence(Cuts.WORDS.get(shot,[]),now)

func _take(idx:int,sec:=.0)->void:
	f.shot=idx
	shot=Cuts.FILMS[f.id][idx]
	end_time=Cuts.TIME[shot]
	now=clampf(sec,0.,end_time)
	f.time=now
	elapsed=.0
	for k in idx:elapsed+=Cuts.TIME[Cuts.FILMS[f.id][k]]
	if shot!="boxes":f.erase("read")
	if f.get("single",false):
		elapsed=.0
		duration=Cuts.TIME.boxes
	frozen=false
	pulling=false
	pointer=false
	if shot=="dial" and not f.replay and not f.get("dial",false) and now>=Cuts.DIAL_AT-.002:
		now=Cuts.DIAL_AT
		frozen=true
	sound.cut(shot)
	_board()
	_fade()
	game.ui.buttons.clear()

# Если пройти мимо, руки раскроют уголок записки в обычном темпе.
# При осмотре удерживаем именно эту позу в 3D до второго нажатия.
func can_read()->bool:
	return cinematic and shot=="boxes" and not paused and now<5.53 and not f.get("read",false)

func studying()->bool:
	return cinematic and shot=="boxes" and f.get("read",false) and now>=PAPER_AT-.0001

func _paper()->void:
	if can_read():
		f.read=true
		need_redraw=2
		game.ui.buttons.clear()
	elif studying():
		if f.get("single",false):
			_end(false)
			return
		f.erase("read")
		now=maxf(now,5.54)
		f.time=now
		sound.freeze(false)
		need_redraw=2
		game.ui.buttons.clear()

func examine()->void:
	if cinematic or not game.run.d.chapter.introduced:return
	game.run.d.chapter.film={"id":"intro","shot":Cuts.FILMS.intro.find("boxes"),
		"time":.0,"replay":true,"single":true,"read":true,"dial":true,"fast":false}
	resume(false)

func start(id:String,replay:=false)->void:
	if cinematic or id not in Ch.CLIPS:return
	var v:Dictionary=game.run.d.chapter
	if replay and not Ch.watched(v,id):return
	if not replay and Ch.watched(v,id):return
	if id=="switch" and not v.ribbon:return
	if id=="phone" and not Ch.Wire.connected(v):return
	if id=="exchange" and not (v.answer and Ch.Wire.branch(v) and v.receiver==1):return
	v.film={"id":id,"shot":0,"time":.0,"replay":replay,"fast":false,"dial":false}
	resume(false)

func resume(restored:=true)->void:
	var v:Dictionary=game.run.d.chapter
	if v.film.is_empty():return
	f=v.film
	cinematic=true
	loaded=restored
	reset_input()
	paused=false
	just_opened=true
	channel.caption=[]
	channel.current=""
	duration=Cuts.length_of(f.id)
	game.open_menu("episode")
	_make_screen()
	_take(clampi(f.shot,0,Cuts.FILMS[f.id].size()-1),float(f.time))
	if restored:pause(true)

func pause(value:bool)->void:
	if paused==value:return
	paused=value
	reset_input()
	sound.freeze(value or studying())
	need_redraw=2
	if not value:loaded=false
	game.ui.buttons.clear()

func _fade()->void:
	var order:Array=Cuts.FILMS[f.id]
	var rise:=.4 if f.shot==0 else .075
	var fall:=.47 if f.shot==order.size()-1 else .08
	if f.shot>0 and Cuts.stage(order[f.shot-1])!=set_name:rise=.4
	if f.shot+1<order.size() and Cuts.stage(order[f.shot+1])!=set_name:fall=.4
	if shot in ["wall","note","news","quiet","forest"]:fall=.26
	if shot in ["patch","spool","vu"]:fall=.0
	if shot in ["spool","vu","coast"]:rise=.0
	if shot in ["pull","lamp","meter","tape","wire","quiet","other","silence"]:rise=.0
	if shot in ["lid","pull","lamp","meter","dial","wire","bell","pickup","other"]:fall=.0
	fade=maxf(1.-smoothstep(.0,rise,now) if rise>0. else .0,smoothstep(end_time-fall,end_time,now) if fall>0. else .0)
	if prep>0:fade=1.

func _end(fast:bool)->void:
	var v:Dictionary=game.run.d.chapter
	var replay:bool=f.replay
	var id:String=f.id
	var pos:int=Ch.CLIPS.find(id)
	v.film={}
	clear_screen()
	if replay:
		game.open_menu("casebook",pos)
		return
	Ch.finish(game.run.d,id,fast)
	game.close_menu()
	channel.delay=.39
	match id:
		"intro":
			v.dialled=true
			if game.route.land.station and not v.ribbon:
				game.route.land.station.residents.vera.wait_for_strip()
			if fast:game.run.notify("Вступление сохранено   ·   "+game.prefs.label("worklog")+"   Дело Ильи")
		"switch":
			var switched:=Power.switch_on(game.run,Ch.MAIL)
			game.route.refresh_car(Ch.MAIL)
			game.power_hint(Ch.MAIL,switched)
			if fast:channel.reprioritize(game.run.d,"line")
		"phone":
			game.route.refresh_car(Ch.RESTAURANT)
			channel.reprioritize(game.run.d,"complete")
		"exchange":
			game.route.refresh_car(Ch.Wire.OFFICE)
			game.route.release_head()
			channel.reprioritize(game.run.d,"record")
			channel.delay=1.6
	if game.prefs.opts.autosave:game.save_game()

func skip()->void:
	if not cinematic:return
	pause(false)
	reset_input()
	if f.id=="switch" and not f.replay and (shot=="lid" or shot=="pull" and now<Cuts.CLOSED_AT):
		f.fast=true
		if shot!="pull":_take(1)
		return
	_end(true)

func _advance()->void:
	var next:int=f.shot+1
	if f.fast or next>=Cuts.FILMS[f.id].size():_end(f.fast)
	else:_take(next)

func _dial()->void:
	frozen=false
	f.dial=true
	game.ui.buttons.clear()

func command(action:String)->void:
	if not cinematic:return
	match action:
		"resume":pause(false)
		"pause","back":pause(not paused)
		"skip":skip()
		"paper":_paper()
		"again":
			pause(false)
			if f.get("single",false):
				sound.freeze(false)
				_take(f.shot)
				return
			sound.freeze(false)
			f.dial=false
			f.fast=false
			_take(0)
		"save":
			if game.save_game():saved=2.
			else:saved=-4.
		"dial":
			if frozen:_dial()
		"home":
			if game.save_game():game._show_title()
			else:saved=-4.

func lever()->bool:
	return cinematic and shot=="pull" and now<Cuts.CLOSED_AT and not f.replay

func event(e:InputEvent)->void:
	if not cinematic:return
	if e.is_action_pressed("menu") or (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE and not KEY_ESCAPE in game.prefs.keys.values()):
		pause(not paused)
		return
	if e.is_action_pressed("save"):
		command("save")
		return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if not e.pressed:pointer=false
		else:
			var p:Vector2=e.position
			for b in game.ui.buttons:
				if b[0].has_point(p):
					if b[1]=="pull":pointer=true
					else:command(b[1])
					return
	if e.is_action_released("interact"):pulling=false
	if e.is_action_released("jump"):
		skip_down=false
		skip_age=.0
	if paused:
		if e.is_action_pressed("interact"):pause(false)
		return
	if e.is_action_pressed("interact"):
		if frozen:_dial()
		elif lever():pulling=true
		elif shot=="boxes":_paper()
	if e.is_action_pressed("jump") and not f.fast:
		skip_down=true
		skip_age=.0

func stop_readback()->void:
	if readback.is_empty():return
	sound.hush()
	readback=""
	listen_at=.0

func play_readback(name_tag:String)->void:
	var again:=name_tag==readback
	stop_readback()
	if cinematic or again or game.ui.page!="casebook" or name_tag not in game.run.d.chapter.echoes:return
	if not Channel.LINES.has(name_tag):return
	readback=name_tag
	sound.hush()

func update(dt:float)->void:
	var delta:=minf(dt,.1)
	if not cinematic:
		if not readback.is_empty():
			if game.ui.page=="casebook" and game.ui.call_page>=0:
				listen_at+=delta
				var lines:Array=Channel.LINES[readback]
				sound.frame(readback,listen_at,lines,false)
				if listen_at>=lines[-1][1]+.27:stop_readback()
				return
			stop_readback()
		var running:bool=game.ui.page==""
		sound.freeze(not running)
		if running:channel.tick(delta)
		return
	_resize()
	# Вставка имеет собственные фон и шумы. Радио мира молчит и в паузе.
	game.audio._emphasis(61.,.14)
	saved=move_toward(saved,0.,delta)
	if prep>0:
		prep-=1
		_fade()
		return
	if paused:
		if need_redraw>0:need_redraw-=1
		else:screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if skip_down:
		skip_age+=delta
		if skip_age>=.52:
			skip()
			return
	var before:=now
	if just_opened:
		just_opened=false
		delta=.0
	if not frozen:
		if shot=="boxes" and f.get("read",false):
			if now<PAPER_AT:
				now=minf(PAPER_AT,now+delta)
			if studying():sound.freeze(true)
		elif lever():
			if pulling or pointer:now+=delta
			else:now=minf(Cuts.SEIZED_AT,now+delta) if now<Cuts.SEIZED_AT else now
		else:now+=delta
		if shot=="dial" and not f.dial and not f.replay and now>=Cuts.DIAL_AT:
			frozen=true
			now=Cuts.DIAL_AT
	if now>=end_time:
		_advance()
		return
	f.time=now
	if before!=now or need_redraw>0:
		_board()
		_fade()
		if need_redraw>0:need_redraw-=1
	if before==now and (frozen or lever() or studying()):
		if need_redraw==0:screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	if not studying():sound.frame(shot,now,Cuts.WORDS.get(shot,[]),true)

func interact_board()->bool:
	var v:Dictionary=game.run.d.chapter
	if v.panel:return false
	if not v.ribbon:Ch.note_edge(game.run.d,true)
	start("switch")
	return true

func phone(far:bool)->void:
	var v:Dictionary=game.run.d.chapter
	if not game._in_saloon(Ch.RESTAURANT):
		game.run.notify("Аппараты внутри ресторана")
		return
	if v.answer:
		if far:start("phone",true)
		else:game.run.notify("Местная линия   ·   Отбой")
		return
	if not far or not Ch.Wire.connected(v):
		channel.at_table(far)
		return
	v.visited=true
	start("phone")

func jack(id:int)->void:
	var v:Dictionary=game.run.d.chapter
	if not game._in_saloon(Ch.Wire.OFFICE) or (id not in [0,1] and id not in Ch.Wire.TAPE_KEYS):return
	if v.exchange:
		start("exchange",true)
		return
	v.console=true
	# Клавишу поиска можно взвести заранее, даже на обесточенной почте.
	# Перестановка не проверяет ответ. Контакт замыкается штекером.
	if id in Ch.Wire.TAPE_KEYS:
		v.tape_mark=Ch.Wire.TAPE_KEYS[id]
		v.receiver=-1
		var line:="Выберите линию" if v.answer and Ch.Wire.branch(v) else "Пока нет тока"
		game.run.notify(Ch.Wire.tape_label(v.tape_mark)+"   ·   "+line)
		sound.emit("lever",.08,-7.)
		return
	if not v.answer or not Ch.Wire.branch(v):
		if v.heard.has("late"):game.run.notify("Нет тока   ·   "+Ch.objective(game.run.d))
		else:channel.reprioritize(game.run.d,"late")
		sound.emit("jack",.0,-5.)
		return
	if not v.tape_mark:
		game.run.notify("Сначала выберите метку на ленте   ·   Кнопки на катушках")
		sound.emit("jack",.0,-6.)
		return
	# У приёмника три положения — свободен, отбой и запись. При
	# отбое не подсвечиваем отдельно гнездо или клавишу.
	if id==0 or v.tape_mark!=Ch.Wire.CALL_MARK:
		v.receiver=0
		v.misses+=1
		if not v.heard.has("failed"):channel.reprioritize(game.run.d,"failed")
		game.run.notify("Отбой   ·   Сверьте метку с табличкой, печать с аппаратом")
		sound.emit("pair",.0,-5.)
		return
	v.receiver=1
	start("exchange")

func inspect_bay(i:int)->void:
	var d:Dictionary=game.run.d
	var v:Dictionary=d.chapter
	if not game.route.services.has(i) or not v.trace.has(i) or game.player.position.x<1.6:return
	var field=game.route.fields[i]
	if field.is_rebuilding() or Ch.Wire.obstacle(i,field)!=Vector3.ZERO:return
	if i==Ch.Wire.LETTER:
		game.open_menu("evidence",i)
	elif i==Ch.Wire.GARDEN:
		game.run.notify("У двери № 100 скол глубже" if Ch.Wire.heat(v) else "Тепловое реле   ·   Нет сигнала из ресторана")
	elif Ch.Wire.flip(d,i):
		var other:=Ch.Wire.other(i)
		var dest:=other if (v.fork if i==Ch.Wire.FUSE else v.bypass) else i
		var text:="Приём у № %03d"%(dest+1)
		if not v.trace.has(dest):text+="   ·   Вскройте створку у двери"
		if not v.panel:text+="   ·   Нужен щиток № 001"
		game.run.notify(text,"good")
		sound.emit("lever",.08,-7.)
		game.run.changed.emit()
	else:game.run.notify(Ch.Wire.describe(v,i))
