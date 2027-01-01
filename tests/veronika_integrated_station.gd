## Cloud-only regression across all shipped yards. Separate HOME; no user saves.
extends SceneTree
const Markup=preload("res://addons/veronika_atmosphere/station_life/yard_markup.gd")
const Guard=preload("res://addons/veronika_atmosphere/station_life/host_guard.gd")
const H=preload("res://core/halts.gd")
var checks:=0
var errors:=0
var game
func expect(ok:bool,msg:String)->void:
	checks+=1
	if not ok:errors+=1;printerr("FAILED: ",msg)
func _initialize()->void:
	if not OS.get_environment("YARD_QA_PROFILE")=="1" or AudioServer.get_driver_name()!="Dummy":quit(3);return
	run.call_deferred()
func snap(person)->Array:
	var a:Array=[person.head.transform,person.contact.transform]
	for limb in person.body.arm:
		for i in 3:a.append(limb[i].transform)
	return a
func near(a:Array,b:Array)->bool:
	if a.size()!=b.size():return false
	for i in a.size():
		if not a[i].is_equal_approx(b[i]):return false
	return true
func run()->void:
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.run.save_path="user://private-station-qa.sav"
	game.prefs.defaults();game.prefs.opts.autosave=false;game.prefs.opts.motion=true;game.prefs.opts.quality=0
	expect(game.begin(false),"new isolated game")
	game.run.d.best=499
	var visited:=0;var fobs:=0;var gestures:=0;var quiets:=0;var neutral:=0
	var items_seen:={};var gestures_seen:={}
	var prev:WeakRef
	var off:=OS.get_cmdline_user_args().has("--no-veronika-atmosphere") or OS.get_cmdline_user_args().has("--no-veronika-stations")
	for zone in H.SPOTS.size():
		game.travel(H.SPOTS[zone],-1,true)
		for j in 3:await process_frame
		var stop=game.route.land.halt
		expect(is_instance_valid(stop) and stop.zone==zone,"loaded yard %d"%zone)
		if prev:expect(not is_instance_valid(prev.get_ref()),"old dressing destroyed");prev=null
		if not is_instance_valid(stop):continue
		visited+=1
		var dress=stop.yard_decor
		if off:
			expect(dress==null,"CLI flag prevents all nodes")
			continue
		if not Markup.FLOOR.has(zone) and not Markup.PEOPLE.has(zone):
			expect(dress==null,"unmapped zone unchanged")
			continue
		expect(is_instance_valid(dress),"registered yard")
		if not is_instance_valid(dress):continue
		prev=weakref(dress)
		var state_before:Dictionary=stop.state.duplicate(true)
		var id_before:Array=stop.yard.props.keys().duplicate()
		var ref:Dictionary={}
		for k in id_before:ref[k]=stop.yard.props[k].get_instance_id()
		expect(not dress.is_processing(),"host-owned yard tick")
		for entry in Markup.FLOOR.get(zone,[]):
			var at:Vector3=stop.to_global(entry[2]);var mark=dress.get_node_or_null(NodePath(str(entry[0])))
			expect(is_instance_valid(mark) and mark.global_position.is_equal_approx(at),"position in yard space")
			dress.step(.1,at+Vector3.UP,false)
			expect(dress.stats().visible_props>0,"foreground visual exists")
			if mark:
				expect(mark.find_children("*","CollisionObject3D",true,false).is_empty() and mark.find_children("*","CollisionShape3D",true,false).is_empty(),"visual adds no collision")
				expect(mark.find_children("*","MeshInstance3D",true,false).size()>=2,"visual has geometry")
			dress.step(.1,at+Vector3(500.,0.,0.),false)
			expect(dress.stats().visible_props==0,"distance culls scenery")
			items_seen[entry[1]]=true;fobs+=1
		# Registered resident and host-written base are both real, not stand-ins.
		for key in Markup.PEOPLE.get(zone,{}):
			var person=stop.residents[key].person;person.show()
			var motif:StringName=Markup.PEOPLE[zone][key]
			var found:=false
			for dot in 130:
				dress.step(.20,person.global_position,false)
				var pose:Dictionary=dress.sample_pose(StringName(key))
				if Vector3(pose.head).length()>.05:found=true;break
			expect(found,"real resident activated")
			if not found:continue
			var sample:Callable=person.decor_sample
			var eye:Vector3=person.to_global(Vector3(0.,1.4,-5.))
			var job:="watch";var t:=7.4
			person.decor_sample=Callable();person.pose(t,job,0.,0.,eye,false)
			var native:=snap(person)
			person.decor_sample=sample;person.pose(t,job,0.,0.,eye,false)
			var applied:=snap(person)
			expect(not near(native,applied) and person.decor_active,"overlay on real free pose")
			expect(native[1].is_equal_approx(applied[1]),"physics untouched")
			person.pose(t,job,0.,0.,eye,false)
			expect(near(applied,snap(person)),"same tick has no angle drift")
			dress.context(true,true)
			expect(near(native,snap(person)),"immediate exact base restoration")
			dress.context(false,true)
			for scenario in [["walk",1.,false],["watch",0.,true],["sit",0.,false],["talk",0.,false],["work",0.,false]]:
				person.decor_sample=Callable();person.pose(t,scenario[0],0.,scenario[1],eye,scenario[2]);var vanilla:=snap(person)
				person.decor_sample=sample;person.pose(t,scenario[0],0.,scenario[1],eye,scenario[2]);expect(near(vanilla,snap(person)),"native job wins %s"%scenario[0]);neutral+=1
			for j in 2:
				var hand:Node3D=person.body.arm[j][2];var shoulder:Node3D=person.body.arm[j][0]
				expect(hand.global_transform.is_finite() and hand.global_position.distance_to(shoulder.global_position)<.71*person.size_factor,"real arm bound")
			gestures+=1;gestures_seen[motif]=true
		var clock:float=dress.stats().elapsed
		game.open_menu("pause");expect(dress.stats().quiet,"pause sets quiet before next tick")
		dress.step(.2,stop.global_position,false);expect(dress.stats().elapsed==clock,"pause freezes clock")
		game.close_menu();game._process(0.)
		game.prefs.opts.motion=false;game._process(0.);expect(dress.stats().reduced_motion,"motion preference suppresses")
		game.prefs.opts.motion=true;game._process(0.)
		expect(not dress.stats().quiet and not dress.stats().reduced_motion,"resume")
		quiets+=1
		# No test-side step on Stop or route with nonzero delta since before the snapshot.
		expect(stop.state==state_before,"simulation state unchanged by presentation")
		expect(id_before==stop.yard.props.keys(),"interactive keys unchanged")
		for k in id_before:expect(stop.yard.props[k].get_instance_id()==ref[k],"interactive object identity")
	if not off:
		expect(items_seen.size()==3,"all three compositions exercised")
		expect(gestures_seen.size()==3,"all three motions exercised")
	print("STATION_INTEGRATION visited=%s props=%s actors=%s motions=%s native_priority=%s menus=%s checks=%s errors=%s off=%s"%[visited,fobs,gestures,gestures_seen.size(),neutral,quiets,checks,errors,off])
	game.queue_free();await process_frame;await process_frame;quit(1 if errors else 0)
