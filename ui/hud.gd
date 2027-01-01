extends "res://ui/gauge.gd"
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
const WEATHER=["Снег","Ясно","Метель","Туман"]
var game
var run
var prefs
var page:=""
var notes:Array=[]
var clock:=0.
var save_flash:=0.
var retina:Texture2D
var last_msg:=""
var last_time:=-1.
var curtain:GradientTexture2D
var file_found:=false
var switch_time:=0.
var previous_tool:=-1
var next_hint:=0.
var story:=""
var story_life:=0.
var fade_bg:=GradientTexture2D.new()
var resume:Dictionary={}
const Transfer=preload("res://core/unload.gd")
const Stops=preload("res://core/halts.gd")
const Staff=preload("res://station/stops/speech.gd")
var recent_goods:={}
var linked_until:=.0
var linked_port:=-1
var linked_here:=-1
var info_shift:=.0
var goal_y:=88.
var marker_boxes:Array[Rect2]=[]
var hud_action:=""
var prompt_area:=Rect2()
var shipping_area:=Rect2()
var ramp_label:=false
var ramp_screen:=Vector2.ZERO
const TrackHead=preload("res://core/rail_frame.gd")
var goods_life:=0.
var cash_rows:Array=[]
var receipt_life:=0.
var receipt_face:={}

func setup(context) -> void:
	game=context
	run=game.run
	prefs=game.prefs
	file_found=run.has_save()
	run.notice.connect(note)
	run.transaction.connect(_wallet)
	run.unloading.connect(_accepted)
	run.possession.connect(_unpacked)
	curtain=GradientTexture2D.new()
	curtain.width=512
	curtain.height=4
	var color:=Gradient.new()
	color.offsets=PackedFloat32Array([0.,.26,.62,1.])
	color.colors=PackedColorArray([Color("#0b1717fc"),Color("#0d1e1beb"),Color("#14242342"),Color("#0d1e1b0a")])
	curtain.gradient=color
	fade_bg.width=452
	fade_bg.height=140
	fade_bg.fill_from=Vector2(.18,.89)
	fade_bg.fill_to=Vector2(.98,.89)
	fade_bg.fill=GradientTexture2D.FILL_RADIAL
	fade_bg.gradient=Gradient.new()
	fade_bg.gradient.offsets=PackedFloat32Array([0.,.4,.67,1.])
	fade_bg.gradient.colors=PackedColorArray([Color("#15161af0"),Color("#15161ada"),Color("#15161a66"),Color("#15161a00")])

func note(text:String,tone:String="info") -> void:
	if tone=="receipt" and page=="":return
	if tone=="pin" and page=="" and prefs.opts.hints and run.d.objective:return
	for n in notes:
		if n.text==text:
			if n.life<1.: n.life=2.
			return
	if text==last_msg and clock-last_time<2.: return
	last_msg=text
	last_time=clock
	notes.push_front({"text":text,"tone":tone,"life":3.55})
	if notes.size()>5: notes.pop_back()

func _process(dt:float) -> void:
	clock+=dt
	if page=="" and game and game.playing:
		for n in cash_rows.duplicate():
			n.life-=dt
			if n.life<=0.:cash_rows.erase(n)
		receipt_life=maxf(0.,receipt_life-dt)
		goods_life=maxf(0.,goods_life-dt)
		linked_until=maxf(0.,linked_until-dt)
		switch_time=maxf(0.,switch_time-dt)
		story_life=maxf(0.,story_life-dt)
		if previous_tool!=run.d.tool:
			switch_time=2.1 if previous_tool>=0 else 0.
			previous_tool=run.d.tool
		var current:String=game.current_goal()
		if story!=current:
			story=current
			story_life=3.1
	save_flash=maxf(0.,save_flash-dt)
	for n in notes.slice(0,_notice_count() if page=="" else 1):
		n.life-=dt
		if n.life<0.: notes.erase(n)
	queue_redraw()

func _notice_count()->int:
	if not game or not game.playing or page!="":return 1
	return 1 if not game.chapter.channel.caption.is_empty() or receipt_life>0. or not cash_rows.is_empty() else 2

func draw_notes() -> void:
	if notes.is_empty(): return
	var y:=_notice_top() if page=="" else (size.y-57. if page=="upgrades" else size.y-46.)
	for n in notes.slice(0,_notice_count()):
		var font_size:=21 if page=="" and prefs.opts.large_hud else 16
		var w:=length(n.text,font_size,heavy)+42.
		var x:=28. if page=="" else center.x-w*.5
		if page=="upgrades":x=45.
		if n.tone=="receipt" and page=="":continue
		if page=="" and (n.text==hud_action or (ramp_label and n.text==S.Power.RAMP_ICE)):continue
		if page=="" and receipt_life>0.:y=maxf(_notice_top()+114.,y)
		var tint:=WARN if n.tone=="warn" else (LIGHT if n.tone in ["good","pin"] else BRASS)
		if page=="":tint=Road.WARN if n.tone=="warn" else (Road.LIGHT if n.tone in ["good","pin"] else Road.BRASS)
		var rows:=PackedStringArray([n.text])
		if page=="" and prefs.opts.large_hud:
			w=minf(w,size.x-635.)
			rows=paragraph(n.text,w-42.,font_size,heavy)
		var height:=37.+28.*(rows.size()-1)
		panel(x,y,w,height,Color(Road.VARNISH if page=="" else INK,.97),10)
		draw_circle(Vector2(x+16.,y+18.),4.,tint,true,-1.,true)
		for row in rows:
			txt(x+28.,y+24.,row,font_size,tint,heavy)
			y+=28.
		if page!="": break
		y+=14.

func draw_title() -> void:
	draw_texture_rect(curtain,Rect2(Vector2.ZERO,size),false)
	var x:=size.x*.075
	var y:=maxf(60.,center.y-316.)
	emblem(Vector2(x+22.,y+14.),24.,AMBER)
	txt(x+65.,y+20.,"СЕВЕРНАЯ  МАГИСТРАЛЬ     /     07",15,SILVER,heavy)
	txt(x-3.,y+127.,"ЗАМЁРЗШИЙ",64,PAPER,title)
	txt(x-6.,y+226.,"ПОЕЗД",102,PAPER,title)
	hatch(x+3.,y+257.,7,AMBER,4.,14.)
	if not resume.is_empty():
		var i:=C.index_at(resume.player.z)
		txt(x+78.,y+271.,"%s    /    ВАГОН  %03d    /    %s" % [C.NAMES[C.zone(i)].to_upper(),i+1,C.money(resume.money)],16,SILVER,heavy)
	else:
		txt(x+78.,y+271.,"ПРОВОЖАЮЩИЕ    /    ГЛАВА 1    /    СВЕТ В ОКНАХ",16,SILVER,heavy)
	var j:=0
	var items:Array=[["Новая игра","new"],["Настройки","settings"],["Как играть","help"],["Выход","quit"]]
	if file_found:
		if not resume.is_empty(): items.push_front(["Продолжить","load"])
		else: items.push_front(["Маршруты","routes"])
	for pair in items:
		var by:=y+327.+j*60.
		var r:=Rect2(x,by,330.,50.)
		var active:=clickable(r,pair[1])
		if j==0:
			slab(r,SHINE if active else BRASS,8)
			txt(x+21.,by+33.,pair[0],22,INK,heavy)
			arrow(Vector2(x+300.,by+25.),0.,INK)
			if not resume.is_empty():
				var slot:int=maxi(1,game.slots.number_for(run.save_path))
				btn(x+342.,by,217.,50.,"Маршруты   /   %02d"%slot,"routes",null,"",17)
		else:
			if active:
				slab(r,Color("#ffffff18"),10)
				panel(x,by+9.,4.,32.,BRASS,2)
			txt(x+21.,by+32.,pair[0],20,BRASS if active else PAPER,heavy)
		j+=1
	txt(x,size.y-32.,"ПОЛЯРНАЯ СТРЕЛА     •     500 ВАГОНОВ     •     10 КМ",14,SUB,heavy)
	panel(size.x-194.,size.y-57.,158.,39.,Color("#142423e9"),8)
	middle(size.x-190.,size.y-32.,150.,"ВЕРСИЯ  "+ProjectSettings.get_setting("application/config/version","1.3.0"),14,SILVER,heavy)

