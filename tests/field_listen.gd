extends "res://tests/field_audio.gd"
## Запись через AudioEffectCapture. Виртуальный драйвер Dummy, реальное
## время, без --fixed-fps. После -- укажите отдельное имя замера.
## Файлы WAV предназначены для прослушивания только полевых эффектов.
## Дополнительный аргумент plant записывает механизмы, materials — сорта,
## массу и контакт в кабине. Служебные команды вместо имени замера:
## bake готовит ресурс, verify сверяет его без записи, mute проверяет
## регулятор, reload создаёт и восстанавливает отдельную тестовую партию.
const Bank=preload("res://audio/field_bank.gd")
class FieldMixer extends Mixer:
	func _start_track(_id:int)->void:
		pass

var moving:=false
var busy:=false
var throttle:=.0
var conveyor:=.0

func _process(dt:float)->bool:
	if busy:mixer.tick(dt,1.,false,.87,1.,1.,true)
	elif moving:mixer.tick(dt,.23,false,throttle,.0,conveyor,false)
	return false

func _strike(id:int,kg:float,sort:int,alternate:=false)->void:
	var duration:=Mining.duration(id,alternate)
	mixer.swing(id,duration,alternate)
	await create_timer(duration*.4).timeout
	mixer.hit(id,kg,sort,alternate)
	await create_timer(duration*.6).timeout

func _take(tag:String)->void:
	await create_timer(.39).timeout
	_store(tag,800)
	await _clear()

func _plant()->void:
	mixer.prefs.ambient=.64
	moving=true
	throttle=-1.
	conveyor=1.
	await create_timer(.61).timeout
	await _clear()
	await create_timer(3.55).timeout
	await _take("belt")
	conveyor=.0
	throttle=.0
	await create_timer(.72).timeout
	await _clear()
	for v in [.0,.19,.59,.95,.6,.21]:
		throttle=v
		await create_timer(.54).timeout
	await _take("motor")
	moving=false

func _materials()->void:
	seed(78145)
	for sort in 6:
		await _strike(3,78.,sort)
		await create_timer(.11).timeout
	await _take("sorts")
	for kg in [4.,11.,35.,110.,390.,1220.]:
		await _strike(4,kg,2)
	await _take("mass")
	mixer.prefs.ambient=.64
	busy=true
	await create_timer(.84).timeout
	await _clear()
	for i in 6:await _strike(0,4.,0)
	busy=false
	await _take("small")

func _verify(library:Bank)->void:
	# Сравниваем сами отсчёты и частоту. Идентификаторы вложенных
	# ресурсов Godot может назначить заново при сохранении.
	var saved:Bank=load(Bank.FILE)
	if saved.voices.size()!=library.voices.size():failures+=1
	for key in library.voices:
		var clip:AudioStreamWAV=library.voices[key]
		var other:AudioStreamWAV=saved.voices.get(key)
		if not other or other.mix_rate!=clip.mix_rate or other.data!=clip.data:
			printerr("Расхождение при пересборке ",key)
			failures+=1
	print("Сверены исходные отсчёты ",library.voices.size()," · ошибок ",failures)

func _mute()->void:
	# Остальные шины не участвуют. Обнуляем громкость на середине
	# звучащего удара, затем возвращаем её до следующего касания.
	var residual:=.0
	for i in 12:
		mixer.hit(9,1160.,i%6,true)
		mixer.cue("winch_drive")
		await create_timer(.073).timeout
		mixer.prefs.sound=.0
		await process_frame
		await process_frame
		for p in mixer.pool:
			if p.playing:failures+=1
		mixer.hit(5,73.,0,false)
		mixer.cue("click")
		# Виртуальный драйвер накапливает целый блок до передачи.
		# Дожидаемся его опустошения, затем наблюдаем чистый интервал.
		await create_timer(.22).timeout
		capture.clear_buffer()
		if i%2==0:mixer.prefs.sound=.76
		await create_timer(.245).timeout
		var silence:=capture.get_buffer(capture.get_frames_available())
		if silence.is_empty():failures+=1
		for frame in silence:residual=maxf(residual,frame.length_squared())
		mixer.prefs.sound=.76
	if residual>1.e-10:failures+=1
	print("12 выключений во время удара · макс. сумма квадратов ",residual)

