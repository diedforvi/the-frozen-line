extends Node
## Речь и предметные звуки запускаются на том же такте, что и движение.
## При восстановлении выбираем позицию внутри записи, не повторяем начало.
const Cuts=preload("res://story/sequence.gd")
const BED:={"out":["blizzard",-20.,.76],"room":["air",-22.,.79],"line":["tone",-28.,.87],
	"tv":["tone",-22.5,.803],"wood":["air",-19.,.86],"wire":["tone",-25.8,.94]}
const LOCAL:=["horn","lock","step0","step1","step3","step4","door","lever","scrape","blizzard"]
var saved:Dictionary={}
var game
var beds:=AudioStreamPlayer.new()
var key:=""
var track:=""
var last:=-1.
var pools:Array[AudioStreamPlayer]=[]
var muted:=false

func install(host)->void:
	game=host
	add_child(beds)
	for i in 10:
		var channel:=AudioStreamPlayer.new()
		pools.append(channel)
		add_child(channel)

func _take(code:String)->AudioStreamWAV:
	if saved.has(code):return saved[code]
	var path:="res://audio/"+("" if code in LOCAL else "chapter/")+code+".wav"
	var stream:=load(path) as AudioStreamWAV
	saved[code]=stream
	return stream

func _air(bed:String,at:float)->void:
	if bed==key:return
	key=bed
	beds.stop()
	if bed.is_empty():return
	var b:Array=BED[bed]
	var src:AudioStreamWAV=_take(b[0]).duplicate()
	src.loop_mode=AudioStreamWAV.LOOP_FORWARD
	src.loop_begin=0
	src.loop_end=roundi(src.get_length()*src.mix_rate)
	beds.stream=src
	beds.pitch_scale=b[2]
	beds.volume_db=b[1]+linear_to_db(game.prefs.opts.ambient)
	beds.play(fposmod(at*b[2],src.get_length()))

func hush()->void:
	track=""
	key=""
	beds.stop()
	last=-1.
	for a in pools:a.stop()

# Склейка в пределах одной локации сохраняет фазу фоновой записи.
# Уход из сцены, перемотка и возврат из сохранения используют полный сброс.
func cut(shot:String)->void:
	if track==shot or key=="" or key!=Cuts.background(shot):
		hush()
		return
	track=shot
	last=-1.
	for a in pools:a.stop()

func freeze(b:bool)->void:
	if b==muted:return
	muted=b
	for a in pools:
		if a.playing:a.stream_paused=b
	if beds.playing:beds.stream_paused=b

func emit(code:String,offset:=.0,db:=.0,pitch:=1.,spoken:=false)->void:
	if game.audio.disabled:return
	var volume:float=game.prefs.opts.voice if spoken else game.prefs.opts.sound
	if volume<=.0001:return
	var src:=_take(code)
	if src==null or offset>=src.get_length()-.015:return
	var slot:=0 if spoken else 2
	var end:=2 if spoken else pools.size()
	for j in range(slot,end):
		if not pools[j].playing:
			slot=j
			break
	var chosen:=pools[slot]
	chosen.stream=src
	chosen.volume_db=linear_to_db(volume)+db
	chosen.pitch_scale=pitch
	chosen.play(maxf(offset,0.))

func frame(shot:String,t:float,lines:Array,film:bool)->void:
	if game.audio.disabled:return
	if track!=shot or t<last-.006:
		hush()
		track=shot
	if muted:freeze(false)
	if film:
		_air(Cuts.background(shot),t)
		for a in Cuts.FX.get(shot,[]):
			if last<a[0] and t>=a[0]:
				var pitch:float=a[3] if a.size()>=4 else 1.
				var at:float=a[4] if a.size()>=5 else .0
				emit(a[1],(t-a[0])*pitch+at,a[2],pitch)
	elif not lines.is_empty():game.audio._emphasis(6.,.12)
	for a in lines:
		if a.size()>=5 and a[0]>last and a[0]<=t and t<=a[1]:
			emit(a[4],t-a[0],.0,1.,true)
	last=t
