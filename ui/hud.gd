extends "res://ui/ink.gd"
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

func setup(context) -> void:
	game=context
	run=game.run
	prefs=game.prefs
	file_found=run.has_save()
	run.notice.connect(note)
	curtain=GradientTexture2D.new()
	curtain.width=512
	curtain.height=4
	var color:=Gradient.new()
	color.offsets=PackedFloat32Array([0.,.26,.62,1.])
	color.colors=PackedColorArray([Color("#111110f9"),Color("#121211e3"),Color("#201e1c35"),Color("#29252109")])
	curtain.gradient=color
	fade_bg.width=452
	fade_bg.height=140
	fade_bg.fill_from=Vector2(.18,.89)
	fade_bg.fill_to=Vector2(.98,.89)
	fade_bg.fill=GradientTexture2D.FILL_RADIAL
	fade_bg.gradient=Gradient.new()
	fade_bg.gradient.offsets=PackedFloat32Array([0.,.4,.67,1.])
	fade_bg.gradient.colors=PackedColorArray([Color("#151411f0"),Color("#151411da"),Color("#15141166"),Color("#15141100")])

func note(text:String,tone:String="info") -> void:
	for n in notes:
		if n.text==text:
			if n.life<1.: n.life=2.
			return
	if text==last_msg and clock-last_time<2.: return
	last_msg=text
	last_time=clock
	notes.push_front({"text":text,"tone":tone,"life":3.55})
	if notes.size()>3: notes.pop_back()

func _process(dt:float) -> void:
	clock+=dt
	if page=="" and game and game.playing:
		switch_time=maxf(0.,switch_time-dt)
		story_life=maxf(0.,story_life-dt)
		if previous_tool!=run.d.tool:
			switch_time=2.1 if previous_tool>=0 else 0.
			previous_tool=run.d.tool
		var current:String=run.goal()
		if story!=current:
			story=current
			story_life=3.1
	save_flash=maxf(0.,save_flash-dt)
	for n in notes.duplicate():
		n.life-=dt
		if n.life<0.: notes.erase(n)
	queue_redraw()

func draw_notes() -> void:
	if notes.is_empty(): return
	var y:=138. if page=="" else size.y-46.
	for n in notes:
		var w:=length(n.text,16,heavy)+42.
		var x:=28. if page=="" else center.x-w*.5
		var tint:=WARN if n.tone=="warn" else (LIGHT if n.tone=="good" else BRASS)
		panel(x,y,w,37.,Color("#151513f8"),10)
		draw_circle(Vector2(x+16.,y+18.),4.,tint,true,-1.,true)
		txt(x+28.,y+24.,n.text,16,tint,heavy)
		if page!="": break
		y+=42.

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
		txt(x+78.,y+271.,"%s    /    ВАГОН  %03d    /    %s" % [C.NAMES[C.zone(i)].to_upper(),i+1,C.money(resume.money)],16,Color("#f4e7d0"),heavy)
	else:
		txt(x+78.,y+271.,"СТАНЦИЯ  ИНЕЙ    /    КМ  0,0",16,Color("#f4e7d0"),heavy)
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
			slab(r,AMBER.lightened(.14) if active else AMBER,8)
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
	panel(size.x-194.,size.y-57.,158.,39.,Color("#1f1b18cf"),8)
	middle(size.x-190.,size.y-32.,150.,"ВЕРСИЯ  "+ProjectSettings.get_setting("application/config/version","1.2.0"),14,SILVER,heavy)

func _marker(dest:Vector3,name_text:String,tint:Color) -> void:
	var cam:Camera3D=game.player.camera
	var local:=cam.to_local(dest)
	var dist:=cam.global_position.distance_to(dest)
	if dist<2.6: return
	var alpha:=atan2(local.x,-local.z)
	var p:=cam.unproject_position(dest) if local.z<-.1 else center+Vector2(signf(alpha)*size.x,0)
	var pos:=Vector2(clampf(p.x,119.,size.x-119.),clampf(p.y,204.,size.y-213.))
	var label:=name_text+"  ·  "+("%d м"%roundi(dist) if dist<995. else "%.1f км"%(dist/1000.))
	var w:=length(label,15,heavy)+45.
	panel(pos.x-w*.5,pos.y-17.,w,34.,Color("#1d1b19dc"),17)
	var icon:=Vector2(pos.x-w*.5+18.,pos.y)
	if absf(pos.x-p.x)>.1 or absf(pos.y-p.y)>.1:
		arrow(icon,(p-pos).angle(),tint)
	else: draw_circle(icon,4.,tint,true,-1.,true)
	txt(pos.x-w*.5+32.,pos.y+5.,label,15,tint,heavy)