func _reload()->void:
	# Два разных экземпляра игры. Во втором заходим с тем же
	# сохранением и действительно снимаем следующий кусок корки.
	Engine.max_fps=60
	var previous_hits:=0
	for restored in [false,true]:
		var game=load("res://main.tscn").instantiate()
		game.test_mode=true
		game.audio.music.free()
		game.audio.free()
		game.audio=FieldMixer.new()
		root.add_child(game)
		game.run.save_path="user://field_listen.sav"
		game.prefs.opts.music=.0
		game.prefs.opts.ambient=.0
		game.prefs.opts.sound=.76
		mixer=game.audio
		mixer.setup(game.prefs.opts)
		for p in mixer.pool+mixer.loops.values():p.bus=BUS
		if not game.begin(restored) or game.run.d.hits!=previous_hits:
			printerr("Не удалось восстановить партию")
			failures+=1
			game.queue_free()
			await process_frame
			return
		await create_timer(.61).timeout
		await _clear()
		var press:=InputEventAction.new()
		press.action="primary"
		press.pressed=true
		game._input(press)
		press.pressed=false
		game._input(press)
		await create_timer(.93).timeout
		var mix:=_report(capture.get_buffer(capture.get_frames_available()))
		if mix.peak< -32. or mix.peak> -2. or game.run.d.hits!=previous_hits+1:failures+=1
		previous_hits=game.run.d.hits
		if not restored and not game.save_game():failures+=1
		print("После загрузки " if restored else "Новая партия ",mix," · ударов ",previous_hits)
		for p in mixer.pool+mixer.loops.values():
			p.stop()
			p.stream=null
		game.queue_free()
		await create_timer(.18).timeout
	print("Проверка восстановления · ошибок ",failures)

func _test()->void:
	var args:=OS.get_cmdline_user_args()
	if AudioServer.get_driver_name()!="Dummy" or args.is_empty() or not args[0].is_valid_identifier():
		printerr("Требуются --headless --audio-driver Dummy и имя замера после --")
		failures+=1
		return
	if args[0]=="reload":
		await _reload()
		return
	if args[0] in ["bake","verify"]:
		var library:=Studio.new().build()
		if not library or library.voices.size()!=123:
			printerr("Неполная библиотека полевых эффектов")
			failures+=1
			return
		if args[0]=="verify":
			_verify(library)
			return
		if ResourceSaver.save(library,Bank.FILE,ResourceSaver.FLAG_COMPRESS)!=OK:failures+=1
		print("Подготовлено звуков ",library.voices.size()," · ошибок ",failures)
		return
	directory="res://.cache/field_listen/"+args[0]+"/"
	if "plant" in args:directory+="plant/"
	elif "materials" in args:directory+="materials/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	Engine.max_fps=120
	mixer=FieldMixer.new()
	root.add_child(mixer)
	mixer.setup({"sound":.76,"ambient":.0,"music":.0})
	for p in mixer.pool:p.bus=BUS
	if args[0]!="mute":
		for p in mixer.loops.values():p.bus=BUS
	await _clear()
	if args[0]=="mute":await _mute()
	elif "plant" in args:await _plant()
	elif "materials" in args:await _materials()
	else:await _actions()
	await create_timer(.97).timeout
	if mixer.loops.motor.volume_db> -58.:failures+=1
	mixer.prefs.sound=.0
	mixer.cue("switch")
	mixer.step(true)
	mixer.hit(4,70.,0,false)
	for p in mixer.pool:
		if p.playing:failures+=1
	for p in mixer.pool+mixer.loops.values():
		p.stop()
		p.stream=null
	if capture.get_discarded_frames()>0:failures+=1
	mixer.queue_free()
	await create_timer(.11).timeout
	print("Записей ",readings.size()," · ошибок ",failures)

