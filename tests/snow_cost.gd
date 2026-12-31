extends SceneTree
## Насыщенный наст у вагона № 001. Измеряется работа процессора без отрисовки.
const Tracks=preload("res://world/treads.gd")

func _initialize():
	for boots in [true,false]:
		var data:=PackedVector4Array()
		for i in 224:
			var key:=Vector4(4.5+1.4*sin(.2*i),6.*cos(.061*i),.38*i,1.66)
			if boots:key.w=1. if i%2==0 else -1.
			data.append(key)
		var timings:=[]
		var initial:=[]
		var slice_times:=[]
		var single:=[]
		var same:=true
		var signature:=0
		for i in 7:
			var t=Tracks.new(0,ShaderMaterial.new())
			var start=Time.get_ticks_usec()
			t.refresh(data)
			var cost:float=(Time.get_ticks_usec()-start)*.001
			initial.append(cost)
			while t.replay:
				var clock:=Time.get_ticks_usec()
				t.continue_refresh(5)
				slice_times.append((Time.get_ticks_usec()-clock)*.001)
			timings.append((Time.get_ticks_usec()-start)*.001)
			var stamp=hash(t.presses.get_data())+ (hash(t.soles.get_data()) if t.soles else 0)
			if i==0:signature=stamp
			else:same=same and stamp==signature
			for n in range(10,110):
				var s:=Time.get_ticks_usec()
				t.press(data[n])
				single.append((Time.get_ticks_usec()-s)*.001)
		timings.sort()
		initial.sort()
		single.sort()
		slice_times.sort()
		print("Восстановление за такт, мс · середина ",slice_times[int(slice_times.size()*.5)]," · 95-й ",slice_times[int(slice_times.size()*.95)]," · максимум ",slice_times.back())
		# В момент обновления игрок продолжает шагать, а оборудование перемещается.
		var a=Tracks.new(0,ShaderMaterial.new())
		var b=Tracks.new(0,ShaderMaterial.new())
		for item in data:a.press(item)
		b.refresh(data)
		for j in 17:
			b.continue_refresh(5)
			var key:=Vector4(4.5+.09*j,6.41,.2*j,-1.)
			a.press(key)
			b.press(key)
		var anchors=[Vector4(5.,6.,.2,2.)]
		a.update_layout(anchors)
		b.update_layout(anchors)
		while b.continue_refresh(5):pass
		same=same and a.presses.get_data()==b.presses.get_data() and a.soles.get_data()==b.soles.get_data()
		b.refresh(data)
		b.continue_refresh(5)
		b.release()
		same=same and not b.replay and not b.presses and not b.soles and b.records.is_empty()
		print("Шаги " if boots else "Колея ", " · 224 записи, мс · старт ",initial[3]," · все ",timings[3]," · один шаг ",single[350]," · перцентиль 95 ",single[665]," · одинаковые ",same)
		if not same:
			quit(1)
			return
	quit()
