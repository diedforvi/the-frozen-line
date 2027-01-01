extends RefCounted
## Необязательная запись живого игрового вида из сценария. При 60 Гц
## сохраняется каждый второй кадр. Вызов force_draw требует отдельного
## запуска с --disable-render-loop. Интерфейс остаётся частью вида.
var output:=""
var written:=0
var ticks:=0
var maximum:=0
var name:=""
var bad:=false

func begin(label:String,limit:int)->void:
	if bad or label==name:return
	name=label
	written=0
	ticks=0
	output="user://line_footage/"+label+"/"
	maximum=limit
	var path:=ProjectSettings.globalize_path(output)
	if DirAccess.make_dir_recursive_absolute(path)!=OK or FileAccess.file_exists(output+"00000.jpg"):
		push_error("Для записи нужна свободная папка "+path)
		bad=true
		return
	print("Начало проезда ",label,"   ",Engine.get_physics_frames(),"   ",path)

func stop()->void:
	if maximum>0:print("Конец проезда ",name,"   ",written," кадров")
	maximum=0

func sample(camera:Viewport)->void:
	if bad or maximum==0 or not is_instance_valid(camera):return
	ticks+=1
	if ticks%2==0:return
	RenderingServer.force_draw(false,1./30.)
	var frame:=camera.get_texture().get_image()
	if frame.is_empty() or frame.save_jpg(output+"%05d.jpg"%written,.963)!=OK:
		push_error("Кадр "+name+"   "+str(written)+" не записан")
		bad=true
		return
	written+=1
	if written>=maximum:stop()