func _ramp_mark(pl) -> void:
	var blocked:bool=pl.foot_of_ramp!=Vector3.ZERO
	var p:Vector3=pl.foot_of_ramp if blocked else pl.doorway.point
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
		draw_circle(safe,17.,Color("#181613e8"),true,-1.,true)
		arrow(safe,(target-safe).angle(),AMBER)
		return
	var ready:bool=pl.target_ramp if blocked else pl.doorway.locked
	var col:=LIGHT if ready else AMBER
	var d:=13.+2.*sin(clock*4.2)
	for i in [0,1,2,3]:
		var a:float=PI*.5*i+.18
		draw_arc(target,d,a,a+1.18,13,Color("#24211dbd"),5.,true)
		draw_arc(target,d,a,a+1.18,13,col,2.7,true)
	if not ready: draw_circle(target,2.8,col,true,-1.,true)

func _short_hud(pl,rider:bool,load_amount:float,capacity:float) -> void:
	var x:=28.
	var y:=25.
	var ratio:=load_amount/capacity
	var tone:=WARN if ratio>.99 else (AMBER if ratio>.8 else BRASS)
	var bg:=Color("#141413eb")
	var funds:float=clampf(length(C.money(run.d.money),18,heavy)+55.,80.,215.)
	var mass_text:=(decimal(load_amount,1) if capacity<1000. else C.number(roundi(load_amount)))+" / "+C.number(roundi(capacity))+" кг"
	var w:=maxf(161.,length(mass_text,18,heavy)+66.)
	panel(x,y,w+funds,53.,bg,11)
	icon("factory" if rider else "pack",Vector2(x+25.,y+26.),tone)
	txt(x+47.,y+26.,mass_text,18,PAPER,heavy,w-62.)
	bar(x+47.,y+35.,w-66.,ratio,tone,4.)
	draw_line(Vector2(x+w,y+13.),Vector2(x+w,y+40.),Color("#62594a"))
	middle(x+w+7.,y+33.,funds-14.,C.money(run.d.money),19,AMBER,heavy)
	x=size.x-251.
	panel(x,y,223.,53.,bg,11)
	train_icon(Vector2(x+25.,y+26.),SILVER)
	var pct:float=run.d.train*.2
	var percent:="< 0,1%" if pct>0. and pct<.1 else decimal(pct,1)+"%"
	txt(x+48.,y+26.,"%d / 500"%run.d.cleared,17,PAPER,heavy)
	right(x+131.,y+26.,74.,percent,16,SILVER,heavy)
	bar(x+48.,y+35.,157.,pct/100.,BRASS,4.)
	if save_flash>0. or prefs.opts.fps:
		var words:="Сохранено" if save_flash>0. else "%d кадр/с" % Engine.get_frames_per_second()
		panel(size.x-149.,88.,121.,31.,bg,8)
		middle(size.x-149.,109.,121.,words,15,LIGHT,heavy)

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
		txt(x+k+11.,y+41.,text,19,PAPER,heavy,310.)
	elif is_ice:
		var kind:int=run.ice_kind(i)
		var rate:float=run.clear_fraction(i)
		var label:String="Полигон   ·   "+run.quarry_title() if i==-1 else "%s   ·   № %03d" % [S.Rarities.name_for(run.d,i),i+1]
		var l:="%.1f%%"%(rate*100.)
		if rate>.0 and rate<.001: l="< 0,1%"
		var tint:=Color.hex(C.TINT[kind])
		txt(x,y+8.,label,19,PAPER,heavy,323.)
		ice_chip(Vector2(x+10.,y+33.),tint,.67)
		txt(x+29.,y+40.,C.ICE[kind],17,PAPER,heavy)
		var b:=x+34.+length(C.ICE[kind],17,heavy)
		bar(b+12.,y+31.,91.,rate,tint,5.,Color("#fff3d843"))
		txt(b+114.,y+40.,l.replace(".",","),16,PAPER,heavy)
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
		if not pl.target_ramp and not pl.doorway.locked:_marker(p,("Сумка +8 кг" if i==0 else "Груз") if bag.count<6 else "Забрать груз",AMBER)
		return false
	var loc:Vector2=cam.unproject_position(p)
	var caption:String="Сумка   +8 кг" if i==0 else "Груз   +"+C.money(S.Waybill.LOTS[i][1])
	if focus:
		caption=("Крепления  %d / 6"%bag.count) if bag.count<6 else ("Сумка готова" if i==0 else "Груз готов")
	var tone:=LIGHT if bag.count==6 else AMBER
	var w:=length(caption,15,heavy)+44.
	var pos:=Vector2(clampf(loc.x,w*.5+24.,size.x-w*.5-24.),clampf(loc.y-67.,165.,size.y-167.))
	if pos.distance_to(center)<68.:pos.y=center.y-104.
	if focus and bag.mark!=Vector3.ZERO and cam.is_position_in_frustum(bag.mark):
		var screen:Vector2=cam.unproject_position(bag.mark)
		if absf(screen.x-pos.x)<w*.5+13. and absf(screen.y-pos.y)<37.:pos.y=maxf(148.,screen.y-53.)
		draw_arc(screen,14.,0.,TAU,32,INK,5.,true)
		draw_arc(screen,14.,0.,TAU,32,LIGHT if pl.package_target else AMBER,2.4,true)
		if not pl.package_target:draw_circle(screen,3.,AMBER,true,-1.,true)
	panel(pos.x-w*.5,pos.y-16.,w,32.,Color("#1a1815ed"),9)
	draw_circle(pos-Vector2(w*.5-16.,0.),4.,tone,true,-1.,true)
	txt(pos.x-w*.5+28.,pos.y+5.,caption,15,tone,heavy)
	return focus