func _marker_anchor(projection:Vector2,w:float)->Vector2:
	# После F5 или включения счётчика кадров задание сдвигается вниз.
	# У правого края оставляем место для обеих его строк. Если несколько
	# целей за спиной ведут в одну сторону, разводим их вдоль края.
	var border:=maxf(w*.5+16.,119.)
	var x:=clampf(projection.x,border,size.x-border)
	var top:=204.
	if shipping_area.has_area() and x-w*.5<shipping_area.end.x:top=maxf(top,shipping_area.end.y+24.)
	if x+w*.5>size.x-(596. if prefs.opts.large_hud else 488.):top=maxf(top,goal_y+90.)
	if x-w*.5<495. and receipt_life>0.:top=maxf(top,227.+info_shift)
	var y:=clampf(projection.y,top,size.y-213.)
	var candidate:=Rect2(x-w*.5,y-17.,w,34.)
	var aim:=Rect2(center-Vector2(27.,27.),Vector2(54.,54.))
	for step in range(2*marker_boxes.size()+5):
		var offset:=42.*ceilf(step*.5)*(1. if step%2 else -1.)
		if not (y+offset>=top and y+offset<=size.y-213.):continue
		candidate.position.y=y+offset-17.
		if candidate.intersects(aim):continue
		var clear:=true
		for box in marker_boxes:
			if box.grow(6.).intersects(candidate):
				clear=false
				break
		if clear:break
	marker_boxes.append(candidate)
	return candidate.get_center()

func _marker(dest:Vector3,name_text:String,tint:Color,cutoff:=2.6) -> void:
	var cam:Camera3D=game.player.camera
	var local:=cam.to_local(dest)
	var dist:=cam.global_position.distance_to(dest)
	if dist<cutoff: return
	var alpha:=atan2(local.x,-local.z)
	var p:=cam.unproject_position(dest) if local.z<-.1 else center+Vector2(signf(alpha)*size.x,0)
	var label:=name_text+"  ·  "+("%d м"%roundi(dist) if dist<995. else "%.1f км"%(dist/1000.))
	var font_size:=21 if prefs.opts.large_hud else 15
	var w:=length(label,font_size,heavy)+45.
	var pos:=_marker_anchor(p,w)
	panel(pos.x-w*.5,pos.y-17.,w,34.,Color("#15161af7"),17)
	var icon:=Vector2(pos.x-w*.5+18.,pos.y)
	if absf(pos.x-p.x)>.1 or absf(pos.y-p.y)>.1:
		arrow(icon,(p-pos).angle(),tint)
	else: draw_circle(icon,4.,tint,true,-1.,true)
	txt(pos.x-w*.5+32.,pos.y+7.,label,font_size,tint,heavy)

func _ramp_mark(pl) -> void:
	var blocked:bool=pl.foot_of_ramp!=Vector3.ZERO
	var p:Vector3=pl.doorway.guide.anchor
	if p==Vector3.ZERO:return
	var local:Vector3=pl.camera.to_local(p)
	var dir:=Vector2(local.x,-local.y)
	if local.z>-.034:
		if pl.position.x>3.32 or (pl.position.x<1.6 and not blocked):return
		if dir.length_squared()<.0001:dir=Vector2.DOWN
	var target:Vector2=pl.camera.unproject_position(p) if local.z<-.034 else center+dir.normalized()*size.x
	var safe:=target.clamp(Vector2(49.,154.),size-Vector2(49.,143.))
	if target.distance_squared_to(safe)>1.:
		if not blocked and not pl.doorway.near and local.z>0.:return
		ramp_screen=safe
		draw_circle(safe,17.,Color("#15161af2"),true,-1.,true)
		arrow(safe,(target-safe).angle(),Road.AMBER)
		return
	ramp_label=blocked
	ramp_screen=target
	pl.doorway.guide.draw_label(self,target,pl.doorway.description,not game.chapter.channel.caption.is_empty())

func _short_hud(pl,rider:bool,load_amount:float,capacity:float) -> void:
	var x:=28.
	var y:=25.
	var ratio:=load_amount/capacity
	var tone:=Road.WARN if ratio>.99 else (Road.AMBER if ratio>.8 else Road.BRASS)
	var bg:=Color(Road.VARNISH,.96)
	var money:=S.Ledger.rub(run.d.money,false)
	var mass_font:=25 if prefs.opts.large_hud else 18
	var funds_font:=26 if prefs.opts.large_hud else 19
	var progress_font:=22 if prefs.opts.large_hud else 16
	var funds:float=maxf(length(money,funds_font,heavy)+43.,80.)
	if not prefs.opts.large_hud:funds=minf(funds,215.)
	var mass_text:=(decimal(load_amount,1) if capacity<1000. else C.number(roundi(load_amount)))+" / "+C.number(roundi(capacity))+" кг"
	var w:=maxf(161.,length(mass_text,mass_font,heavy)+66.)
	panel(x,y,w+funds,53.,bg,11)
	icon("factory" if rider else "pack",Vector2(x+25.,y+26.),tone)
	txt(x+47.,y+(30. if prefs.opts.large_hud else 26.),mass_text,mass_font,Road.PAPER,heavy,w-62.)
	bar(x+47.,y+39.,w-66.,ratio,tone,4.,Road.LINE)
	draw_line(Vector2(x+w,y+13.),Vector2(x+w,y+40.),Road.LINE)
	middle(x+w+7.,y+33.,funds-14.,money,funds_font,Road.AMBER,heavy)
	var wallet_x:=x+w+funds+10.

	var pct:float=run.d.train*.2
	var first:bool=run.d.lit==1 and run.d.cleared==0 and S.Power.on(run.d,0)
	var lit:bool=run.d.lit>0
	var text_lit:="Почта работает" if first else "Свет  %d"%run.d.lit
	var over:bool=run.d.cleared==C.COUNT and not run.d.won
	if over:text_lit="Пуск № 500" if S.Chapter.may_start(run.d) else "Дело Ильи"
	var merged_status:bool=prefs.opts.large_hud and not (rider and game.fleet.pilot.active())
	if merged_status and (save_flash>0. or prefs.opts.fps):
		text_lit+="   ·   "+("Сохранено" if save_flash>0. else "%d кадр/с"%Engine.get_frames_per_second())
	var cleared:="Чисто  %d/500"%run.d.cleared
	var total_w:=335. if first else 296.
	if prefs.opts.large_hud:total_w=length(cleared,progress_font,heavy)+length(text_lit,progress_font,heavy)+94.
	x=size.x-28.-total_w
	var wallet_end:=x-8.
	if rider and game.fleet.pilot.active():wallet_end=minf(wallet_end,center.x-220.)
	_draw_wallet(wallet_x,y,wallet_end)
	panel(x,y,total_w,53.,bg,11)
	train_icon(Vector2(x+25.,y+26.),Road.SILVER)
	var a:=x+total_w-18.-length(text_lit,progress_font,heavy)
	draw_circle(Vector2(a-12.,y+20.),7.,Color(Road.AMBER,.19) if lit else Road.PANEL,true,-1.,true)
	draw_circle(Vector2(a-12.,y+20.),3.8,Road.AMBER if lit else Road.LINE,true,-1.,true)
	txt(x+48.,y+28.,cleared,progress_font,Road.PAPER,heavy)
	txt(a,y+28.,text_lit,progress_font,Road.AMBER if lit else Road.SUB,heavy)
	bar(x+48.,y+37.,total_w-67.,pct/100.,Road.BRASS,4.,Road.LINE)
	if not merged_status and (save_flash>0. or prefs.opts.fps):
		var words:="Сохранено" if save_flash>0. else "%d кадр/с" % Engine.get_frames_per_second()
		panel(size.x-149.,88.,121.,31.,bg,8)
		middle(size.x-149.,109.,121.,words,15,Road.LIGHT,heavy)

func _notice_top()->float:
	return maxf(138.+info_shift,shipping_area.end.y+8.)

func _status_left(pl,i:int,is_ice:bool,rider:bool) -> void:
	var x:=29.
	var y:=size.y-74.
	if game.placement>=0 or switch_time>0. or rider:
		var text:String=C.TOOLS[run.d.tool][0]
		var code:=str((run.d.tool+1)%10)
		if rider:
			text=C.VEHICLES[run.d.riding][0]
			code="%d км/ч" % roundi(absf(game.fleet.speed)*3.6)
		if game.placement>=0:
			text="Установка  ·  "+C.BUILD[game.placement][0]
			code=prefs.label("factory")
		var k:=badge(x,y+21.,code,true)
		txt(x+k+11.,y+41.,text,19,Road.PAPER,heavy,310.)
	elif is_ice:
		var kind:int=run.ice_kind(i)
		var rate:float=run.clear_fraction(i)
		var label:String="Полигон   ·   "+run.quarry_title() if i==-1 else "%s   ·   № %03d" % [S.Rarities.name_for(run.d,i),i+1]
		var l:="%.1f%%"%(rate*100.)
		if rate>.0 and rate<.001: l="< 0,1%"
		var tint:=Color.hex(C.TINT[kind])
		txt(x,y+8.,label,19,Road.PAPER,heavy,323.)
		ice_chip(Vector2(x+10.,y+33.),tint,.67)
		txt(x+29.,y+40.,C.ICE[kind],17,Road.PAPER,heavy)
		var b:=x+34.+length(C.ICE[kind],17,heavy)
		bar(b+12.,y+31.,91.,rate,tint,5.,Color("#f6f7f843"))
		txt(b+114.,y+40.,l.replace(".",","),16,Road.PAPER,heavy)
	elif prefs.opts.hints and run.d.objective:
		var t:=token(x,y+22.,prefs.label("pack"),"Рюкзак")
		t+=token(x+t,y+22.,prefs.label("store"),"Депо")
		token(x+t,y+22.,prefs.label("map"),"Карта")

