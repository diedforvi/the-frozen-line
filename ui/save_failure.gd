extends ColorRect
## Вопрос при неудачной записи поверх исходной сцены или меню.
## Маршрут, открытая реплика и выбранный ответ остаются на месте до решения.
signal stay_requested
signal retry_requested
signal discard_requested

const Ink=preload("res://ui/ink.gd")
const EXPLANATION:="Проверьте свободное место и доступ к папке сохранений. Можно остаться в игре или повторить запись."
var status:=Label.new()
var stay:=Button.new()
var retry:=Button.new()
var discard:=Button.new()
var previous_pause:=false
var previous_mouse:=Input.MOUSE_MODE_VISIBLE
var previous_focus:Control

func present(to_menu:bool,scale:float,ink:Ink)->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color=Color(0.02,0.06,0.06,0.86)
	previous_focus=get_viewport().gui_get_focus_owner()
	previous_mouse=Input.mouse_mode
	previous_pause=get_tree().paused
	get_tree().paused=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card:=PanelContainer.new()
	card.custom_minimum_size.x=700.
	var box:=StyleBoxFlat.new()
	box.bg_color=Ink.PANEL
	box.border_color=Ink.LINE
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	for side in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:
		box.set_content_margin(side,28.)
	card.add_theme_stylebox_override("panel",box)
	center.add_child(card)
	var content:=VBoxContainer.new()
	content.add_theme_constant_override("separation",14)
	card.add_child(content)
	var heading:=Label.new()
	heading.text="Не удалось сохранить маршрут"
	heading.add_theme_color_override("font_color",Ink.WARN)
	heading.add_theme_font_override("font",ink.heavy)
	heading.add_theme_font_size_override("font_size",roundi(28.*scale))
	content.add_child(heading)
	status.text=EXPLANATION
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_override("font",ink.body)
	status.add_theme_color_override("font_color",Ink.PAPER)
	status.add_theme_font_size_override("font_size",roundi(22.*scale))
	content.add_child(status)
	stay.text="Остаться"
	retry.text="Сохранить и выйти в меню" if to_menu else "Сохранить и закрыть игру"
	discard.text="В меню без сохранения" if to_menu else "Закрыть игру без сохранения"
	for button in [stay,retry,discard]:
		button.custom_minimum_size.y=54.
		button.add_theme_font_override("font",ink.heavy)
		button.add_theme_color_override("font_color",Ink.PAPER)
		button.add_theme_color_override("font_focus_color",Ink.BRASS)
		button.add_theme_font_size_override("font_size",roundi(21.*scale))
		content.add_child(button)
	# Фокус остаётся внутри вопроса в обе стороны.
	stay.focus_previous=stay.get_path_to(discard)
	stay.focus_neighbor_top=stay.focus_previous
	discard.focus_next=discard.get_path_to(stay)
	discard.focus_neighbor_bottom=discard.focus_next
	stay.pressed.connect(stay_requested.emit)
	retry.pressed.connect(retry_requested.emit)
	discard.pressed.connect(discard_requested.emit)
	stay.grab_focus()

func failed_again()->void:
	status.text="Запись снова не удалась. "+EXPLANATION
	retry.grab_focus()

func dismiss()->void:
	hide()
	set_process_input(false)
	get_tree().paused=previous_pause
	Input.mouse_mode=previous_mouse
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
		previous_focus.grab_focus()
	queue_free()

func _input(event:InputEvent)->void:
	if not visible:return
	# ЛКМ всегда выбирает кнопку под указателем, в том числе при переназначении.
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:return
	if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		stay_requested.emit()
	elif event.is_action_pressed("save"):
		get_viewport().set_input_as_handled()
		retry_requested.emit()
