extends Node3D
## Двор «Инея» привязан к началу состава. Посылки и полотно не сдвигаются
## при изменении готовности семафора. Единственный источник фактов — Course.

const Post=preload("res://landmarks/iney_post.gd")
const Tower=preload("res://landmarks/iney_tower.gd")
const Key=preload("res://landmarks/iney_key.gd")
var post:=Post.new()
var tower:=Tower.new()
var key:=Key.new()
var course

func install(local) -> void:
	course=local
	post.install(self,course.state)
	tower.install(self,course.state)
	key.install(self,course.state,course.fixed())

func tick(dt:float,daylight:float) -> void:
	var dark:=1.-smoothstep(.08,.72,daylight)
	post.tick(dt,course.state,dark)
	tower.tick(dt,course.state,dark)
	key.tick(dt,course.state,course.fixed(),dark)
