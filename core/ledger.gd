extends RefCounted
## Последние операции по кошельку, в хронологическом порядке.
## Остаток не высчитывается из округлённых надписей. Сохраняются исходные
## суммы и оба края выписки, поэтому свёртка автопродаж не меняет счёт.
const C=preload("res://core/catalog.gd")
const CAPACITY=96
const PERIOD=20.

static func note(d:Dictionary,amount:float,label:String,why:String,car:int=-1,litres:float=0.)->Dictionary:
	var list:Array=d.ledger
	var now:float=d.elapsed
	if car<0:car=C.index_at(d.player.z)
	var grouped:=why in ["auto","tank"]
	if grouped and not list.is_empty():
		var recent:Dictionary=list.back()
		# Склеиваем только соседние выплаты с одной причиной. Покупка
		# или отдельная премия всегда разрывает последовательность.
		if recent.kind==why and now-recent.time<=PERIOD and now-recent.stop<2.1:
			recent.amount+=amount
			recent.balance=d.money
			recent.litres+=litres
			if recent.car!=car:recent.car=-1
			recent.stop=now
			return recent
	var seq:int=1 if list.is_empty() else list.back().id+1
	var entry:={"id":seq,"time":now,"stop":now,"car":car,"label":label,"kind":why,
		"amount":amount,"balance":d.money,"litres":litres}
	if list.size()>=CAPACITY:list.pop_front()
	list.append(entry)
	return entry

static func valid(rows:Variant)->bool:
	if not rows is Array or rows.size()>CAPACITY:return false
	for row in rows:
		if not row is Dictionary or not row.has_all(["id","time","stop","car","label","kind","amount","balance","litres"]):return false
		if not row.id is int or not row.car is int or not row.label is String or not row.kind is String:return false
		for k in ["time","stop","amount","balance","litres"]:
			if typeof(row[k]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(row[k]):return false
	return true

static func clock(seconds:float)->String:
	var t:=floori(seconds)
	return "%02d:%02d:%02d"%[floori(t/3600.),floori(t/60.)%60,t%60]

static func rub(value:float,sign_text:bool=true)->String:
	var prefix:="−" if value<0 else ("+" if sign_text else "")
	var pennies:=roundi(absf(value)*100.)
	var n:=C.number(floori(pennies/100.))
	if pennies==0 and absf(value)>.0000001:return prefix+"< 0,01 ₽"
	return prefix+n+(",%02d"%(pennies%100) if pennies%100!=0 else "")+" ₽"

static func source(entry:Dictionary)->String:
	return ("Сеть" if entry.car<0 else "№ %03d"%(entry.car+1))