func _parcel_hint(pl,i:int) -> bool:
	var bag=pl.package
	if not pl.package_hint or not bag or not bag.visible:return false
	var p:Vector3=bag.pickup
	var cam:Camera3D=pl.camera
	var focus:bool=pl.package_focus
	if focus and bag.count==6 and not pl.cross.is_empty() and pl.cross.collider.get_meta("action","")=="package":return true
	if not cam.is_position_in_frustum(p):
		if not pl.target_ramp and not pl.doorway.locked:_marker(p,("Сумка +8 кг" if i==0 else "Груз") if bag.count<6 else "Забрать груз",Road.AMBER)
		return false
	var loc:Vector2=cam.unproject_position(p)
	var font_size:=20 if prefs.opts.large_hud else 15
	var caption:String="Сумка   +8 кг" if i==0 else "Груз   +"+C.money(S.Waybill.LOTS[i][1])
	if focus:
		caption=("Крепления  %d / 6"%bag.count) if bag.count<6 else ("Сумка готова" if i==0 else "Груз готов")
	var tone:=Road.LIGHT if bag.count==6 else Road.AMBER
	var w:=length(caption,font_size,heavy)+44.
	var pos:=Vector2(clampf(loc.x,w*.5+24.,size.x-w*.5-24.),clampf(loc.y-67.,165.,size.y-167.))
	if not focus and pos.x+w*.5>size.x-488.:pos.y=maxf(pos.y,goal_y+90.)
	if pos.distance_to(center)<68.:pos.y=center.y-104.
	if focus and bag.mark!=Vector3.ZERO and cam.is_position_in_frustum(bag.mark):
		var screen:Vector2=cam.unproject_position(bag.mark)
		if absf(screen.x-pos.x)<w*.5+13. and absf(screen.y-pos.y)<37.:pos.y=maxf(148.,screen.y-53.)
		draw_arc(screen,14.,0.,TAU,32,Road.INK,5.,true)
		draw_arc(screen,14.,0.,TAU,32,Road.LIGHT if pl.package_target else Road.AMBER,2.4,true)
		if not pl.package_target:draw_circle(screen,3.,Road.AMBER,true,-1.,true)
	marker_boxes.append(Rect2(pos.x-w*.5,pos.y-16.,w,32.))
	panel(pos.x-w*.5,pos.y-16.,w,32.,Color("#15161af2"),9)
	draw_circle(pos-Vector2(w*.5-16.,0.),4.,tone,true,-1.,true)
	txt(pos.x-w*.5+28.,pos.y+7.,caption,font_size,tone,heavy)
	return focus

func _tracked_work(pl,i:int)->bool:
	var n:int=run.d.assignment
	if n<0 or n>=S.Jobs.TASKS.size() or game.placement>=0:return false
	var dest:=S.Jobs.next(run.d,n)
	if dest<0:return false
	if i in S.Jobs.TASKS[n].at and not S.Jobs.has_site(run.d,i):dest=i
	var text:String=S.Jobs.SITES[dest][0]
	var point:=S.Power.at_door(dest)
	var docked:bool=i==dest and game._in_saloon(dest)
	if docked:
		point=Vector3(0.,0.,-C.STEP*dest)+S.Jobs.HIT
		if S.Jobs.powered(dest) and not S.Power.on(run.d,dest):
			text="Сначала включите щиток"
			point=game.route.cars[i].breaker_pos()
	elif i==dest and run.d.riding<0:
		if not run.d.cars.get(dest,{}).get("open",false):
			text="Откройте дверь"
			point=game.route.cars[i].handle_pos()
		elif pl.foot_of_ramp!=Vector3.ZERO:text="Освободите трап"
		elif pl.doorway.point!=Vector3.ZERO:text="Расчистите проём"
		else:text="Войдите в вагон"
	var tag:="№ %03d   ·   "%(dest+1)+text
	if i!=dest:
		_marker(point,tag,Road.BRASS)
		return true
	if pl.target_ramp or pl.doorway.locked:return true
	if not pl.cross.is_empty() and pl.cross.collider.get_meta("action","") in ["docket","breaker"]:return true
	var top:=goal_y
	var width:=minf(423.,length(tag,16,heavy)+51.)
	panel(size.x-28.-width,top,width,37.,Color("#15161af8"),9)
	icon("pin",Vector2(size.x-width-8.,top+18.),Road.BRASS)
	txt(size.x-width+11.,top+24.,tag,16,Road.PAPER,heavy,width-49.)
	if pl.foot_of_ramp!=Vector3.ZERO or pl.doorway.point!=Vector3.ZERO:return true
	if not pl.camera.is_position_in_frustum(point):
		var right_of_center:bool=pl.camera.to_local(point).x>=0.
		var pos:=Vector2(size.x-53. if right_of_center else 53.,center.y)
		draw_circle(pos,17.,Road.INK,true,-1.,true)
		arrow(pos,.0 if right_of_center else PI,Road.BRASS)
	else:
		var p:Vector2=pl.camera.unproject_position(point)
		if p.distance_to(center)>28.:
			draw_arc(p,16.,.0,TAU,32,Road.INK,4.,true)
			draw_arc(p,16.,.0,TAU,32,Road.BRASS,2.,true)
	return true

func _stop_member(id:String)->Array:
	if id=="vera":return ["Вера","Дежурная по станции"]
	if id=="timur":return ["Тимур","Механик"]
	if id=="raya" and run.d.halts.get(2,{}).get("returned",false):return ["Рая","В автобусе у окна"]
	return Staff.STAFF[id]

func _stop_point(n:int,id:String)->Vector3:
	var district=game.route.land.station if id in ["vera","timur"] else game.route.land.halt
	if district and (id in ["vera","timur"] or n==district.zone):
		if district.residents.has(id):return district.residents[id].person.head.global_position
		if id in Stops.DEVICES[n]:return district.yard.props[id].global_position
	return Vector3(11.,1.5,-20.*Stops.SPOTS[n])

func _stop_marker(pl)->bool:
	var pin:Array=run.d.halt_pin
	if pin.is_empty() or Stops.quiet(run.d):return false
	var n:int=pin[0]
	var id:String=pin[1]
	var k:int=Stops.DEVICES[n].find(id)
	var label:String=Stops.DEVICE_NAMES[n][k] if k>=0 else _stop_member(id)[0]
	var dest:=_stop_point(n,id)
	if dest.distance_squared_to(pl.position)>105.*105.:label=Stops.NAMES[n]+"   ·   № %03d"%(Stops.SPOTS[n]+1)
	_marker(dest,label,Road.LIGHT,1.95)
	return true

# Строка у путей и действие назначенной клавиши берут один адрес.
# Обычную карту оставляем доступной в пути, при пилоте и на полигоне.
func stop_access(pl)->int:
	if game.placement>=0 or Stops.quiet(run.d):return -1
	var rider:bool=run.d.riding>=0
	var halt=game.route.land.halt
	if not rider and halt and halt.here(pl.position):
		if halt.zone>0 or game.route.local.state.selected<0:return halt.zone
		return -1
	if not prefs.opts.hints or not run.d.objective or run.d.assignment>=0 or not run.d.halt_pin.is_empty():return -1
	if rider and (game.fleet.pilot.active() or run.d.quarry.active):return -1
	if not halt:
		# После первой серии парных захватов ещё есть время заглянуть
		# к маяку. Маршрут и скорость машины остаются за игроком.
		var i:=C.index_at(pl.position.z)
		if run.d.riding>=4 and i>=408 and i<=411 and not run.d.halts.get(7,{}).get("done",false) and run.d.progress.get(462,.0)<1.:
			return 7
		return -1
	if halt.zone==0 or halt.state.visited or pl.position.x<3. or pl.position.x>10.9:return -1
	var reach:=49. if rider else 23.
	return halt.zone if absf(pl.position.z-halt.global_position.z)<=reach else -1

