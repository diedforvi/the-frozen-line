extends Node3D
## Первый рейс. Все видимые игровые вагоны движутся общим корнем.
## После остановки возвращается тот же состав с прежними положениями дверей.
const C=preload("res://core/catalog.gd")
const Spindrift=preload("res://world/journey/spindrift.gd")
const Car=preload("res://train/car.gd")
const Desk=preload("res://world/desk.gd")
const FRONT=Vector3(0.,0.,-9980.)
const DEPART=1.6
const DURATION=12.5
var powder:=Spindrift.new()
var observer:Camera3D
var route
var motion:=true
var distant:Array=[]
var old_fov:=.0
var old_far:=.0

func begin(world,view:Camera3D,options:Dictionary):
	route=world
	observer=view
	old_fov=view.fov
	old_far=view.far
	motion=options.motion
	observer.current=true
	observer.fov=56.
	observer.far=448.
	position=FRONT
	add_child(powder)
	powder.prepare(powder)
	powder.configure(options.quality,options.snow)
	for car in route.cars.values():car.on_departure(.0)
	# За детальными вагонами ещё участок на горизонте. Он повторяет
	# реальные номера и освещение, без новых тел, находок или скриптов служб.
	for idx in range(499-route.radius-1,478,-1):
		var car:=Car.new()
		add_child(car)
		car.position.z=(499-idx)*C.STEP
		car.setup(idx,C.car(idx),route.run.car_data(idx),false)
		if route.run.d.permits.get("lights",false):Desk.garland(car,true)
		distant.append(car)
	frame(.0,.0)

func frame(seconds:float,dt:float)->float:
	var travel:=maxf(.0,seconds-DEPART)
	var metres:=.36*travel*travel
	var rate:=smoothstep(.0,9.,travel)
	route.train.position.z=-metres
	for car in route.cars.values():
		if seconds<=DEPART+.1:car.on_departure(seconds)
		car.set_travel(metres,rate)
	for car in distant:car.set_travel(metres,rate)
	if route.land.outbound:route.land.outbound.shift(smoothstep(.35,1.43,seconds))
	powder.departure(seconds,metres,route.air.daylight)
	var eye:=Vector3(8.27,2.4,-10012.)
	var focus:=Vector3(0.,2.14,-10003.)
	if motion:
		var pull:=smoothstep(.0,DURATION,seconds)
		eye=Vector3(6.32+pull*2.7,1.735+2.25*pull,-10000.85-13.6*pull)
		focus=Vector3(0.,2.08,-9985.18-minf(26.,metres*.61))
	observer.look_at_from_position(eye,focus)
	route.air.follow(eye,dt,route.run.d.clock,route.run.d.weather,false)
	return rate

func stop():
	route.train.position=Vector3.ZERO
	for id in route.cars:route.cars[id].after_arrival(route.fields[id])
	if route.land.outbound:route.land.outbound.shift(.0)
	observer.fov=old_fov
	observer.far=old_far
	hide()
	queue_free()