func _next_job(pl,i:int) -> void:
	if not run.d.wish.is_empty():
		var w:Dictionary=run.d.wish
		var text:String=w.name+"   ·   "+S.Wish.amount(run)
		var width:=minf(496.,63.+length(text,16,heavy))
		var goal_color:=LIGHT if S.Wish.ready(run,w) else AMBER
		panel(28.,89.,width,36.,Color("#211e19df"),9)
		icon("pin",Vector2(48.,107.),goal_color)
		txt(68.,112.,text,16,goal_color,heavy,width-49.)
	if run.d.riding>=0 or game.placement>=0:return
	if i<=2 and game.route.land.station:
		var local=game.route.local
		var place:Array=local.short_goal()
		var district=game.route.land.station
		var station_item:bool=not pl.cross.is_empty() and pl.cross.collider.get_meta("action","")=="station"
		if not place.is_empty() and not station_item and not pl.target_ramp and not pl.doorway.locked:
			var dest:String=local.destination(local.state.selected)
			var near_train:bool=i==0 and pl.position.x<8.512
			var early:bool=dest=="power" and near_train or near_train and dest=="port" and not local.shipped()
			if not early:
				if dest in ["board","log"] and not district.hall.inside(pl.position):
					place=["Зал ожидания",local.NODES.rear if pl.position.x>18.336 else local.NODES.clock]
				if dest=="bench" and not district.shop.inside(local.Plan.local(pl.position)):
					place=["Мастерская",local.NODES.workshop]
				_marker(place[1],place[0],BRASS)
				return
		if pl.position.x>10. or station_item:return
	if S.Rarities.LOTS.has(i) and not run.d.discoveries.has(i) and game.route.detailed.has(i) and game._in_saloon(i):
		var detail:Vector3=game.route.cars[i].to_global(Vector3(-.77,1.93,7.794)) if S.Power.on(run.d,i) else game.route.cars[i].breaker_pos()
		_marker(detail,"Прибор" if S.Power.on(run.d,i) else "Щиток",BRASS)
		if pl.cross.is_empty() or pl.cross.collider.get_meta("action","") not in ["breaker","workbench"]:
			var top:=128. if prefs.opts.fps or save_flash>0. else 88.
			panel(size.x-375.,top,347.,38.,Color("#161511ea"),9)
			middle(size.x-362.,top+25.,321.,run.goal(),16,PAPER,heavy)
	if _parcel_hint(pl,i):return
	var job:=S.Power.intro(run,i,game.route.ramp_blocked(i))
	if job.is_empty():return
	var x:=size.x-28.
	var label:String=job[1]
	if job[0]==0 and game.route.detailed.has(i):
		var handle:Vector3=game.route.cars[i].handle_pos()
		if not game.route.fields[i].has_ice(handle):label=prefs.label("interact")+"   Откройте дверь"
		if pl.camera.is_position_in_frustum(handle):
			var hp:Vector2=pl.camera.unproject_position(handle)
			if hp.distance_to(center)>23. and hp.y>128. and hp.y<size.y-146.:
				draw_arc(hp,14.,0.,TAU,28,INK,4.,true)
				draw_arc(hp,14.,0.,TAU,28,AMBER,2.,true)
	if job[0]==2 and game.route.detailed.has(i) and pl.doorway.point==Vector3.ZERO and not game.route.fields[i].is_rebuilding() and pl.position.x<=7.5 and absf(pl.position.z+20.*i-5.8)<4.:
		label="Проход свободен · войдите"
	elif job[0]==2 and pl.doorway.point!=Vector3.ZERO:
		label="Снимите лёд по метке"
	if job[0]==6:
		if game.logistics.port_at(pl.position)>=0 and S.weight(run.d.bag)>0.:return
		if S.weight(run.d.bag)<=.0001:label="Сколите лёд для лотка"
		else:label=prefs.label("transfer")+"   "+label
	var top:=128. if prefs.opts.fps or save_flash>0. else 88.
	var width:=minf(414.,length(label,16,heavy)+92.)
	panel(x-width,top,width,38.,Color("#141413e6"),9)
	txt(x-width+13.,top+25.,"%d / 7"%(job[0]+1),15,BRASS,heavy)
	txt(x-width+65.,top+25.,label,16,PAPER,heavy,width-77.)
	if job[0]==3 and game.route.detailed.has(i):
		var car=game.route.cars[i]
		var point:Vector3=car.breaker_pos() if car.has_method("breaker_pos") else car.to_global(Vector3(1.18,2.227,6.849))
		var cam:Camera3D=pl.camera
		if cam.is_position_behind(point) or not cam.is_position_in_frustum(point):
			var dir:=cam.to_local(point).x
			var pos:=Vector2(44. if dir<0. else size.x-44.,center.y)
			draw_circle(pos,18.,INK,true,-1.,true)
			arrow(pos,PI if dir<0. else 0.,AMBER)
		else:
			var p:=cam.unproject_position(point)
			if p.distance_to(center)>46.:draw_arc(p,21.,0.,TAU,32,AMBER,2.5,true)
	elif job[0]==4 and game.route.detailed.has(i):
		_marker(game.route.cars[i].loot_pos(),"Чемодан",AMBER)
	elif job[0]==5 and game.route.detailed.has(i):
		var secret:bool=run.d.cars[i].get("secret",false)
		_marker(game.route.cars[i].bonus_pos() if secret else game.route.cars[i].secret_pos(),"Тайник" if secret else "Рычаг",AMBER)