func stop_caption(pl)->String:
	if run.d.assignment>=0 or not run.d.halt_pin.is_empty():return ""
	var n:=stop_access(pl)
	if n<0:return ""
	var halt=game.route.land.halt
	if not halt:return "Станции   ·   Оптика для скоб у № 500"
	if run.d.riding>=0 or not halt.here(pl.position):
		return "Станции   ·   %s   № %03d"%[Stops.NAMES[n],Stops.SPOTS[n]+1]
	if halt.state.done:
		return "" if halt.state.returned else Stops.NAMES[n]+"   ·   Дело сделано"
	return Stops.NAMES[n]+"   ·   "+Stops.TITLES[n]

func _large_goal(primary:String,details:String="",accent:Color=Road.LIGHT)->void:
	var max_width:=555.
	var width:=minf(max_width,maxf(length(primary,22,heavy),length(details,20,body))+32.)
	var heading:=paragraph(primary,width-32.,22,heavy)
	var extra:=paragraph(details,width-32.,20,body) if details!="" else PackedStringArray()
	var x:=size.x-28.-width
	var height:=16.+29.*heading.size()+26.*extra.size()
	panel(x,goal_y,width,height,Color("#15161af8"),9)
	var y:=goal_y+28.
	for row in heading:
		txt(x+16.,y,row,22,Road.PAPER,heavy)
		y+=29.
	for row in extra:
		txt(x+16.,y-2.,row,20,accent,body)
		y+=26.
	goal_y+=height+6.

func _near_stop(pl)->void:
	var text:=stop_caption(pl)
	if text=="":return
	if prefs.opts.large_hud:
		_large_goal(prefs.label("map")+"   "+text)
		return
	var w:=clampf(length(text,15,heavy)+length(prefs.label("map"),15,heavy)+60.,211.,452.)
	var x:=size.x-28.-w
	panel(x,goal_y,w,39.,Color("#15161af5"),9)
	var key:=badge(x+10.,goal_y+6.,prefs.label("map"),true)
	txt(x+key+20.,goal_y+25.,text,15,Road.LIGHT,heavy,w-key-26.)
	goal_y+=45.

func _resident_marker(pl)->bool:
	var local=game.route.local
	var who:String=local.state.guide
	if who not in ["timur","vera"]:return false
	var district=game.route.land.station
	var title_text:="Вера" if who=="vera" else "Тимур"
	if not district or pl.position.distance_squared_to(local.NODES.clock)>230.*230.:
		_marker(local.NODES.clock,"Иней    ·    "+title_text,Road.BRASS)
		return true
	var dest:Vector3=district.residents[who].person.head.global_position
	if who=="vera" and district.hall.inside(dest) and not district.hall.inside(pl.position):
		dest=local.NODES.rear if pl.position.x>18.336 else local.NODES.clock
		title_text+="  ·  Вокзал"
	if who=="timur" and not district.shop.inside(local.Plan.local(pl.position)):
		dest=local.NODES.workshop
		title_text+="  ·  Мастерская"
	_marker(dest,title_text,Road.BRASS)
	return true

func _local_marker(pl)->bool:
	var local=game.route.local
	if local.state.selected<0:return false
	var district=game.route.land.station
	var place:Array=local.short_goal()
	if place.is_empty():return false
	var dest:String=local.destination(local.state.selected)
	if district:
		if dest in ["board","log"] and not district.hall.inside(pl.position):
			place=["Зал ожидания",local.NODES.rear if pl.position.x>18.336 else local.NODES.clock]
		if dest=="bench" and not district.shop.inside(local.Plan.local(pl.position)):
			place=["Мастерская",local.NODES.workshop]
		if dest=="power" and not game._in_saloon(0):place=["Вход № 001",local.NODES.port]
	_marker(place[1],place[0],Road.BRASS)
	return true

func first_reason(i:int,step:int)->String:
	# Объясняем пользу щитка при появлении прохода. При старом
	# сохранении ориентиром служат уже сделанные действия, а не время.
	var v:Dictionary=run.d.chapter
	if i!=0 or step<0 or step>3 or run.d.won or v.panel or not v.pinned or run.d.assignment>=0:return ""
	if not prefs.opts.hints or not run.d.objective or run.d.riding>=0:return ""
	if step==0 and not v.ribbon:return ""
	return "Щиток откроет бригаде путь до № %03d"%S.Chapter.RouteLine.END[1]

func _tutorial_action(pl,i:int,job:Array)->String:
	var label:String=job[1]
	if i==0 and not run.d.chapter.panel:
		if job[0]==0 and not run.d.chapter.ribbon:label="Сколите лёд у ручки"
		elif job[0]==3:label="Проверьте аварийный свет"
	if job[0]==0 and game.route.detailed.has(i):
		var handle:Vector3=game.route.cars[i].handle_pos()
		if not game.route.fields[i].has_ice(handle):label=prefs.label("interact")+"   Откройте дверь"
	if job[0]==2 and game.route.detailed.has(i) and pl.doorway.point==Vector3.ZERO and not game.route.fields[i].is_rebuilding() and pl.position.x<=7.5 and absf(pl.position.z+20.*i-5.8)<4.:
		label="Проход свободен · войдите"
	elif job[0]==2 and pl.doorway.point!=Vector3.ZERO:
		label="Снимите лёд по метке" if pl.doorway.guide.anchor!=Vector3.ZERO else "Осмотрите края прохода"
	if job[0]==6:
		var key:String=prefs.label("transfer")
		if S.weight(run.d.bag)<=.0001:
			var where:="у трапа или плавильни" if run.d.cars[0].get("open",false) else "у плавильни"
			label="Сколите лёд  ·  "+key+" "+where
		elif game.logistics.port_at(pl.position)==0:
			label=key+"   Отправьте лёд через лоток № 001"
		else:label=key+"   "+label
	return label

func _next_job(pl,i:int,showing_person:bool=false) -> void:
	if not run.d.wish.is_empty():
		var w:Dictionary=run.d.wish
		var text:String=w.name+"   ·   "+S.Wish.amount(run)
		var width:=minf(496.,63.+length(text,16,heavy))
		var goal_color:=Road.LIGHT if S.Wish.ready(run,w) else Road.AMBER
		var sz:=21 if prefs.opts.large_hud else 16
		width=minf(620.,63.+length(text,sz,heavy)) if prefs.opts.large_hud else width
		panel(28.,89.,width,36.,Color("#15161af3"),9)
		icon("pin",Vector2(48.,107.),goal_color)
		txt(68.,114.,text,sz,goal_color,heavy,width-49.)
	if showing_person or _tracked_work(pl,i):return
	if run.d.riding>=0 or game.placement>=0:return
	if i<=2 and game.route.land.station:
		var station_item:bool=not pl.cross.is_empty() and pl.cross.collider.get_meta("action","")=="station"
		if pl.position.x>10. or station_item:
			var local=game.route.local
			var goal:int=local.state.selected
			if goal>=0 and not local.flags()[goal]:
				var top:=goal_y
				var words:String=local.badge_text(goal)+"   ·   "+prefs.label("map")+"   Записи"
				var span:=minf(431.,length(words,16,heavy)+44.)
				panel(size.x-28.-span,top,span,38.,Color("#15161af8"),9)
				middle(size.x-19.-span,top+24.,span-18.,words,16,Road.BRASS,heavy)
			return
	if i==99 and run.d.chapter.pinned and not run.d.chapter.exchange and run.d.assignment<0:return
	if S.Rarities.LOTS.has(i) and not run.d.discoveries.has(i) and game.route.detailed.has(i) and game._in_saloon(i):
		var detail:Vector3=game.route.cars[i].to_global(Vector3(-.77,1.93,7.794)) if S.Power.on(run.d,i) else game.route.cars[i].breaker_pos()
		_marker(detail,"Прибор" if S.Power.on(run.d,i) else "Щиток",Road.BRASS)
		if pl.cross.is_empty() or pl.cross.collider.get_meta("action","") not in ["breaker","workbench"]:
			var top:=goal_y
			panel(size.x-375.,top,347.,38.,Color("#15161af4"),9)
			middle(size.x-362.,top+25.,321.,game.current_goal(),16,Road.PAPER,heavy)
	if _parcel_hint(pl,i):return
	var job:=S.Power.intro(run,i,game.route.ramp_blocked(i))
	if job.is_empty():return
	var x:=size.x-28.
	var label:=_tutorial_action(pl,i,job)
	if job[0]==0 and game.route.detailed.has(i):
		var handle:Vector3=game.route.cars[i].handle_pos()
		if pl.camera.is_position_in_frustum(handle):
			var hp:Vector2=pl.camera.unproject_position(handle)
			if hp.distance_to(center)>23. and hp.y>128. and hp.y<size.y-146.:
				draw_arc(hp,14.,0.,TAU,28,Road.INK,4.,true)
				draw_arc(hp,14.,0.,TAU,28,Road.AMBER,2.,true)
	var top:=goal_y
	var reason:=first_reason(i,job[0])
	if prefs.opts.large_hud:
		_large_goal("%d / 7   %s"%[job[0]+1,label],reason)
	else:
		var width:=minf(414.,maxf(length(label,16,heavy)+92.,length(reason,15,heavy)+30.))
		panel(x-width,top,width,38. if reason=="" else 63.,Color("#15161af6"),9)
		txt(x-width+13.,top+25.,"%d / 7"%(job[0]+1),15,Road.BRASS,heavy)
		txt(x-width+65.,top+25.,label,16,Road.PAPER,heavy,width-77.)
		if reason!="":
			txt(x-width+13.,top+49.,reason,15,Road.LIGHT,heavy,width-25.)
			goal_y+=25.
	if job[0]==3 and game.route.detailed.has(i):
		var car=game.route.cars[i]
		var point:Vector3=car.breaker_pos() if car.has_method("breaker_pos") else car.to_global(Vector3(1.18,2.227,6.849))
		var cam:Camera3D=pl.camera
		if cam.is_position_behind(point) or not cam.is_position_in_frustum(point):
			var dir:=cam.to_local(point).x
			var pos:=Vector2(44. if dir<0. else size.x-44.,center.y)
			draw_circle(pos,18.,Road.INK,true,-1.,true)
			arrow(pos,PI if dir<0. else 0.,Road.AMBER)
		else:
			var p:=cam.unproject_position(point)
			if p.distance_to(center)>46.:draw_arc(p,21.,0.,TAU,32,Road.AMBER,2.5,true)
	elif job[0]==4 and game.route.detailed.has(i):
		_marker(game.route.cars[i].loot_pos(),"Чемодан",Road.AMBER)
	elif job[0]==5 and game.route.detailed.has(i):
		var secret:bool=run.d.cars[i].get("secret",false)
		_marker(game.route.cars[i].bonus_pos() if secret else game.route.cars[i].secret_pos(),"Тайник" if secret else "Рычаг",Road.AMBER)

