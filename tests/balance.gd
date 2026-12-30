extends SceneTree
# Ускоренный эксперимент с настоящим скалярным полем и кассой.
# Траектория игрока, выбор цели, прицеливание и время перемещения моделируются.
const Session=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
const Mining=preload("res://core/mining.gd")
const Ice=preload("res://ice/ice.gd")

var run=Session.new()
var miner=Mining.new(run)
var ice=Ice.new()
var id:=0
var cursor:=0
var rng=RandomNumberGenerator.new()
var time:=0.
var count:=0
var dist:=0.
var revenue:=0.
var prev_pos:=Vector3.ZERO
var station:Dictionary
var profile:=""
var outcome:Array=[]
var total_time:=0.
var travel:=0.
var manual:=0.
var waiting:=0.
var inputs:=0

func _initialize():
	call_deferred("go")

func go():
	for tag in ["direct","gear"]:
		profile=tag
		run.save_path="user://railway_balance_"+tag+".sav"
		rng.seed=int(OS.get_environment("BALANCE_SEED")) if OS.has_environment("BALANCE_SEED") else 341
		run.reset()
		total_time=0.
		station=run.d.stations[0]
		new_car(0)
		for next in range(1,10):
			transition(next)
		print("ИТОГО ",profile,"  %.1f мин, %.2f кг, %d вагонов" % [total_time/60.,run.d.mined,run.d.cleared])
	var file:=FileAccess.open("user://balance.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(outcome,"\t"))
	ice.free()
	quit()

func new_car(i:int) -> void:
	id=i
	cursor=0
	ice.free()
	ice=Ice.new()
	ice.position=Vector3(0,0,-20.*id)
	ice.setup_robot(i,C.sort_id(i),C.thickness(i),run.d.ice.get(i,{}))
	ice.set_meta("ice_id",i)
	prev_pos=Vector3(4.,1.6,5.8)+ice.position
	if i>0:
		station.pos=ice.position+Vector3(8.7,0.,0.)
		time+=11. # переход, переезд модуля, осмотр

func mine(i:int,point:Vector3,r:Vector3,cap:float,source:String,_normal:Vector3,axis:Vector3) -> float:
	var kg:float=ice.dig(point,r,cap,axis)
	if kg>0.:
		run.charge(C.sort_id(i),kg,source)
		run.progress(i,ice.progress())
	return kg

func target() -> Dictionary:
	# Лучи скользят по ближней стене, затем по соседним участкам и крыше.
	var r:=miner.head(run.d.tool,C.sort_id(id),false)
	for attempt in range(12):
		var base:=clampf(7.7-r.z*1.1,-8.6,8.6)
		var z:=fposmod((cursor*.93+rng.randf_range(-.14,.14))*maxf(.41,r.z*1.39),17.8)
		var y:=fposmod(1.81+floorf(cursor*maxf(.41,r.z*1.39)/17.8)*maxf(.42,r.y*1.26),3.7)+.19
		var point:Vector3=ice.position+Vector3(6.88,y,base-z)
		point.z=clampf(point.z,ice.position.z-9.16,ice.position.z+9.16)
		cursor+=1
		while point.x>=1.48:
			if ice.has_ice(point):
				point.x+=.057
				return {"position":point,"normal":Vector3.RIGHT,"collider":ice}
			point.x-=.113
	var pt:Vector3=ice.next_target()
	return {"position":pt,"normal":Vector3.LEFT if pt.x<0 else Vector3.RIGHT,"collider":ice}

func trip() -> void:
	count+=1
	var start:=time
	var origin:Vector3=station.pos
	var processing:float=0.
	var first:=true
	var speed:=run.value("boots")*1.32
	var hits:=0
	var last:Vector3=origin
	while Session.weight(run.d.bag)<run.value("bag")-.0005 and hits<180:
		if ice.is_clear(): break
		var hit=target()
		var aim:Vector3=hit.position
		var walk:Vector3=aim+hit.normal*1.60
		walk.y=0.
		var gap:=last.distance_to(walk)
		if last.x*walk.x<0.: gap+=7.
		var dt:=Mining.duration(run.d.tool,false)+run.value("tempo")+.13
		if run.value("hold")>0.: dt-=.06
		if first:
			var move:=maxf(0.,gap-1.9)/speed+1.24
			if not total_time and count==1: move=4.5
			time+=move
			travel+=move
		else:
			var reposition:=maxf(0.,(gap-.89*C.TOOLS[run.d.tool][3])/speed+.08-dt*.33)+.095
			time+=reposition
			travel+=reposition
		first=false
		last=walk
		var amount:=miner.strike(self,hit,-hit.normal,false)
		time+=dt
		manual+=dt
		inputs+=1
		hits+=1
		if amount<=0.: time+=.32
		if ice.is_clear(): break
	var way:=maxf(0.,last.distance_to(origin)-1.9)
	if last.x<0.: way+=7.
	var delivery:=way/speed+1.45
	time+=delivery
	travel+=delivery
	if station.bill>0.:
		run.sell(station)
	var kg:=Session.move_stock(run.d.bag,station.stock,run.room(station))
	var length:=kg/run.value("melt")
	run.melt(station,length+.001)
	if run.value("auto")<=0. and (run.d.tool<1 or station.bill+run.d.money>=C.TOOLS[run.d.tool+1][1]):
		time+=length+.82
		waiting+=length+.82
		run.sell(station)
	if ice.is_clear():
		run.d.ice[id]=ice.get_state()
		new_car(id+1)
	if time-start<.8 or kg<.0001:
		printerr("No progress ",id," ",run.d.tool," ",hits)
		quit(2)
		assert(false)

func transition(next:int) -> void:
	var price:int=C.TOOLS[next][1]
	var upgrade_plan:Array=[[],[],["bag","melt"],["hold","boots","tempo"],["width","bag","power"],["auto","tempo","melt","jump","tank"],["bag","width","yield","power","jump","tank","boots"],["tempo","melt","bag","jump","tank"],["yield","width","power","boots","cargo","speed","robot","line","drill","cargo","line","speed"],["bag","tempo","yield","power","width","tank","drill","melt","cargo","robot","line"]][next]
	if profile=="direct": upgrade_plan=[]
	time=0.
	travel=0.
	manual=0.
	waiting=0.
	count=0
	inputs=0
	var start_amount:float=run.d.money
	var initial_earn:float=run.d.earned
	var initial_kg:float=run.d.sold
	var prior:=id
	var spend:=0
	var max_runs:=0
	while run.d.money+.0001<price:
		if not upgrade_plan.is_empty() and run.d.money>=run.upgrade_cost(upgrade_plan.front()):
			var item=upgrade_plan.pop_front()
			var cost:=run.upgrade_cost(item)
			if cost>0 and run.improve(item):
				spend+=cost
				time+=3.5
				continue
		trip()
		max_runs+=1
		assert(max_runs<15000)
	var income:float=run.d.earned-initial_earn
	time+=3.
	total_time+=time
	var end_kg:float=run.d.sold-initial_kg
	print("%s %d ₽%d +%d %.1f/мин %.2f мин · %d рейсов, %d ударов, %.1f кг, вагоны %d–%d" % [profile,next,price,spend,income*60./time,time/60.,count,inputs,end_kg,prior+1,id+1])
	outcome.append({"path":profile,"id":next,"price":price,"extra":spend,"earned":income,"carry":start_amount,"kg":end_kg,"minutes":time/60.,"per_min":income*60./time,"trips":count,"hits":inputs,"travel":travel,"manual":manual,"melt":waiting,"index":id})
	assert(run.equip(next))
	run.d.elapsed=total_time
	run.d.ice[id]=ice.get_state()
	run.d.player=station.pos+Vector3(0,0,2.1)
	assert(run.write_save())
	assert(run.load_save())
	station=run.d.stations[0]

