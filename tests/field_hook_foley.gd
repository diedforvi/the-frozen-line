extends "res://tests/field_foley.gd"
## Небольшие звуки штатного механизма без постоянных зацикленных голосов.
## Двигатель состоит из коротких всплесков. Шаг задаётся ходом барабана.
func _run() -> void:
	if not "bake" in OS.get_cmdline_user_args():
		print("Для повторного расчёта шумов передайте -- bake")
		quit(2)
		return
	_start(.361,1800)
	_tap(.001,.88,211.)
	_ring(.006,.21,1115.,.043,127.)
	_rush(.005,.166,.68,72.,2950.,.079,.0,.0,-.55)
	_rush(.011,.313,.77,469.,4431.,.165,72.,.31,-.58)
	for i in 10:
		var t:=.009+.011*i+.0011*i*i
		_tap(t,.18/(1.+.081*i),776.-32.*i)
		_ring(t,.089,2413.-76.*i,.012)
	_write("cast")

	_start(.279,1801)
	_rush(.001,.055,1.3,441.,7341.,.071)
	_tap(.003,1.02,148.)
	_ring(.001,.31,401.,.026,38.)
	_ring(.005,.19,1235.,.036,14.)
	for j in 17:
		var t:=rng.randf_range(.005,.128)
		_rush(t,.012,.33,1970.,9040.,.12)
		_ring(t,rng.randf_range(.013,.062),rng.randf_range(2770.,4470.),rng.randf_range(.006,.03))
	_write("bite")

	_start(.317,1802)
	_tap(.001,.71,297.)
	_tap(.023,.89,189.)
	_tap(.044,.27,771.)
	_ring(.011,.21,995.,.083,16.)
	_ring(.028,.16,1922.,.044,24.)
	_ring(.032,.17,78.,.069,69.)
	_rush(.015,.194,.44,235.,2412.,.27,96.,.52,-.72)
	_write("magnet")

	_start(.382,1803)
	_ring(.004,.88,77.,.052,104.)
	_rush(.001,.139,1.3,113.,1319.,.061,44.,.33,-.55)
	_rush(.008,.268,1.02,832.,5308.,.11,87.,.24,-.69)
	_tap(.014,1.,328.)
	_tap(.041,.47,241.)
	_ring(.018,.19,1594.,.045,11.)
	_ring(.034,.32,136.,.069,7.)
	_write("hammer")

	_start(.251,1804)
	_rush(.001,.228,.77,118.,1382.,.18,63.,.41,.4)
	_rush(.008,.219,.31,855.,3978.,.24,138.,.39,-.27)
	_ring(.001,.19,151.,.095,-27.,.017)
	_ring(.003,.128,491.,.081,-99.,.025)
	for j in 6:
		var t:=.003+.028*j
		_tap(t,.37/(1.+.14*j),355.+19.*j)
		_ring(t,.08,2074.,.015,21.)
	_write("drive")

	_start(.248,1805)
	_tap(.001,.94,515.)
	_ring(.002,.17,1518.,.045)
	_ring(.015,.163,1991.,.021)
	_tap(.034,.52,321.)
	_rush(.02,.086,.57,300.,1917.,.216)
	_tap(.097,.82,187.)
	_ring(.098,.143,631.,.024)
	_ring(.099,.139,128.,.032)
	_write("lock")

	_start(.335,1806)
	_tap(.001,.61,721.)
	_tap(.023,.75,348.)
	_rush(.029,.247,.75,678.,5719.,.24,82.,.34,-.67)
	_ring(.031,.153,411.,.059,318.)
	_tap(.169,.22,228.)
	_write("release")

	_start(.376,1807)
	_tap(.003,.728,153.)
	_tap(.026,.45,341.)
	_ring(.007,.54,83.,.052,37.)
	_rush(.005,.291,1.11,170.,1772.,.164,61.,.34,-.6)
	_rush(.019,.195,.44,710.,3640.,.19)
	_ring(.024,.18,601.,.041,-168.)
	_write("step")

	_start(.573,1808)
	_tap(.002,.69,139.)
	_tap(.027,.42,537.)
	_ring(.007,.31,171.,.081,-87.)
	_ring(.024,.136,637.,.043,-258.)
	_rush(.006,.51,1.36,88.,1081.,.137,.0,.0,-.5)
	_rush(.023,.418,.65,570.,3751.,.231,74.,.31,-.57)
	_write("sling")
	quit(bad)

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
	if ResourceSaver.save(sample,"res://hands/baked/winch_"+name+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
		printerr("Не удалось сохранить ",name)
		bad+=1
	print("%s · %.3f с · %.2f дБ RMS"%[name,sample.get_length(),linear_to_db(sqrt(level/wave.size()))])
