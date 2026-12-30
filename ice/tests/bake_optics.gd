extends SceneTree
## Автономная генерация бесшовных полей для материала льда. На диск пишутся
## линейные каналы, без преобразования sRGB. При запуске игры работа не повторяется.
const SEAMS := 1536
const FROST := 1024
const OUT := "res://ice/"
const PREVIEW := "res://ice/tests/qa.tmp/relief/"
var rng := RandomNumberGenerator.new()
var bright := PackedFloat32Array()
var shade := PackedFloat32Array()
var air := PackedFloat32Array()
var fern := PackedFloat32Array()
var speckle := PackedByteArray()
var failed := false

func _init() -> void:
	exercise.call_deferred()

func exercise() -> void:
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PREVIEW))
	rng.seed = 9320873267
	var begin := Time.get_ticks_usec()
	var filters := OS.get_cmdline_user_args()
	if filters.is_empty() or filters.has("pressure"):
		_pressure()
	rng.seed = 32510276369
	if filters.is_empty() or filters.has("rime"):
		_rime()
	print("Генерация заняла %.2f с" % ((Time.get_ticks_usec()-begin)*.000001))
	quit(1 if failed else 0)

func _store(size: int,channels: PackedByteArray,name: String) -> void:
	var result := Image.create_from_data(size,size,false,Image.FORMAT_RGBA8,channels)
	if result.generate_mipmaps()!=OK:
		push_error("Не удалось построить уровни детализации")
		failed = true
		return
	var texture := ImageTexture.create_from_image(result)
	var path := OUT+name+".res"
	if ResourceSaver.save(texture,path,ResourceSaver.FLAG_COMPRESS)!=OK:
		push_error("Не удалось записать "+path)
		failed = true
		return
	var check := load(path) as ImageTexture
	if check==null or check.get_width()!=size or check.get_image()==null or check.get_image().get_data()!=result.get_data():
		push_error("Различие после чтения "+path)
		failed = true
		return
	print("%s, %d², уровней %d, %.2f МБ" % [path,size,result.get_mipmap_count()+1,
		FileAccess.get_file_as_bytes(path).size()*.000001])

func _noise(width: int,height: int,rate: float,octaves: int,kind: int=FastNoiseLite.TYPE_SIMPLEX_SMOOTH,
		gain: float=.49,warp: float=0.) -> PackedByteArray:
	var gen := FastNoiseLite.new()
	gen.seed = rng.randi_range(0,0x7fffffff)
	gen.noise_type = kind
	gen.frequency = rate
	gen.fractal_type = FastNoiseLite.FRACTAL_FBM if octaves>1 else FastNoiseLite.FRACTAL_NONE
	gen.fractal_octaves = octaves
	gen.fractal_gain = gain
	if warp>0.:
		gen.domain_warp_enabled = true
		gen.domain_warp_frequency = rate*.58
		gen.domain_warp_amplitude = warp
		gen.domain_warp_fractal_octaves = 4
		gen.domain_warp_fractal_gain = .43
	if kind==FastNoiseLite.TYPE_CELLULAR:
		gen.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
		gen.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
		gen.cellular_jitter = .911
	var image := gen.get_seamless_image(width,height,false,false,.134)
	if height!=width:
		image.resize(width,width,Image.INTERPOLATE_CUBIC)
	if image.get_format()!=Image.FORMAT_L8:
		image.convert(Image.FORMAT_L8)
	return image.get_data()

func _pressure() -> void:
	# Нижняя трещина клиновидна. За её тёмной щелью тянется узкая
	# отражающая грань. Откол отражает свет вдоль другой стороны разлома.
	bright.resize(SEAMS*SEAMS)
	shade.resize(SEAMS*SEAMS)
	air.resize(SEAMS*SEAMS)
	speckle = _noise(SEAMS,SEAMS,.132,3)
	for j in 6:
		var start := Vector2(rng.randf()*SEAMS,rng.randf()*SEAMS)
		var heading := rng.randf()*TAU
		var strength := rng.randf_range(.69,1.)
		var width := rng.randf_range(5.18,13.1)
		_crack(start,heading,rng.randf_range(386.,767.),width,strength,2)
		_crack(start,heading+PI+rng.randf_range(-.37,.37),rng.randf_range(214.,614.),width,strength,2)
	for j in 21:
		var start := Vector2(rng.randf()*SEAMS,rng.randf()*SEAMS)
		_crack(start,rng.randf()*TAU,rng.randf_range(112.,379.),rng.randf_range(1.7,4.2),rng.randf_range(.31,.77),1)
	_air_pockets()
	# Это направления мелких граней внутри сколов, в целой корке они скрыты.
	var facets := _noise(SEAMS,SEAMS,.036,1,FastNoiseLite.TYPE_CELLULAR,.5,4.47)
	var packed := PackedByteArray()
	packed.resize(4*SEAMS*SEAMS)
	var preview := PackedByteArray()
	preview.resize(SEAMS*SEAMS)
	for i in SEAMS*SEAMS:
		packed[i*4] = clampi(roundi(bright[i]*255.),0,255)
		packed[i*4+1] = clampi(roundi(shade[i]*255.),0,255)
		packed[i*4+2] = clampi(128+roundi(air[i]*127.),0,255)
		packed[i*4+3] = facets[i]
		preview[i] = clampi(roundi(108.+161.*bright[i]-102.*shade[i]+118.*air[i]),0,255)
	_preview(preview,SEAMS,"pressure")
	_store(SEAMS,packed,"pressure")