func draw_hud() -> void:
	hud_action=""
	prompt_area=Rect2()
	shipping_area=Rect2()
	marker_boxes.clear()
	ramp_label=false
	ramp_screen=Vector2.ZERO
	if not game.player: return
	var pl=game.player
	var i:int=C.index_at(pl.position.z)
	var rider:bool=run.d.riding>=0
	var bag:float=S.weight(run.d.bag)
	var capacity:float=run.value("bag")
	if rider:
		var v:Dictionary=run.vehicle(run.d.riding)
		bag=S.weight(v.stock)
		capacity=bag+run.room(v)
	var ratio:=bag/capacity
	var delivery:Dictionary=Transfer.resolve(game) if not rider and game.placement<0 else {}
	var routed:bool=not rider and run.d.tool==9 and pl.miner.preview().get("mode","")=="rotor"
	if not rider and not pl.optics.blade.is_empty():_laser(pl)
	var hints:bool=prefs.opts.hints and run.d.objective
	var prompt:String=game.prompt(delivery)
	var acceptance:=shipping_text(delivery,bag,capacity,prompt,hints) if not delivery.is_empty() else ""
	info_shift=45. if hints and acceptance!="" and not run.d.wish.is_empty() else 0.
	if routed and not (bag<.0001 and Transfer.can_sell(delivery)):
		acceptance=""
		info_shift=.0
	_short_hud(pl,rider,bag,capacity)
	if not acceptance.is_empty():_shipping(acceptance,bag,capacity)
	if receipt_life>0.:_show_item(28.,_notice_top())
	if hints and not rider and run.d.tool>=8 and game.placement<0:_metal_target(pl)
	var separate_status:bool=not prefs.opts.large_hud or (rider and game.fleet.pilot.active())
	goal_y=128. if separate_status and (prefs.opts.fps or save_flash>0.) else 88.
	if hints:
		_trial_progress(i)
		_rail_progress(pl,i)
		_near_stop(pl)
	var showing_person:=_stop_marker(pl) or _resident_marker(pl)
	if not showing_person and game.placement<0 and not rider:_local_marker(pl)
	if hints:_next_job(pl,i,showing_person)
	if run.d.marker>=0 and run.d.marker!=S.Jobs.next(run.d,run.d.assignment):
		_marker(Vector3(4.,2.,-run.d.marker*20.),"№ %03d"%(run.d.marker+1),Road.BRASS)
	if rider and run.enabled("pilot"):_driver(pl,hints)
	if not (rider and run.enabled("pilot_scan")) and run.d.mods.has("survey") and run.d.progress.get(i,0.)>=.60 and run.d.progress.get(i,0.)<1. and game.route.detailed.has(i):
		_marker(game.route.fields[i].next_target(),"Остаток льда",Road.LIGHT)
	var compass:=S.Post.for_route(game) if not rider else {}
	if not compass.is_empty():_marker(compass.dest,compass.label,Road.LIGHT)
	elif hints and not routed and delivery.get("type","")=="far" and pl.position.x<11. and (ratio>.86 or (bag>0. and run.d.hits<8 and ratio>.62)):
		var where:=Transfer.waypoint(game)
		if not where.is_empty():_marker(where.pos,where.name,Road.AMBER)
	var is_ice:bool=not pl.probe.is_empty() and pl.probe.collider.has_meta("ice_id")
	if is_ice: i=pl.probe.collider.get_meta("ice_id")
	if not rider or run.d.riding>=3:
		var reach:float=14. if rider else run.range_of(run.d.tool)
		var active:bool=is_ice and pl.camera.global_position.distance_to(pl.probe.position)<reach
		var r:=4.+(1.7 if pl.hit_time>.79 else 0.)
		draw_circle(center,r+1.5,Color("#101114f3"),true,-1.,true)
		draw_circle(center,r,Road.LIGHT if routed else (Road.AMBER if active or pl.target_ramp or pl.doorway.locked else Road.PAPER),true,-1.,true)
		if pl.miner.rest>0. and not rider:
			var progress:float=1.-clampf(pl.miner.rest/(pl.miner.duration(run.d.tool,pl.miner.alt)+run.value("tempo")),0.,1.)
			draw_arc(center,12.,-PI/2.,TAU*progress-PI/2.,28,Road.PAPER,2.,true)
	if hints and not rider and is_instance_valid(pl.coupling):_side_marker(pl,delivery)
	if hints and not pl.package_focus and not pl.side_focus and (pl.foot_of_ramp!=Vector3.ZERO or pl.doorway.point!=Vector3.ZERO): _ramp_mark(pl)
	if pl.hit_time>0.:
		var fy:float=center.y+74.+(1.-pl.hit_time)*23. if pl.package_focus else center.y-56.-(1.-pl.hit_time)*25.
		if pl.doorway.point!=Vector3.ZERO and not pl.camera.is_position_behind(pl.doorway.point):
			var py:float=pl.camera.unproject_position(pl.doorway.point).y
			if absf(fy+16.-py)<56.:fy=center.y+74. if py<center.y else center.y-90.
		# Цифры не перекрывают оттиск и маркировку открытой муфты.
		if i in S.Chapter.Wire.BAYS and not rider and pl.position.distance_squared_to(S.Chapter.Wire.center(i))<16.:
			fy=center.y-136.-(1.-pl.hit_time)*19.
		var amount:="+ "+C.mass(pl.hit_amount)
		if not rider and pl.miner.reflected>.0:amount+="   ·   два борта"
		var w:=length(amount,17,heavy)+28.
		panel(center.x-w*.5,fy,w,32.,Color("#15161af6"),12)
		middle(center.x-w*.5,fy+22.,w,amount,17,Road.LIGHT,heavy)
	if hints and not rider and (pl.hooked or prompt==""):
		var anchor_hint:String=pl.anchor.hint()
		if anchor_hint!="":prompt=anchor_hint
	if hints and prompt=="" and not pl.looking_at_yard():
		if 1 not in run.d.tools and run.d.money>=C.TOOLS[1][1] and run.d.wish.get("key",-1)!=1: prompt=prefs.label("store")+"   Купить скребок"
		elif story_life>0. and run.d.hits>1 and not is_ice and not S.Chapter.visiting(run.d,i) and S.Power.intro(run,i).is_empty(): prompt=story
	# Продажа остаётся рядом со счётом. Внизу оставляем действие под прицелом.
	if prompt!="" and acceptance.ends_with(prompt) and prompt.begins_with(prefs.label("transfer")+"   "):prompt=""
	hud_action=prompt
	if prompt!="" and prefs.opts.large_hud:
		# В центре нижнего края остаётся полоса между бортовым прибором и снаряжением.
		var max_width:=minf(size.x-888.,1024.)
		var rows:=paragraph(prompt,max_width-36.,25,heavy)
		var width:=minf(max_width,length(prompt,25,heavy)+36.)
		var height:=20.+33.*rows.size()
		prompt_area=Rect2(center.x-width*.5,size.y-height-27.,width,height)
		slab(prompt_area,Color("#15161af8"),11,Color("#f6f7f818"))
		for j in rows.size():
			middle(prompt_area.position.x+12.,prompt_area.position.y+33.+33.*j,width-24.,rows[j],25,Road.PAPER,heavy)
	elif prompt!="":
		var span:=minf(740.,length(prompt,18,heavy)+46.)
		var py:=size.y-(116. if rider or span>641. else 77.)
		panel(center.x-span*.5,py,span,44.,Color("#15161af8"),11,Color("#f6f7f818"))
		middle(center.x-span*.5+9.,py+28.,span-18.,prompt,18,Road.PAPER,heavy)
	draw_texture_rect(fade_bg,Rect2(0.,size.y-219.,minf(center.x-82.,657.),219.),false)
	var hud_zoom:=1.26 if prefs.opts.large_hud else 1.
	var anchor:=Vector2(28.,size.y-28.)
	draw_set_transform(anchor*(1.-hud_zoom),0.,Vector2.ONE*hud_zoom)
	if run.d.riding>=3 and not run.d.quarry.active:_cabinet(game.fleet,prefs,hints)
	else:_status_left(pl,i,is_ice,rider)
	draw_set_transform(Vector2.ZERO)
	if not rider:_locator(pl,pl.target_ramp or pl.doorway.locked or pl.package_hint)
	if hints and run.d.mods.get("swift",false) and run.d.swift.active and game.logistics.swarm.in_transit():
		var d:Dictionary=run.d.swift
		var msg:String={"to_station":"Груз  ·  "+C.mass(S.weight(d.stock)),"return":"Возвращается","blocked":"Нужен приёмник"}.get(d.phase,"В пути")
		var wings:Array=game.logistics.swarm.units()
		if wings.size()>1:
			var carried:=0.
			var waiting:=false
			for member in wings:
				carried+=S.weight(member.stock)
				if member.phase=="blocked":waiting=true
			msg=("Нет приёмника" if waiting else "Готовы %d из %d"%[game.logistics.swarm.available(),wings.size()])+"   ·   "+C.mass(carried)
		var w:=length(msg,15,heavy)+73.
		var x:=size.x-w-28.
		var line_y:=maxf(132.,goal_y+44.)
		panel(x,line_y,w,39.,Color("#15161af5"),9)
		_pict_from_drone(x,line_y)
		txt(x+55.,line_y+25.,msg,15,Road.BRASS,heavy)

