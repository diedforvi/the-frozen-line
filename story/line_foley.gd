extends RefCounted
## Механика планшета. До первого прослушивания не создаёт ни потоков,
## ни проигрывателей. Обе ленты № 383 укладываются в один стереопоток.
const W=preload("res://core/line_work.gd")
const RATE:=16000
const SCAN:=200.
const WIDTH:=710.
const TRACK_STEP:=28.
const MESSAGE_END:=575.
const ALIAS:="__line_instrument"
const SCENES=["horn","kettle","phone","unplug","lights","echo","glass","shovel","motion","rewind"]
var _audio
var _player:AudioStreamPlayer
var _current:AudioStreamWAV
var _cache:={}
var _bases:={}
var _offset:={}

## Штатный пул эффектов отвечает за громкость, заглушение и паузу.
func bind(mixer)->void:
	stop()
	_audio=mixer

## При смене страницы убирается только наш голос, даже если его место
## уже успел занять другой щелчок или шум мира.
func stop()->void:
	if is_instance_valid(_player) and _player.stream==_current:
		_player.stop()
		_player.stream=null
	_player=null
	_current=null

## Начать эпизод. У телеграфиста автоматическая передача только по повтору.
func play(k:String,x:int=0,repeat:bool=false)->void:
	stop()
	if k in SCENES or (k=="telegraph" and repeat):_play(k,x)

## После открытия плёнки или ручки продолжаем звук с видимого кадра.
func resume_motion(t:float,scene:="motion")->void:
	if not is_instance_valid(_player) or _player.stream!=_current or _current!=_cache.get(scene):return
	if not is_finite(t) or t>=_current.get_length():
		stop()
	elif t>0. and _player.playing:
		_player.seek(t)

## Индивидуальная посылка телеграфа либо удар по трубе.
func press(k:String,symbol:int)->void:
	if k not in ["telegraph","knock"] or symbol not in [0,1]:return
	stop()
	_play(("key" if k=="telegraph" else "pipe")+str(symbol))

## Храповик и протяжка на одно деление.
func step(direction:int)->void:
	stop()
	_play("back" if direction<0 else "forward")

func _play(k:String,x:int=0)->void:
	if not is_instance_valid(_audio) or _audio.disabled or _audio.prefs.get("sound",.0)<=.001:return
	_current=clip(k,x)
	if _current==null:return
	_audio.bank[ALIAS]=_current
	_player=_audio.play(ALIAS)
	_audio.bank.erase(ALIAS)

static func _blank(seconds:float)->PackedFloat32Array:
	var a:=PackedFloat32Array()
	a.resize(roundi(seconds*RATE))
	return a

static func _put(a:PackedFloat32Array,b:PackedFloat32Array,start:float,level:float=1.)->void:
	var at:=roundi(start*RATE)
	for i in mini(b.size(),a.size()-at):a[at+i]+=b[i]*level

static func _rng(key:int)->RandomNumberGenerator:
	var rand:=RandomNumberGenerator.new()
	rand.seed=key
	return rand

# Изгиб листа или полой трубы. У каждой моды своя частота и время
# затухания. Резонансы не кратны друг другу. Прокладка гасит верх.
static func _strike(modes:Array,life:float,noise:float,seed_id:int,soft:=false)->PackedFloat32Array:
	var a:=_blank(life)
	var rand:=_rng(seed_id)
	for mode in modes:
		var step:float=TAU*mode[0]/RATE
		var decay:=exp(-1./(RATE*mode[2]))
		var phase:=rand.randf_range(-.94,.94)
		var gain:float=mode[1]
		for i in a.size():
			a[i]+=gain*sin(phase)
			gain*=decay
			phase+=step
			if gain<.00012:break
	var low:=.0
	for i in a.size():
		var t:=float(i)/RATE
		var air:=rand.randf_range(-1.,1.)
		low+=.27*(air-low)
		var tap:=low if soft else air-low*.76
		a[i]=(a[i]+noise*tap*exp(-t/(.009 if soft else .0028)))*smoothstep(.0,.0013 if soft else .00036,t)*(1.-smoothstep(life*.68,life,t))
	return a

# Сжатые записи этой игры читаем только по запросу как PCM через
# отдельный декодер. Ни один фрагмент не проигрывается на системный выход.
static func _part(name:String,at:float,length:float,speed:float=1.)->PackedFloat32Array:
	var recording:AudioStreamWAV=load("res://audio/"+name+".wav")
	return _read(recording,at,length,speed)

