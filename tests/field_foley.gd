extends SceneTree
## Синтез коротких шумов оборудования. Производится один раз при сборке.
## Фиксированный генератор шума не расходует случайные числа текущей партии.
const Mining=preload("res://core/mining.gd")
const HERE="res://audio/foley/"
const HZ=32000
var rng:=RandomNumberGenerator.new()
var wave:=PackedFloat32Array()
var bad:=0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not "bake" in OS.get_cmdline_user_args():
		print("Для повторного расчёта шумов передайте -- bake")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(HERE))
	_bell()
	_receiver()
	for id in 10:
		_lead(id)
		_after(id)
	_after(0,true)
	quit(bad)

func _start(seconds:float,number:int) -> void:
	rng.seed=515211+number
	wave.resize(roundi(seconds*HZ))
	wave.fill(0.)

func _write(name:String) -> void:
	var sample:=AudioStreamWAV.new()
	sample.mix_rate=HZ
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	var peak:=0.
	var level:=0.
	var prev:=0.
	for j in wave.size():
		# Убираем постоянную составляющую и последние отсчёты хвоста.
		var raw:=wave[j]
		prev+=.006*(raw-prev)
		wave[j]=(raw-prev)*smoothstep(0.,29.,j)*smoothstep(0.,335.,wave.size()-1-j)
		peak=maxf(peak,absf(wave[j]))
	if peak<=.00001:
		printerr("Пустой звук ",name)
		bad+=1
		return
	var buffer:=PackedByteArray()
	buffer.resize(wave.size()*2)
	for j in wave.size():
		var v:=wave[j]*.76/peak
		buffer.encode_s16(j*2,roundi(v*32767.))
		level+=v*v
	sample.data=buffer
	if ResourceSaver.save(sample,HERE+name+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
		printerr("Не удалось сохранить ",name)
		bad+=1
	print("%s · %.3f с · %.2f дБ RMS"%[name,sample.get_length(),linear_to_db(sqrt(level/wave.size()))])

func _ring(start:float,gain:float,hz:float,tail:float,fall:=.0,build:=.001) -> void:
	var begin:=maxi(0,roundi(start*HZ))
	var end:=mini(wave.size(),begin+ceili((tail*7.+build)*HZ))
	var angle:=0.
	for j in range(begin,end):
		var t:float=float(j-begin)/HZ
		angle+=TAU*(hz+fall*exp(-t*48.))/HZ
		wave[j]+=gain*exp(-t/tail)*smoothstep(0.,build,t)*sin(angle)

func _rush(start:float,length:float,gain:float,low:float,high:float,attack:float,
		pulse:=.0,modulation:=.0,shift:=.0) -> void:
	var begin:=maxi(0,roundi(start*HZ))
	var count:=maxi(1,roundi(length*HZ))
	var floor_pass:=0.
	var ceiling:=0.
	var angle:=.0
	var base_l:=TAU*low/HZ
	var base_h:=TAU*high/HZ
	var envelope:=.0
	for j in range(begin,mini(wave.size(),begin+count)):
		var t:=float(j-begin)/count
		var scale:=1.+shift*t
		var noise:=rng.randf_range(-1.,1.)
		ceiling+=(noise-ceiling)*(1.-exp(-base_h*scale))
		floor_pass+=(ceiling-floor_pass)*(1.-exp(-base_l*scale))
		angle+=TAU*pulse*scale/HZ
		var mask:=smoothstep(.0,attack,t)*(1.-smoothstep(attack,1.,t))
		envelope+=(rng.randf_range(-1.,1.)-envelope)*.016
		var breath:=1.+.82*envelope+modulation*sin(angle)
		wave[j]+=gain*mask*breath*(ceiling-floor_pass)

func _tap(time:float,gain:float,low:float) -> void:
	_ring(time,.78*gain,low,.018,low*.21)
	_ring(time,.28*gain,low*2.37,.012,low*.34)
	_rush(time,.018,gain,420.,4830.,.062)

func _bell() -> void:
	# Небольшой латунный колокол. Раздвоенные собственные колебания отливки,
	# свободный язычок и короткое отражение от деревянной стены вокзала.
	_start(2.16,350)
	_tap(.006,.36,176.)
	_rush(.013,.29,.26,124.,764.,.32)
	_tap(.075,.21,267.)
	for c in [[.046,1.,1.],[.235,.66,.41],[.50,.36,.78],[.801,.13,.32]]:
		var t:float=c[0]
		var a:float=c[1]
		var tilt:float=c[2]
		_tap(t,.48*a,489.)
		_tap(t+.019,.104*a,711.)
		_ring(t+.003,a*.146,417.,.063,45.)
		_ring(t+.032,a*.076,191.,.042,13.)
		_rush(t,.026,a*.34,1540.,7310.,.045)
		for mode in [[1164.,.36*tilt,.293],[1168.6,.30*(1.32-.33*tilt),.319],[1966.3,.18,.144],
				[2557.,.239*(1.42-.56*tilt),.142],[2927.2,.096,.093],[4188.,.067,.058],[5913.,.039,.046]]:
			_ring(t,a*mode[1],mode[0],mode[2],.013*mode[0],.0018)
			_ring(t+.026,a*mode[1]*.135,mode[0]*.999,.72*mode[2],.0,.008)
	for j in 17:
		var rattle:=rng.randf_range(.017,.42)
		_rush(rattle,.013,.067,670.,3642.,.18)
		_ring(rattle,.026,3882.+rng.randf_range(-120.,316.),.017)
	_write("doorbell")

func _receiver() -> void:
	# Щелчок тангенты, настройка узкой полосы, два кратких разрыва несущей,
	# отпускание кнопки. Только радиопомехи и механика корпуса.
	_start(2.54,812)
	_tap(.009,.8,222.)
	_tap(.044,.27,377.)
	_rush(.048,.19,1.35,410.,5500.,.13)
	_rush(.171,2.14,.36,260.,2490.,.29,13.,.25,-.35)
	_rush(.34,.61,.53,560.,1800.,.36,8.3,.44,.28)
	_rush(1.17,.77,.42,630.,3270.,.2,21.,.26,-.53)
	_rush(2.10,.28,.96,530.,4420.,.24)
	_ring(.13,.088,841.,.098,1742.,.012)
	_ring(1.16,.049,677.,.14,-288.,.03)
	_ring(2.03,.055,1723.,.081,-1191.,.017)
	for j in 59:
		var time:=rng.randf_range(.07,2.349)
		if time>.92 and time<1.10: continue
		_rush(time,rng.randf_range(.004,.038),rng.randf_range(.041,.47),310.,4030.,.043)
	_tap(2.336,.67,247.)
	_tap(2.374,.22,167.)
	_write("receiver")

func _lead(id:int) -> void:
	# За отведённые механикой 40% цикла слышен замах или разгон привода.
	var length:=Mining.duration(id,false)*.4
	_start(length,id)
	if id==0:
		_tap(.009,.17,452.)
		_ring(.013,.052,937.,.026,106.)
		_rush(.029,length-.029,.42,128.,455.,.76,13.,.11,.83)
		_rush(.095,.116,.15,740.,2040.,.65,0.,0.,.33)
	elif id==1:
		_tap(.005,.12,403.)
		_rush(.004,.069,.17,532.,3211.,.23)
		_rush(.038,length-.038,.41,750.,2498.,.67,21.,.31,-.27)
	elif id==2:
		_ring(.014,.106,218.,.051,35.)
		_ring(.028,.071,392.,.055,43.)
		_rush(.005,.13,.23,145.,1138.,.37,36.,.58,-.38)
		_rush(.065,length-.065,.73,71.,565.,.67,7.,.13,.53)
	elif id==3:
		_tap(.014,.079,707.)
		_tap(.037,.053,1260.)
		_ring(.037,.033,2607.,.032,22.)
		_rush(.058,length-.058,.54,257.,1320.,.81,10.,.12,1.14)
	elif id==4:
		_ring(.014,.125,144.,.035,23.)
		_rush(.005,.12,.19,340.,2150.,.21,27.,.51)
		_rush(.040,length-.040,.94,89.,475.,.68,6.,.061,.61)
		_rush(.18,length-.18,.27,257.,1420.,.53)
	elif id==5:
		_tap(.003,.32,261.)
		_rush(.01,length-.01,.83,154.,1281.,.69,49.,.38,.66)
		_ring(.017,.24,161.,.089,-71.,.022)
	elif id==6:
		_tap(.005,.29,183.)
		_rush(.013,length-.013,.64,103.,1640.,.77,27.,.49,1.1)
		_ring(.011,.21,182.,.34,-129.,.118)
		_ring(.058,.093,526.,.208,-162.,.142)
	elif id==7:
		_tap(.005,.33,525.)
		_rush(.006,length-.006,.93,927.,4270.,.66,47.,.23,.38)
		_ring(.01,.094,286.,.16,245.,.028)
	elif id==8:
		_rush(.0,length,.41,218.,810.,.71,18.,.38,.81)
		_ring(.012,.29,233.,.386,-101.,.27)
		_ring(.088,.064,691.,.19,-222.,.16)
		_ring(.143,.056,605.,.13,357.,.098)
	else:
		_tap(.004,.22,149.)
		_rush(.009,length-.009,.87,134.,1658.,.72,33.,.53,.81)
		_ring(.008,.22,108.,.14,-59.,.065)
		_ring(.067,.093,331.,.159,-126.,.064)
	_write("swing%d"%id)

func _after(id:int,ramp:=false) -> void:
	var duration:=Mining.duration(id,true)
	var length:=minf(.52,duration*.75)
	_start(length,520+id+int(ramp))
	match id:
		0:
			if ramp:
				_rush(.004,length-.006,.98,286.,3150.,.21,29.,.28,-.48)
				for j in 5: _tap(length*(.11+.122*j),.18-.021*j,415.-j*42.)
			else:
				_tap(.003,.5,601.)
				_tap(.052,.37,456.)
				_rush(.017,.105,.36,1030.,4690.,.37)
		1:
			_rush(.0,length,.54,732.,4940.,.14,31.,.55,-.56)
			_ring(.005,.093,1823.,.079,296.)
			_ring(.036,.105,811.,.09,239.,.018)
		2:
			_tap(.013,.53,177.)
			_ring(.017,.135,380.,.086,73.)
			_rush(.018,length-.019,1.07,261.,2017.,.34,27.,.35,-.61)
		3:
			_tap(.002,.46,458.)
			_ring(.004,.26,1201.,.101,39.)
			_ring(.006,.13,3472.,.051,42.)
			_rush(.036,.218,.36,920.,2803.,.22,41.,.41)
		4:
			_ring(.004,.31,430.,.082,27.)
			_ring(.012,.27,975.,.136,82.)
			_rush(.012,.275,.58,132.,2845.,.26,14.2,.46,-.57)
			_tap(.079,.26,207.)
		5:
			for j in 3:
				var beat:=.004+j*duration/5.
				_tap(beat,.53-.093*j,163.)
				_ring(beat,.37,79.,.027,27.)
				_ring(beat,.099,516.,.042,32.)
		6:
			_rush(.0,length,.8,260.,2942.,.27,19.,.72,-.38)
			for j in 4:
				_ring(.045+.081*j,.24-.041*j,141.-j*13.,.091,91.,.014)
		7:
			_rush(.0,length,.75,2100.,6843.,.21,34.,.21,-.57)
			_ring(.031,.22,376.,.082,244.,.023)
			_tap(length*.69,.28,484.)
		8:
			_ring(.003,.52,76.,.165,206.,.006)
			_ring(.014,.20,184.,.124,354.,.02)
			_rush(.022,.31,.52,157.,1942.,.21,27.,.42,-.75)
		9:
			_rush(.0,length,.91,246.,2138.,.23,48.,.36,.22)
			for j in 8:
				var time:=.015+.044*j+rng.randf_range(-.005,.005)
				_tap(time,.29-.015*j,rng.randf_range(137.,257.))
				_ring(time,.097,714.,.035,83.)
	_write("ramp" if ramp else "second%d"%id)
