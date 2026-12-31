extends "res://tests/ui_game.gd"
## Регрессия слоёв наста. Измеряем маски до и после реальной выемки,
## сдвига котла, смены области видимости и повторной загрузки.
var t
var index_map={}
var last_ground_height:=0.
var total_kg:=0.

func go():
	root.unfocusable=true
	seed(71183)
	folder="res://.cache/snow_state_%d/"%root.size.y
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	scene.prefs.defaults()
	run.save_path="user://drift_check_%d.sav"%root.size.y
	scene.begin(false)
	await frames(32)
	t=scene.route.land.powder
	var wind:Shader=load("res://world/snow.gdshader")
	var uniforms=wind.get_shader_uniform_list().map(func(d):return d.name)
	for name in ["lake","segment","shape_info","wind_map","swept","map_span","pressure","sole","footprints","relief","pressed"]:
		check(name in uniforms,"параметр материала "+name)
	for bridge in [true,false]:
		var upper=t.surface(bridge,true).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var farther=t.surface(bridge,false).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var left=[]
		var right=[]
		for p in upper:
			if p.z==10.:left.append(p)
		for p in farther:
			if p.z==-10.:right.append(p+Vector3.BACK*20.)
		check(left.size()==right.size() and left.size()>142,"общий край")
		for i in left.size():check(left[i]==right[i],"вершина на границе")
	# Старый файл без истории, ограничение данных непосещённых участков.
	var history:={}
	var entries=[Vector4(4.,6.,.2,1.),Vector4(6.,6.,0.,1.61)]
	for k in range(-1,500):
		for mark in entries:
			t.Treads.add(history,k,mark-Vector4(0.,20.*k,0.,0.))
		check(history.size()<=21,"ограничение зоны наста")
	check(t.Treads.clean(history) and history.has(0),"точка отправления")
	for i in 247:t.Treads.add(history,0,entries[0])
	check(history[0].size()<=224 and t.Treads.clean(history),"ограничение следов")
	check(not t.Treads.clean({"a":[]}) and not t.Treads.clean({0:PackedVector4Array([Vector4(NAN,0.,0.,0.)])}),"некорректные данные")
	t.stamp(Vector3(4.,0.,-10.),-.27,false)
	t.stamp(Vector3(6.,0.,-10.),-.23,true,.49)
	await frames(6)
	var first=t.loaded[0]
	var second=t.loaded[1]
	var hg=first.HIGH
	var low=first.LOW
	for y in range(-5,6):
		for x in range(13*low,24*low):
			check(first.presses.get_pixel(x,low+y)==second.presses.get_pixel(x,21*low+y),"колея на стыке")
		for x in range(20*hg-16,20*hg+16):
			check(first.soles.get_pixel(x,hg+y)==second.soles.get_pixel(x,21*hg+y),"подошва на стыке")
	check(run.d.snow_pass.has(0) and run.d.snow_pass.has(1),"память двух секций")
	var home=run.station(0).pos
	var cash:float=run.d.money
	check(warmth(home)>.68,"тепло под баком")
	check(not scene.logistics.relocate(0,Vector3(8.42,0,-23.18)),"условия перемещения не изменились")
	run.d.sold=2700.
	check(scene.logistics.relocate(0,Vector3(8.42,0,-23.18)),"перенос после открытия доступа")
	var place:Vector3=run.station(0).pos
	await frames(19)
	check(warmth(home)<.01 and warmth(place)>.68 and run.d.money==cash,"подтаявший снег переехал с баком")
	await aim("relocated",place+Vector3(-2.87,.05,2.658),place+Vector3.UP*.43)
	check(scene.logistics.build(0,Vector3(6.7,0.,10.4))==false,"невозможно построить второй котёл без денег")
	var eye:=Vector3(4.4,.04,.57)
	var ground:=Vector3(1.94,.18,-.34)
	await aim("uncut",eye,ground)
	check(t.cut_mask(0)==0,"нет выемок")
	var first_mass:float=scene.route.fields[0].remaining_kg()
	var spot=Vector3(1.91,2.61,-.3)
	var mined:float=scene.route.mine(0,spot,Vector3.ONE*.398,2.15,"player")
	check(mined>.01 and t.cut_mask(0)==0,"удар вверху не меняет наст")
	run.d.bag[0]+=mined
	await frames(15)
	await snap("high")
	var ratio:=t.cut_mask(0) as int
	var hit:float=scene.route.mine(0,ground,Vector3.ONE*.51,.0,"player")
	check(hit==0. and ratio==t.cut_mask(0),"без массы нет следа")
	hit=scene.route.mine(0,ground,Vector3.ONE*.51,12.,"player")
	run.d.bag[0]+=hit
	var mask:int=t.cut_mask(0)
	check(hit>.001 and mask!=0 and (mask>>30)==0 and (mask&1)==0 and (mask&(1<<27))==0,"только край в точке удара")
	check(absf(first_mass-scene.route.fields[0].remaining_kg()-hit-mined)<.00001,"масса в выемке")
	check(absf(S.weight(run.d.bag)-run.d.mined)<.00001,"нет дохода за рыхлый снег")
	await frames(23)
	await snap("notch")
	check(first.mat.get_shader_parameter("swept").x==mask,"маска правого борта")
	check(second.mat.get_shader_parameter("swept").x==0,"соседний вагон")
	var s0:Dictionary=run.d.snow_pass.duplicate(true)
	var c0:Dictionary=run.d.snow_cut.duplicate(true)
	scene.open_menu("pause")
	await frames(24)
	check(s0==run.d.snow_pass and c0==run.d.snow_cut,"пауза")
	check(scene.save_game() and scene.begin(true),"загрузка")
	t=scene.route.land.powder
	await frames(32)
	check(s0==run.d.snow_pass and c0==run.d.snow_cut,"сохранение и возврат")
	check(t.loaded[0].mat.get_shader_parameter("swept").x==mask,"сторона при загрузке")
	check(warmth(home)<.01 and warmth(place)>.68,"место печи после загрузки")
	await snap("notch_loaded")
	run.d.mods.post=true
	scene.travel(45)
	await frames(25)
	check(not t.loaded.has(0) and not t.floor_tiles.has(0),"выгрузка поверхности")
	scene.travel(0)
	await frames(16)
	check(t.loaded.has(0) and t.cut_mask(0)==mask,"снова на месте")
	check(t.loaded[0].now_near and t.loaded[0].soles.get_data()==first.soles.get_data(),"тот же рисунок протектора")
	check(warmth(home)<.01 and warmth(place)>.68,"после поездки")
	run.d.erase("snow_cut")
	run.d.erase("snow_pass")
	check(scene.save_game() and scene.begin(true),"без новых полей")
	t=scene.route.land.powder
	check(t.cut_mask(0)==-1 and run.d.snow_pass.is_empty(),"на старой выемке край свободен")
	await frames(20)
	await snap("legacy")
	print("Покров ",good," проверок, ",bad," ошибок, ",screenshot_count," кадров, ",mined+hit," кг")
	if bad:quit(2)
	else:scene._exit_clean()

func warmth(p:Vector3)->float:
	var i:=roundi(-p.z/20.)
	var tile=t.loaded[i]
	if not tile.presses:return .0
	return tile.presses.get_pixel(floori((p.x+16.)*tile.LOW),floori((p.z+20.*i+11.)*tile.LOW)).b

func aim(label:String,p:Vector3,target:Vector3):
	var f:Vector3=(target-p-Vector3.UP*1.619).normalized()
	scene.player.warp(p,atan2(-f.x,-f.z),asin(f.y))
	await frames(16)
	await snap(label)