func _metal_target(pl)->void:
	var spot:Dictionary=pl.miner.preview()
	if spot.is_empty() or pl.hit_time>.02:return
	var rotor:bool=spot.mode=="rotor"
	var p:Vector2=center+Vector2(.0,49.)
	var text:String="Кузов  ·  "+decimal(spot.gap,1)+" м" if rotor else ("Крыша" if spot.roof else "Борт")
	if not rotor and spot.get("inside",false):text+=" изнутри"
	var w:=length(text,15,heavy)+26.
	var tone:=Road.LIGHT if rotor else Road.AMBER
	for j in 4:
		draw_arc(center,17.,j*PI*.5+.25,j*PI*.5+1.32,12,Road.DARK,4.,true)
		draw_arc(center,17.,j*PI*.5+.25,j*PI*.5+1.32,12,tone,2.,true)
	panel(p.x-w*.5,p.y-17.,w,30.,Color("#15161af4"),8)
	middle(p.x-w*.5,p.y+4.,w,text,15,tone,heavy)

func _rail_progress(pl,i:int)->void:
	var frame:Dictionary=run.d.rail_frame
	if not frame.is_empty():
		var last:int=frame.base+frame.dir*TrackHead.reach(frame.base,frame.mode)
		var progress:=clampf((frame.pos+C.STEP*frame.base-8.*frame.dir)*-frame.dir/(C.STEP*TrackHead.reach(frame.base,frame.mode)+16.),.0,1.)
		var cap:="Рама   ·   № %03d   →   %03d"%[frame.base+1+frame.step*frame.dir,last+1]
		var info:String=C.mass(frame.kg)+" в кузов" if frame.phase=="work" else TrackHead.STOPS[frame.phase]
		var col:=Road.LIGHT if frame.phase=="work" else Road.AMBER
		var same:bool=run.d.riding==frame.vehicle
		if frame.phase!="work":
			info+="   ·   "+prefs.label("map")+"   Карта"
		elif same:
			var truck:Dictionary=run.vehicle(frame.vehicle)
			var free:float=game.route.rails.slack(frame,truck)
			var velocity:float=absf(game.fleet.speed)
			var reserve:float=velocity*velocity/(2.*maxf(1.,run.amount("pilot_brake")))
			if free<reserve+velocity*.55+8.:
				info="До отсоединения   ·   %d м"%ceili(free)
				col=Road.AMBER
		elif frame.step<4 and run.d.riding<0 and i==frame.base and frame.mode in [8,9] and 17-frame.mode in run.d.tools:
			var other:="«Тайфун»" if frame.mode==8 else "«Эхо»"
			info="К тому же рычагу   ·   "+other
		if frame.mode==TrackHead.PAIRED:cap="Два привода   ·   № %03d   →   %03d"%[frame.base+1+frame.step*frame.dir,last+1]
		var w:=maxf(268.,length(info,15,heavy)+34.)
		var x:=size.x-28.-w
		panel(x,goal_y,w,71.,Color("#15161af6"),10)
		txt(x+14.,goal_y+23.,cap,16,Road.PAPER,heavy,w-26.)
		txt(x+14.,goal_y+44.,info,15,col,heavy,w-26.)
		bar(x+14.,goal_y+55.,w-28.,progress,col,4.,Road.LINE)
		goal_y+=79.
		return
	if run.d.riding>=4 and i>=100:return # Подъезд и рычаги показаны на приборе.
	if game.placement>=0 or run.d.vehicles.is_empty():return
	var id:=TrackHead.owner(i)
	if id<0 or absi(id-i)>1 or game.fleet.pilot.active():return
	if game.route.rails.connection(id).is_empty():return
	var r=game.route.rails
	var mode:int=8 if 8 in run.d.tools else 0
	var before:int=r.needs(id,-1,mode)
	var after:int=r.needs(id,1,mode)
	if before==0 and after==0:return
	var is_driver:bool=run.d.riding>=0
	if not is_driver and (pl.position.x<1.53 or not pl.cross.is_empty() and pl.cross.collider.get_meta("action","") in ["door","vehicle","breaker"]):return
	var prefer:int=1 if after>0 else -1
	if not is_driver and not pl.probe.is_empty() and pl.probe.collider.get_meta("action","")=="rail_frame":
		prefer=int(pl.probe.collider.get_meta("dir"))
	var aim:=TrackHead.plate(id,prefer)
	var close:bool=not is_driver and pl.camera.global_position.distance_to(aim)<4.4
	var operation:String="Освободите пульт на борту"
	if is_driver:operation=prefs.label("interact")+"   Выйти к рычагам на борту"
	elif close:
		match run.d.tool:
			8:operation="«Эхо»   ·   Ещё %d вагонов за пультом"%TrackHead.reach(id,8)
			9:operation="«Тайфун» ускоряет раму"
			_:operation="Запустите раму в одну сторону"
	elif game.route.detailed.has(id) and r.blocker(game.route,id,prefer)==Vector3.ZERO:operation="Рычаги свободны"
	if not is_driver:
		var under:bool=game.route.detailed.has(id) and r.blocker(game.route,id,prefer)!=Vector3.ZERO
		if not close:_marker(aim,"Пульт рамы",Road.AMBER)
		if under and pl.camera.is_position_in_frustum(aim):
			var spot:Vector2=pl.camera.unproject_position(aim)
			if spot.x>62. and spot.x<size.x-62. and spot.y>165. and spot.y<size.y-130.:
				for j in 4:
					draw_arc(spot,24.,j*PI*.5+.28,j*PI*.5+1.29,14,Road.INK,5.,true)
					draw_arc(spot,24.,j*PI*.5+.28,j*PI*.5+1.29,14,Road.AMBER,2.,true)
				operation="Расчистите рычаг подо льдом"
	var title_line:="Путевая рама   ·   № %03d"%(id+1)
	var w:=maxf(length(operation,15,heavy)+32.,253.)
	var x:=size.x-28.-w
	panel(x,goal_y,w,60.,Color("#15161af2"),10)
	txt(x+14.,goal_y+24.,title_line,16,Road.AMBER,heavy,w-26.)
	txt(x+14.,goal_y+46.,operation,15,Road.PAPER,heavy,w-26.)
	goal_y+=68.
	if not is_driver and not pl.probe.is_empty() and pl.probe.collider.get_meta("action","")=="rail_frame":
		var body=pl.probe.collider
		var p:Vector3=r.blocker(game.route,id,body.get_meta("dir"))
		if p==Vector3.ZERO or not pl.camera.is_position_in_frustum(p):return
		var mark:Vector2=pl.camera.unproject_position(p)
		draw_arc(mark,13.,.0,TAU,24,Road.INK,5.,true)
		draw_arc(mark,13.,.0,TAU,24,Road.AMBER,2.4,true)

