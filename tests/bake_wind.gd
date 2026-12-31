extends SceneTree
# Бесшовные скалярные поля для формы и блеска наста. Цветовые
# компоненты хранят данные в линейной шкале. Освещение рассчитывает сцена.
const N:=768

func layer(key:int,period:float,octaves:int)->Image:
	var fn=FastNoiseLite.new()
	fn.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.seed=key
	fn.frequency=1./period
	fn.fractal_octaves=octaves
	fn.fractal_gain=.43
	fn.fractal_lacunarity=2.14
	return fn.get_seamless_image(N,N,false,false,.11)

func _initialize():
	var a=layer(81031,143.,4)
	var b=layer(7919,46.,3)
	var c=layer(9067,17.,3)
	var d=layer(2837,3.8,2)
	var map=Image.create_empty(N,N,false,Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var big:=a.get_pixel(x,y).r
			var wave:=b.get_pixel(x,y).r
			var slice:=posmod(x+int(37.*big+19.*wave),N)
			var small:=c.get_pixel(slice,y).r
			var grain:=d.get_pixel(x,y).r
			map.set_pixel(x,y,Color(big,wave,small,grain))
	map.generate_mipmaps()
	# Упакованный ресурс сохраняет точные каналы без повторного импорта.
	var tex:=PortableCompressedTexture2D.new()
	tex.keep_compressed_buffer=true
	tex.create_from_image(map,PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	var ok:=ResourceSaver.save(tex,"res://world/wind.res")==OK
	var loaded=ResourceLoader.load("res://world/wind.res","",ResourceLoader.CACHE_MODE_IGNORE)
	ok=ok and loaded.get_width()==N and loaded.get_image().get_pixel(125,215).is_equal_approx(map.get_pixel(125,215))
	print("Наст ",tex.get_width()," × ",tex.get_height()," · поле ",ok)
	quit(0 if ok else 2)