static func _contact(name:String,speed:=1.)->PackedFloat32Array:
	var bank:Resource=preload("res://audio/foley/scene_contacts.res")
	var recording:AudioStreamWAV=bank.get_meta("clips")[name]
	return _read(recording,.0,recording.get_length()/speed,speed)

static func _read(recording:AudioStreamWAV,at:float,length:float,speed:float)->PackedFloat32Array:
	var playback:=recording.instantiate_playback()
	playback.start(at)
	var data:=playback.mix_audio(AudioServer.get_mix_rate()*speed/RATE,roundi(length*RATE))
	playback.stop()
	var a:=_blank(length)
	var fade:=mini(300,a.size()/5)
	for i in mini(a.size(),data.size()):
		var end:=smoothstep(.0,fade,float(a.size()-i-1)) if i>=a.size()-fade else 1.
		a[i]=data[i].x*minf(1.,i*.067)*end
	return a

# Свисток чайника набирает давление с лёгким дребезгом клапана.
static func _whistle(duration:float)->PackedFloat32Array:
	var a:=_blank(duration)
	var rand:=_rng(817)
	var p:=.0
	var q:=.0
	var fast:=.0
	var slow:=.0
	var drift:=.0
	for i in a.size():
		var t:=float(i)/RATE
		var white:=rand.randf_range(-1.,1.)
		fast+=.88*(white-fast)
		slow+=.26*(white-slow)
		drift+=.009*(white-drift)
		var flow:=smoothstep(.0,minf(.085,duration*.34),t)
		var tail:=smoothstep(duration-minf(.086,duration*.22),duration,t)
		var flutter:=sin(t*57.)+sin(t*178.+.65)*.4
		var pitch:=1440.+297.*flow+95.*t/duration-169.*tail+21.*flutter+238.*drift
		p+=TAU*pitch/RATE
		q+=TAU*(pitch*.993-9.*flutter)/RATE
		var hiss:=fast-slow
		var valve:=smoothstep(.006,.025,t)*(.89+.07*flutter+.32*drift)
		var value:=.079*hiss+valve*(.117*sin(p+.216*hiss)+.021*sin(2.*p)+.025*sin(q))
		var envelope:=smoothstep(.0,minf(.029,duration*.17),t)*(1.-tail)
		a[i]=value*envelope
	_put(a,_part("kettle",.308,duration,1.52),.0,.22)
	return a

static func _source(horn:bool)->PackedFloat32Array:
	var a:=_blank(WIDTH/SCAN)
	if horn:
		_put(a,_part("horn",.393,124./SCAN),196./SCAN,.65)
	else:
		for span in [[196.,24.],[288.,90.]]:
			_put(a,_whistle(span[1]/SCAN),span[0]/SCAN)
		# Удар ободом, затем отскоки через 240, 160 и 100 мс.
		# Одна крышка сохраняет частоты резонансов при каждом отскоке.
		var rim:=_strike([[281.,.064,.017],[687.,.084,.0434],[1286.,.10,.0532],
			[1885.,.099,.0322],[3229.,.074,.0245],[4621.,.067,.0287]],.141,.255,144)
		var floor_hit:=_part("clamp",.142,.115,.77)
		_put(floor_hit,_part("shards",.155,.09,1.33),.002,1.17)
		_put(floor_hit,_part("lever",.126,.07,.95),.0,.57)
		for j in 4:
			var size:float=[14.,11.,8.,5.][j]/SCAN
			var start:float=[450.,498.,530.,550.][j]/SCAN
			var gain:float=[1.,.71,.48,.31][j]
			var n:=roundi((size+.045)*RATE)
			var at:=roundi(start*RATE)
			var contact:=roundi(.39*size*RATE)
			for i in n:
				var dry:=1.-smoothstep(.42*n,n,i)
				var v:=rim[i]*.79+floor_hit[i]*.56
				if i>=contact:v+=rim[i-contact]*.24
				a[at+i]+=v*gain*dry
		# На ленте после звона остаётся шорох. Первая дорожка
		# обрывается раньше, автоматически выравнивать их нельзя.
		_put(a,_contact("sleeve",.84),2.887,.162)
	return a

