extends SceneTree
## Склейка исходных монофонов до импорта с потерями. Два конца
## переходят друг в друга с постоянной мощностью. Точка возврата
## находится внутри непрерывного участка исходной дорожки.
const LOOPS:={"blizzard":1.85,"kettle":.8,"chapter/air":.57,"chapter/tone":.67}
const PATH:="res://audio/foley/room_tone.res"

func _initialize()->void:
	var bank:=Resource.new()
	var clips:={}
	var compare:="verify" in OS.get_cmdline_user_args()
	var loaded:Dictionary=load(PATH).get_meta("clips") if compare else {}
	var good:=true
	for name in LOOPS:
		var s:=AudioStreamWAV.load_from_file("res://audio/"+name+".wav")
		if not s or s.stereo or s.format!=AudioStreamWAV.FORMAT_16_BITS:
			printerr("Нужна запись моно 16 бит   ",name)
			quit(2)
			return
		var pcm:=s.data
		var n:=pcm.size()>>1
		var count:=roundi(LOOPS[name]*s.mix_rate)
		var peak:=.0
		# В начале записи оставляем естественный вход. Цикл пропускает
		# вступление, уже прозвучавшее в перекрытии.
		for i in count:
			var a:=PI*.5*smoothstep(.0,count-1.,i)
			var k:=(n-count+i)*2
			var sample:=pcm.decode_s16(k)*cos(a)+pcm.decode_s16(i*2)*sin(a)
			peak=maxf(peak,absf(sample))
			pcm.encode_s16(k,roundi(clampf(sample,-32767.,32767.)))
		var jump:=absi(pcm.decode_s16(2*count)-pcm.decode_s16(2*n-2))
		var key:String=name.get_file()
		good=good and peak<32767. and pcm.decode_s16(2*n-2)==pcm.decode_s16(2*count-2)
		s.data=pcm
		s.loop_mode=AudioStreamWAV.LOOP_FORWARD
		s.loop_begin=count
		s.loop_end=n
		s.resource_name=key
		if compare:
			var saved:AudioStreamWAV=loaded[key]
			good=good and saved.loop_mode==s.loop_mode and saved.loop_begin==count and saved.loop_end==n and saved.data==pcm
		clips[key]=s
		print(key," · %.2f с · стык %.1f дБ · пик склейки %.1f дБ"%[(n-count)/float(s.mix_rate),linear_to_db(jump/32768.),linear_to_db(peak/32768.)])
	if good and not compare:
		bank.set_meta("clips",clips)
		bank.resource_name="Фон поезда и станций"
		good=ResourceSaver.save(bank,PATH,ResourceSaver.FLAG_COMPRESS)==OK
	quit(0 if good else 1)
