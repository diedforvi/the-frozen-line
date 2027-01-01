extends "res://tests/wharf_sale.gd"
## Крупный HUD при первой продаже. Все записи и кадры принадлежат тестовому профилю.
var narrow_sum_seen:=false
var large_sum_seen:=false

func _first()->void:
	if not expect(not scene.prefs.opts.large_hud,"У чистого профиля обычный интерфейс"):return
	await _option(true)
	if failed=="":await super()

func _option(active:bool)->void:
	scene.open_menu("settings")
	await _advance(3)
	if not expect(scene.prefs.opts.large_hud!=active,"Новое значение настройки"):return
	# Обычный обработчик пишет настройки. Системный ввод на этом стенде выключен.
	scene.set_process_input(false)
	scene.test_mode=false
	await click("bool","large_hud")
	scene.test_mode=true
	if not expect(scene.prefs.opts.large_hud==active,"Переключатель крупного интерфейса"):return
	var copied:=ConfigFile.new()
	if not expect(copied.load(scene.prefs.save_path)==OK and copied.get_value("game","large_hud")==active,"Настройка записана"):return
	scene.close_menu()
	await _advance(4)

func _sale(again:bool)->void:
	if again and not expect(scene.prefs.opts.large_hud,"Выбор размера восстановлен при новом запуске"):return
	await super(again)

func _layout()->void:
	# Этот участок готовит крупные суммы без изменения проверенного файла партии.
	session.d.money=44474906.49
	await super()
	if not expect(narrow_sum_seen and large_sum_seen,"Обе суммы появились в крупном режиме"):return
	# Вернуть назначение, которое использует сохранённая перед продажей партия.
	scene.prefs.assign("transfer",KEY_U)
	var before:=_band()
	await _option(false)
	await _snap("wide_standard")
	if not expect(_band()==before and scene.ui.prompt_area==Rect2(),"В обычном режиме та же сумма и действие"):return
	await _option(true)
	await _snap("wide_again")

func _snap(name_text:String)->void:
	if not graphical or not failed.is_empty():return
	await RenderingServer.frame_post_draw
	var ui=scene.ui
	if ui.page!="":return
	var prefix:="large" if scene.prefs.opts.large_hud else "standard"
	var output:="user://large_hud/%dx%d/"%[root.size.x,root.size.y]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	if not expect(root.get_texture().get_image().save_png(output+prefix+"_"+name_text+".png")==OK,"Запись снимка"):return
	if not scene.prefs.opts.large_hud:return
	var sale:Rect2=ui.shipping_area
	var prompt:Rect2=ui.prompt_area
	var viewport:=Rect2(Vector2.ZERO,ui.size)
	var aim:=Rect2(ui.center-Vector2(12.,12.),Vector2(24.,24.))
	for area in [sale,prompt,ui.caption_area]:
		if area.has_area() and not expect(viewport.encloses(area) and not area.intersects(aim),"Подсказки в окне вокруг прицела · "+name_text):return
	if sale.has_area() and prompt.has_area():
		if not expect(not sale.intersects(prompt),"Предложение и действие по отдельности"):return
	if prompt.has_area() and ui.caption_area.has_area():
		if not expect(not prompt.intersects(ui.caption_area),"Подсказка и рация одновременно"):return
	var text:=_band()
	if name_text in ["ready","restored"] and text.contains("9,35 ₽"):
		narrow_sum_seen=true
	if name_text in ["wide","ready"]:
		# Вторая фотография того же действия в обычном режиме.
		scene.prefs.opts.large_hud=false
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		if not expect(root.get_texture().get_image().save_png(output+"standard_"+name_text+".png")==OK,"Сравнение с обычным размером"):return
		scene.prefs.opts.large_hud=true
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
	if name_text=="wide":
		large_sum_seen=text.contains(scene.prefs.label("transfer")) and text.contains(S.Ledger.rub(smelter.bill,false))
		if not expect(sale.size.y>=80.,"Операция и состояние приёмника в разных строках"):return
	if text!="" and sale.has_area():
		var segments:=text.split("    /    ",false,1)
		for row in ui.paragraph(segments[-1],sale.size.x-42.,26,ui.heavy):
			if not expect(ui.length(row,26,ui.heavy)<=sale.size.x-42.+.5,"Клавиша, действие и цена помещаются без сжатия"):return
	print(name_text," · ",prefix," · продажа ",sale," · действие ",prompt)
