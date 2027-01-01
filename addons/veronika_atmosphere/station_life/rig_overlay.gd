## Maps the optional demonstration score to the game's real two-link arm solver.
## Called exclusively from the native pose writer, after base pose/attention refresh.
extends RefCounted
const Guard=preload("res://addons/veronika_atmosphere/station_life/host_guard.gd")
static func apply(person, motif:StringName, pose:Dictionary)->void:
	if pose.is_empty():return
	var delta_head:Vector3=pose.get("head",Vector3.ZERO)
	if not delta_head.is_finite():return
	# The native head pivot is the owner of the eyes; keep its silhouette subtle.
	person.head.rotation+=delta_head*.74
	var size:float=person.size_factor
	var torso:float=person.body.pelvis.position.y
	var l:Vector3=pose.get("arm_l",Vector3.ZERO)
	var r:Vector3=pose.get("arm_r",Vector3.ZERO)
	var weight:float
	# The solver's transient grip/error values are consumed by native jobs and
	# must remain unchanged after the presentation-only joint application.
	var native_grip:Array=person.actor.grip.duplicate()
	var native_error:float=person.actor.error
	match motif:
		&"tuck_collar":
			weight=clampf(l.x/.66,0.,1.)
			# Just clear of the seam at the side of the collar, not through the jaw.
			var collar:=Vector3(-.151*size,torso+.485*size,-.245*size)
			blend_hand(person,0,collar,weight)
		&"straighten_cuff":
			weight=clampf(l.x/.30,0.,1.)
			var cuff:=Vector3(-.119*size,torso+.186*size,-.35*size)
			blend_hand(person,0,cuff,weight)
			blend_hand(person,1,cuff+Vector3(.095,.064,.03)*size,clampf(r.x/.088,0.,1.))
	person.actor.grip.assign(native_grip)
	person.actor.error=native_error
static func blend_hand(person,i:int,goal:Vector3,weight:float)->void:
	if not is_finite(weight) or weight<=.0001:return
	var base:Vector3=person.actor.grip[i]
	var pole:=Vector3(-1. if i==0 else 1.,-.66,.32)
	person.actor.reach(i,base.lerp(goal,weight),pole)
