## Optional policy guard matched against station/stops/person.gd and wardrobe_pose.gd.
## It reads only explicit arguments and never takes a reference to a host skeleton.
extends RefCounted

static func may_overlay(job: StringName, speed: float, facing_player: bool, seated: bool,
		native_looking: Vector3, used_props: int, occupied_hands: int) -> bool:
	# A native 'watch' may still hold a camera, luggage or an instrument:
	# job alone is insufficient. A non-finite target with no held objects is the
	# host's idle result. Unknown job, NaN or any non-zero motion: decline.
	return job in [&"watch", &"idle"] and is_finite(speed) and absf(speed) < 0.001 and not facing_player and not seated and native_looking == Vector3.INF and used_props == 0 and occupied_hands == 0

## Call only INSIDE the game's sole native pose writer after it has set a fresh
## base pose for this frame; each joint is a visual pivot, never a body or hit shape.
## Pass by value. Applying these results repeatedly to previous outputs is incorrect.
static func compose_fresh_pose(native_base: Dictionary, offset: Dictionary, permitted: bool) -> Dictionary:
	var result := native_base.duplicate()
	if not permitted:
		return result
	for key in [&"head", &"arm_l", &"arm_r", &"forearm_l", &"forearm_r"]:
		if native_base.has(key) and offset.has(key) and native_base[key] is Vector3 and offset[key] is Vector3:
			var movement: Vector3 = offset[key]
			if movement.is_finite():
				result[key] = Vector3(native_base[key]) + movement
	return result
