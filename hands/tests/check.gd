extends SceneTree
# Контроль смены и попадания без окон и ввода от игрока.
const Model = preload("res://hands/viewmodel.gd")
const Catalog = preload("res://core/catalog.gd")
const Session = preload("res://core/session.gd")
const Mining = preload("res://core/mining.gd")

var failures := PackedStringArray()

func test(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)
		push_error(what)

func _init() -> void:
	check.call_deferred()

func check() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	var m := Model.new()
	camera.add_child(m)
	test(m._current==0,"При первом запуске нет лопатки")
	for id in 10:
		m.equip(id)
		for j in 23:
			m.pose(1.0/60,0.5,false,Vector2(12,-5),true)
		test(m._current==id,"Смена инструмента %d"%id)
		test(m._body.mesh!=null and m._body.mesh.get_surface_count()==1,"Сетка инструмента %d"%id)
		test(m._gloves[1].visible==(id not in [0,1,3]),"Вторая рука %d"%id)
		test(id<5 or m._rotor.mesh!=null,"Рабочая часть %d"%id)
		for alt in [false,true]:
			var seconds: float = Catalog.TOOLS[id][2]
			m.strike(seconds,alt)
			for j in range(1,102):
				m.pose(seconds*0.01,0.83,true,Vector2(7,-13),false)
				for arm in m._sleeves:
					test(arm.transform.is_finite(),"Некорректное положение руки %d"%id)
				test(m._held.transform.is_finite(),"Некорректное положение инструмента %d"%id)
				if j == 40:
					var contact: Vector3 = Model.CONTACT[id][0]
					if alt and id == 0:
						contact.x = -0.043
					if id in [7,8]:
						test(m._rotor.visible,"Импульс %d"%id)
					else:
						var p: Vector3 = m._held.transform*contact
						test(Vector2(p.x,p.y).length()<0.0002,"Промах %d, альт. %s на %s"%[id,alt,p])
			test(m._phase==1.0,"Завершение %d"%id)
	m.equip(3)
	m.pose(0.01,0.0,false,Vector2.ZERO,true)
	m.strike(0.37)
	test(m._current==3 and m._phase==0.0,"Быстрый замах после смены")
	m.show_hands(false)
	test(not m._panel.visible and m._vp.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Скрытие рук")
	m.show_hands(true)
	test(m._panel.visible and m._vp.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"Возврат рук")
	check_contact(m)
	check_processing(m)
	camera.queue_free()
	await process_frame
	print("Проверка рук. 10 инструментов, 20 режимов. Ошибок ",failures.size())
	quit(failures.size())

func check_contact(m:Node3D) -> void:
	# В изолированной сцене воспроизводим последовательность из Player.
	# Проверяем центр фактического зубила, спирали, струи или звукового кольца.
	var session:=Session.new()
	var miner:=Mining.new(session)
	miner.start.connect(m.strike)
	var signals:Array[bool]=[]
	miner.contact.connect(func(alt:bool): signals.append(alt))
	for rate in [30,60,120]:
		var largest:=0.
		var dt:float=1./rate
		for id in 10:
			session.d.tool=id
			for alt in [false,true]:
				signals.clear()
				m.equip(id)
				miner.cancel()
				miner.press(alt)
				for i in rate:
					m.pose(dt,.83,true,Vector2(7,-13),false)
					miner.tick(dt,false,false)
					if not signals.is_empty(): break
				test(signals==[alt],"Нет события попадания %d"%id)
				var local:Vector3=Model.CONTACT[id][0]
				if alt and id==0: local.x=-.043
				if id==5 or id==6: local=m._rotor.transform*(local-Model.PIVOT[id])
				if id==7: local=m._rotor.transform*Vector3.UP
				if id==8: local=m._rotor.position
				var p:Vector3=m._held.transform*local
				var pixels:=Vector2(p.x,p.y).length()*540./(-p.z*tan(deg_to_rad(29.)))
				largest=maxf(largest,pixels)
				test(pixels<.25,"%d Гц, инструмент %d, второй режим %s, смещение %.2f пкс"%[rate,id,alt,pixels])
		print("Контакт при %d Гц · отклонение до %.4f пкс при высоте 1080" % [rate,largest])

func check_processing(m:Node3D) -> void:
	m.equip(0,true)
	m.sync_mods(3,3,1,2,true)
	m.strike(.4,true,true)
	m.pose(.16,.42,false,Vector2.ZERO,true)
	var tip:=Vector3(-.043,.363,.010)
	var first:Vector3=m._held.transform*tip
	test(Vector2(first.x,first.y).length()<.0002,"Проводка мимо ступени")
	m.pose(.092,.42,false,Vector2.ZERO,true)
	var finish:Vector3=m._held.transform*tip
	test(finish.x<-.16 and absf(finish.y)<.045,"Лопатка не прошла вдоль ступени")
	m.impact(0.,2)
	test(is_zero_approx(m._coverage()),"Снег появился при промахе")
	m.impact(12.,2)
	var cold:float=m._coverage()
	test(cold>.3,"Нет инея после скола")
	m.pose(.19,.0,false,Vector2.ZERO,true)
	m.equip(1,true)
	test(is_zero_approx(m._coverage()),"При смене перешёл снег с лопатки")
	m.impact(12.,2)
	m.pose(.51,.0,false,Vector2.ZERO,true)
	var hot:float=m._coverage()
	m.equip(0,true)
	test(m._coverage()>hot and m._coverage()<cold,"Подогрев не ускорил высыхание")
	m.pose(32.,.0,false,Vector2.ZERO,true)
	test(is_zero_approx(m._coverage()),"Иней не сошёл со временем")
	for id in [5,6,9]:
		m.equip(id,true)
		var coords:PackedVector2Array=m._rotor.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2] if id!=9 else m._body.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		var groups:={}
		for p in coords: groups[roundi(p.x)%32]=true
		for hinge in [[19,20],[21,22],[23]][[5,6,9].find(id)]:
			test(groups.has(hinge),"Утрачена ось привода %d"%hinge)
		for alt in [false,true]:
			var length:=Mining.duration(id,alt)
			m.strike(length,alt)
			m.pose(.4*length,.0,false,Vector2.ZERO,true)
			test(is_equal_approx(m._material.get_shader_parameter("spread"),float(alt)),"Рабочая позиция %d"%id)
			m.pose(.61*length,.0,false,Vector2.ZERO,true)
			test(is_zero_approx(m._material.get_shader_parameter("spread")),"Возврат привода %d"%id)