func _crack(start: Vector2,angle: float,extent: float,width: float,gain: float,order: int) -> void:
	# Путь складывается из длинных сколов. Более мелкие изломы и отростки
	# имеют собственное направление. Длина, глубина и яркость убывают к концу.
	var p := start
	var traveled := 0.
	var heading := angle
	var side := 1. if rng.randf()>.5 else -1.
	var old_width := width
	var old_gain := gain
	var tail := angle
	while traveled<extent:
		var run := minf(extent-traveled,rng.randf_range(14.,42.)*(.54+.32*order))
		if run<.01:
			break
		heading += rng.randfn(0.,.162)
		heading = lerpf(heading,angle,.148)
		if rng.randf()<.17:
			heading += rng.randfn(.0,.32)
		var part := 0.
		var lens := rng.randf_range(.46,1.31)
		while part<run:
			var length := minf(run-part,rng.randf_range(4.5,12.4))
			if length<.01:
				break
			var axis := heading+rng.randfn(.0,.058)
			var q := p+Vector2.from_angle(axis)*length
			if order>0 and rng.randf()<.055*order:
				var turn := rng.randf_range(.332,1.075)*(-1. if rng.randf()<.5 else 1.)
				var reach := minf(extent*.36,rng.randf_range(33.,124.)*order)
				_crack(p,tail+turn,reach,width*rng.randf_range(.20,.57),gain*rng.randf_range(.52,.92),order-1)
			var taper := sqrt(maxf(0.,1.-(traveled+part+length)/extent))
			var next_gain := gain*minf(1.,taper*1.98)*rng.randf_range(.721,1.12)
			var next_width := width*taper*lens*rng.randf_range(.79,1.14)
			_ribbon(p,q,old_width,next_width,side,old_gain,next_gain)
			p = q
			tail = axis
			part += length
			old_gain = next_gain
			old_width = next_width
		traveled += run
		if rng.randf()<.083:
			side = -side

func _ribbon(a: Vector2,b: Vector2,wa: float,wb: float,side: float,ia: float,ib: float) -> void:
	var axis := (b-a).normalized()
	var wing := Vector2(-axis.y,axis.x)*side
	var inv := 1./maxf(.001,(b-a).length())
	var pad := Vector2.ONE*(2.84+maxf(wa,wb))
	var low := Vector2i((a.min(b)-pad).floor())
	var high := Vector2i((a.max(b)+pad).ceil())
	for y in range(low.y,high.y):
		var row := posmod(y,SEAMS)*SEAMS
		for x in range(low.x,high.x):
			var cursor := Vector2(x,y)-a
			var t := cursor.dot(axis)*inv
			if t<-.09 or t>1.09:
				continue
			t=clampf(t,0.,1.)
			var d := cursor.dot(wing)
			var w := lerpf(wa,wb,t)
			if d< -3.1 or d>w+1.9:
				continue
			var i := row+posmod(x,SEAMS)
			var grain := speckle[i]/255.
			var level := lerpf(ia,ib,t)*minf(1.,.51+w*.57)*(.58+.75*grain)
			var lip := .83+minf(1.148,w*.145)
			var glint := 1.-smoothstep(.0,lip,absf(d))
			var shadow := 1.-smoothstep(.26,lip*1.248,absf(d+lip*.866))
			var inner := 1.-smoothstep(.0,1.23,absf(d-w))
			var plate := smoothstep(-1.,1.,d)*(1.-smoothstep(.0,w+1.,d))
			var details := smoothstep(.49,.84,grain)
			var sheen := glint+plate*(.11+details*.21)+inner*(.115+details*.448)
			var edge := shadow*.91+plate*(.38-details*.29)
			bright[i]=maxf(bright[i],level*sheen)
			shade[i]=maxf(shade[i],level*edge)

func _air_pockets() -> void:
	# Воздух редко вкраплён равномерно. Мелкие пузырьки собираются
	# вокруг крупных и вдоль тонких каналов в направлении промерзания.
	for cluster in 182:
		var center := Vector2(rng.randf()*SEAMS,rng.randf()*SEAMS)
		var height := rng.randf_range(16.,86.)
		var width := rng.randf_range(2.,34.)
		var bend := rng.randf_range(-.47,.47)
		var stride := rng.randf_range(.39,1.)
		for j in rng.randi_range(6,87):
			var h := rng.randfn(0.,.51)
			var x := rng.randfn(0.,.523)*width+h*height*bend
			var p := center+Vector2(x,h*height)
			var r := .31+pow(rng.randf(),5.136)*3.81
			var stretch := rng.randf_range(.78,1.494)
			_bubble(p,r,stretch,stride)
			if r>2.31 and rng.randf()<.29:
				for k in rng.randi_range(3,10):
					p += Vector2(rng.randfn(0.,1.24),rng.randf_range(1.1,4.19))
					_bubble(p,rng.randf_range(.36,1.11),1.221,stride)

