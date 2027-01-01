extends SceneTree
## Монтаж шумов предметов для постановочных сцен. Короткие фрагменты
## исходников остаются в tests/. В игре загружается только готовый банк.
const RATE:=48000
const PATH:="res://audio/foley/scene_contacts.res"
const SOURCE:="res://tests/scene_sources.res"
# Время обрезки в секундах. Имена в исходных материалах для разработчика.
const CUT:={
	"paperA":{"sheet":[.587,1.396],"touch":[1.487,1.668],"finger":[2.123,2.822],
		"crease":[2.971,3.407],"spine":[4.661,5.117]},
	"hoodA":{"release":[.138,.334],"button":[.396,.557],"hood":[2.657,3.017]},
	"clothA":{"wool":[.364,1.189],"arm":[1.35,2.172],"fold":[2.333,2.988]},
	"wireA":{"phone":[.22,.557],"hook":[.584,.753],"insert":[2.716,3.082]},
	"switchA":{"snap":[.301,.478],"flip":[1.965,2.184],"pin":[3.871,4.105]},
	"caseA":{"cup":[.265,.609],"tuck":[2.797,3.054],"tins":[3.97,4.702]},
	"tin":{"lid":[.467,.952],"friction":[1.481,2.218]},
	"cabinet":{"bolt":[.775,1.314],"clasp":[1.07,1.314]},
	"crust":{"wipe":[.215,.715],"frost":[2.64,3.407]},
	"breaker":{"switch":[.39,.86],"click":[3.197,3.556],"break":[3.551,3.899]},
	"timber":{"board":[.393,.716],"seat":[.811,.992],"wedge":[2.929,3.226]},
	"winch":{"crank":[.214,1.724],"notch":[1.381,1.664],"cog":[.544,.789]},
	"iris":{"focus":[.29,.631],"lens":[1.047,1.429],"camera2":[3.103,3.572]},
	"valve":{"handle":[.646,.946]},
	"sack":{"glide":[.301,1.474],"load":[1.872,2.369]},
	"dial":{"gear":[.461,1.004],"select":[2.682,3.02],"route":[4.49,5.08]},
}
var wave:=PackedFloat32Array()
var clips:={}
var sources:={}
var r:=RandomNumberGenerator.new()

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()==2 and args[0]=="sources":
		if not _trim(args[1]):
			quit(2)
			return
	elif not ResourceLoader.exists(SOURCE):
		printerr("Не хватает записей предметов")
		quit(2)
		return
	sources=load(SOURCE).get_meta("clips")
	r.seed=4820127
	_camera()
	_paper()
	_film()
	_controls()
	_wire()
	_freight()
	_dials()
	_small_parts()
	_spur()
	if "verify" in args:
		var saved:Dictionary=load(PATH).get_meta("clips")
		var ok:=clips.size()==saved.size()
		for key in clips:
			if not saved.has(key) or saved[key].data!=clips[key].data or saved[key].mix_rate!=RATE or saved[key].stereo:
				printerr("Расхождение ",key)
				ok=false
		print("Сверено записей ",clips.size()," · совпадение ",ok)
		quit(0 if ok else 1)
		return
	var code:=_save(PATH,clips,"Шумы предметов")
	print("Собрано звуков ",clips.size()," · код ",code)
	quit(0 if code==OK else 2)

func _save(path:String,data:Dictionary,label:String)->int:
	var bank:=Resource.new()
	bank.set_meta("clips",data)
	bank.resource_name=label
	return ResourceSaver.save(bank,path,ResourceSaver.FLAG_COMPRESS)

func _trim(base:String)->bool:
	var fragments:={}
	for file in CUT:
		var sound:=AudioStreamWAV.load_from_file(base.path_join(file+".wav"))
		if not sound or sound.mix_rate!=RATE or not sound.stereo or sound.format!=AudioStreamWAV.FORMAT_16_BITS:
			printerr("Нужна запись 48 кГц, стерео, 16 бит   ",file)
			return false
		var pcm:=sound.data
		for part in CUT[file]:
			var span:Array=CUT[file][part]
			var from:=roundi(span[0]*RATE)
			var n:=roundi(span[1]*RATE)-from
			if from<0 or 4*(from+n)>pcm.size() or fragments.has(part):return false
			var mono:=PackedByteArray()
			mono.resize(n*2)
			for i in n:
				var pos:=(i+from)*4
				mono.encode_s16(i*2,roundi(.5*(pcm.decode_s16(pos)+pcm.decode_s16(pos+2))))
			fragments[part]=mono
	return _save(SOURCE,fragments,"Монтажные исходники шумов")==OK

