extends "res://tests/frame_trip.gd"
## Короткие команды водителя с остановкой просмотра между кадрами.
## Читаем только зажатые действия и число тактов. Расположение рейки
## и ещё не снятого льда в выборе следующего действия не участвуют.
const KEYS={"w":"north","s":"south","a":"west","d":"east","c":"jump","p":"secondary","l":"primary","r":"sprint"}
var commands:=[]
var index_pic:=0

func _run_path(origin:int,args)->void:
	if not graphical or not stem.is_valid_identifier():_fail("Нужно окно и метка прогона");return
	if "quiet" in args:_press("hint")
	var path:=ProjectSettings.globalize_path(folder+"action.txt")
	if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
	for turn in 100:
		var file:="%03d"%index_pic
		await _snap(file)
		index_pic+=1
		paused=true
		var waiting:=Time.get_ticks_msec()
		print("Кадр ",file)
		while not FileAccess.file_exists(path):
			OS.delay_msec(75)
			await process_frame
			if Time.get_ticks_msec()-waiting>150000:
				paused=false
				_fail("Истекло время проверки")
				return
		var cmd:=FileAccess.get_file_as_string(path).strip_edges()
		DirAccess.remove_absolute(path)
		commands.append(cmd)
		paused=false
		if cmd=="end":break
		for action in cmd.split(" ",false):
			if action=="m":_press("map");await _wait_ticks(4);continue
			if action=="h":_press("hint");await _wait_ticks(4);continue
			var count:=0
			for c in action.to_lower():
				if c in KEYS:Input.action_press(KEYS[c])
				elif c.is_valid_int():count=count*10+int(c)
			await _wait_ticks(clampi(count,1,540))
			for key in KEYS.values():Input.action_release(key)
	await checkpoint_at("Финиш")
	if scene.ui.page=="map":_press("map")
	await _wait_ticks(4)
	await _check_save()
	FileAccess.open(folder+"path.json",FileAccess.WRITE).store_string(JSON.stringify({"press":commands,"count":session.d.cleared,"at":origin,"kg":session.d.comb_kg,"time":times["Финиш"],"paid":paid,"error":failed},"\t"))

