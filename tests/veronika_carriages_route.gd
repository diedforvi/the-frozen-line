extends SceneTree
# End-to-end streaming checks against an installed route, not a showcase project.
func _init()->void:call_deferred("_run")
var failures:Array[String]=[]
var checks:=0
func ck(value:bool,label:String)->void:
	checks+=1
	if not value:failures.append(label);printerr("FAIL: ",label)
func _actions(car:Node3D)->Array:
	var out:Array=[]
	for n:Node in car.find_children("*","CollisionObject3D",true,false):
		var body:=n as CollisionObject3D
		var shapes:Array=[]
		for group in body.get_shape_owners():
			for j in body.shape_owner_get_shape_count(group):
				var s:=body.shape_owner_get_shape(group,j)
				shapes.append([body.shape_owner_get_transform(group),s.get_class(),s.get_debug_mesh().get_aabb()])
		out.append([body.transform,str(body.get_meta("action","")),body.collision_layer,body.collision_mask,shapes])
	return out
func _run()->void:
	var session=load("res://core/session.gd").new();session.reset()
	var route=load("res://world/route.gd").new();root.add_child(route);route.setup(session)
	var args:=OS.get_cmdline_user_args()
	var blocked:=args.has("--no-veronika-carriages") or args.has("--no-veronika-atmosphere")
	var target_override:=OS.get_environment("VCAR_TARGET")
	var i:=18 if target_override.is_empty() else int(target_override)
	var pos:=Vector3(3.,1.,-20.*i)
	route.settings(1,true);route.sync(pos,0.,true)
	var car:Node3D=route.cars[i]
	if blocked:
		ck(route.finish==null,"disabled flag skips whole controller")
		ck(car.get_node_or_null("VAtmosBody")==null,"disabled flag skips all fittings")
	else:
		var dressing=route.finish
		if dressing==null:printerr("FAIL missing merged controller");quit(1);return
		ck(car.get_node_or_null("VAtmosBody")!=null,"real route sync attached a set")
		var stats:Dictionary=dressing.get_statistics()
		ck(stats.visible_indices>0 and stats.visible_indices<=7 and stats.batches<=21 and stats.instances<=124,"visible rendering budget")
		var before_actions:=_actions(car)
		var before_state:=var_to_bytes(session.d)
		seed(159703);var want:=randi()
		seed(159703)
		dressing.set_enabled(false)
		ck(car.get_node_or_null("VAtmosBody")==null,"off immediately")
		dressing.set_enabled(true)
		ck(randi()==want,"global RNG unaffected")
		ck(before_actions==_actions(car),"unchanged gameplay bodies and actions")
		ck(before_state==var_to_bytes(session.d),"unchanged serialized session")
		var old:=car
		route._car(i,false)
		ck(old.get_node_or_null("VAtmosBody")==null and old.is_queued_for_deletion(),"replacement detaches immediately")
		ck(route.cars[i].get_node_or_null("VAtmosBody")==null,"far replacement has no mounting")
		route._car(i,true);car=route.cars[i]
		ck(car.get_node_or_null("VAtmosBody")!=null,"promotion mounts once")
		ck(car.find_children("VAtmosBody","Node3D",false,false).size()==1,"no duplicate")
		route.settings(0,true)
		ck(car.get_node_or_null("VAtmosBody")==null,"low hides immediately")
		route.settings(2,true)
		ck(car.get_node_or_null("VAtmosBody")!=null,"restore cost tier")
		route.sync(pos+Vector3.BACK*(450.0 if i>=24 else -450.),0.,true)
		ck(not route.cars.has(i),"unloaded after fast travel")
		ck(not dressing._bindings.has(i),"no stale registration after exit")
		await process_frame
		route.sync(pos,0.,true)
		ck(route.cars[i].get_node_or_null("VAtmosBody")!=null,"backtracking restores mount")
	route.free()
	await process_frame
	print("WAGON_MERGED_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures.is_empty() else 1)
