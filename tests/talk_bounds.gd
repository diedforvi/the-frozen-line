extends RefCounted
## Та же разбивка, что в окне. Проверяем ширину каждой строки до рисования,
## непрерывность реплик и отсутствие наложений при разных размерах букв.
static func check(ui,card:Dictionary,zoom:float)->String:
	var form:Dictionary=ui.talk_layout(card,zoom)
	if form.height>ui.size.y-4.:return "Панель выше окна"
	if form.font<18 or form.option_size<17:return "Слишком мелкий шрифт"
	if not _fits(ui,card.body,form.body,form.font,492.):return "Текст реплики"
	if form.options.size()!=card.rows.size():return "Нет всех вариантов"
	var last:float=160.+form.body.size()*form.step
	for i in form.options.size():
		var entry:Dictionary=form.options[i]
		var line:String=card.rows[i][0]
		if not _fits(ui,line,entry.words,form.option_size,389.,ui.heavy):return "Текст кнопки "+line
		if entry.top<last or entry.gap-10.<form.answer_step*entry.words.size():return "Высота кнопки "+line
		last=entry.top+entry.gap
	if last>form.height-55.:return "Ответ заходит на управление"
	return ""

static func _fits(ui,phrase:String,words:PackedStringArray,sz:int,width:float,font:Font=null)->bool:
	if phrase.replace("\n"," ")!=" ".join(words):return false
	for line in words:
		if ui.length(line,sz,font)>width:return false
	return true