func _new(span:float)->void:
	wave.resize(ceili(span*RATE))
	wave.fill(0.)

func _spur()->void:
	_new(.269)
	_ring(.003,119.,.031,.54)
	_ring(.004,376.,.017,.33)
	_ring(.007,572.,.029,.13)
	_ring(.008,861.,.038,.073)
	_ring(.005,1696.,.042,.061)
	_ring(.013,2274.,.027,.031)
	_rub(.0,.028,390.,4986.,.197,.084)
	_layer("clasp",.003,.30,1.36,4970.,202.)
	_layer("seat",.002,.314,1.07,2070.,76.)
	_ring(.022,93.,.043,.21,.004)
	_store("joint")
	_new(.612)
	_layer("arm",.0,.38,1.39,1956.,75.)
	_rub(.0,.456,171.,841.,.057,.36)
	_layer("handle",.297,.51,.979,2070.)
	_ring(.334,123.,.046,.204,.004)
	_store("shoe")

func _store(key:String,peak:=.8)->void:
	var high:=.0
	var energy:=.0
	for k in wave.size():
		wave[k]*=smoothstep(.0,.00062*RATE,k)*(1.-smoothstep(wave.size()-.017*RATE,wave.size()-1.,k))
		high=maxf(high,absf(wave[k]))
	assert(high>.0001 and not clips.has(key))
	var pcm:=PackedByteArray()
	pcm.resize(2*wave.size())
	for i in wave.size():
		var a:=wave[i]*peak/high
		energy+=a*a
		pcm.encode_s16(i*2,roundi(a*32767.))
	var sound:=AudioStreamWAV.new()
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate=RATE
	sound.data=pcm
	sound.resource_name=key
	clips[key]=sound
	print(key," · %.3f c · %.1f дБ"%[sound.get_length(),linear_to_db(sqrt(energy/wave.size()))])

# Подавляем низкочастотный фон и немного сглаживаем верх у предметов
# в рукавицах. Уровень каждого слоя задан относительно его пика.
func _layer(key:String,at:float,gain:float,speed:=1.,hi:=10800.,low:=73.)->void:
	var pcm:PackedByteArray=sources[key]
	var n:=pcm.size()>>1
	var offset:=roundi(at*RATE)
	var count:=mini(floori((n-1)/speed),wave.size()-offset)
	var a:=1.-exp(-TAU*low/RATE)
	var b:=1.-exp(-TAU*hi/RATE)
	var lower:=.0
	var upper:=.0
	var peak:=.0
	var samples:=PackedFloat32Array()
	samples.resize(count)
	for j in count:
		var u:=j*speed
		var k:=floori(u)
		var noise:=lerpf(pcm.decode_s16(k*2),pcm.decode_s16(k*2+2),u-k)
		lower+=a*(noise-lower)
		upper+=b*(noise-upper)
		samples[j]=(upper-lower)*smoothstep(.0,.006*RATE,j)*(1.-smoothstep(count-.06*RATE,count-1.,j))
		peak=maxf(peak,absf(samples[j]))
	assert(peak>1. and count>0)
	for j in count:wave[j+offset]+=samples[j]*gain/peak

# Удар возбуждает несколько затухающих колебаний обшивки. Время
# затухания и сила для каждой моды свои, атака определяется прокладкой.
func _ring(at:float,hz:float,decay:float,volume:float,attack:=.00063)->void:
	var offset:=roundi(at*RATE)
	var angle:=r.randf_range(-.54,.54)
	for k in mini(wave.size()-offset,ceili(7.*decay*RATE)):
		var sec:=k/float(RATE)
		wave[k+offset]+=volume*sin(sec*TAU*hz+angle)*exp(-sec/decay)*smoothstep(.0,attack,sec)