func _actions()->void:
	seed(71223)
	for kg in [4.,4.,5.,12.,31.,52.]:await _strike(0,kg,0)
	await _take("contact")
	for id in range(1,5):
		await _strike(id,9.*id,id)
		await _strike(id,20.*id,id,true)
	await _take("hand")
	for id in [5,5,5,5,6,6,7,7,8,9]:
		await _strike(id,id*65.,id%6,id in [6,8])
	await _take("power")
	for id in ["click","click","tool","switch","place","miss","buy","sale","done"]:
		mixer.cue(id)
		await create_timer(.32).timeout
	await _take("menu")
	for inside in [true,false]:
		seed(18317)
		for i in 6:
			mixer.step(inside)
			await create_timer(.388).timeout
		await _take("inside" if inside else "snow")
	for key in ["tap0","tap1","tap1","tap0","winch_cast","winch_bite","winch_lock","winch_release"]:
		mixer.cue(key)
		await create_timer(.29).timeout
	await _take("signals")
	mixer.prefs.ambient=.64
	moving=true
	await create_timer(.46).timeout
	for j in 7:
		throttle=[.0,.25,.6,.93,.8,.42,.0][j]
		if j>0 and j<6:mixer.hit(9,1150.,j,false)
		await create_timer(.46).timeout
	moving=false
	await _take("cab")

