extends SceneTree
## Исходник отдельного шума хода для главного меню. Колёса возбуждают
## резонансы рельса и тележки. Семь вагонов образуют бесшовную петлю.
const RATE=24000
const CARS=7
const PERIOD=1.86
const SIZE=int(RATE*CARS*PERIOD)
var rng:=RandomNumberGenerator.new()
var signal_out:=PackedFloat32Array()
var strikes:=PackedFloat32Array()

func _initialize() -> void:
	rng.seed=40128
	strikes.resize(SIZE)
	signal_out.resize(SIZE)
	# На каждом вагоне две тележки, по две оси на каждой.
	for car in CARS:
		var pressure:=rng.randf_range(.8,1.14)
		for pair in [0.,1.211]:
			for axle in [0.,.229]:
				var at:float=car*PERIOD+pair+axle+rng.randf_range(-.011,.011)
				var level:=rng.randf_range(.83,1.06)*pressure
				_impact(at,level)
				_impact(at+.028,level*.27)
	# Глухой гул снизу, вибрация обшивки, шуршание и стыки рельсов.
	_noise(51.,20.,.71,.55)
	_noise(94.,45.,1.,.48)
	_noise(146.,24.,.39,1.52)
	_noise(278.,110.,.34,1.)
	_noise(490.,71.,.14,.61)
	_noise(860.,112.,.09,.61)
	_noise(1510.,420.,.10,.35)
	_noise(2940.,1700.,.094,.25)
	_write()

func _impact(at:float,strength:float) -> void:
	var start:=roundi(at*RATE)
	var tuning:=rng.randf_range(.947,1.07)
	for i in roundi(.34*RATE):
		var t:=float(i)/RATE
		var ix:=posmod(start+i,SIZE)
		var pulse:=smoothstep(0.,.0028,t)
		var angle:=TAU*t*tuning
		var hit:=sin(angle*(128.-37.*t))*exp(-t*27.)*2.7
		hit+=sin(angle*223.)*exp(-t*35.)*1.6
		hit+=sin(angle*503.)*exp(-t*19.)*.5
		hit+=sin(angle*1125.)*exp(-t*35.)*.32
		hit+=sin(angle*2474.)*exp(-t*65.)*.12
		hit+=rng.randf_range(-1.,1.)*exp(-t*84.)*.82
		signal_out[ix]+=strength*pulse*hit
		strikes[ix]+=strength*pulse*exp(-t*16.)

func _noise(hz:float,band:float,level:float,attack:float) -> void:
	# Фильтр второго порядка прогревается хвостом этой же записи.
	var r:=exp(-PI*band/RATE)
	var pole:=2.*r*cos(TAU*hz/RATE)
	var tail:=-r*r
	var current:=0.
	var last:=0.
	var raw:=PackedFloat32Array()
	var body:=PackedFloat32Array()
	raw.resize(SIZE)
	body.resize(SIZE)
	for i in SIZE: raw[i]=rng.randf_range(-1.,1.)
	var energy:=0.
	for i in range(-RATE,SIZE):
		var y:=raw[i]+pole*current+tail*last
		last=current
		current=y
		if i<0: continue
		body[i]=current
		energy+=current*current
	var weight:=level*sqrt(SIZE/energy)
	var phase:=rng.randf_range(0.,TAU)
	for i in SIZE:
		var theta:=TAU*float(i)/SIZE
		var rolling:=1.+.13*sin(3.*theta+phase)+.085*sin(7.*theta+phase)+.060*sin(19.*theta-phase)
		signal_out[i]+=body[i]*weight*(rolling+attack*strikes[i])

func _write() -> void:
	var data:=PackedByteArray()
	data.resize(SIZE*2)
	var peak:=0.
	var energy:=0.
	for i in SIZE:
		var y:=.55*tanh(signal_out[i]*.139)
		data.encode_s16(i*2,roundi(y*32767.))
		peak=maxf(peak,absf(y))
		energy+=y*y
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=RATE
	wav.data=data
	wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin=0
	wav.loop_end=SIZE
	var err:=wav.save_to_wav("user://field_rail.wav")
	if err==OK and "bake" in OS.get_cmdline_user_args():
		err=ResourceSaver.save(wav,"res://audio/railbed.res",ResourceSaver.FLAG_COMPRESS)
	print("Состав %.2f с · пик %.1f дБ · среднее %.1f дБ" % [wav.get_length(),linear_to_db(peak),linear_to_db(sqrt(energy/SIZE))])
	quit(0 if err==OK else 2)
