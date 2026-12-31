extends Node

const THEMES=["station","forest","aurora"]
# Исходные записи: −22,1, −24,2 и −21,6 LUFS. Приводим к −27,1 LUFS
# до пользовательского регулятора, сохраняя внутреннюю динамику музыки.
const TRACK_GAIN=[-5.,-2.9,-5.5]
const BREAK_MIN=21.
const BREAK_MAX=38.
const IMPACT_GAIN=[1.6,2.4,.4,1.3,1.35,1.1,1.45,0.,0.,1.4]
const IMPACT_FOCUS=[5.7,6.3,4.2,5.7,5.9,5.7,5.6,4.2,3.8,5.7]
const SWING_DB=[-18.2,-17.8,-18.3,-17.5,-16.2,-16.7,-14.5,-16.1,-17.3,-14.6]
const SECOND_DB=[-10.7,-14.5,-12.1,-11.1,-12.6,-11.5,-12.7,-15.,-15.6,-13.1]
# Звук инструмента, высота, дБ, первая из двух фактур льда, начало в секундах
# исходной записи. Контакт в анимации уже наступил при вызове hit().
# Сдвиг до тихого перехода через ноль сохраняет атаку и убирает вступление.
const TOOL_SOUNDS=[
	["toy",1.34,3.5,0,.275500],["scrape",1.10,18.,2,.046281],
	["scoop",.72,6.5,1,.118906],["lever",1.15,-6.,2,.094031],
	["clamp",.79,-2.,3,0.],["jack",1.10,-2.5,4,.109344],
	["drill",1.10,-9.,5,.074031],["jet",1.35,-12.5,1,0.],
	["sonic",1.15,-10.,3,.019437],["rotor",.88,-10.,5,0.]
]
const ICE_START=[.024156,.027688,.024438,.026031,.024500,.024969]
const ICE_PITCH=[1.02,.92,1.12,1.28,.79,1.43]
const ICE_GAIN=[-1.,.5,-1.,-2.,-.5,0.]
const CUES={
	"winch_cast":["winch_cast",1.,-9.],"winch_bite":["winch_bite",1.,-7.5],
	"winch_magnet":["winch_magnet",1.,-9.],"winch_hammer":["winch_hammer",1.,-9.5],
	"winch_drive":["winch_drive",.94,-14.5],"winch_fast":["winch_drive",1.17,-15.],
	"winch_rapid":["winch_drive",1.44,-15.6],"winch_lock":["winch_lock",1.,-8.5],
	"winch_release":["winch_release",1.,-12.5],"winch_step":["winch_step",1.,-9.],
	"winch_sling":["winch_sling",1.,-9.5],
	"tap0":["lever",1.82,-8.],"tap1":["lever",.68,-7.],
	"station":["doorbell",1.,-6.4],"radio":["receiver",1.,-7.5],
	"buy":["chime",1.18,-10.],"sale":["chime",1.53,-14.],"done":["sonic",1.32,-3.],"loot":["chime",.90,-8.],
	"door":["door",1.,-3.],"close":["lock",1.,-3.],"secret":["door",.79,-7.],"horn":["horn",1.,-6.],
	"click":["lever",1.56,-8.],"tool":["clamp",1.25,-3.],"place":["lock",1.24,-6.],
	"jump":["scoop",1.4,-9.],"land":["step4",.7,-3.],"switch":["lever",.72,-6.],"miss":["scrape",1.34,8.,.046281]
}
var bank:Dictionary={}
var pool:Array=[]
var loops:Dictionary={}
var music:=AudioStreamPlayer.new()
var gap:=0.
var cursor:=0
var step_n:=0
var prefs:Dictionary={}
var track_idx:=0
var creak:=28.
var disabled:=false
var motor_tail:AudioStreamPlayer
var _fades:Dictionary={}
var _lead:Array[AudioStreamWAV]=[]
var _playlist:Array[int]=[]
var _radio:=RandomNumberGenerator.new()
var _ambient:Dictionary={}
var _silence:=0.
var _menu:=0.
var _dark:=false
var _focus_db:=0.
var _focus_goal:=0.
var _hold:=0.
var _sound_level:=0.
var _music_level:=0.
var _air_level:=0.
var _finished:=false
var _train_goal:=0.
var _train_gain:=0.

