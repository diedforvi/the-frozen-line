extends RefCounted
const C=preload("res://core/catalog.gd")
const Jobs=preload("res://core/work_orders.gd")
const Research=preload("res://core/projects.gd")
const Tech=preload("res://core/rail_tech.gd")

static func ready(r,w:Dictionary) -> bool:
	if w.is_empty():return false
	if w.page=="orders":return Jobs.eligible(r,w.key)==""
	if w.get("crystal",false):return r.d.crystals>=w.cost
	if w.page=="upgrades" and not r.requirements_met(w.key):return false
	if 1 not in r.d.tools and not (w.page=="tools" and w.key==1):return false
	return r.d.money+.0001>=w.cost

static func finished(r,w:Dictionary) -> bool:
	match w.page:
		"orders":return r.d.orders.get(w.key,{}).get("owned",false)
		"upgrades":return r.tier(w.key)>=w.level
		"tools":return w.key in r.d.tools
		"vehicles":return not r.vehicle(w.key).is_empty()
		"factory":
			for s in r.d.stations:
				if s.id>=w.level and s.kind==w.key:return true
	return false

static func toggle(r,page:String,key:Variant) -> void:
	var w:Dictionary=r.d.wish
	if not w.is_empty() and w.page==page and w.key==key:
		w.clear()
		r.notify("Цель снята")
		return
	var level:int=r.d.next_id
	var cost:=0
	var label:=""
	if page=="orders":
		if key<0 or key>=Jobs.TASKS.size() or not r.d.orders.get(key,{}).get("finished",false):return
		label=Jobs.TASKS[key].option
		cost=Jobs.TASKS[key].price
	elif page=="upgrades":
		level=r.tier(key)+1
		cost=r.quote(key)
		if cost<0:return
		if key in Research.DB: label=Research.DB[key][1]
		elif key in Tech.RARE: label=Tech.RARE[key][0]
		elif key in Tech.EXTRAS: label=Tech.EXTRAS[key][0]
		else:label=C.UPGRADES[key][0]
	else:
		var row:Array={"tools":C.TOOLS,"factory":C.BUILD,"vehicles":C.VEHICLES}[page][key]
		label=row[0]
		cost=row[1]
	w={"page":page,"key":key,"name":label,"level":level,"cost":cost,"crystal":page=="upgrades" and key in Tech.EXTRAS,"announced":false}
	r.d.wish=w
	r.notify("Цель  ·  "+label,"good")

static func check(r) -> void:
	var w:Dictionary=r.d.wish
	if w.is_empty():return
	if finished(r,w):
		w.clear()
		return
	if ready(r,w):
		if not w.announced:
			# Закреплённая плашка уже сменила цвет и сообщает о покупке.
			# Звонок не повторяется каждый такт и при повторной загрузке.
			r.sound.emit("switch")
			w.announced=true
	elif w.announced:w.announced=false

static func amount(r) -> String:
	var w:Dictionary=r.d.wish
	if w.is_empty():return ""
	if w.crystal:return "%d / %d крист."%[mini(r.d.crystals,w.cost),w.cost]
	if w.cost<=r.d.money:return "Можно купить" if ready(r,w) else "Нужны детали"
	return "ещё "+C.money(ceilf(w.cost-r.d.money))

