extends "res://tests/tech_ride.gd"
## Копия допроезда от ближайшего проверенного финиша версии 1.4.
## Техника, груз и касса остаются в том состоянии, с которым приехали.
func _run()->void:
	if not _ok(run.d.chapter.exchange,"слот после главы"):return
	await super()
	if faults:return
	if not _ok(run.d.cleared==last+1 and run.d.riding==5,"точка сравнения"):return
	if not _ok(game.save_game(),"запись начального состояния"):return
	var dst:="user://mach_reference/crossing_%03d.sav"%(last+1)
	if not _ok(not FileAccess.file_exists(dst),"эталон уже есть "+dst):return
	var e:=DirAccess.copy_absolute(ProjectSettings.globalize_path(run.save_path),ProjectSettings.globalize_path(dst))
	_ok(e==OK,"копия эталона "+dst)
	print("Сохранён эталон ",dst)
