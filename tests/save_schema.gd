extends SceneTree
## Проверка выбора основного файла и резерва в отдельной папке внутри user://.
## Режим source запускается на исходном пакете. Для game и reopen нужен общий тестовый профиль.
const Session=preload("res://core/session.gd")
const Slots=preload("res://core/slots.gd")
var checks:=0
var failures:=0
var slot:=""
var run
var good:Dictionary

class LostVolume extends RefCounted:
	# Носитель перестал принимать любые операции сразу после переноса
	# основного файла в резерв. Повтор пойдёт с настоящим Session.
	var save_path:String
	func write_save()->bool:
		DirAccess.rename_absolute(save_path,save_path+".bak")
		return false

func _initialize()->void:
	call_deferred("_start")

func expect(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("Расхождение при выборе файла · ",what)

func put(path:String,state:Dictionary)->void:
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer("FRZN".to_ascii_buffer())
	file.store_var(state)
	file.close()

func _setup()->void:
	run=Session.new()
	run.save_path=slot
	var bin:Dictionary=run.new_device(1,Vector3(7.,0.,4.))
	var belt:Dictionary=run.new_device(2,Vector3(7.,0.,3.))
	belt.from=bin.id
	belt.to=0
	belt.length=bin.pos.distance_to(run.d.stations[0].pos)
	run.new_device(3,Vector3(7.,0.,-13.))
	run.new_device(4,Vector3(7.,0.,-18.))
	run.new_device(5,Vector3(7.,0.,-25.))
	var car:Dictionary=Session.device(4,Vector3(-7.,0.,2.),4)
	car.vehicle=true
	run.d.vehicles.append(car)
	run.d.stations[0].stock=[1.,2.,3.,4.,5.,6.]
	run.d.stations[0].water=11.2
	run.d.stations[0].bill=13.7
	run.d.money=74.
	good=run.d.duplicate(true)

func _missing_water()->Dictionary:
	var state:=good.duplicate(true)
	state.stations[0].erase("water")
	return state

func _start()->void:
	var data_path:=OS.get_user_data_dir().replace("\\","/")
	if not "/.cache/" in data_path:
		printerr("Нужен изолированный профиль внутри .cache. Проверьте путь user://")
		quit(2)
		return
	var mode:=OS.get_cmdline_user_args()
	if mode.size()!=1 or mode[0] not in ["source","cases","game","reopen","examples"]:
		printerr("Нужен режим source, cases, game, reopen или examples")
		quit(2)
		return
	var folder:="user://save_schema/"
	if mode[0] in ["source","cases"]:folder+="check_%d/"%OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	slot=folder+"route.sav"
	_setup()
	match mode[0]:
		"source":
			put(slot+".bak",good)
			put(slot,_missing_water())
			expect(run.load_save(),"исходная версия приняла файл")
			expect(not run.from_backup and not run.d.stations[0].has("water"),"старый загрузчик предпочёл неполную запись")
			print("Источник · from_backup=",run.from_backup," · поле water=",run.d.stations[0].has("water"))
		"game","reopen":
			await _game(mode[0]=="reopen")
		"examples":
			_examples()
		"cases":
			_cases()
	print("SAVE_SCHEMA mode=",mode[0]," checks=",checks," errors=",failures)
	quit(1 if failures else 0)

func _game(reopen:bool)->void:
	if not reopen:
		put(slot+".bak",good)
		put(slot,_missing_water())
	var backup:=FileAccess.get_sha256(slot+".bak")
	var game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.run.save_path=slot
	game.prefs.opts.autosave=false
	if game.begin(true):
		expect(game.run.from_backup!=reopen,"в первый раз вошли из резерва, во второй — из восстановленной записи")
		expect(game.run.d.stations[0].get("water")==11.2 and game.run.d.money==74.,"плавильня и кошелёк на месте")
		expect(game.run.d.stations[0].stock==good.stations[0].stock,"груз по сортам на месте")
		# Весь мир создан, но панель останавливает экономику на время наблюдения.
		game.open_menu("pause")
		for frame in 15:await process_frame
		if not reopen:
			expect(game.save_game(),"запись восстановленной партии")
			expect(FileAccess.get_sha256(slot+".bak")==backup,"исправная копия осталась прежней")
	else:expect(false,"вход в игру")
	game.queue_free()
	await process_frame
	await process_frame

func _cases()->void:
	put(slot+".bak",good)
	var backup:=FileAccess.get_sha256(slot+".bak")
	var both:=good.duplicate(true)
	both.money=177.
	put(slot,both)
	expect(run.load_save() and not run.from_backup and run.d.money==177.,"оба файла исправны")
	for index in good.stations.size():
		for key in Session.device(0,Vector3.ZERO,0):
			var changed:=good.duplicate(true)
			changed.stations[index].erase(key)
			_fallback(changed,backup,"тип %d · нет %s"%[index,key])
	for row in [[0,"kind",8],[0,"id","0"],[0,"water",-1.],[0,"bill",NAN],[1,"active",1],
			[1,"pos",Vector3(INF,0.,0.)],[1,"anchor",null],[1,"stock",[0.,-1.,0.,0.,0.,0.]],
			[2,"travel",1.01],[2,"from",0],[2,"to",2],[2,"to",81],[2,"length","один"],[2,"mask",64],
			[3,"phase","ошибка"],[3,"target",601],[3,"target",0],[3,"target",3],[3,"reach",0],[3,"spent",INF],[4,"zone",-2],
			[5,"busy",0],[5,"trips",-1],[5,"id",0],[1,"rot",INF]]:
		var changed:=good.duplicate(true)
		changed.stations[row[0]][row[1]]=row[2]
		_fallback(changed,backup,"тип %d · поле %s"%[row[0],row[1]])
	for next in [1,good.stations.back().id]:
		var changed:=good.duplicate(true)
		changed.next_id=next
		_fallback(changed,backup,"Следующая установка получила бы занятый номер %d"%next)
	for row in [["vehicle",false],["kind",12],["water",INF],["active","да"],["drive",NAN]]:
		var changed:=good.duplicate(true)
		changed.vehicles[0][row[0]]=row[1]
		_fallback(changed,backup,"транспорт · "+row[0])
	var legacy:=good.duplicate(true)
	legacy.stations[3].aim=Vector3.ONE
	legacy.stations[3].wait=-.02
	legacy.stations[3].zone=-1
	legacy.stations[3].target=0
	put(slot,legacy)
	expect(run.load_save() and not run.from_backup and not run.d.stations[3].has("aim"),"прежний импульс и допустимый остаток такта")
	expect(run.d.stations[3].zone==-1 and run.d.stations[3].wait==-.02,"зона монолита и пауза сохранились")
	put(slot,_missing_water())
	var corrupt:=FileAccess.get_sha256(slot)
	expect(run.load_save() and run.from_backup,"перешли к исправному резерву")
	var slots:=Slots.new(slot)
	slots.watch(slot)
	expect(slots.save(run),"восстановление штатной записью")
	expect(FileAccess.get_sha256(slot+".bak")==backup and FileAccess.get_sha256(slot+".bad")==corrupt,"побайтная сохранность копий")
	expect(run.load_save() and not run.from_backup,"после восстановления доступен основной файл")
	var first:=FileAccess.get_sha256(slot)
	run.d.money+=1.
	expect(slots.save(run) and FileAccess.get_sha256(slot+".bak")==first,"последующая запись сохраняет исправный предшествующий файл")
	var second:=FileAccess.get_sha256(slot)
	expect(second!=first,"две разные исправные копии")
	expect(not run._install_snapshot(slot+".нет_нового_файла"),"потеря временного файла перед последней заменой")
	expect(FileAccess.get_sha256(slot)==second and FileAccess.get_sha256(slot+".bak")==first,"обе копии вернулись на место")
	# Если в момент восстановления невозможно переименовать новый снимок,
	# резерв остаётся пригодным даже при отсутствии основного файла.
	expect(DirAccess.remove_absolute(slot)==OK,"основной файл недоступен")
	expect(run.load_save() and run.from_backup,"одиночная резервная копия")
	expect(DirAccess.make_dir_absolute(slot)==OK,"помеха на месте основного файла")
	expect(not run.write_save() and run.from_backup and FileAccess.get_sha256(slot+".bak")==first,"сбой замены сохраняет резерв")
	expect(DirAccess.remove_absolute(slot)==OK,"помеха снята")
	expect(run.write_save() and not run.from_backup and FileAccess.get_sha256(slot+".bak")==first,"повтор замены из одного резерва")
	# Получить такой же отказ с записью в резерве и без возможности
	# отката. Сбой не должен быть принят за появление другого сеанса.
	slots.watch(slot)
	var removed:=LostVolume.new()
	removed.save_path=slot
	expect(not slots.save(removed) and not FileAccess.file_exists(slot),"носитель недоступен при откате")
	expect(slots.save(run) and not slots.forked and slots.chosen==1 and run.save_path==slot,"после отказа тот же маршрут")
	expect(slots.latest().size()==1,"нет лишнего маршрута")
	put(slot+".bak",_missing_water())
	var old_wallet:float=run.d.money
	expect(run.load_save() and not run.from_backup and run.d.money==old_wallet,"повреждён только резерв")
	put(slot,_missing_water())
	var before:Dictionary=run.d.duplicate(true)
	expect(not run.load_save() and run.d==before,"при двух ошибках партия в памяти сохранена")
	expect(FileAccess.get_sha256(slot)==corrupt and FileAccess.get_sha256(slot+".bak")==corrupt,"два повреждённых файла остались прежними")

func _fallback(state:Dictionary,backup:String,what:String)->void:
	put(slot,state)
	var first:=FileAccess.get_sha256(slot)
	expect(run.load_save() and run.from_backup and run.d==good,what)
	expect(FileAccess.get_sha256(slot)==first and FileAccess.get_sha256(slot+".bak")==backup,"чтение без перезаписи · "+what)

func _examples()->void:
	var folder:="user://save_schema/input/"
	var total:=0
	var station_count:=0
	var vehicle_count:=0
	for name in DirAccess.get_files_at(folder):
		if not name.ends_with(".sav"):continue
		run.save_path=folder+name
		var file:=FileAccess.open(run.save_path,FileAccess.READ)
		file.seek(4)
		var original:Dictionary=file.get_var(false)
		file.close()
		var hash_before:=FileAccess.get_sha256(run.save_path)
		for station in original.stations:station.erase("aim")
		expect(run.load_save() and not run.from_backup,"открыта основная запись "+name)
		expect(run.d.stations==original.stations and run.d.vehicles==original.vehicles,"все установки и техника "+name)
		expect(run.d.money==original.money and run.d.bag==original.bag,"баланс и груз "+name)
		expect(FileAccess.get_sha256(run.save_path)==hash_before,"исходная копия цела "+name)
		total+=1
		station_count+=original.stations.size()
		vehicle_count+=original.vehicles.size()
	expect(total>0,"в каталоге input есть хотя бы одна копия партии")
	print("Файлов ",total," · записей установок ",station_count," · записей транспорта ",vehicle_count)