func setup(settings:Dictionary,mute:bool=false) -> void:
	prefs=settings
	disabled=mute
	if not music.get_parent(): add_child(music)
	set_process(not disabled)
	if disabled or not loops.is_empty(): return
	_sound_level=prefs.sound
	_music_level=prefs.music
	_air_level=prefs.ambient
	_radio.randomize()
	_effect_pool()
	for id in ["blizzard","kettle","belt","motor"]:
		var p:=AudioStreamPlayer.new()
		var res:AudioStreamWAV=load("res://audio/"+id+".wav")
		res.loop_mode=AudioStreamWAV.LOOP_FORWARD
		res.loop_begin=0
		res.loop_end=int(res.get_length()*res.mix_rate)
		p.stream=res
		p.volume_db=-65.
		loops[id]=p
		_ambient[id]=-65.
		add_child(p)
		p.play()
	# Длинный редкий скрип рельса тоже подчиняется громкости окружения.
	var rail:=AudioStreamPlayer.new()
	rail.stream=_fetch("lock")
	rail.volume_db=-96.
	loops["rail"]=rail
	_ambient["rail"]=-27.
	add_child(rail)
	var train:=AudioStreamPlayer.new()
	train.stream=preload("res://audio/railbed.res")
	train.volume_db=-96.
	loops["train"]=train
	_ambient["train"]=-96.
	add_child(train)
	music.finished.connect(_track_ended)
	_start_track(0)

func set_train_motion(amount:float) -> void:
	_train_goal=clampf(amount,0.,1.)

func _update_train(dt:float) -> void:
	# Остаток хода слышен ещё немного после смены сцены.
	# На стоянке лишний голос не занимает канал.
	var p:AudioStreamPlayer=loops.train
	var speed:=1.95 if _train_goal>_train_gain else 6.1
	_train_gain=lerpf(_train_gain,_train_goal,1.-exp(-dt*speed))
	if _train_gain<.001:
		_ambient.train=-96.
		if p.playing: p.stop()
		return
	p.pitch_scale=.82+.18*_train_gain
	_ambient.train=-16.4+linear_to_db(_train_gain)
	if not p.playing: p.play()

func _effect_pool() -> void:
	# Дополнительные голоса для осколков и шагов при непрерывной работе.
	for key in ["doorbell","receiver","ramp"]:
		bank[key]=load("res://audio/foley/"+key+".res")
	for i in 10:
		var clip:AudioStreamWAV=load("res://audio/foley/swing%d.res"%i)
		_lead.append(clip)
		bank["swing%d"%i]=clip
		bank["second%d"%i]=load("res://audio/foley/second%d.res"%i)
	for k in CUES: _fetch(CUES[k][0])
	for t in TOOL_SOUNDS: _fetch(t[0])
	for i in 6:
		_fetch("ice%d"%i)
		_fetch("step%d"%i)
	_fetch("shards")
	bank["steam"]=_vapour()
	for i in range(24):
		var player:=AudioStreamPlayer.new()
		add_child(player)
		pool.append(player)

func _vapour() -> AudioStreamWAV:
	# Небольшой выброс пара термопики. Плавные фронты гасят щелчок,
	# разность двух фильтров выделяет шипение над низким звуком клапана.
	var source:=RandomNumberGenerator.new()
	source.seed=54812
	var effect:=AudioStreamWAV.new()
	effect.mix_rate=32000
	effect.format=AudioStreamWAV.FORMAT_16_BITS
	var data:=PackedByteArray()
	var count:=9600
	data.resize(count*2)
	var low:=0.
	var high:=0.
	for i in count:
		var t:=float(i)/count
		var sample:=source.randf_range(-1.,1.)
		low+=(sample-low)*.22
		high+=(sample-high)*(.76-.21*t)
		var pressure:=smoothstep(.0,.049,t)*(1.-smoothstep(.21,1.,t))
		data.encode_s16(2*i,clampi(roundi((high-low)*pressure*26100.),-32768,32767))
	effect.data=data
	return effect

func _fetch(id:String) -> AudioStream:
	if not bank.has(id):
		if id.begins_with("winch_"):bank[id]=load("res://hands/baked/"+id+".res")
		else:bank[id]=load("res://audio/"+id+".wav")
	return bank[id]