# Первый микрофон ближе к левому краю, дальний уже по полосе.
# На нуле фазы складываются. В моно остаются все шесть событий.
static func _stereo(src:PackedFloat32Array,x:int,horn:bool)->AudioStreamWAV:
	var shift:=roundi(x*TRACK_STEP*RATE/SCAN)
	var out:=PackedByteArray()
	out.resize(src.size()*4)
	out.fill(0)
	var filtered:=.0
	var from:=roundi(.98*RATE)+mini(shift,0)
	var to:=mini(src.size(),roundi((1.61 if horn else WIDTH/SCAN)*RATE)+maxi(shift,0))
	var end:=roundi(MESSAGE_END*RATE/SCAN)
	for i in range(from,to):
		var v:=src[i] if horn or i<end else .0
		var j:=i-shift
		var delayed:=src[j] if j>=0 and j<src.size() else .0
		filtered+=.68*(delayed-filtered)
		var gain:=32767.*minf(1.,(to-1-i)/142.)
		out.encode_s16(i*4,roundi(gain*(.87*v+.24*filtered)))
		out.encode_s16(i*4+2,roundi(gain*(.23*v+.91*filtered)))
	return _stream(out,true)

static func _key(long_press:bool)->PackedFloat32Array:
	var span:=.208 if long_press else .072
	var a:=_blank(span+.070)
	var click:=_strike([[346.,.14,.011],[1360.,.115,.008],[2785.,.077,.005],[3965.,.054,.004]],.049,.239,810)
	var release:=_strike([[490.,.117,.012],[1760.,.081,.01],[3019.,.073,.006]],.063,.151,834)
	_put(a,click,.0,.68)
	_put(a,release,span,.71)
	_put(a,_part("lever",.125,.064,1.14),.0,1.03)
	_put(a,_part("lever",.219,.044,1.39),span,.76)
	var rand:=_rng(311)
	var spark:=.0
	for i in int(span*RATE):
		var t:=float(i)/RATE
		spark+=.41*(rand.randf_range(-1.,1.)-spark)
		var buzz:=.037*(sin(4221.*t+spark*.34)+.18*sin(8402.*t))+.044*spark
		a[i]+=buzz*smoothstep(.0,.011,t)*(1.-smoothstep(span-.006,span,t))
	return a

static func _pipe(other:bool)->PackedFloat32Array:
	var f:=1.013 if other else 1.
	var a:=_strike([[208.,.076,.05],[433.*f,.083,.086],[855.*f,.051,.056],[1472.,.052,.059],[2479.*f,.038,.029]],.36,.133,407 if other else 404)
	_put(a,_part("lever",.127,.16,.87 if other else .92),.0,.72)
	_put(a,_part("clamp",.151,.18,.77 if other else .81),.0,.65)
	return a

static func _ratchet(reverse:bool)->PackedFloat32Array:
	var a:=_blank(.148)
	var rand:=_rng(5312 if reverse else 5377)
	var clack:=_strike([[510.,.087,.01],[1920.,.064,.012],[3609.,.045,.007]],.048,.193,5701)
	_put(a,_part("lever",.122,.145,1.6 if reverse else 1.81),.0,.65)
	_put(a,_part("shards",.133,.125,.86 if reverse else .98),.0,.47)
	var low:=.0
	for i in a.size():
		var t:=float(i)/RATE
		var v:=rand.randf_range(-1.,1.)
		low+=.33*(v-low)
		a[i]+=.046*(v-low)*smoothstep(.0,.026,t)*(1.-smoothstep(.058,.136,t))
	for j in 4:
		var k:=3-j if reverse else j
		_put(a,clack,[.0,.019,.046,.09][j],[.9,.45,.28,.59][k])
	return a

static func _pcm(source:PackedFloat32Array)->PackedByteArray:
	var out:=PackedByteArray()
	out.resize(source.size()*2)
	for i in source.size():out.encode_s16(i*2,roundi(source[i]*32767.))
	return out

