## Native real stations, real routes and real pose writer. Compares every simulation
## step with a same-route native-only actor. No session or save path touched.
extends SceneTree
const Stop=preload("res://station/stops/stop.gd")
const Duty=preload("res://station/stops/duty.gd")
const Dress=preload("res://addons/veronika_atmosphere/station_life/yard_dressing.gd")
const Markup=Dress.Markup
const Guard=preload("res://addons/veronika_atmosphere/station_life/host_guard.gd")
const H=preload("res://core/halts.gd")
var checks:=0;var failures:=0;var active_ticks:=0
func _initialize()->void:run.call_deferred()
func expect(v:bool,msg:String)->void:
	checks+=1
	if not v:
		if failures<20:printerr("FAILED: ",msg)
		failures+=1
func run()->void:
	for zone in Markup.PEOPLE:
		var room:=Node3D.new();root.add_child(room)
		var yard=Stop.YARDS[zone].new();yard.mount(room,Stop.Modules.key(zone))
		for id in Markup.PEOPLE[zone]:
			expect(id not in H.CONTACTS[zone] and yard.rounds.has(id),"actual background id")
			var holder:=Node3D.new();room.add_child(holder)
			var dress:=Dress.new();holder.add_child(dress);dress.install(zone);dress.context(false,true)
			var altered:=Duty.new();var native:=Duty.new();var a:={"crew":{}};var b:={"crew":{}}
			altered.install(holder,id,yard.rounds[id],a);native.install(holder,id,yard.rounds[id],b)
			dress.resident(id,altered.person)
			var observer:Vector3=altered.person.global_position+Vector3(0.,0.,-5.)
			var seen:=0;var minimum:=100.;var max_offset:=.0;var err_before:=0.
			for i in 2000:
				var t:=float(i)*.08
				dress.step(.08,observer,false)
				native.tick(.08,observer,observer+Vector3.UP*1.6,t)
				altered.tick(.08,observer,observer+Vector3.UP*1.6,t)
				var p=altered.person;var q=native.person
				expect(a==b and p.position.is_equal_approx(q.position) and p.rotation.is_equal_approx(q.rotation),"simulation path equality "+id)
				expect(p.contact.transform.is_equal_approx(q.contact.transform) and p.contact.get_child(0).shape.size.is_equal_approx(q.contact.get_child(0).shape.size),"native hit target unchanged")
				expect(p.actor.grip==q.actor.grip and is_equal_approx(p.actor.error,q.actor.error),"native grip state unchanged")
				if p.decor_active:
					seen+=1;active_ticks+=1
					expect(altered.job in ["idle","watch"] and not altered.moving and not altered.close and p.gestures.held==0 and p.gestures.used==0,"only native free pose")
					var left:Node3D=p.body.arm[0][2];var right:Node3D=p.body.arm[1][2]
					minimum=minf(minimum,left.global_position.distance_to(right.global_position))
					max_offset=maxf(max_offset,left.global_position.distance_to(q.body.arm[0][2].global_position))
					for limb in p.body.arm:
						expect(limb[2].global_transform.is_finite() and limb[2].global_position.distance_to(limb[0].global_position)<.71*p.size_factor,"finite real arm range")
					if seen>=150 and t>40.:break
			expect(seen>0,"motif actually occurs in native shift "+id)
			print("SCHEDULE actor=",id," ticks=",seen," separation=",snappedf(minimum,.001)," max_wrist_delta=",snappedf(max_offset,.001))
			holder.free()
		room.free()
	print("NATIVE_SCHEDULE checks=",checks," active_ticks=",active_ticks," failures=",failures)
	quit(1 if failures else 0)
