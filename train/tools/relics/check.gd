extends SceneTree
## Проверка файлов коллекции. Две контактные пробы в крупном и малом масштабе.
const Bake = preload("res://train/tools/relics/bake.gd")
const Catalog = preload("res://core/catalog.gd")

func _initialize():
	var preview := OS.get_cmdline_user_args().has("--preview")
	var location := Bake.TEST if preview else Bake.PATH
	var images := []
	var fingerprints := {}
	var trouble := []
	var papers := []
	for i in ceili(Catalog.RELICS.size()/16.):
		var page := Image.create_empty(4*227,4*291,false,Image.FORMAT_RGBA8)
		page.fill(Color("113247"))
		papers.append(page)
	for id in Catalog.RELICS.size():
		var at:=Vector2i(id%4*227, floori(id%16/4.)*291)
		var paper:Image=papers[id >> 4]
		paper.fill_rect(Rect2i(at+Vector2i(0,218),Vector2i(227,73)),Color("dfedf1"))
		var path:=location+str(id)+".png"
		if not FileAccess.file_exists(path):
			trouble.append("Файл отсутствует %s" % path)
			continue
		var bytes:=FileAccess.get_file_as_bytes(path)
		var pic:=Image.new()
		if pic.load_png_from_buffer(bytes)!=OK:
			trouble.append("Нечитаемый файл %s" % path)
			continue
		if fingerprints.has(hash(bytes)):
			trouble.append("Повтор %s и %s" % [path,fingerprints[hash(bytes)]])
		fingerprints[hash(bytes)]=path
		if maxi(pic.get_width(),pic.get_height())!=420 or pic.detect_alpha()==Image.ALPHA_NONE:
			trouble.append("Нет прозрачности или неверный размер %s" % path)
		var rect:=pic.get_used_rect()
		if rect.size.x<pic.get_width()-2 or rect.size.y<pic.get_height()-2:
			trouble.append("Избыточные поля %s" % path)
		for edge:int in [201,58]:
			var sample:=pic.duplicate() as Image
			var ratio:=edge/420.
			sample.resize(roundi(pic.get_width()*ratio),roundi(pic.get_height()*ratio),Image.INTERPOLATE_LANCZOS)
			var pos:=at+Vector2i(113,109 if edge==201 else 254)-Vector2i(Vector2(sample.get_size())*.5)
			paper.blend_rect(sample,Rect2i(Vector2i.ZERO,sample.get_size()),pos)
		images.append(path)
	for j in papers.size():
		var prefix:="/tmp/fg_relics_preview_" if preview else "/tmp/fg_relics_check_"
		if papers[j].save_png(prefix+str(j)+".png")!=OK:
			trouble.append("Не удалось записать пробу %d" % j)
	print("Проверено предметов ",images.size()," / ",Catalog.RELICS.size()," • ошибок ",trouble.size())
	for issue in trouble:
		printerr(issue)
	quit(0 if trouble.is_empty() else 1)