func _bubble(p: Vector2,r: float,stretch: float,gain: float) -> void:
	var pad := ceili(stretch*r+2.29)
	for y in range(roundi(p.y)-pad,roundi(p.y)+pad+1):
		var row := posmod(y,SEAMS)*SEAMS
		for x in range(roundi(p.x)-pad,roundi(p.x)+pad+1):
			var q := Vector2(x-p.x,(y-p.y)/stretch)
			var d := q.length()
			if d>r+1.2:
				continue
			var i := row+posmod(x,SEAMS)
			var rim := 1.-smoothstep(.12,1.02,absf(d-r))
			var center := 1.-smoothstep(.0,r+.414,d)
			var sky := 1.-smoothstep(.0,.78+r*.28,q.distance_to(Vector2(-.34,.38)*r))
			var angle := q.normalized().dot(Vector2(.49,-.87))
			var glint := rim*(.638+.57*angle)+1.21*sky
			var low := center*.34+(.56+.36*angle)*(1.-smoothstep(0.,.93,absf(d-r*.714)))
			var body := lerpf(center*.912,glint-low,smoothstep(.72,2.4,r))
			if absf(air[i])<absf(body)*gain:
				air[i]=body*gain

func _rime() -> void:
	fern.resize(FROST*FROST)
	for i in 106:
		var center := Vector2(rng.randf()*FROST,rng.randf()*FROST)
		var span := rng.randf_range(37.,142.)
		var tilt := rng.randf()*TAU
		for k in rng.randi_range(2,7):
			_branch(center,tilt+1.047*k,span*rng.randf_range(.462,1.123),rng.randf_range(.34,.97),2)
	var stone := _noise(FROST,FROST,.0151,5,FastNoiseLite.TYPE_PERLIN,.49,29.)
	var vertical := _noise(FROST,FROST/4,.0496,4,FastNoiseLite.TYPE_SIMPLEX_SMOOTH,.54,4.29)
	var mist := _noise(FROST,FROST,.0099,6,FastNoiseLite.TYPE_SIMPLEX_SMOOTH,.536,38.)
	var grit := _noise(FROST,FROST,.197,3)
	var packed := PackedByteArray()
	packed.resize(4*FROST*FROST)
	var preview := PackedByteArray()
	preview.resize(FROST*FROST)
	var height := PackedFloat32Array()
	height.resize(FROST*FROST)
	for i in FROST*FROST:
		height[i]=1.74*stone[i]+.391*vertical[i]+.065*grit[i]+25.*fern[i]
	for y in FROST:
		var row := y*FROST
		var north := posmod(y+1,FROST)*FROST
		var south := posmod(y-1,FROST)*FROST
		for x in FROST:
			var i := row+x
			var dx := height[row+posmod(x-1,FROST)]-height[row+(x+1)%FROST]
			var dy := height[south+x]-height[north+x]
			var powder := .65*fern[i]+(.43*stone[i]+.48*vertical[i]+.35*grit[i])/255.-.227
			packed[i*4] = clampi(128+roundi(dx*1.97),0,255)
			packed[i*4+1] = clampi(128+roundi(dy*1.97),0,255)
			packed[i*4+2] = clampi(roundi(powder*255.),0,255)
			packed[i*4+3] = mist[i]
			preview[i]=packed[i*4+2]
	_preview(preview,FROST,"rime")
	_store(FROST,packed,"rime")

func _branch(start: Vector2,angle: float,length: float,opacity: float,order: int) -> void:
	if length<1.6:
		return
	var p := start
	var axis := Vector2.from_angle(angle)
	var stride := rng.randf_range(3.21,6.1)
	var next := rng.randf_range(1.,stride+.98)
	var reach := .0
	while reach<length:
		var strength := (1.-.56*reach/length)*opacity
		var i := posmod(roundi(p.y),FROST)*FROST+posmod(roundi(p.x),FROST)
		fern[i]=maxf(fern[i],strength)
		if order>0 and reach>next:
			for side: int in [-1,1]:
				var w := rng.randf_range(.11,.35)*(length-reach*.85)
				_branch(p,angle+side*1.047,w,strength*rng.randf_range(.47,.89),order-1)
			next+=stride
		p+=axis*.78
		reach+=.78

func _preview(data: PackedByteArray,size: int,key: String) -> void:
	var sample := Image.create_from_data(size,size,false,Image.FORMAT_L8,data)
	sample.get_region(Rect2i(size/4,size/4,size/2,size/2)).save_png(PREVIEW+key+"-detail.png")
	sample.resize(size/2,size/2)
	sample.save_png(PREVIEW+key+".png")