# Воспроизводимая подготовка эффектов без редактора, импорта и записей
# пользователя. Запускать с --headless --audio-driver Dummy --script
# res://tests/field_listen.gd -- bake. Все времена ниже в секундах.
class Studio:
	const RATE:=32000
	var rng:=RandomNumberGenerator.new()
	var library:=Bank.new()
	var wave:=PackedFloat32Array()
	var sources:={}

	func _begin(seconds:float)->void:
		wave.resize(ceili(seconds*RATE))
		wave.fill(.0)

	func _save(key:String,peak_db:float,downsample:=1,drive:=.81)->void:
		# Убираем смещение мембраны. На двух краях записи плавный
		# переход через ноль, в том числе у коротких щелчков.
		var maximum:=.0
		var bias:=.0
		for i in wave.size():
			bias+=(wave[i]-bias)*.005
			var fade:=smoothstep(.0,18.,i)*smoothstep(.0,276.,wave.size()-1-i)
			wave[i]=(wave[i]-bias)*fade
			maximum=maxf(maximum,absf(wave[i]))
		var result:=AudioStreamWAV.new()
		result.format=AudioStreamWAV.FORMAT_16_BITS
		result.mix_rate=roundi(float(RATE)/downsample)
		var bytes:=PackedByteArray()
		var count:=floori(float(wave.size())/downsample)
		bytes.resize(count*2)
		var level:=32766.*db_to_linear(peak_db)/tanh(drive)
		for i in count:
			bytes.encode_s16(i*2,roundi(tanh(wave[i*downsample]*drive/maximum)*level))
		result.data=bytes
		library.voices[key]=result

	func _source(key:String)->PackedByteArray:
		if not sources.has(key):
			var source:=AudioStreamWAV.load_from_file("res://audio/"+key+".wav")
			assert(source and source.format==AudioStreamWAV.FORMAT_16_BITS and not source.stereo and source.mix_rate==RATE)
			sources[key]=source.data
		return sources[key]

	# Небольшие фрагменты исходных записей игры. Оставляем естественную
	# структуру трения и сколов, не захватывая длинный хвост механизма.
	func _piece(key:String,at:float,offset:float,duration:float,level:float,pitch:=1.,cut:=3700.,attack:=.002)->void:
		var pcm:=_source(key)
		var start:=roundi(at*RATE)
		var size:=mini(wave.size()-start,roundi(duration*RATE))
		var part:=PackedFloat32Array()
		part.resize(size)
		var low:=.0
		var pole:=.0
		var alpha:=1.-exp(-TAU*cut/RATE)
		var peak:=.001
		for i in size:
			var pos:=RATE*offset+i*pitch
			var frame:=floori(pos)*2
			if frame+4>pcm.size():break
			var x:=lerpf(pcm.decode_s16(frame),pcm.decode_s16(frame+2),fmod(pos,1.))/32768.
			low+=(x-low)*alpha
			pole+=(low-pole)*alpha
			part[i]=pole*smoothstep(.0,attack*RATE,i)*(1.-smoothstep(.59*size,size-1.,i))
			peak=maxf(peak,absf(part[i]))
		for i in size:wave[start+i]+=part[i]*level/peak

	# Убираем узкие резонансы у механизма, не срезая соседние полосы.
	func _dip(hz:float,q:float,db:float)->void:
		var w:=TAU*hz/RATE
		var a:=sin(w)/(2.*q)
		var gain:=db_to_linear(db*.5)
		var b0:=(1.+a*gain)/(1.+a/gain)
		var b1:=-2.*cos(w)/(1.+a/gain)
		var b2:=(1.-a*gain)/(1.+a/gain)
		var a2:=(1.-a/gain)/(1.+a/gain)
		var state:=Vector2.ZERO
		for i in wave.size():
			var x:=wave[i]
			var y:=b0*x+state.x
			state.x=b1*(x-y)+state.y
			state.y=b2*x-a2*y
			wave[i]=y

	func _cycle(key:String)->void:
		var motor:=key=="motor"
		var pcm:=_source(key)
		wave.resize(pcm.size()>>1)
		var low:=.0
		var pole:=.0
		var alpha:=1.-exp(-TAU*(3340. if motor else 1260.)/RATE)
		for i in wave.size():
			low+=(pcm.decode_s16(i*2)/32768.-low)*alpha
			pole+=(low-pole)*alpha
			wave[i]=pole
		if motor:
			_dip(109.,3.1,-5.7)
			_dip(433.,4.7,-3.3)
		else:
			# Восемь оборотов натяжителя. На каждом короткий свист
			# перекрывает звук той же ленты между соседними роликами.
			for j in 8:
				var start:=roundi((.008+j*1.235)*RATE)
				var size:=roundi(.366*RATE)
				var offset:=roundi((.441+.004*(j%3))*RATE)
				for k in size:
					var x:=float(k)/size
					var blend:=smoothstep(.0,.18,x)*(1.-smoothstep(.73,1.,x))
					wave[start+k]=lerpf(wave[start+k],wave[start+k+offset],blend)
			_dip(1750.,1.4,-5.8)
		_save(key,-11.2 if motor else -16.3,2)

	# Затухающие колебания корпуса. Начальная частота слегка выше,
	# пока инструмент и опора ещё прижаты друг к другу.
	func _mode(at:float,duration:float,hz:float,gain:float,bend:=.09)->void:
		var start:=roundi(at*RATE)
		var phase:=rng.randf_range(-.5,.5)
		var change:=TAU*hz/RATE
		for i in range(start,mini(wave.size(),start+roundi(duration*RATE))):
			var x:=(i-start)/(duration*RATE)
			var damp:=exp(-5.4*x)
			phase+=change*(1.+bend*damp)
			wave[i]+=sin(phase)*gain*damp*smoothstep(.0,.046,x)

	# Трение и воздух между двумя границами полосы. Быстрые потоки
	# пропускаем ещё через один полюс, чтобы срезать верхний свист.
	func _air(at:float,duration:float,low:float,high:float,gain:float,rise:=.03,decay:=3.6)->void:
		var start:=roundi(at*RATE)
		var a:=1.-exp(-TAU*low/RATE)
		var b:=1.-exp(-TAU*high/RATE)
		var slow:=.0
		var fast:=.0
		var wavelet:=.0
		for i in range(start,mini(wave.size(),start+roundi(duration*RATE))):
			var x:=(i-start)/(duration*RATE)
			fast+=(rng.randf_range(-1.,1.)-fast)*b
			wavelet+=(fast-wavelet)*b
			slow+=(wavelet-slow)*a
			var env:=smoothstep(.0,rise,x)*(1.-smoothstep(.67,1.,x))*exp(-x*decay)
			wave[i]+=(wavelet-slow)*gain*env*.45

	func _knock(t:float,hz:float,level:float,length:float,hardness:float)->void:
		_mode(t,length,hz,.76*level,.21)
		_mode(t,length*.74,hz*rng.randf_range(1.53,1.77),.44*level)
		_mode(t,length*.48,hz*rng.randf_range(2.4,2.7),.26*level)
		_air(t,length*.85,76.,1350.,1.83*level)
		_air(t+.001,.021,930.,4650.,level*hardness)

	func _grit(t:float,span:float,count:int,hz:float,level:float)->void:
		for j in count:
			var x:=(j+rng.randf())/count
			var when:=t+span*(.42*x+.58*x*x)
			var freq:=hz*rng.randf_range(.66,1.43)
			var gain:=rng.randf_range(.37,1.)*level*(1.-.69*x)
			var length:=rng.randf_range(.009,.037)
			_air(when,length,450.,minf(6400.,freq*4.),gain*1.72,.046)
			_mode(when,length,freq,gain*.46,.18)

	func _ice(sort:int,take:int)->void:
		# Фирн рассыпается сразу, у озёрной корки расходится трещина,
		# солёный лёд крошится мельче. Высота сорта меняется в микшере.
		_begin(.298)
		var pitch:float=[640.,360.,840.,565.,428.,688.][sort]*rng.randf_range(.88,1.09)
		var chip:=(take+sort)%4
		var edge:float=[3370.,2400.,4010.,3170.,2930.,3590.][sort]
		_piece("chip%d"%chip,.0,.004,.191,.94,.88+take*.094,edge)
		_piece("ice%d"%sort,.0,.021,.079,.23,1.+take*.054,edge)
		var grains:int=[8,18,6,14,9,11][sort]
		_grit(.012,.149,grains,pitch*1.96,.116)
		if sort==1:
			_piece("scoop",.013,.051,.172,.48,1.17,2210.)
			_piece("fracture1",.006,.052+take*.1,.211,.43,1.18,2370.)
		elif sort==2 or sort==5:
			var split:=rng.randf_range(.024,.046)
			_piece("fracture%d"%[2,0,2][take],split,.045+take*.113,.247,.57,.87+take*.072,edge)
			_piece("chip4",.014,.117,.18,.28,.96,edge)
		else:
			_piece("fracture%d"%take,.012,.123,.208,.36,.91+take*.084,edge)
		_save(Bank.take("ice%d"%sort,take),-6.2)

	func _floor(take:int)->void:
		# Семь отдельных касаний. Включая короткий второй упор на носок.
		_begin(.326)
		_piece("boot%d"%take,.0,.0,.324,1.,1.,3120.)
		var cloth:=take%3
		_piece("fabric%d"%cloth,.003,[.195,.221,.018][cloth],.145,.048,1.09,2130.,.027)
		_save("floor%d"%take,[-9.6,-14.,-10.2,-8.7,-9.6,-7.8,-9.2][take])

	func _tool(id:int,take:int)->void:
		var length:float=[.128,.223,.275,.173,.264,.14,.302,.227,.332,.295][id]
		var body:float=[316.,242.,173.,395.,216.,131.,138.,221.,119.,103.][id]*rng.randf_range(.94,1.07)
		_begin(length)
		var strength:float=[.21,.31,.43,.34,.39,.45,.17,.1,.19,.19][id]
		_knock(.002,body,strength,minf(length,.145),.46)
		match id:
			0:
				_piece("toy",.003,.271+take*.009,.103,.38,1.13+take*.093,1790.,.009)
				_piece("box%d"%(take%2),.002,.011,.11,.69,1.07+take*.053,1980.)
				_piece("press%d"%take,.0,.013,.081,.54,.88+take*.074,2510.)
			1,2:
				if id==1:_piece("scrape",.005,.177+take*.006,.207,.96,.91+take*.13,3600.)
				else:_piece("scoop",.0,.11,.251,1.1,.76+take*.079,2650.)
				_air(.0,length,170.,1850. if id==1 else 1340.,1.02,.21,1.64)
				_grit(.022,length*.77,17 if id==1 else 21,810.,.18)
				if id==2:_knock(.057,122.,.24,.131,.18)
			3,4:
				if id==3:_piece("lever",.004,.095,.102,.55,1.11,3690.)
				else:_piece("clamp",.0,.088,.149,.48,.86,1530.,.015)
				_mode(.001,.107,1318. if id==3 else 946.,.19,.018)
				_mode(.003,.091,2064. if id==3 else 1710.,.14,.01)
				_knock(rng.randf_range(.009,.019),body*.76,.27,.075,.65)
				_air(.021,.126,120.,870.,1.23,.26)
			5:
				_piece("jack",.0,.117,.084,.75,1.06,2190.)
				_knock(.018,251.,.46,.059,.75)
				_air(.022,.11,112.,1420.,1.85,.11)
			6,9:
				# Привод нагружен лишь до схода ледяной стружки.
				# Неровные касания кромок исключают треск метронома.
				_piece("drill" if id==6 else "rotor",.0,.077+take*.063,length-.002,.81,.74+take*.055,680.,.024)
				_air(.0,length,68.,765.,1.92,.14,1.46)
				_air(.006,length*.88,470.,2390.,.69,.17,1.31)
				_grit(.022,length*.8,15,710.,.18)
				_piece("chip4",.016,.031+take*.029,.212,.35,.76+take*.11,2530.)
			7:
				_piece("jet",.001,.017,.201,.91,.84,2160.,.026)
				_air(.004,length,490.,2480.,1.68,.22,1.17)
				_air(.022,length*.78,195.,1190.,1.5,.34,1.41)
			8:
				_piece("sonic",.0,.012,.235,.63,1.37,1360.,.006)
				_mode(.009,.239,92.,.21,.34)
				_air(.0,.296,65.,862.,2.62,.21,1.38)
				_grit(.035,.157,9,1000.,.32)
		# У лёгкой лопатки небольшая упругость пластика слышна
		# и рядом с мотором. Пиковый уровень щелчка остаётся прежним.
		_save(Bank.take(Bank.TOOLS[id],take),-6.5,1,1.94 if id==0 else .81)

	func _motion(id:int,take:int)->void:
		var span:=Mining.duration(id,false)*.4
		_begin(span)
		# У ручных инструментов слышны рукавица и взмах воздуха.
		# У привода под нагрузкой появляется короткая низкая вибрация.
		var drift:=rng.randf_range(.85,1.17)
		_air(.0,span,86.,(670.+id*36.)*drift,.87,.56*drift,.32)
		_piece("fabric%d"%take,.0,[.168,.171,.011][take],span,.69,.89*drift,1800.,span*.15)
		if id>=5 and id!=7:
			_piece("rotor",span*.18,.12+take*.046,span*.82,.71,.88*drift,610.,span*.24)
		_save(Bank.take("swing%d"%id,take),-9.)
		if take!=0:return
		_begin(.23)
		_air(.006,.197,112.,1150.+id*74.,1.62,.21,1.34)
		_grit(.006,.139,15+id,559.+id*48.,.36)
		_knock(.038,266.-id*14.,.37,.11,.41)
		_piece("chip4",.027,.023+id*.015,.174,.47,1.14,2720.)
		_save("second%d"%id,-9.6)

	func _controls()->void:
		for take in 3:
			_begin(.089)
			_piece("press%d"%take,.0,.013,.087,1.,1.18,2370.)
			_knock(.006,473.+take*29.,.24,.061,.4)
			_save(Bank.take("button",take),-10.)
			_begin(.142)
			_piece("latch%d"%take,.0,.0,.141,1.,1.1,2620.)
			_knock(.047,263.+take*22.,.28,.074,.39)
			_save(Bank.take("toggle",take),-10.)
			_begin(.17)
			_piece("fabric%d"%take,.0,[.18,.213,.02][take],.118,.45,1.32,2150.,.01)
			_piece("box%d"%(take%2),.034,.015,.132,.88,1.22,3010.)
			_knock(.049,277.+take*19.,.36,.097,.9)
			_save(Bank.take("engage",take),-9.)
		_begin(.265)
		_knock(.0,132.,.82,.16,.28)
		_piece("box0",.003,.009,.165,.71,.83,2170.)
		_air(.019,.181,140.,1750.,2.23,.26,1.58)
		_knock(.083,245.,.32,.081,.62)
		_save("install",-9.)
		_begin(.209)
		_piece("fabric2",.0,.017,.201,.88,.93,1880.,.01)
		_air(.0,.201,183.,1160.,1.59,.4,.77)
		_save("cloth",-9.)
		# Касса и окончание работы различаются металлом жетона
		# и коротким закрытием защёлки.
		_begin(.213)
		for p in [.0,.055]:
			_knock(p,546.,.59,.061,1.12)
			_mode(p,.118,1634.,.33,.012)
			_mode(p,.092,2450.,.22,.014)
		_save("coin",-8.)
		_begin(.302)
		_air(.0,.275,128.,1484.,1.7,.28,1.7)
		_knock(.005,176.,.77,.165,.49)
		_knock(.072,401.,.48,.139,.85)
		_piece("latch1",.055,.0,.152,.59,1.03,2260.)
		_mode(.078,.132,1109.,.22,.02)
		_save("latched",-7.)
		_begin(.182)
		_air(.0,.178,390.,2780.,2.2,.11,1.67)
		_air(.021,.148,124.,916.,3.43,.22,1.14)
		_knock(.001,271.,.23,.075,.49)
		_save("steam",-6.)

	func _cable()->void:
		for key in ["cast","sling","release"]:
			var duration:=.267 if key=="sling" else .18
			_begin(duration)
			_knock(.002,206. if key=="cast" else 342.,.49,.079,.76)
			_air(.0,duration,144.,1513.,3.23,.26,1.1)
			_piece("scrape",.005,.177,.138,.72,1.28,2410.)
			_air(.009,duration*.68,440.,2926.,.89,.43,.75)
			if key=="release":_knock(.042,277.,.34,.097,.57)
			_save("winch_"+key,-4.5)
		for key in ["bite","magnet","hammer","lock","step"]:
			var hz:float={"bite":282.,"magnet":162.,"hammer":126.,"lock":376.,"step":207.}[key]
			_begin(.195)
			_knock(.0,hz,.72,.126,.89)
			_piece("latch0" if key=="lock" else "latch2",.0,.003,.137,.54,.8+hz*.0011,2130.)
			if key=="magnet":_mode(.009,.17,315.,.43,.09)
			elif key=="bite":_piece("chip3",.006,.0,.143,.61,.78,3410.)
			else:_knock(.046,hz*1.6,.47,.091,.72)
			_air(.005,.147,112.,1480.,1.62,.26,1.41)
			_save("winch_"+key,-5.)
		_begin(.14)
		_piece("rotor",.0,.197,.139,.55,1.11,605.,.018)
		_air(.0,.126,147.,964.,1.68,.19,1.12)
		_piece("press0",.009,.008,.083,.32,.71,1950.)
		_knock(.041,206.,.16,.082,.42)
		_save("winch_drive",-4.)

	func build()->Bank:
		rng.seed=4176207
		var raw:Bank=load("res://tests/field_listen/field_sources.res")
		for key in raw.voices:sources[key]=raw.voices[key].data
		for take in 3:
			for i in 6:_ice(i,take)
			for i in 10:_tool(i,take)
			for i in 10:_motion(i,take)
			_begin(.352)
			_piece("fracture%d"%take,.042,[.216,.247,.342][take],.305,.84,.83+take*.08,3060.,.014)
			_piece("chip4",.053,.018+take*.072,.218,.36,1.07,3530.,.008)
			_grit(.042,.163,7,1083.,.12)
			_save(Bank.take("shards",take),-8.3)
		for i in 7:_floor(i)
		_controls()
		_cable()
		_cycle("motor")
		_cycle("belt")
		return library
