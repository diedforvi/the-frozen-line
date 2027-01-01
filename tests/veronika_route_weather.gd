extends SceneTree
# Логический тест фактического игрового Atmosphere, не графическая приёмка.
const Air=preload("res://world/atmosphere.gd")
const Profile=preload("res://addons/veronika_atmosphere/weather/host_profile.gd")
var checks:=0
var failed:=0
func _init()->void:call_deferred("_run")
func ck(ok:bool, description:String)->void:
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL "+description)
func values(a)->Array:
	return [a.particles.amount_ratio,a.snow_settings.gravity,a.sun.light_energy,a.env.fog_sky_affect]
func close(a:Array,b:Array)->bool:
	return is_equal_approx(a[0],b[0]) and a[1].is_equal_approx(b[1]) and is_equal_approx(a[2],b[2]) and is_equal_approx(a[3],b[3])
func particle_count(n:Node)->int:
	var count:=0
	for c in n.get_children():
		if c is GPUParticles3D:count+=1
		count+=particle_count(c)
	return count
func _run()->void:
	var enhanced=Air.new();var control=Air.new();var title=Air.new(false)
	root.add_child(enhanced);root.add_child(control);root.add_child(title)
	var pos:=Vector3(11,2,56)
	var off:=OS.get_cmdline_user_args().has("--no-veronika-atmosphere") or OS.get_cmdline_user_args().has("--no-veronika-weather")
	if off:
		enhanced.set_route_mood(true)
		# Эти два узла идут в ногу даже при смене погоды и времени между штатными обновлениями.
		for state in [0,1,2,3]:
			for dt in [0.19,0.008,0.026]:
				enhanced.follow(pos,dt,9.0+dt,state,dt==0.008,INF,539.0)
				control.follow(pos,dt,9.0+dt,state,dt==0.008)
				ck(close(values(enhanced),values(control)) and enhanced.wind==control.wind and enhanced.daylight==control.daylight,"disabled equals untouched follow timing")
		ck(enhanced._mood_profile==null,"disabled avoids load")
		enhanced.queue_free();control.queue_free();title.queue_free();await process_frame
		print("WEATHER_FLAG_CHECKS ",checks," FAILED ",failed," ",OS.get_cmdline_user_args())
		quit(0 if failed==0 else 1);return
	for level in [0,1,2]:
		enhanced.settings(level,true);control.settings(level,true)
		for state in [0,1,2,3]:
			enhanced.set_route_mood(true)
			control.set_route_mood(false)
			for sec in [0.0,41.5,121.5]:
				enhanced.follow(pos,0.14,11.0,state,false,INF,sec)
				control.follow(pos,0.14,11.0,state,false,INF,sec)
				var h=Profile.compose(17041,sec,state,control.particles.amount_ratio,control.snow_settings.gravity,control.sun.light_energy,0.08,true,true,true,true)
				ck(close(values(enhanced),[h.snow_ratio,h.gravity,h.sun_energy,h.sky_affect]),"expected mixed look")
				ck(not close(values(enhanced), values(control)),"look visible in properties")
				ck(is_equal_approx(enhanced.wind,control.wind) and is_equal_approx(enhanced.daylight,control.daylight) and is_equal_approx(enhanced.env.fog_density,control.env.fog_density),"gameplay wind/daylight/base fog unchanged")
				ck(enhanced.particles.amount==[490,1250,2380][level] and enhanced.particles.amount_ratio <= control.particles.amount_ratio+0.00001,"quality budget")
				var first=values(enhanced)
				enhanced.update_sky(11.0,state);enhanced.update_sky(11.0,state)
				ck(close(values(enhanced),first),"no repeated darkening, deterministic reload")
			enhanced.follow(pos,0.0,11.0,state,true,INF,122.4);control.follow(pos,0.0,11.0,state,true,INF,122.4)
			ck(close(values(enhanced),values(control)) and not enhanced.particles.visible,"roof/tunnel restores base same frame")
			enhanced.follow(pos,0.0,11.0,state,false,INF,122.4);control.follow(pos,0.0,11.0,state,false,INF,122.4)
			enhanced.set_route_mood(false)
			ck(close(values(enhanced),values(control)),"motion-off restores instantly")
			enhanced.set_route_mood(true)
			enhanced.settings(level,false);enhanced.set_route_mood(true)
			control.settings(level,false);control.set_route_mood(false)
			enhanced.follow(pos,0.0,11.0,state,false,INF,122.4);control.follow(pos,0.0,11.0,state,false,INF,122.4)
			ck(close(values(enhanced),values(control)) and not enhanced.particles.visible,"snow-off restores baseline")
			enhanced.settings(level,true);control.settings(level,true)
			enhanced.follow(pos,0.0,11.0,state,false);control.follow(pos,0.0,11.0,state,false)
			ck(close(values(enhanced),values(control)),"non-route camera restores base")
	ck(particle_count(enhanced)==1 and particle_count(title)==0,"one route emitter; no menu emitter")
	enhanced.set_route_mood(true);enhanced.follow(pos,0.15,8.0,2,false,INF,379.0)
	var hold=values(enhanced)
	for i in 12:await process_frame
	ck(close(values(enhanced),hold),"no independent model tick on pause")
	enhanced.queue_free();control.queue_free();title.queue_free();await process_frame
	print("ROUTE_WEATHER_CHECKS ",checks," FAILED ",failed)
	quit(0 if failed==0 else 1)