func _rub(at:float,span:float,lo:float,hi:float,gain:float,rise:=.24)->void:
	var offset:=roundi(at*RATE)
	var a:=1.-exp(-TAU*lo/RATE)
	var b:=1.-exp(-TAU*hi/RATE)
	var lower:=.0
	var upper:=.0
	var count:=mini(roundi(span*RATE),wave.size()-offset)
	var amp:=gain*sqrt(RATE/(hi-lo))
	for j in count:
		var noise:=r.randf_range(-1.,1.)
		lower+=a*(noise-lower)
		upper+=b*(noise-upper)
		var u:=float(j)/count
		var envelope:=smoothstep(.0,rise,u)*(1.-smoothstep(rise,1.,u))
		wave[offset+j]+=(upper-lower)*amp*envelope

func _camera()->void:
	_new(.286)
	_layer("cup",.0,.74,.98,4090.)
	_ring(.025,222.,.035,.13,.004)
	_store("flask")
	_new(.356)
	_layer("hood",.0,.93,.983,3090.,47.)
	_layer("release",.015,.207,.89,1890.)
	_ring(.024,151.,.039,.212,.0025)
	_ring(.042,97.,.047,.096,.0035)
	_store("camera")
	_new(.684)
	_layer("wool",0.,.77,1.16,5770.)
	_store("mitten")
	_new(.522)
	_layer("arm",.0,.82,1.33,6500.)
	_store("sleeve")
	_new(.236)
	_layer("button",.0,.72,.926)
	_layer("pin",.051,.34,1.32)
	_store("shutter")

func _paper()->void:
	# Лист сгибается под пальцем. Последним касается край обложки.
	_new(1.122)
	_layer("finger",.0,.36,1.56,4870.)
	_layer("sheet",.119,.74,1.122,7390.)
	_layer("spine",.625,.76,.956,3250.)
	_ring(.821,192.,.023,.102,.004)
	_store("diary")
	_new(.749)
	_layer("sheet",.0,.75,1.148,6630.)
	_layer("touch",.49,.28,.928,3240.)
	_store("letter")
	_new(.611)
	_layer("finger",0.,.69,1.346,6780.)
	_layer("crease",.22,.62,1.218,7700.)
	_store("turn")
	_new(.471)
	_layer("crease",.0,.41,.979,4700.)
	_layer("touch",.212,.163,1.097,2930.)
	_store("edge")

func _film()->void:
	_new(.306)
	_layer("cup",.0,.48,1.129)
	_layer("lid",.0,.166,1.191,1710.)
	_ring(.027,706.,.029,.056)
	_store("can_seat")
	_new(.456)
	_layer("lid",.0,.6,.722,3300.)
	_layer("tuck",.026,.61,.79)
	_store("can_open")
	_new(.235)
	_layer("hook",.0,.31,1.54)
	_layer("release",.018,.49,.82,5400.)
	_store("elastic")
	_new(.535)
	_layer("friction",.0,.82,1.283,3090.)
	_layer("fold",.051,.35,1.17,3160.)
	_store("drawer")

func _controls()->void:
	_new(.188)
	_layer("clasp",0.,.91,1.179,7070.)
	_layer("flip",.017,.274,1.09)
	_store("catch")
	_new(.51)
	_layer("bolt",.0,.81,.94,5400.)
	_store("bolt")
	_new(.345)
	_layer("switch",.0,.76,.94,6710.)
	_layer("break",.073,.461,1.143,2680.)
	_ring(.097,146.,.032,.134,.003)
	_store("switch")
	_new(.133)
	_layer("snap",.0,.88,1.09)
	_store("relay")
	_new(.251)
	_layer("tuck",.0,.764,1.04,2890.)
	_layer("wipe",.0,.49,1.74,4290.)
	_store("grip")
	_new(.376)
	_layer("break",.0,.49,.83,1090.)
	_layer("fold",.0,.39,1.656,2380.)
	_ring(.049,114.,.043,.184,.004)
	_store("thump")
	_new(.607)
	_layer("frost",.0,.72,1.23,5730.)
	_layer("wipe",.073,.39,1.11,4470.)
	_store("frost")

