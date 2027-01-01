extends SceneTree
# Интеграционный тест настоящего Main + Route + Atmosphere + отдельных user://.
const Host=preload("res://addons/veronika_atmosphere/weather/host_profile.gd")
var checks:=0
var bad:=0
func _initialize()->void:call_deferred("_run")
func ck(value:bool,description:String)->void:
	checks+=1
	if not value:
		bad+=1
		printerr("FAIL "+description)
func sample(air)->Array:
	return [air.particles.amount_ratio,air.snow_settings.gravity,air.sun.light_energy,air.env.fog_sky_affect]
func base_matches(air)->bool:
	return air.particles.amount_ratio==air._mood_ratio and air.snow_settings.gravity==air._mood_gravity and air.sun.light_energy==air._mood_energy and air.env.fog_sky_affect==air._mood_sky
func _run()->void:
	var game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.run.save_path="user://veronika_weather_route.sav"
	game.prefs.opts.quality=0
	game.prefs.opts.motion=true
	game.prefs.opts.snow=true
	game.configure()
	ck(game.journey.air._mood_profile==null,"menu loads no module")
	ck(game.begin(false),"new game")
	game.set_process(false);game.set_physics_process(false)
	var point:=Vector3(4.5,0.05,0)
	game.player.warp(point,0,0)
	game.run.d.clock=8.4
	game.run.d.elapsed=238.5
	game.run.d.weather=2
	game.run.d.sky_timer=169.3
	game.route.sync(point,0.0,true)
	var air=game.route.air
	var off=OS.get_cmdline_user_args().has("--no-veronika-weather") or OS.get_cmdline_user_args().has("--no-veronika-atmosphere")
	ck(air._mood_exterior and air._mood_elapsed==238.5,"force sync samples held saved elapsed")
	ck(not air._mood_applied if off else air._mood_applied,"flag controls active real route")
	ck(air._mood_profile==null if off else air._mood_profile!=null,"flag controls resource load")
	ck(air.particles.amount==490,"low graphics respected")
	var before_state:Dictionary=game.run.d.duplicate(true)
	var before:Array=sample(air)
	game.open_menu("pause")
	for i in 12:
		game._physics_process(1.0/60)
		game._process(1.0/60)
	ck(game.run.d.elapsed==before_state.elapsed and game.run.d.weather==before_state.weather and game.run.d.sky_timer==before_state.sky_timer,"pause keeps game weather clocks")
	ck(sample(air)==before and game.run.d.money==before_state.money,"pause keeps appearance and economy")
	game.prefs.opts.motion=false
	game.configure()
	ck(base_matches(air),"pause settings motion off restores values")
	game.prefs.opts.motion=true
	game.configure()
	ck(air._mood_applied!=off,"motion on restores opt-in only")
	game.prefs.opts.snow=false
	game.configure()
	ck(base_matches(air),"snow off restores values while paused")
	game.prefs.opts.snow=true
	game.configure()
	game.close_menu()
	game.route.sync(point,.0,true)
	ck(air.particles.visible and air._mood_applied!=off,"outdoor snow and mood after settings")
	game.open_menu("draisine")
	ck(base_matches(air) and not air._mood_exterior,"special camera returns baseline")
	game.close_menu()
	game.route.sync(point,.0,true)
	ck(air._mood_applied!=off,"ordinary play restores mood after special camera")
	var keys=game.run.d.keys()
	var saved_clock:float=game.run.d.clock
	var saved_elapsed:float=game.run.d.elapsed
	var saved_weather:int=game.run.d.weather
	ck(game.save_game(),"write isolated slot")
	ck(game.begin(true),"reload isolated slot")
	game.set_process(false);game.set_physics_process(false)
	air=game.route.air
	ck(air._mood_elapsed==saved_elapsed and air._mood_applied!=off,"same phase after real reload before gameplay step")
	ck(game.run.d.elapsed==saved_elapsed and game.run.d.clock==saved_clock and int(game.run.d.weather)==saved_weather,"game weather and clocks preserved by save/reload")
	ck(game.run.d.keys().size()==keys.size() and game.run.d.keys().all(func(k):return keys.has(k)),"no new run keys")
	ck(game.route.air.snow_settings!=game.journey.air.snow_settings if game.journey else game.route.air.snow_settings!=null,"snow process resource belongs to real route")
	print("FULL_GAME_WEATHER ",checks," FAILED ",bad," flags=",OS.get_cmdline_user_args())
	if bad:quit(1)
	else:game._exit_clean()