func _start_track(id:int) -> void:
	if _playlist.is_empty(): _playlist.assign([0,1,2])
	_playlist.erase(id)
	track_idx=id
	_finished=false
	gap=0.
	music.stream=load("res://audio/"+THEMES[id]+".mp3")
	music.volume_db=-96.
	music.play()

func _track_ended() -> void:
	if disabled: return
	_finished=true
	gap=_radio.randf_range(BREAK_MIN,BREAK_MAX)

func _next_track() -> int:
	# Ночью приоритет у северного сияния. За круг играют все три записи.
	if _playlist.is_empty(): _playlist.assign([0,1,2])
	if _dark and track_idx!=2 and 2 in _playlist: return 2
	if not _dark and track_idx==0 and 1 in _playlist: return 1
	var i:=_radio.randi_range(0,_playlist.size()-1)
	if _playlist[i]==track_idx: i=(i+1)%_playlist.size()
	return _playlist[i]

func _emphasis(db:float,hold:float) -> void:
	# Повторное нажатие продлевает акцент без суммирования громкости.
	_focus_goal=maxf(_focus_goal,db)
	_hold=maxf(_hold,hold)

func _update_fx() -> void:
	# Нажатие на ползунок и щелчок интерфейса бывают в одном кадре.
	# Пересчитываем прежние голоса до запуска нового, особенно после нуля.
	if prefs.sound==_sound_level: return
	var adjust:=linear_to_db(maxf(.001,prefs.sound)/maxf(.001,_sound_level))
	for p in pool:
		if not p.playing: continue
		if prefs.sound<=.001 or _sound_level<=.001: p.stop()
		else: p.volume_db+=adjust
	_sound_level=prefs.sound

func play(id:String,pitch:float=1.,db:float=0.,offset:float=0.) -> AudioStreamPlayer:
	if disabled: return null
	_update_fx()
	if prefs.sound<=.001: return null
	for _i in range(pool.size()):
		if not pool[cursor].playing: break
		cursor=(cursor+1)%pool.size()
	var p:AudioStreamPlayer=pool[cursor]
	if p==motor_tail: motor_tail=null
	# Таймер старого хвоста не должен гасить уже переиспользованный голос.
	if _fades.has(p):
		var old:Tween=_fades[p]
		if old.is_valid(): old.kill()
		_fades.erase(p)
	p.stream=_fetch(id)
	p.pitch_scale=clampf(pitch,.25,3.)
	p.volume_db=db+linear_to_db(prefs.sound)
	p.play(offset)
	cursor=(cursor+1)%pool.size()
	return p

func cue(id:String) -> void:
	if disabled or prefs.sound<=.001: return
	if id in ["station","radio"]:
		_emphasis(4.4,1.96 if id=="radio" else 1.01)
	if id in ["loot","buy","door","secret","done","horn"]:
		_emphasis(3.2,.73 if id=="horn" else .18)
	if CUES.has(id):
		var c:Array=CUES[id]
		play(c[0],c[1],c[2],c[3] if c.size()>3 else 0.)

func step(inside:bool) -> void:
	step_n=(step_n+randi_range(1,4))%6
	if inside:
		play("lever",randf_range(.55,.78),-7.)
	else:
		play("step%d" % step_n,randf_range(.92,1.08),-5.)

func swing(id:int,seconds:float,alternate:bool,ramp:=false) -> void:
	# И размах, и прогрев привода заканчиваются к реальному моменту удара.
	# Длительность уже учитывает второй режим и ускорение от вагонного тока.
	if disabled or prefs.sound<=.001 or id<0 or id>=_lead.size(): return
	var ratio:=_lead[id].get_length()/maxf(.016,seconds*.4)
	var gain:float=SWING_DB[id]+randf_range(-.8,.4)
	if alternate:
		gain+=1.3 if ramp or id>=4 else .6
	_emphasis(IMPACT_FOCUS[id]*.42,seconds*.4)
	play("swing%d"%id,ratio,gain)

