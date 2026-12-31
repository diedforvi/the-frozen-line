extends RefCounted
## Одно решение для подсказки, указателя и клавиши передачи. Перед нажатием
## пересчитываем выбор — между кадрами контейнер мог уехать или заполниться.
const Line=preload("res://core/service_line.gd")
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")

static func resolve(game)->Dictionary:
	var logic=game.logistics
	var d:Dictionary=game.run.d
	var pl=game.player
	var p:Vector3=pl.position
	var hub:int=logic.port_at(p)
	if hub>=0:
		var store:Dictionary=logic.port_station(hub)
		if not store.is_empty():return {"type":"door","dst":store,"hub":hub}
	var side:int=logic.side_at(p)
	if side>=0:
		var store:Dictionary=logic.port_station(Line.source(d,side))
		if not store.is_empty():return {"type":"side","dst":store,"via":side}
	var dest:Dictionary=logic.nearest(p,[0,1],5. if d.riding<0 else 8.5)
	if d.riding>=0:
		if not dest.is_empty():return {"type":"station","dst":dest}
		return {"type":"body","dst":game.run.vehicle(d.riding)}
	var target=pl.cross.get("collider")
	if is_instance_valid(target) and target.get_meta("action","")=="vehicle":
		return {"type":"body","dst":game.run.vehicle(target.get_meta("device_id"))}
	if not dest.is_empty():return {"type":"station","dst":dest}
	var v:Dictionary=logic.cargo(p,5.5)
	if not v.is_empty():return {"type":"body","dst":v}
	if game.can_call_furnace():return {"type":"haul"}
	if d.mods.get("swift",false) and d.swift.active:return {"type":"swift"}
	return {"type":"far","hub":hub}

static func perform(game)->void:
	var offer:=resolve(game)
	var p:Vector3=game.player.position
	var logic=game.logistics
	match offer.type:
		"door":logic.post(p)
		"side":logic.side_send(p)
		"station":logic.unload(offer.dst)
		"body":
			if not offer.dst.is_empty():logic.unload(offer.dst,false,false)
		"haul":logic.relocate(0,p)
		"swift":logic.send_capsule(p)
		_:
			if offer.hub>=0:game.run.notify("У лотка № %03d нет работающего приёмника"%(offer.hub+1),"warn")
			else:game.run.notify("Подойдите к машине, контейнеру или плавильне")

static func can_accept(game,offer:Dictionary)->bool:
	return offer.has("dst") and not offer.dst.is_empty() and game.run.intake_space(offer.dst)>.0001

static func action(game,offer:Dictionary,weight:float)->String:
	var key:String=game.prefs.label("transfer")+"   "
	if offer.type=="haul":return key+"Подтянуть пустую плавильню"
	if not offer.has("dst") or offer.dst.is_empty():return ""
	var s:Dictionary=offer.dst
	var has_money:bool=offer.type!="body" and s.kind==0 and s.bill>.001
	if weight<.0001:
		if not has_money:return ""
		if S.weight(s.stock)>.001 and s.water<game.run.value("tank")-.001:return key+"Продать готовую часть воды"
		return key+"Продать воду   ·   "+C.money(s.bill)
	if not can_accept(game,offer):
		if has_money:return key+"Продать воду   ·   Приёмник полон"
		return "В приёмнике нет места"
	var text:="Сдать лёд"
	if offer.type=="body":text="Положить в кузов"
	elif offer.type=="door":text+="   ·   Лоток № %03d"%(offer.hub+1)
	elif offer.type=="side":text+="   ·   "+Line.name_for(offer.via)
	elif s.kind==1:text="Положить в контейнер"
	else:text+="   ·   Плавильня"
	return key+text

# Куда идти, если отправить лёд с текущего места нельзя. Ближайшая
# рабочая дверь часто вдвое ближе плавильни. Учитываем проход, питание,
# дистанцию от лотка до реального получателя и запас места.
static func waypoint(game)->Dictionary:
	var p:Vector3=game.player.position
	var logic=game.logistics
	var d:Dictionary=game.run.d
	var best:={}
	var dist:=INF
	var s:Dictionary=logic.nearest(p,[0,1],INF,true)
	if not s.is_empty():
		best={"name":"Плавильня" if s.kind==0 else "Контейнер","pos":s.pos+Vector3.UP*3.84}
		dist=p.distance_to(s.pos)
	var k:=C.index_at(p.z)
	for i in range(maxi(0,k-3),mini(C.COUNT,k+4)):
		if i in [1,2,3] and Line.usable(d,i):
			var post:=Line.where(i)
			post.y=1.38
			if logic.side_at(post)==i and p.distance_to(post)<dist:
				var active:Dictionary=logic.port_station(Line.source(d,i))
				if not active.is_empty() and game.run.room(active)>.001:
					dist=p.distance_to(post)
					best={"name":Line.name_for(i),"pos":post+Vector3.UP*.81}
		var pos:=S.Power.at_door(i)
		var length:=p.distance_to(pos)
		if length>=dist or not game.route.detailed.has(i) or game.route.ramp_blocked(i):continue
		var via:=S.Power.port(d,pos)
		if via<0:continue
		var dst:Dictionary=logic.port_station(via)
		if dst.is_empty() or game.run.room(dst)<=.001:continue
		dist=length
		best={"name":"Лоток у № %03d"%(i+1),"pos":pos+Vector3.UP*1.73}
	return best
