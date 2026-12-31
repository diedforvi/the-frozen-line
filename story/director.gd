extends Node
## Режиссёр не выдаёт денег и не меняет лёд. На паузе сцену можно
## записать в тот же маршрут. Повтор из журнала всегда только для чтения.
const Ch=preload("res://core/chapter.gd")
const Cuts=preload("res://story/sequence.gd")
const Channel=preload("res://story/channel.gd")
const Track=preload("res://story/sound.gd")
const Power=preload("res://core/power.gd")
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
	var area:Vector2=game.get_viewport().get_visible_rect().size
	var ratio:=clampf(area.aspect(),1.42,1.98)
	var screen_h:=clampi(roundi(area.y),682,1080)
	var dims:=Vector2i(roundi(ratio*float(screen_h)),screen_h)
	if screen.size!=dims:
		screen.size=dims
		need_redraw=2

func _make_screen()->void:
	screen=SubViewport.new()
	screen.own_world_3d=true
	screen.msaa_3d=Viewport.MSAA_DISABLED
	screen.scaling_3d_scale=1. if game.prefs.opts.quality>0 else .8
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
	caption=Channel.sentence(Cuts.WORDS.get(shot,[]),now)

func _take(idx:int,sec:=.0)->void:
	f.shot=idx
	shot=Cuts.FILMS[f.id][idx]
	end_time=Cuts.TIME[shot]
	now=clampf(sec,0.,end_time)
	f.time=now
	elapsed=.0
	for k in idx:elapsed+=Cuts.TIME[Cuts.FILMS[f.id][k]]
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

func start(id:String,replay:=false)->void:
	if cinematic or id not in Ch.CLIPS:return
	var v:Dictionary=game.run.d.chapter
	if replay and not Ch.watched(v,id):return
	if not replay and Ch.watched(v,id):return
	if id=="switch" and not v.ribbon:return
	if id=="phone" and not v.panel:return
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
	sound.freeze(value)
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
			game.route.release_head()
			game.route.refresh_car(Ch.RESTAURANT)
			channel.reprioritize(game.run.d,"complete")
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
		"again":
			pause(false)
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
		if lever():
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
	if before==now and (frozen or lever()):
		if need_redraw==0:screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	sound.frame(shot,now,Cuts.WORDS.get(shot,[]),true)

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
	if not far or not v.panel:
		channel.at_table(far)
		return
	v.visited=true
	start("phone")
