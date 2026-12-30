extends SceneTree
## Бесшовные карты выветривания, сколов и трещин местной породы.
const WIDTH := 768
const TARGET := "res://landmarks/schist.res"

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	_run.call_deferred()

func _noise(tag: int,mode: int,freq: float,octaves: int,weight: float,ridges: bool=false) -> PackedByteArray:
	var g:=FastNoiseLite.new()
	g.seed=tag
	g.frequency=freq
	g.noise_type=mode
	g.fractal_type=FastNoiseLite.FRACTAL_RIDGED if ridges else FastNoiseLite.FRACTAL_FBM
	g.fractal_octaves=octaves
	g.fractal_lacunarity=2.131
	g.fractal_gain=weight
	g.fractal_weighted_strength=.14
	if mode==FastNoiseLite.TYPE_CELLULAR:
		g.cellular_distance_function=FastNoiseLite.DISTANCE_HYBRID
		g.cellular_return_type=FastNoiseLite.RETURN_DISTANCE2_SUB
		g.cellular_jitter=.933
		g.domain_warp_enabled=true
		g.domain_warp_frequency=.017
		g.domain_warp_amplitude=12.
		g.domain_warp_fractal_octaves=4
		g.domain_warp_fractal_gain=.43
	var image:=g.get_seamless_image(WIDTH,WIDTH,false,false,.164)
	if image.get_format()!=Image.FORMAT_L8:
		image.convert(Image.FORMAT_L8)
	return image.get_data()

func _run() -> void:
	var layers: Array[PackedByteArray]=[
		_noise(3158,FastNoiseLite.TYPE_SIMPLEX,.0192,6,.575,true),
		_noise(623042,FastNoiseLite.TYPE_SIMPLEX_SMOOTH,.036,5,.575),
		_noise(619,FastNoiseLite.TYPE_CELLULAR,.0165,2,.19),
		_noise(713455,FastNoiseLite.TYPE_SIMPLEX,.102,4,.63)
	]
	var texels:=PackedByteArray()
	texels.resize(4*WIDTH*WIDTH)
	for k in 4:
		var low:=255
		var high:=0
		var avg:=0
		var src:=layers[k]
		for idx in WIDTH*WIDTH:
			texels[4*idx+k]=src[idx]
			low=mini(low,src[idx])
			high=maxi(high,src[idx])
			avg+=src[idx]
		print(k,"   минимум ",low,"   среднее %.2f   максимум "%(avg/float(WIDTH*WIDTH)),high)
	var image:=Image.create_from_data(WIDTH,WIDTH,false,Image.FORMAT_RGBA8,texels)
	if image.generate_mipmaps()!=OK:
		push_error("Не удалось построить уровни детализации")
		quit(2)
		return
	var tex:=ImageTexture.create_from_image(image)
	if ResourceSaver.save(tex,TARGET,ResourceSaver.FLAG_COMPRESS)!=OK:
		push_error("Не удалось сохранить "+TARGET)
		quit(2)
		return
	print("Карта рельефа %.2f МБ"%(FileAccess.get_file_as_bytes(TARGET).size()*1e-6))
	quit()

