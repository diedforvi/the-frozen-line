extends SceneTree
const Session=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
const Miner=preload("res://core/mining.gd")
const Fleet=preload("res://core/logistics.gd")
const Route=preload("res://world/route.gd")
var run:=Session.new()
var world:=Route.new()
var logistics=Fleet.new(run,world)
var miner=Miner.new(run)
var hits:=0
var modes:Array=[]
var failures:int=0
var point:=Vector3(0,0,9)
func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func _init() -> void:
	world.run=run
	miner.contact.connect(func(mode): hits+=1; modes.append(mode))
	miner.press()
	for t in range(120): miner.tick(1./60.,true,false)
	check(hits==1,"one click")
	miner.press()
	for j in 3: miner.press(true)
	for t in range(120): miner.tick(1./60.,false,false)
	check(hits==3 and modes==[false,false,true],"buffer")
	run.d.money=1000000.
	run.equip(1)
	run.improve("hold")
	for t in range(240): miner.tick(1./60.,true,false)
	check(hits==9,"continuous")
	miner.cancel()
	run.d.levels.tempo=4
	miner.press()
	check(is_equal_approx(miner.rest,C.TOOLS[1][2]),"zero extra delay")
	miner.cancel()
	run.d.bag[0]=34.
	miner.press()
	check(miner.rest==0.,"bag blocks strike")
	miner.cancel()
	run.d.bag[0]=0.
	check(logistics.build(1,Vector3(8,0,-13)),"store")
	check(logistics.build(1,Vector3(7,0,-2)),"second store")
	check(logistics.link(1,2),"belt")
	check(not logistics.link(2,1),"no cycles")
	check(logistics.link(2,0),"second belt")
	var a=run.station(1)
	var b=run.station(2)
	var s=run.station(0)
	s.stock[0]=run.value("tank")
	s.water=run.value("tank")
	s.bill=s.water
	a.stock[1]=260.
	for k in range(300): logistics.tick(.10,point)
	check(s.stock[1]==0. and b.stock[1]>0.,"backpressure")
	run.improve("auto")
	for k in range(1000): logistics.tick(.10,point)
	check(is_equal_approx(run.d.sold,600.) and is_equal_approx(run.d.processed[1],260.),"conveyor conservation")
	check(logistics.build(3,Vector3(6,0,-6)),"miner")
	var drilling=run.station(5)
	logistics.set_zone(drilling,0,1)
	var mass:float=world.field_for_worker(0).total_kg()
	var sold:float=run.d.sold
	for k in range(32000):
		logistics.tick(.10,point)
		if drilling.trips==1: check(run.d.auto_kg<=mass*.141,"partial trip")
		if run.d.cleared==1 and run.d.sold>=sold+run.d.auto_kg-.01: break
	check(drilling.trips>=7 and not drilling.active,"several trips")
	check(run.d.cleared==1 and run.d.auto_kg>mass*.98 and absf(run.d.sold-sold-run.d.auto_kg)<.01,"automated from field to sale")
	print("trips=",drilling.trips," output=",run.d.auto_kg," initial=",mass)
	check(logistics.build(4,Vector3(7,0,-24)),"courier")
	var courier=run.station(6)
	run.station(3).active=false
	a.stock[0]=180.
	sold=run.d.sold
	for k in range(200): logistics.tick(.10,point)
	check(courier.trips>0 and run.d.sold>=sold+179.99,"courier delivery")
	for item in world.remote.values(): item.free()
	world.land.free()
	world.air.sun.free()
	world.air.mountains.free()
	world.air.particles.free()
	world.air.free()
	world.train.free()
	world.winch.free()
	world.free()
	print("PIPELINE failures=",failures)
	quit(failures)

