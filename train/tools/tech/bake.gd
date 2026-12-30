extends SceneTree

const Manual = preload("res://train/tools/tech/manual.gd")
const Plant = preload("res://train/tools/tech/plant.gd")
const Special = preload("res://train/tools/tech/special.gd")
const Projects = preload("res://train/tools/tech/projects.gd")
const Swift = preload("res://train/tools/tech/swift.gd")
const Hook = preload("res://train/tools/tech/hook.gd")
const Thermal = preload("res://train/tools/tech/thermal.gd")
const Relay = preload("res://train/tools/tech/relay.gd")
const Pilot = preload("res://train/tools/tech/pilot.gd")
const Line = preload("res://train/tools/tech/line.gd")
const Field = preload("res://train/tools/tech/field.gd")
const Render = preload("res://train/tools/tech/render.gd")
const PATH := "res://ui/tech/"
const TEST := "/tmp/fg_tech/"
const GROUPS := [
	[Manual,["bag","tempo","hold","width","power","boots","jump"]],
	[Plant,["melt","tank","yield","auto","cargo","speed","line","robot","drill","transfer"]],
	[Special,["steel","filter","sonar","cutter","survey","post","winch","geyser","relay"]],
	[Projects,["pilot","dispatch"]],
	[Swift,["swift_speed","swift_range","swift_extra","swift_lift","swift_grab","swift_early","swift_sort","swift_dock"]],
	[Hook,["hook_reach","hook_speed","hook_brake","hook_magnet","hook_suspend","hook_hammer","hook_step","hook_sling"]],
	[Thermal,["heat_drive","heat_reserve","heat_idle","heat_nozzle","heat_pipes","heat_grid","heat_salt","heat_boost"]],
	[Relay,["relay_link","relay_seek","relay_return","relay_pack","relay_team","relay_shuttle","relay_roof","relay_skip"]],
	[Pilot,["pilot_brake","pilot_cruise","pilot_track","pilot_scan","pilot_roof","pilot_blade","pilot_lamp","pilot_snow"]],
	[Line,["line_span","line_buffer","line_pulse","line_hub","line_furnace","line_pump","line_remote","line_vault"]],
	[Field,["field_bag","field_aim","field_step","field_lamp","field_sharp","field_gloves","field_magnet","field_frost","field_prism"]]
]
func _initialize():
	var args := OS.get_cmdline_user_args()
	var preview := args.has("--preview")
	var location := TEST if preview else PATH
	if preview:
		args.remove_at(args.find("--preview"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(location))
	var count := 0
	for entry in GROUPS:
		for key: String in entry[1]:
			if not args.is_empty() and not args.has(key):
				continue
			var start := Time.get_ticks_usec()
			var shape = entry[0].new()
			shape.call("water_filter" if key == "yield" else key)
			var result := Render.new().draw(shape,preview)
			var error := result.save_png(location+key+".png")
			if error != OK or result.is_empty():
				printerr("Не удалось собрать миниатюру ", key)
				quit(2)
				return
			count += 1
			print(key, "  ", result.get_size(), " • %d мс" % ((Time.get_ticks_usec()-start)*0.001))
	print("Собрано миниатюр ",count)
	quit()