func _trial()->Dictionary:
	return game.fleet.pilot.trial_status()

func _trial_progress(i:int)->void:
	if i!=52 and not run.d.shift.get("trial",false) and (run.d.trial.is_empty() or run.d.trial.get("done",false)):return
	var sample:=_trial()
	if not sample.get("visible",false):return
	var text:String=sample.label+"   ·   № 054–056"
	if sample.active:text="Смена   %d / 3    ·    № %03d    ·    "%[sample.count,sample.step+1]+sample.phase
	var w:=clampf(length(text,15,heavy)+82.,221.,450.)
	var x:=size.x-28.-w
	panel(x,goal_y,w,39.,Color("#15161af5"),9)
	var key:=badge(x+10.,goal_y+6.,prefs.label("map"),true)
	txt(x+key+20.,goal_y+25.,text,15,Road.PAPER,heavy,w-key-26.)
	goal_y+=45.

func _driver(pl,hints:bool)->void:
	var pilot=game.fleet.pilot
	if pilot.active():
		var state:Dictionary=pilot.status()
		var metres:float=state.remaining
		var unit_text:=("%d м"%ceili(metres) if metres<995. else decimal(metres/1000.,2)+" км")
		var text:="%s    ·    № %03d    ·    %s"%[state.phase,state.target+1,unit_text]
		var w:=clampf(length(text,17,heavy)+66.,262.,428.)
		panel(center.x-w*.5,25.,w,53.,Color("#15161af6"),11)
		draw_circle(Vector2(center.x-w*.5+22.,52.),6.,Road.LIGHT,true,-1.,true)
		txt(center.x-w*.5+42.,58.,text,17,Road.PAPER,heavy,w-53.)
	elif hints and (run.d.riding<3 or run.d.quarry.active):
		token(29.,size.y-103.,prefs.label("map"),"Проводник")
	if not hints:return
	var scan:Dictionary=pilot.scan()
	if scan.is_empty():return
	var p:Vector3=scan.point
	var target:Vector2=pl.camera.unproject_position(p) if pl.camera.is_position_in_frustum(p) else Vector2(-1.,-1.)
	if target.x<20. or target.x>size.x-20. or target.y<135. or target.y>size.y-180.:
		_marker(p,"Скол  ·  "+C.mass(scan.left),Road.AMBER)
	else:
		var col:=Road.AMBER if pl.position.distance_to(p)<14. else Road.SUB
		for i in 4:
			draw_arc(target,18.,i*PI*.5+.26,i*PI*.5+1.31,13,Road.INK,5.,true)
			draw_arc(target,18.,i*PI*.5+.26,i*PI*.5+1.31,13,col,2.4,true)
		var text:="Осталось   "+C.mass(scan.left)
		var w:=length(text,15,heavy)+26.
		var x:=clampf(target.x-w*.5,15.,size.x-15.-w)
		panel(x,target.y+33.,w,32.,Color("#15161af4"),8)
		middle(x,target.y+54.,w,text,15,Road.SILVER,heavy)

func _pict_from_drone(x:float,y:float) -> void:
	if not tiles.has("courier"): tiles["courier"]=load("res://ui/tech/swift.png")
	texture_fit(tiles["courier"],Rect2(x+8.,y+5.,40.,28.))

func draw_cinema() -> void:
	var progress:float=game.film_time
	var span:=minf(1.,progress*.9)
	panel(0.,0.,size.x,78.*span,Road.INK,0)
	panel(0.,size.y-78.*span,size.x,78.*span,Road.INK,0)
	if progress>1.:
		middle(0.,51.,size.x,"ПОЛЯРНАЯ СТРЕЛА   /   ПЕРВЫЙ РЕЙС",19,Road.PAPER,title)
		middle(0.,size.y-31.,size.x,"Все 500 вагонов на ходу    •    "+prefs.label("menu")+"   Пропустить",18,Road.SUB,heavy)


func leave_receiver()->void:
	linked_until=0.
	recent_goods.clear()
	goods_life=0.

func clear_receipts()->void:
	leave_receiver()
	cash_rows.clear()
	receipt_life=0.
	receipt_face.clear()
	notes.clear()
	last_msg=""
	story=""
	story_life=0.

func _wallet(entry:Dictionary)->void:
	var automatic:bool=entry.kind in ["auto","tank"]
	for current in cash_rows:
		if current.entry.id==entry.id:
			current.life=3.15
			return
	# Ручную покупку всегда оставляем видимой при непрерывной продаже.
	if automatic:
		for current in cash_rows.duplicate():
			if current.entry.kind==entry.kind:cash_rows.erase(current)
		# Бонус за цистерну и автопродажа приходят в один такт.
		# Не позволяем второй строке стереть первую или две ручные.
		if cash_rows.size()==2 and cash_rows[1].entry.kind!="auto":return
	var ticket:={"entry":entry,"life":3.15 if automatic else (6.2 if entry.amount>=90. else 4.65)}
	if automatic and not cash_rows.is_empty():cash_rows.insert(1,ticket)
	else:cash_rows.push_front(ticket)
	if cash_rows.size()>2:cash_rows.pop_back()

func _draw_wallet(x:float,y:float,right_edge:float)->void:
	if cash_rows.is_empty():return
	var w:=0.
	for current in cash_rows:
		var step:Dictionary=current.entry
		w=maxf(w,length(S.Ledger.rub(step.amount),17,heavy)+length(_cash_title(current),16,heavy)+62.)
	w=minf(w,minf(right_edge-x,543.))
	if w<150.:return
	panel(x,y,w,53.,Color("#15161af6"),11)
	var ty:=y+(21. if cash_rows.size()>1 else 33.)
	for n in cash_rows:
		var step:Dictionary=n.entry
		var amount:=S.Ledger.rub(step.amount)
		var left:=minf(length(amount,17,heavy)+4.,198.)
		var tone:=Road.LIGHT if step.amount>0 else Road.WARN
		txt(x+14.,ty,amount,17,tone,heavy,left)
		draw_circle(Vector2(x+25.+left,ty-6.),2.,Road.DIM)
		txt(x+36.+left,ty,_cash_title(n),16,Road.PAPER,heavy,w-left-50.)
		ty+=23.

func _unpacked(id:int,label:String,outcome:String)->void:
	receipt_face={"id":id,"name":label,"result":outcome}
	receipt_life=5.25

func _show_item(x:float,y:float)->void:
	var w:=minf(459.,size.x*.338)
	panel(x,y,w,103.,Color("#15161af8"),12,Road.BOUNDARY)
	var r:=Rect2(x+10.,y+10.,83.,83.)
	slab(r,Color("#d3c8b3"),10)
	_object_icon(receipt_face.id,r.grow(-6.))
	txt(x+110.,y+29.,receipt_face.name,18,Road.PAPER,heavy,w-125.)
	lines(x+110.,y+55.,receipt_face.result,w-126.,16,Road.BRASS,20.)

