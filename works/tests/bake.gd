extends "res://hands/tests/bake.gd"
## Единое запекание сеток оборудования, надписей и мягких теней между деталями.
const Production = preload("res://works/station.gd")
const Drones = preload("res://works/robots.gd")
const Swift = preload("res://works/swift.gd")
const Extras=preload("res://works/modules.gd")
const Thermal=preload("res://works/thermal_form.gd")

func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://works/baked"))
	var args := OS.get_cmdline_user_args()
	for id in [0,1,3,4,5]:
		if not args.is_empty() and not args.has(str(id)):
			continue
		var m: ArrayMesh = Production.new().construct(id) if id<2 else Drones.new().construct(id)
		var result: ArrayMesh = await bake(m,0.17 if id<2 else 0.071,"unit%d"%id)
		var path := "res://works/baked/unit%d.res"%id
		var err := ResourceSaver.save(result,path,ResourceSaver.FLAG_COMPRESS)
		if err!=OK:
			push_error("Не удалось сохранить "+path)
			quit(1)
			return
		print("Сохранено ",path," вершин ",result.surface_get_array_len(0))
	if args.is_empty() or args.has("swift"):
		var result: ArrayMesh = await bake(Swift.Chassis.new().build(),.034,"swift")
		var path := "res://works/baked/swift.res"
		if ResourceSaver.save(result,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			push_error("Не удалось сохранить "+path)
			quit(1)
			return
		print("Сохранено ",path," вершин ",result.surface_get_array_len(0))
	if args.is_empty() or args.has("mods"):
		for model in [0,1,3,4,5]:
			if "mods" in args and args.size()>1 and not args.has(str(model)): continue
			for slot in 2:
				for lv in range(1,Extras.limit(model,slot)+1):
					var name:=Extras.key(model,slot,lv)
					var m:=Extras.new().construct(model,slot,lv)
					var b:ArrayMesh=await bake(m,.092 if model<2 else .056,name)
					var destination:="res://works/baked/"+name+".res"
					if ResourceSaver.save(b,destination,ResourceSaver.FLAG_COMPRESS)!=OK:
						push_error("Не удалось сохранить "+destination)
						quit(1)
						return
					print("Сохранено ",name," вершин ",b.surface_get_array_len(0))
	if args.is_empty() or args.has("thermal"):
		for slot in Thermal.PARTS:
			var key:="heat_"+str(slot)
			var generated:=Thermal.new().construct(slot)
			var textured:ArrayMesh=await bake(generated,.034 if slot=="jacket" else .019,key)
			if ResourceSaver.save(textured,"res://works/baked/"+key+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
				push_error("Не удалось сохранить "+key)
				quit(1)
				return
			print("Сохранено ",key," вершин ",textured.surface_get_array_len(0))
	await process_frame
	quit()