func _wire()->void:
	# Якорь звонка замолкает до снятия трубки. Хвост остаётся коротким,
	# чтобы не терялся звук вилки, освобождаемой рукой.
	var bell:=AudioStreamWAV.load_from_file("res://audio/chapter/bell.wav")
	assert(not bell.stereo and bell.format==AudioStreamWAV.FORMAT_16_BITS)
	sources["bell"]=bell.data
	_new(1.614)
	_layer("bell",.0,1.,float(bell.mix_rate)/RATE,4130.,174.)
	for i in wave.size():wave[i]*=1.-smoothstep(1.309,1.608,i/float(RATE))
	_store("cradle")
	_new(.416)
	_layer("phone",0.,.86,.836,5700.)
	_layer("pin",.076,.164,1.216)
	_store("handset")
	_new(.337)
	_layer("insert",.0,.85,1.067,5240.)
	_layer("clasp",.039,.221,1.31)
	_store("plug_in")
	_new(.228)
	_layer("hook",.016,.85,.86,5300.)
	_layer("click",.0,.19,1.34)
	_store("plug_out")
	# Два прорыва помех не содержат речи.
	_new(1.986)
	for t in [.0,1.243]:
		_rub(t,.389,411.,2022.,.24,.27)
		_rub(t+.085,.282,982.,3150.,.116,.44)
		_rub(t+.307,.125,701.,2664.,.083)
		for j in 17:
			_rub(t+r.randf_range(.03,.414),r.randf_range(.004,.083),587.,2427.,r.randf_range(.062,.269))
	_store("line_noise",.64)

func _freight()->void:
	_new(1.194)
	_layer("glide",.0,.95,.98,4080.)
	_layer("arm",.04,.26,1.02,2660.)
	_store("canvas")
	_new(.603)
	_layer("load",.0,.83,.97,3940.,44.)
	_layer("board",.04,.28,.84,2100.)
	_ring(.074,103.,.044,.176,.0075)
	_layer("seat",.323,.095,.85,3600.)
	_store("sack")
	_new(.652)
	_layer("fold",.0,.26,1.42,4070.)
	_layer("board",.191,.894,.93,4670.)
	_layer("seat",.237,.372,1.01,4180.)
	_store("bench")
	_new(.23)
	_layer("seat",.0,.656,.862,4310.)
	_ring(.029,190.,.021,.099,.003)
	_store("knuckle")
	_new(.374)
	_layer("board",.0,.894,1.09,5270.)
	_layer("seat",.068,.339,.926,4410.)
	_store("timber")
	_new(.427)
	_layer("wedge",.0,.726,.934,5630.)
	_layer("seat",.112,.358,.846,4140.)
	_ring(.041,166.,.039,.094)
	_store("support")

func _dials()->void:
	_new(.563)
	_layer("route",.0,.726,1.04,6570.)
	_store("roll")
	_new(.416)
	_layer("select",.0,.615,.891,5140.)
	_layer("touch",.106,.198,1.10,3500.)
	_store("select")
	_new(.981)
	_layer("crank",.0,.913,1.58,4610.)
	_layer("clasp",.0,.253,.97,5830.)
	_store("hoist")
	_new(.318)
	_layer("handle",.0,.822,1.03,3200.)
	_layer("cog",.0,.39,1.16,4290.)
	_store("vent")
	_new(.943)
	_layer("notch",.0,.743,.959,4350.)
	_rub(.074,.838,99.,534.,.068,.3)
	_rub(.062,.753,289.,1210.,.025,.43)
	_layer("arm",.088,.123,1.149,2310.)
	_store("breeze")
	_new(.433)
	_layer("gear",.0,.789,1.29,5780.)
	_layer("notch",.166,.379,1.09,4130.)
	_store("pulley")
	_new(.392)
	_layer("lens",.0,.722,1.041,7830.)
	_layer("focus",.0,.398,1.34,6320.)
	_store("iris")
	_new(.48)
	_layer("camera2",.0,.882,1.01,6550.)
	_layer("button",.0,.32,1.17,5240.)
	_store("expose")

func _small_parts()->void:
	_new(.56)
	_layer("tuck",.0,.251,1.16,3550.)
	_layer("lid",.08,.67,1.14,7370.)
	_ring(.293,961.,.037,.091)
	_ring(.32,1354.,.052,.063)
	_store("spoon")
	_new(.449)
	_layer("cup",.0,.637,.834,2870.)
	_layer("fold",.0,.17,1.9,3220.)
	_layer("tuck",.165,.18,.83,2640.)
	_ring(.042,190.,.041,.124,.006)
	_store("bowl")
	_new(.305)
	_layer("crease",.0,.756,1.46,6390.)
	_store("print")
	_new(.223)
	_layer("touch",.0,.619,.874,5830.)
	_store("photo_edge")
