extends "res://hands/tests/bake.gd"
## Повторная сборка лебёдки только при изменениях в winch_parts.gd.
const Parts=preload("res://hands/winch_parts.gd")

func build() -> void:
	var args:=OS.get_cmdline_user_args()
	for key in ["frame","drum","pawl","claw","shoe","fairlead","chisel"]:
		if not args.is_empty() and not key in args:continue
		var m:=Parts.new().construct(key)
		var result:=await bake(m,.012,key)
		var path:String=FOLDER+"winch_"+key+".res"
		if ResourceSaver.save(result,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			printerr("Ошибка сборки ",path)
			quit(1)
			return
		print("Собрано ",path," · вершин ",result.surface_get_array_len(0))
	await process_frame
	quit()
