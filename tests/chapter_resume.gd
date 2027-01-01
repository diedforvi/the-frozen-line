extends "res://tests/chapter_play.gd"
## Полное прохождение с нуля. На середине каждого плана останавливаем
## монтаж и загружаем обычную запись. Сравнение кадров идёт до наложения
## интерфейса, чтобы надпись о загрузке не влияла на результат.
var measured:={}
var worst:=.0
var peak:=""
var deviations:=PackedStringArray()

func normal():
	await super.normal()
	if failed!="":return
	for id in Ch.CLIPS:
		for k in Ch.Cuts.FILMS[id]:
			check(measured.has(k),"нет точки восстановления "+k)
	var f:=FileAccess.open(folder+"resume.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"plans":measured,"loads":saved_count,"graphical":graphical,
		"max_difference":worst,"peak":peak,"deviations":deviations},"\t"))
	f.close()
	print("Планов ",measured.size()," • разница кадров ",worst," ",peak," • отклонения ",deviations)
	check(deviations.is_empty(),"расхождения после загрузки")

func _snap(label:String)->void:
	if failed!="":return
	if not label.begins_with("story_"):
		if args.has("sampled"):await super._snap(label)
		return
	var m=scene.chapter
	var k:String=label.trim_prefix("story_")
	if not check(m.cinematic and m.shot==k and not m.f.replay and not measured.has(k),"первый показ "+k):return
	var held:bool=m.pulling
	var flat:bool=m.frozen
	_press("menu")
	await _advance(5)
	if not check(m.paused,"пауза "+k):return
	var plan:Dictionary=session.d.chapter.duplicate(true)
	var lines:Array=m.caption.duplicate(true)
	var old:Transform3D=m.lens.global_transform
	var optics:=Vector3(m.lens.fov,m.lens.h_offset,m.lens.v_offset)
	var now:float=m.now
	var when:float=session.d.elapsed
	var mem:Image
	if graphical:
		if args.has("sampled"):
			m.screen.render_target_update_mode=SubViewport.UPDATE_ONCE
			await process_frame
			RenderingServer.force_draw(false)
		else:await RenderingServer.frame_post_draw
		mem=m.screen.get_texture().get_image()
	await reload_game()
	if failed!="":return
	if not check(m.paused and m.loaded and k==m.shot and not m.pulling and m.frozen==flat,"возврат в план "+k):return
	check(m.now==now and session.d.chapter==plan,k+" отметка")
	check(session.d.elapsed==when and m.caption==lines,k+" часы и субтитры")
	if not old.is_equal_approx(m.lens.global_transform) or not optics.is_equal_approx(Vector3(m.lens.fov,m.lens.h_offset,m.lens.v_offset)):
		print("Камера ",k," ",old," ",m.lens.global_transform," ",optics," ",m.lens.fov)
		deviations.append("камера "+k)
	var err:=.0
	if graphical:
		if args.has("sampled"):
			m.screen.render_target_update_mode=SubViewport.UPDATE_ONCE
			await process_frame
			RenderingServer.force_draw(false)
		else:await RenderingServer.frame_post_draw
		var copy:Image=m.screen.get_texture().get_image()
		if not check(mem.get_size()==copy.get_size(),k+" размер кадра"):return
		# Уменьшенная копия нужна для замера композиции. Сохраняем обе исходные.
		mem.save_jpg(folder+k+"_a.jpg",.95)
		copy.save_jpg(folder+k+"_b.jpg",.95)
		mem.resize(160,100,Image.INTERPOLATE_LANCZOS)
		copy.resize(160,100,Image.INTERPOLATE_LANCZOS)
		var left:=mem.get_data()
		var right:=copy.get_data()
		var n:=0
		for i in left.size():n+=absi(left[i]-right[i])
		err=float(n)/(255.*left.size())
		if err>.008:deviations.append("проекция "+k)
		if err>worst:
			worst=err
			peak=k
	measured[k]={"seconds":now,"normalized_difference":err,"paused_action":flat or held}
	print("Восстановлен план ",k,"   %.3f   %.6f"%[now,err])
	_press("menu")
	if held:
		# Загрузка освобождает кнопку. После возврата нажимаем повторно.
		ripple(KEY_F,true)
	await _advance(3)

