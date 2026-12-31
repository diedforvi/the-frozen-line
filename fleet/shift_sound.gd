extends Node3D
## Внешние звуки единственной работающей без водителя машины. Мотор
## следует за шасси, надкол остаётся в точке встречи с оболочкой.
const F = preload("res://fleet/layout.gd")
const Mixer = preload("res://audio/mixer.gd")
const END := 82.
var motor := AudioStreamPlayer3D.new()
var cutter := AudioStreamPlayer3D.new()
var ice := AudioStreamPlayer3D.new()
var _host
var _envelope := .0
var _cut := .0
var _stroke := 0

func _ready():
	_host = get_parent()
	for source in [motor,cutter,ice]:
		# Плавная кривая ниже не усиливает звук, когда слушатель вплотную
		# к гусенице. Направление на источник задаёт штатный 3D-панорамник.
		source.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		source.panning_strength = .76
		source.volume_db = -80.
		add_child(source)
	motor.stream = _host.game.audio.loops.motor.stream
	motor.pitch_scale = .65

func _silence():
	for source in [motor,cutter,ice]:
		if source.playing: source.stop()
	set_process(false)

func _exit_tree():
	_silence()
	for source in [motor,cutter,ice]: source.stream = null

func _level(point:Vector3) -> float:
	var player = _host.game.player
	var meters:float = player.camera.global_position.distance_to(point)
	if meters >= END: return .0
	var gain := (1.-smoothstep(42.,END,meters))/sqrt(1.+meters*meters/86.)
	if absf(player.position.x)<1.56 or _host.run.d.riding>=0: gain *= .48
	return gain

func _volume(source:AudioStreamPlayer3D,gain:float):
	if gain < .0001:
		if source.playing: source.stop()
		return
	source.volume_db = linear_to_db(gain)
	if source==motor and not motor.playing: motor.play()

func _process(dt:float):
	var game = _host.game
	var duty:bool = _host.pilot.shift.active()
	var v:Dictionary = _host.run.vehicle(_host.run.d.shift.kind) if duty else {}
	var live:bool = not v.is_empty() and game.ui.page.is_empty()
	_envelope = move_toward(_envelope,1. if live else .0,dt*4.8)
	if _envelope <= .0 or game.audio.disabled:
		_silence()
		return
	if live:
		motor.position = v.pos+Vector3.UP*1.17
		var rate:float = [.0,.0,.0,.74,.62,.78][v.kind]+.48*minf(1.,v.drive)
		if _host.run.d.shift.wait>.14: rate += .13
		motor.pitch_scale = lerpf(motor.pitch_scale,rate,1.-exp(-dt*9.))
	var amplitude := smoothstep(.0,1.,_envelope)
	_volume(motor,.47*amplitude*game.prefs.opts.ambient*_level(motor.position))
	if cutter.playing or ice.playing:
		var impact:float = amplitude*game.prefs.opts.sound*_cut*_level(cutter.position)
		_volume(cutter,impact)
		_volume(ice,impact*1.42)

func contact(machine:int,point:Vector3,sort_id:int,amount:float):
	var game = _host.game
	if game.audio.disabled or not game.ui.page.is_empty() or amount<=.0: return
	_cut = clampf(.25+.004*sqrt(amount),.25,.62)
	var gain:float = _cut*game.prefs.opts.sound*_level(point)
	if gain < .0001: return
	cutter.position = point
	ice.position = point
	var bank:Dictionary = game.audio.bank
	var jitter:float = [.99,1.035,.964,1.011][_stroke%4]
	var crunch := (sort_id+_stroke%2)%6
	_stroke += 1
	cutter.stream = bank.clamp if machine==F.LYNX else bank.rotor
	cutter.pitch_scale = [.0,.0,.0,.89,.98,1.24][machine]*jitter
	ice.stream = bank["ice%d"%crunch]
	ice.pitch_scale = Mixer.ICE_PITCH[sort_id]*jitter
	_volume(cutter,gain)
	_volume(ice,gain*1.42)
	cutter.play()
	ice.play(Mixer.ICE_START[crunch])
