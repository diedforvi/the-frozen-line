extends SceneTree
const F = preload("res://ice/field.gd")
func _init()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed = 781
	var n:=0
	var max_err:=0.
	var max_mass_err:=0.
	var fails:=0
	for depth in [.4,1.14,2.95]:
		var f := F.new()
		f.setup(0,depth,{})
		for i in 86:
			var a := f.mesh_copy() as F
			var b := f.mesh_copy() as F
			a.initial_kg = f.initial_kg
			a.left_kg = f.left_kg
			b.initial_kg = f.initial_kg
			b.left_kg = f.left_kg
			var center := Vector3(rng.randf_range(-5.,5.),rng.randf_range(-1.,8.),rng.randf_range(-11.,11.))
			var axes := Vector3(rng.randf_range(.27,12.), rng.randf_range(.25,5.6),rng.randf_range(.3,8.5))
			var cap:float = [1.,14000.,6000.,.04,870.,2200.,350.,17000.,32.][i%9]
			var axis := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
			if i%2==0:
				center=f.next_target()
			var val_a:=a.cut(center,axes,cap,axis)
			var val_b:=b._subtract(center,axes,cap,axis,false)
			n+=1
			max_mass_err=maxf(max_mass_err,absf(val_a-val_b))
			if a.values!=b.values:
				var err:=0.
				for k in a.values.size():
					err=maxf(err,absf(a.values[k]-b.values[k]))
				max_err=maxf(max_err,err)
				if err>.001 or a.signs!=b.signs:
					print("bad ",depth," ",i," ",center," ",axes," ",axis, " e ",err, " masses ",val_a," ",val_b)
					fails+=1
			if i%7==6:
				f.cut(f.next_target(),Vector3(1.7,1.2,2.0),900.)
		# Вторая серия последовательно пересекает ранее опустошённые
		# интервалы. Эталон каждый раз проходит строки без этого кэша.
		var active := F.new()
		var baseline := F.new()
		active.setup(282,depth,{})
		baseline.setup(282,depth,{})
		for i in 64:
			if active.cleared:
				break
			var p := Vector3(rng.randf_range(-4.,4.),rng.randf_range(-.3,5.),rng.randf_range(-10.,10.))
			var r := Vector3(rng.randf_range(3.,7.),rng.randf_range(1.5,4.),rng.randf_range(2.,5.))
			var axis := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
			var cap: float = [200000.,.1,2000.,200000.,700.,10400.][i%6]
			var given := active.cut(p,r,cap,axis)
			baseline._empty_spans.clear()
			var direct := baseline._subtract(p,r,cap,axis,false)
			max_mass_err = maxf(max_mass_err,absf(given-direct))
			if active.values!=baseline.values or active.signs!=baseline.signs or absf(given-direct)>.00001:
				print("Различие при перекрытии выемок ",depth," ",i)
				fails += 1
				break
			n += 1
	print("Parity ", n, " max cell err ",max_err," mass ",max_mass_err," fails ",fails)
	quit(fails)