func draw_hud() -> void:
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
	_short_hud(pl,rider,bag,capacity)
	var hints:bool=prefs.opts.hints and run.d.objective
	if hints:_next_job(pl,i)
	if run.d.marker>=0:
		_marker(Vector3(4.,2.,-run.d.marker*20.),"№ %03d"%(run.d.marker+1),BRASS)
	if run.d.mods.has("survey") and run.d.progress.get(i,0.)>=.60 and run.d.progress.get(i,0.)<1. and game.route.detailed.has(i):
		_marker(game.route.fields[i].next_target(),"Остаток льда",LIGHT)
	if hints and pl.position.x<11. and (ratio>.86 or (bag>0. and run.d.hits<8 and ratio>.62)) and not (run.d.mods.get("swift",false) and run.d.swift.active):
		var sm=game.logistics.nearest(pl.position,[0])
		if not sm.is_empty() and pl.position.distance_to(sm.pos)>3.55: _marker(sm.pos+Vector3.UP*3.84,"Плавильня",AMBER)
	var is_ice:bool=not pl.probe.is_empty() and pl.probe.collider.has_meta("ice_id")
	if is_ice: i=pl.probe.collider.get_meta("ice_id")
	if not rider or run.d.riding>=3:
		var reach:float=14. if rider else run.range_of(run.d.tool)
		var active:bool=is_ice and pl.camera.global_position.distance_to(pl.probe.position)<reach
		var r:=4.+(1.7 if pl.hit_time>.79 else 0.)
		draw_circle(center,r+1.5,Color("#131312ee"),true,-1.,true)
		draw_circle(center,r,AMBER if active or pl.target_ramp or pl.doorway.locked else PAPER,true,-1.,true)
		if pl.miner.rest>0. and not rider:
			var progress:float=1.-clampf(pl.miner.rest/(pl.miner.duration(run.d.tool,pl.miner.alt)+run.value("tempo")),0.,1.)
			draw_arc(center,12.,-PI/2.,TAU*progress-PI/2.,28,Color("#f5ead3"),2.,true)
	if hints and not pl.package_focus and (pl.foot_of_ramp!=Vector3.ZERO or pl.doorway.point!=Vector3.ZERO): _ramp_mark(pl)
	if pl.hit_time>0.:
		var fy:float=center.y+74.+(1.-pl.hit_time)*23. if pl.package_focus else center.y-56.-(1.-pl.hit_time)*25.
		var amount:="+ "+C.mass(pl.hit_amount)
		var w:=length(amount,17,heavy)+28.
		panel(center.x-w*.5,fy,w,32.,Color("#161615e8"),12)
		middle(center.x-w*.5,fy+22.,w,amount,17,LIGHT,heavy)
	var prompt:String=game.prompt()
	if hints and prompt=="":
		if 1 not in run.d.tools and run.d.money>=C.TOOLS[1][1] and run.d.wish.get("key",-1)!=1: prompt=prefs.label("store")+"   Купить скребок"
		elif run.d.mods.get("winch",false) and is_ice and not rider and pl.probe.position.y>pl.position.y+2.9:
			prompt=prefs.label("winch")+("   Отпустить трос" if pl.hooked else "   Зацепиться за лёд")
		elif story_life>0. and run.d.hits>1 and not is_ice and S.Power.intro(run,i).is_empty(): prompt=story
	if prompt!="":
		var span:=minf(740.,length(prompt,18,heavy)+46.)
		var py:=size.y-77.
		panel(center.x-span*.5,py,span,44.,Color("#181816ec"),11,Color("#f1e8d82f"))
		middle(center.x-span*.5+9.,py+28.,span-18.,prompt,18,PAPER,heavy)
	draw_texture_rect(fade_bg,Rect2(0.,size.y-219.,minf(center.x-82.,657.),219.),false)
	_status_left(pl,i,is_ice,rider)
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
		panel(x,132.,w,39.,Color("#22221fdf"),9)
		_pict_from_drone(x,132.)
		txt(x+55.,157.,msg,15,BRASS,heavy)

func _pict_from_drone(x:float,y:float) -> void:
	if not tiles.has("courier"): tiles["courier"]=load("res://ui/tech/swift.png")
	texture_fit(tiles["courier"],Rect2(x+8.,y+5.,40.,28.))

func draw_cinema() -> void:
	var progress:float=game.film_time
	var span:=minf(1.,progress*.9)
	panel(0.,0.,size.x,78.*span,INK,0)
	panel(0.,size.y-78.*span,size.x,78.*span,INK,0)
	if progress>1.:
		middle(0.,51.,size.x,"ПОЛЯРНАЯ СТРЕЛА   /   ПЕРВЫЙ РЕЙС",19,PAPER,title)
		middle(0.,size.y-31.,size.x,"Все 500 вагонов на ходу    •    "+prefs.label("menu")+"   Пропустить",18,SUB,heavy)

