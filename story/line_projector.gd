extends RefCounted
## Рабочее окно 1,78:1 в родном разрешении. На стоп-кадре отключаем
## повторную отрисовку. Закрытие материалов сразу освобождает площадку.
const Reel=preload("res://story/last_reel.gd")
var screen:SubViewport
var stage:Reel
var fresh:=0
var show_at:=-1.
var held:=3.
var clock:=-1.
var progress:=0.

func clear()->void:
	if is_instance_valid(screen):
		screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
		screen.queue_free()
	screen=null
	stage=null
	show_at= -1.
	fresh=0
	clock= -1.
	progress=0.

func enter(q)->void:
	if not q.kind() in ["sign","motion","rewind","thanks"] or DisplayServer.get_name()=="headless":
		clear()
		return
	if not screen:
		screen=SubViewport.new()
		screen.own_world_3d=true
		screen.msaa_3d=Viewport.MSAA_DISABLED
		screen.handle_input_locally=false
		q.game.add_child(screen)
		var lens:=Camera3D.new()
		screen.add_child(lens)
		stage=Reel.new()
		screen.add_child(stage)
		stage.prepare(lens)
		show_at= -1.
	clock= -1.
	progress=0.
	if q.kind()=="thanks":held=float(q.model.get("frame",3))
	refresh(q)

func refresh(q)->void:
	if not is_instance_valid(screen):return
	var size:Vector2i=q.game.get_viewport().size
	var width:=maxi(256,mini(size.x,roundi(size.y*16./9.)))
	var required:=Vector2i(width,roundi(width*9./16.))
	if required!=screen.size:
		screen.size=required
		var conf:Dictionary=q.game.prefs.opts
		screen.scaling_3d_scale=clampf(conf.scale,.5,1.) if conf.quality==0 else 1.
		fresh=3
	var t:=.0
	match q.kind():
		"motion":
			# В режиме меньшего движения показываем три стоп-кадра.
			progress=minf(Reel.SECONDS,q.timer)
			t=progress if q.game.prefs.opts.motion else 1.61 if progress<2.1 else 4.52 if progress<5.2 else 6.45 if progress<7.7 else 9.5
			t=floorf(t*24.)/24.
		"rewind":
			var want:float=Reel.REEL[q.model.x]
			if clock<.0 or not q.game.prefs.opts.motion:t=want
			else:t=move_toward(show_at,want,maxf(.0,q.timer-clock)*8.6)
			progress=t
		"thanks":
			t=Reel.REEL[clampi(roundi(held),2,3)]
			progress=t
	clock=q.timer
	if not is_equal_approx(t,show_at):
		stage._show(t)
		show_at=t
		fresh=2
	if fresh>0:
		screen.render_target_update_mode=SubViewport.UPDATE_ONCE
		fresh-=1

func active()->bool:
	return is_instance_valid(screen) and screen.size.x>1

func display(u,rect:Rect2)->void:
	if active():u.draw_texture_rect(screen.get_texture(),rect,false)

