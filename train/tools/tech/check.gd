extends SceneTree
# Контроль масштаба, прозрачности и читаемости на двух фонах.
const Bake = preload("res://train/tools/tech/bake.gd")
const Catalog = preload("res://core/catalog.gd")
const RailProjects = preload("res://core/projects.gd")
const EXTRAS := ["steel","filter","sonar","cutter","survey","post","winch","geyser","relay","pilot","dispatch"]

func _initialize():
	var preview := OS.get_cmdline_user_args().has("--preview")
	var location := Bake.TEST if preview else Bake.PATH
	var ids := Catalog.UPGRADES.keys()+EXTRAS+RailProjects.DB.keys()
	var issues := []
	var signatures := {}
	var grouped := []
	for entry in Bake.GROUPS:
		grouped.append_array(entry[1])
	for id in ids:
		if grouped.count(id) != 1:
			issues.append("Нет уникальной модели "+id)
	for id in grouped:
		if not id in ids:
			issues.append("Неизвестный ключ "+id)
	var count := 0
	var prefix := "/tmp/fg_tech_preview" if preview else "/tmp/fg_tech_check"
	for page in ceili(grouped.size()/30.):
		var rows := ceili(mini(30,grouped.size()-page*30)/6.)
		var sheet := Image.create_empty(6*180,rows*256,false,Image.FORMAT_RGBA8)
		sheet.fill(Color("113247"))
		for i in mini(30,grouped.size()-page*30):
			var id:String=grouped[page*30+i]
			var at:=Vector2i(i%6*180,floori(i/6.)*256)
			sheet.fill_rect(Rect2i(at+Vector2i(0,177),Vector2i(180,79)),Color("dfedf1"))
			var path:=location+id+".png"
			if not FileAccess.file_exists(path):
				issues.append("Нет файла "+id)
				continue
			var graphic:=Image.new()
			var bytes:=FileAccess.get_file_as_bytes(path)
			if signatures.has(hash(bytes)):
				issues.append("Повтор "+id+" и "+signatures[hash(bytes)])
			signatures[hash(bytes)]=id
			if graphic.load_png_from_buffer(bytes)!=OK:
				issues.append("Нечитаемый файл "+id)
				continue
			var rect:=graphic.get_used_rect()
			if maxi(graphic.get_width(),graphic.get_height())!=320 or graphic.detect_alpha()==Image.ALPHA_NONE:
				issues.append("Ошибка размера или прозрачности "+id)
			if rect.size.x<graphic.get_width()-2 or rect.size.y<graphic.get_height()-2:
				issues.append("Избыточные поля "+id)
			for size:int in [155,72]:
				var pic:=graphic.duplicate() as Image
				var factor:=size/320.
				pic.resize(roundi(pic.get_width()*factor),roundi(pic.get_height()*factor),Image.INTERPOLATE_LANCZOS)
				var pos:=at+Vector2i(90,87 if size==155 else 216)-Vector2i(Vector2(pic.get_size())*.5)
				sheet.blend_rect(pic,Rect2i(Vector2i.ZERO,pic.get_size()),pos)
			count+=1
		var outfile:=prefix+("" if page==0 else "_%d" % page)+".png"
		if sheet.save_png(outfile)!=OK:
			issues.append("Не удалось записать "+outfile)
	print("Проверено ",count," / ",ids.size()," • ошибок ",issues.size())
	for issue in issues:
		printerr(issue)
	quit(0 if issues.is_empty() else 1)
