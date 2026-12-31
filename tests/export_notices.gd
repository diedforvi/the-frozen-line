extends SceneTree
# Список из той версии движка, с которой готовим игру. Тексты лицензий
# сохраняются на исходном языке. В игровых меню все надписи на русском.
func _initialize():
	var info:Dictionary=Engine.get_license_info()
	var parts:Array=Engine.get_copyright_info()
	var names:=info.keys()
	names.sort()
	var text:=PackedStringArray()
	text.append("Замёрзший поезд  ·  Полярная стрела")
	text.append("Уведомления о движке, библиотеках и шрифтах")
	text.append("Графика, модели, сценарии и окружение подготовлены для этой игры.")
	text.append("Музыка и эффекты созданы для проекта с помощью Sound и программного синтеза.\n")
	text.append("Движок Godot "+Engine.get_version_info().string)
	text.append(Engine.get_license_text())
	for font in ["Manrope","Unbounded"]:
		text.append("\nШрифт "+font+"\n")
		text.append(FileAccess.get_file_as_string("res://ui/fonts/"+font+"-LICENSE.txt"))
	text.append("\nКомпоненты, указанные в составе движка\n")
	for item in parts:
		text.append(item.name)
		for p in item.parts:
			for author in p.copyright:text.append("  "+author)
			text.append("  "+p.license)
	text.append("\nПолные тексты лицензий компонентов\n")
	for id in names:
		text.append("\n"+str(id)+"\n")
		text.append(info[id])
	var f:=FileAccess.open("res://ui/NOTICES.txt",FileAccess.WRITE)
	f.store_string("\n".join(text))
	f.close()
	print("Уведомления · ",parts.size()," компонентов, ",info.size()," лицензий")
	quit()