func _object_icon(id:int,r:Rect2)->void:
	if id>=0:
		_relic_image(id,r,true)
		return
	if id==-1:
		var key:="handbag"
		if not tiles.has(key):tiles[key]=load("res://ui/tech/bag.png")
		texture_fit(tiles[key],r)
		return
	sheet_pose(r.get_center(),minf(r.size.x,r.size.y)*.01)
	if id==-4:
		for side in [-1,1]:
			slab(Rect2(-39.,-9.+28.*side,78.,18.),Color("#544637"),5)
			slab(Rect2(-12.,-12.+28.*side,24.,24.),PANEL,2)
		for j in 10:slab(Rect2(-33.,-24.+5.*j,66.,5.),Color("#e59152"),3,Color("#8c492b"))
		draw_line(Vector2(31.,-17.),Vector2(45.,-39.),Color("#a3451b"),4.,true)
	elif id==-2:
		# Тюк, бечёвка и сургучная печать.
		slab(Rect2(-45.,-30.,90.,66.),Color("#876041"),6,Color("#4c3729"),2)
		slab(Rect2(-45.,-35.,90.,56.),Color("#bd8954"),6,Color("#553b26"),2)
		draw_line(Vector2(-43.,-8.),Vector2(43.,-8.),PAPER,2.4)
		draw_line(Vector2(-9.,-34.),Vector2(-9.,34.),BRASS,3.8)
		slab(Rect2(7.,-26.,29.,26.),PAPER,1)
		for j in 3:rule(10.,-19.+6.*j,18.,PATINA)
		draw_circle(Vector2(-9.,-8.),10.,Color("#982e1c"),true,-1.,true)
		emblem(Vector2(-9.,-8.),7.,Color("#efad78"))
	else:
		draw_circle(Vector2.ZERO,41.,Color("#a57836"),true,-1.,true)
		draw_circle(Vector2.ZERO,36.,PANEL,true,-1.,true)
		for j in 24:
			var p:=Vector2.UP.rotated(j*TAU/24.)
			draw_line(p*27.,p*33.,BRASS,1.8,true)
		draw_colored_polygon(PackedVector2Array([Vector2(-8.,1.),Vector2(15.,-29.),Vector2(8.,5.)]),FIRE)
		draw_colored_polygon(PackedVector2Array([Vector2(8.,-1.),Vector2(-15.,29.),Vector2(-8.,-5.)]),PAPER)
		draw_circle(Vector2.ZERO,6.,BRASS,true,-1.,true)
	sheet_pose()

func show_link(hub:int,here:int)->void:
	linked_port=hub
	linked_here=here
	linked_until=4.8

func _accepted(dst:Dictionary,amount:float,paid:int)->void:
	linked_until=0.
	var name_text:="В кузов" if dst.has("vehicle") else ("В контейнер" if dst.kind==1 else "Принято")
	if page!="":
		note(name_text+"   "+C.mass(amount)+" льда","good")
	for item in cash_rows:
		if item.entry.id==paid:item.previous=true
	recent_goods={"name":name_text,"kg":amount,"dst":dst,"paid":paid}
	goods_life=3.55

func _cash_title(item:Dictionary)->String:
	var entry:Dictionary=item.entry
	if entry.kind=="clear":return "Вагон № %03d свободен"%(entry.car+1)
	if entry.kind not in ["sale","auto"] or entry.litres<=0.:return entry.label
	var litres:float=entry.litres
	var shown:=C.number(roundi(litres)) if absf(litres-roundf(litres))<.0005 else ("< 0,1" if litres>0. and litres<.05 else decimal(litres,1))
	return ("Продано " if entry.kind=="sale" else "Автопродажа  ")+shown+" л воды"

func _shipping(text:String,kg:float,capacity:float)->void:
	if prefs.opts.large_hud:
		var parts:=text.split("    /    ",false,1)
		# Сначала показываем назначенную клавишу, действие и оплату.
		var primary:=parts[-1]
		var details:=parts[0] if parts.size()>1 else ""
		var width:=minf(size.x-635.,maxf(length(primary,26,heavy),length(details,21,body))+42.)
		var rows:=paragraph(primary,width-42.,26,heavy)
		var secondary:=paragraph(details,width-42.,21,body) if details!="" else PackedStringArray()
		var height:=18.+34.*rows.size()+28.*secondary.size()
		shipping_area=Rect2(28.,87.+info_shift,width,height)
		slab(shipping_area,Color("#15161af8"),9)
		var y:=shipping_area.position.y+32.
		for row in rows:
			txt(48.,y,row,26,Road.PAPER,heavy)
			y+=34.
		for row in secondary:
			txt(48.,y-2.,row,21,Road.LIGHT,body)
			y+=28.
		return
	var wide:=minf(length(text,16,heavy)+43.,size.x-505.)
	var color:=Road.LIGHT if goods_life>0. else (Road.AMBER if kg>=capacity-.002 else Road.PAPER)
	shipping_area=Rect2(28.,87.+info_shift,wide,37.)
	slab(shipping_area,Color("#15161af8"),9)
	draw_circle(Vector2(44.,105.+info_shift),4.,color,true,-1.,true)
	txt(56.,111.+info_shift,text,16,Road.PAPER,heavy,wide-38.)

func _receipt_text()->String:
	var s:Dictionary=recent_goods.dst
	var text:String=recent_goods.name+"   "+C.mass(recent_goods.kg)+" льда"
	if s.has("vehicle") or s.kind!=0:return text
	if not s.active:return text+"    ·    Плавильня выключена"
	var left:=S.weight(s.stock)
	if left>.001:
		if s.water>=run.value("tank")-.001:return text+"    ·    Бак полон"
		return text+"    ·    В плавке "+C.mass(left)
	if s.water>.001:return text+"    ·    Готово "+decimal(s.water,1)+" л"
	return ""

func shipping_text(offer:Dictionary,kg:float,capacity:float,prompt:String,hints:bool)->String:
	var action_text:=Transfer.action(game,offer,kg)
	var full:=kg>=capacity-.002
	# Квитанция относится к прошлой сдаче, а продать можно только у
	# текущего получателя. Предложение переживает квитанцию и загрузку.
	var sale:=hints and kg<.0001 and Transfer.can_sell(offer)
	if linked_until>0. and offer.type=="door" and offer.hub==linked_port and C.index_at(game.player.position.z)==linked_here:
		var head:="Лоток № %03d подключён"%(linked_port+1)
		if kg<=.001:
			if Transfer.can_accept(game,offer):head+="   ·   Лёд можно сдавать здесь"
			return head+"    /    "+action_text if sale else head
		if not Transfer.can_accept(game,offer):return action_text
		if prompt.begins_with(action_text):return head
		return head+"   ·   "+prefs.label("transfer")+"   Сдать лёд здесь"
	if full and action_text!="" and not prompt.begins_with(action_text):return action_text
	if full and not prompt.contains("Рюкзак полон") and action_text=="":return "Рюкзак полон"
	# На щитке есть рычаг и приёмное окно. Даже с неполной сумкой
	# можно сначала сдать груз и только потом перевести рукав.
	if hints and offer.type=="wire" and kg>.001 and action_text!="" and not prompt.begins_with(action_text):
		return action_text
	if goods_life>0. and not recent_goods.is_empty() and not full:
		if not sale:return _receipt_text()
		if is_same(recent_goods.dst,offer.dst):
			var receipt:=_receipt_text()
			if receipt!="":return receipt+"    /    "+action_text
	if sale:return action_text
	if not hints or action_text=="" or prompt.begins_with(action_text):return ""
	if offer.type in ["door","side","wire"]:
		if kg>.001:return action_text
		if offer.dst.bill>.001:return action_text
	if kg>.001 and offer.type in ["station","body"] and not prompt.contains("Сдать лёд") and not prompt.contains("Разгрузить"):
		return action_text
	return ""

func _side_marker(pl,delivery:Dictionary)->void:
	var post=pl.coupling
	var id:int=post.index
	if post.mark!=Vector3.ZERO and pl.side_focus:
		if not pl.camera.is_position_in_frustum(post.mark):return
		var p:Vector2=pl.camera.unproject_position(post.mark)
		if p.y<133. or p.y>size.y-119.:return
		var color:=Road.LIGHT if pl.side_close else Road.AMBER
		for j in 4:
			var a:=.16+PI*.5*j
			draw_arc(p,16.,a,a+1.21,14,Road.INK,5.,true)
			draw_arc(p,16.,a,a+1.21,14,color,2.4,true)
		return
	if pl.target_ramp or pl.doorway.point!=Vector3.ZERO or pl.package_focus:return
	if id==1 and S.Power.on(run.d,id):return
	if id==2 and Transfer.Line.selected(run.d)==2:return
	if id==3 and not Transfer.Line.usable(run.d,3):return
	if delivery.type in ["side","door"] and S.weight(run.d.bag)>.001:return
	if not pl.camera.is_position_in_frustum(post.mount):return
	if pl.side_focus and post.free:return
	var label:=Transfer.Line.name_for(id)
	if id==1 and not post.free:label="Рукав для сдачи льда"
	if id==2 and not post.free:label="Лебёдка для льда"
	if id==2 and Transfer.Line.selected(run.d)==1 and S.Power.on(run.d,2):label="К кухне № 004"
	if id==1 and not Transfer.Line.live(run.d,0) and not pl.side_focus:return
	_marker(post.mount+Vector3.UP*.49,label,Road.AMBER)
