extends SceneTree
# Один сэмплер для четырёх вариантов ледяного рисунка.
# Каждый канал хранит толщину инея, текстура общая для всего состава.
const N:=512
var rand:=RandomNumberGenerator.new()
var mask:=PackedByteArray()
var jacket:=FastNoiseLite.new()

func _initialize():
	var bytes:=PackedByteArray()
	bytes.resize(N*N*4)
	for variant in 4:
		rand.seed=47011+variant*73
		jacket.seed=827+variant*97
		jacket.frequency=.0214
		jacket.fractal_octaves=5
		mask.resize(N*N)
		mask.fill(0)
		_pane(variant)
		if variant==0:
			Image.create_from_data(N,N,false,Image.FORMAT_L8,mask).save_png("/tmp/fg_hoarfrost.png")
		for i in N*N:
			bytes[i*4+variant]=mask[i]
	var img:=Image.create_from_data(N,N,false,Image.FORMAT_RGBA8,bytes)
	img.generate_mipmaps()
	var texture:=ImageTexture.create_from_image(img)
	var err:=ResourceSaver.save(texture,"res://train/rime.res",ResourceSaver.FLAG_COMPRESS)
	if err==OK:
		print("Иней • 4 варианта с картами уменьшения")
	else:
		printerr("Невозможно сохранить иней ",error_string(err))
	quit(0 if err==OK else 1)

func _pane(variant:int):
	for y in N:
		for x in N:
			var q:=Vector2(float(x)/N,float(y)/N)
			var n:=jacket.get_noise_2d(x,y)
			var film:=jacket.get_noise_2d(x*4.2,y*4.2)
			var edge:=minf(minf(q.x,1.-q.x),minf(q.y*.807,(1.-q.y)*1.13))
			var smoke:=1.-smoothstep(.032,.169,edge+n*.111+film*.052)
			var a:=smoke*(.396+.295*n+.247*film+rand.randf_range(-.131,.133))
			a+=.303*(1.-smoothstep(.042,.083,edge+.028*n))
			mask[y*N+x]=clampi(roundi(a*255.),0,255)
	for i in 11:
		var u:=(i+rand.randf_range(.27,.79))/11.
		var h:=rand.randf_range(.084,.221)+.112*absf(2.*u-1.)
		if i==(variant*3+1)%10: h=.352
		_sprig(Vector2(u,.031)*N,PI*.5+rand.randf_range(-.731,.731),h*N,2,rand.randf_range(.74,1.))
	for i in 8:
		var u:=(i+rand.randf_range(.23,.77))/8.
		_sprig(Vector2(u,.968)*N,-PI*.5+rand.randf_range(-.779,.657),N*rand.randf_range(.066,.146),2,.747)
	for side:float in [0.,1.]:
		for i in 9:
			var h:=(i+.5)/9.
			var rot:=(0. if side==0. else PI)+rand.randf_range(-.767,.767)
			_sprig(Vector2(.031+side*.938,h)*N,rot,N*rand.randf_range(.087,.205),2,.839)
	for i in 33:
		var c:=Vector2(rand.randf(),rand.randf())
		if minf(minf(c.x,c.y),minf(1.-c.x,1.-c.y))>.212:continue
		var r:=rand.randf_range(.01,.031)*N
		var phase:=rand.randf_range(0.,PI*.5)
		for a in 6:
			_sprig(c*N,phase+a*PI/3.,r,1,.522)

func _sprig(origin:Vector2,angle:float,length:float,level:int,opacity:float):
	var count:int=[1,5,11][level]
	var dir:=Vector2.RIGHT.rotated(angle)
	var curve:=rand.randf_range(-.104,.104)
	var prev:=origin
	for i in count:
		var t:=float(i+1)/count
		var tip:=origin+dir*length*t+dir.orthogonal()*sin(t*PI)*curve*length
		var r:float=[.34,.612,1.317][level]*(1.-.629*t)
		_segment(prev,tip,r,opacity)
		if level>0 and length>4. and i<count-1:
			for side:float in [-1,1]:
				var tilt:=rand.randf_range(.548,1.044)*side
				var step:=length*(.38-.241*t)*rand.randf_range(.769,1.152)
				_sprig(tip,angle+tilt,step,level-1,opacity*rand.randf_range(.711,1.))
		prev=tip

func _segment(a:Vector2,b:Vector2,radius:float,opacity:float):
	var dist:=a.distance_to(b)
	var count:=maxi(1,ceili(dist*1.07))
	for i in count+1:
		var p:=a.lerp(b,float(i)/count)
		for y in range(maxi(0,floori(p.y-radius)),mini(N,ceili(p.y+radius)+1)):
			for x in range(maxi(0,floori(p.x-radius)),mini(N,ceili(p.x+radius)+1)):
				var w:=clampf(1.+radius-p.distance_to(Vector2(x,y)),0.,1.)
				var old:=int(mask[y*N+x])
				mask[y*N+x]=clampi(roundi(w*opacity*(255-old)),0,255-old)+old
