## Controller exists only under a loaded yard. No autoload, game state, interaction, or physics.
extends "res://addons/veronika_atmosphere/station_life/station_life.gd"
const Markup=preload("res://addons/veronika_atmosphere/station_life/yard_markup.gd")
var eye:=Node3D.new()
var zone:=-1
var supplied:=false
var muted:=true
var motion_allowed:=true
var admitted:={}
static func allowed()->bool:
	var flags:=OS.get_cmdline_user_args()
	return not flags.has("--no-veronika-atmosphere") and not flags.has("--no-veronika-stations")
func install(n:int)->void:
	zone=n
	name="Тихая жизнь двора"
	set_host_driven(true)
	eye.name="Наблюдатель"
	add_child(eye)
	configure(StringName("yard_%d"%n),17011,null)
	set_quiet(true)
	for entry in Markup.FLOOR.get(n,[]):
		var marker:=Node3D.new()
		marker.position=entry[2]
		marker.rotation.y=entry[3]
		marker.name=String(entry[0])
		add_child(marker)
		register_prop(entry[0],marker,entry[1])
	set_enabled(true)
func resident(id:String,person)->void:
	var motif:StringName=Markup.PEOPLE.get(zone,{}).get(id,&"")
	if motif==&"" or not register_resident(StringName(id),person,motif):return
	admitted[id]=weakref(person)
	person.decor_motif=motif
	person.decor_sample=sample_pose.bind(StringName(id))
func context(quiet:bool,motion:bool)->void:
	if muted==quiet and motion_allowed==motion:return
	muted=quiet
	motion_allowed=motion
	set_quiet(quiet)
	set_reduced_motion(not motion)
	if quiet or not motion:release_actors()
func release_actors()->void:
	for k in admitted:
		var person=admitted[k].get_ref()
		if is_instance_valid(person):person.clear_decor_pose()
func _notification(what:int)->void:
	if what==NOTIFICATION_PAUSED and is_inside_tree() and _enabled:
		_refresh()
		release_actors()
	elif what==NOTIFICATION_UNPAUSED and is_inside_tree() and _enabled:
		_refresh()
func step(dt:float,pos:Vector3,force:bool)->void:
	if not pos.is_finite():
		if supplied:set_observer(null);supplied=false
		return
	eye.global_position=pos
	if not supplied or force:
		set_observer(eye)
		supplied=true
	if not force:advance(dt)