func hit(id:int,kg:float,kind:int,alternate:bool,ramp:=false) -> void:
	if disabled or prefs.sound<=.001: return
	var s=TOOL_SOUNDS[id]
	var gain:float=IMPACT_GAIN[id]
	_emphasis(IMPACT_FOCUS[id],.34 if id>=5 else .22)
	var jitter:=randf_range(.94,1.06)*(.86 if alternate else 1.)
	# При частых повторениях двигатель предыдущего удара затухает, а ледяная
	# крошка продолжает осыпаться. Это убирает наложение двух оборотов мотора.
	if motor_tail and motor_tail.playing:
		var tail:=create_tween()
		_fades[motor_tail]=tail
		tail.tween_property(motor_tail,"volume_db",-64.,.065)
	var voice:=play(s[0],s[1]*jitter,s[2]+gain,s[4])
	motor_tail=voice if id>=5 else null
	if alternate:
		var edge:bool=id==0 and ramp
		play("ramp" if edge else "second%d"%id,randf_range(.965,1.035),-13.6 if edge else SECOND_DB[id])
	if id==2:
		# Длинный шорох по краю ковша после короткого удара.
		play("scrape",.87*jitter,10.,.15)
	elif id==7:
		play("steam",jitter,-17.)
	var crunch:int=(s[3]+randi_range(0,1))%6
	var weight:=clampf(sqrt(maxf(0.,kg))*.32-1.,-1.,1.4)
	var db:float=(-12. if id<4 else -11.)+ICE_GAIN[crunch]+weight
	play("ice%d"%crunch,jitter*ICE_PITCH[kind],db+gain,ICE_START[crunch])
	if id>=4 or kg>32. or randf()<.25:
		get_tree().create_timer(.085).timeout.connect(func(): play("shards",jitter*1.12,-10.,.024531))

func _loop(id:String,gain:float,pitch:float,speed:float) -> void:
	var p:AudioStreamPlayer=loops[id]
	_ambient[id]=lerpf(_ambient[id],maxf(-72.,linear_to_db(gain)),speed)
	p.pitch_scale=lerpf(p.pitch_scale,pitch,speed)

func tick(dt:float,wind:float,inside:bool,engine:float,boiler:float,belt:float,dark:bool) -> void:
	if disabled: return
	_silence=0.
	_dark=dark
	var k:=1.-exp(-dt*5.)
	creak-=dt
	if creak<=0.:
		loops.rail.pitch_scale=_radio.randf_range(.36,.58)
		loops.rail.play()
		creak=_radio.randf_range(32.,102.)
	_loop("blizzard",(.29+wind*.38)*(.21 if inside else 1.),.82+wind*.34,k)
	_loop("motor",.57 if engine>=0. else 0.,.61+maxf(0.,engine)*.74,k)
	_loop("kettle",.62*boiler,.96,k)
	_loop("belt",.58*belt,.91,k)

func _process(dt:float) -> void:
	if disabled or loops.is_empty(): return
	# В меню мир перестаёт вызывать tick. Отдельно ведём переходы радио
	# и ползунки, плавно гасим технику и оставляем тихий фон ветра.
	_silence+=dt
	var target:=1. if _silence>.12 else 0.
	_menu=lerpf(_menu,target,1.-exp(-dt*5.7))
	_hold=maxf(0.,_hold-dt)
	if _hold<=0.: _focus_goal=0.
	var speed:=83. if _focus_goal>_focus_db else 2.8
	_focus_db=lerpf(_focus_db,_focus_goal,1.-exp(-dt*speed))
	var response:=1.-exp(-dt*25.)
	_music_level=lerpf(_music_level,prefs.music,response)
	_air_level=lerpf(_air_level,prefs.ambient,response)
	_update_fx()
	_update_train(dt)
	for id in loops:
		var p:AudioStreamPlayer=loops[id]
		var wind:bool=id=="blizzard"
		var quiet:=_menu*(10. if wind else 78.)
		var focus:=_focus_db*(.69 if wind else .90)
		p.volume_db=maxf(-96.,_ambient[id]+linear_to_db(_air_level)-quiet-focus)
	if _finished:
		gap-=dt
		if gap<=0.: _start_track(_next_track())
	elif music.playing:
		var pos:=music.get_playback_position()
		var remaining:=music.stream.get_length()-pos
		var fade:=smoothstep(0.,2.15,pos)*smoothstep(0.,3.45,remaining)
		var volume:float=linear_to_db(_music_level*fade)+TRACK_GAIN[track_idx]
		music.volume_db=maxf(-96.,volume-_focus_db-_menu*3.4)