static func _projector()->AudioStreamWAV:
	# Десять оборотов прижимного барабана. Сдвоенный удар в каждом
	# окне и лёгкое биение колеса слышны даже на маленьком динамике.
	var cycle:=_blank(.95)
	var rand:=_rng(22)
	var low:=.0
	for i in cycle.size():
		var t:=float(i)/RATE
		low+=.178*(rand.randf_range(-1.,1.)-low)
		var hum:=.017*sin(TAU*116.*t)+.011*sin(TAU*233.*t+.37)+.007*sin(TAU*78.*t)
		cycle[i]=(hum+low*.060)*smoothstep(.0,.005,t)*(1.-smoothstep(.94,.95,t))
	var clack:=_strike([[435.,.083,.011],[967.,.047,.005],[1930.,.034,.009]],.031,.126,655)
	var sprocket:=_strike([[681.,.031,.012],[2570.,.029,.005]],.024,.068,797)
	for j in 17:
		var at:=j*.95/17.+rand.randf_range(.001,.0035)
		_put(cycle,clack,at,rand.randf_range(.59,1.))
		_put(cycle,sprocket,at+.019,rand.randf_range(.58,.93))
	# Кодируем повторяющийся участок только один раз.
	var dry:=_pcm(cycle)
	var first:=cycle.duplicate()
	_put(first,_ratchet(false),.0)
	var film:=_pcm(first)
	for j in 4:film.append_array(dry)
	var crossing:=cycle.duplicate()
	crossing.append_array(cycle)
	_put(crossing,_part("horn",.392,1.62),5.-5.*.95,.60)
	film.append_array(_pcm(crossing))
	for j in 2:film.append_array(dry)
	_put(cycle,_ratchet(true),.8,.8)
	film.append_array(_pcm(cycle))
	return _stream(film,false)

static func _mono(k:String)->PackedFloat32Array:
	match k:
		"phone":
			var a:=_blank(2.4)
			_put(a,_contact("handset",.93),.09,.41)
			_put(a,_contact("mitten",.89),.51,.189)
			_put(a,_contact("sleeve",1.14),.874,.244)
			_put(a,_contact("thump",.73),1.252,.344)
			return a
		"key0","key1":return _key(k=="key1")
		"pipe0","pipe1":return _pipe(k=="pipe1")
		"telegraph","unplug","lights":
			var both:=k=="unplug"
			var a:=_blank(2.62)
			var taps:=[_key(false),_key(true)]
			for j in W.SIGNAL.length():
				var hit:PackedFloat32Array=taps[int(W.SIGNAL[j])]
				var at:float=(.105 if both else .0)+j*(.49 if k=="telegraph" else .43)
				_put(a,hit,at,.66 if k=="lights" else .96)
				if both:_put(a,hit,at+.30,.56)
			return a
		"echo":
			var a:=_blank(2.6)
			var reply:=_pipe(true)
			for at in [.18,.55,1.56,1.88,2.2]:
				_put(a,reply,at,.74)
				_put(a,reply,at+.056,.19)
			return a
		"glass":
			var a:=_blank(.71)
			var palm:=_strike([[157.,.173,.045],[318.,.092,.047],[873.,.037,.053],[1484.,.026,.041]],.23,.166,36,true)
			_put(a,palm,.35,.84)
			_put(a,palm,.371,.29)
			_put(a,_part("lever",.12,.166,.68),.35,.76)
			return a
		"shovel":
			var a:=_blank(1.81)
			var tap:=_strike([[476.,.071,.034],[1603.,.091,.082],[2870.,.053,.052],[3674.,.064,.104]],.38,.175,654)
			_put(tap,_part("shards",.152,.14,1.13),.0,.77)
			_put(tap,_part("lever",.13,.124,1.58),.0,.54)
			_put(a,tap,.58,.88)
			_put(a,tap,1.36)
			return a
		"rewind","back","forward":return _ratchet(k!="forward")
	return PackedFloat32Array()

static func _stream(data:PackedByteArray,stereo:bool)->AudioStreamWAV:
	var sound:=AudioStreamWAV.new()
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate=RATE
	sound.stereo=stereo
	sound.data=data
	return sound

## Собираем материал только по запросу. Сохраняем один сдвиг на прибор.
func clip(k:String,x:int=0)->AudioStreamWAV:
	var wire:=k in ["horn","kettle"]
	var shift:=clampi(x,-5,5) if wire else 0
	if _cache.has(k) and _offset.get(k,0)==shift:return _cache[k]
	if wire:
		if not _bases.has(k):_bases[k]=_source(k=="horn")
		_offset[k]=shift
		_cache[k]=_stereo(_bases[k],shift,k=="horn")
	elif k=="motion":_cache[k]=_projector()
	else:
		var source:=_mono(k)
		if source.is_empty():return null
		_cache[k]=_stream(_pcm(source),false)
	return _cache[k]
