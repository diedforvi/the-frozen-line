extends SceneTree
# Однократный рендер миниатюр с тем же освещением, что и у вращающихся моделей.
const Preview=preload("res://ui/preview.gd")
func _initialize():
	call_deferred("go")
func go():
	var p:=Preview.new()
	root.add_child(p)
	p.baking=true
	var folder:="res://ui/tiles/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for page in ["tools","vehicles","factory"]:
		for k in range(10 if page=="tools" else 6):
			p.focus(page,k)
			for i in range(4): await RenderingServer.frame_post_draw
			var im:Image=p.get_texture().get_image()
			var rect=im.get_used_rect()
			if rect.size.x<=1 or rect.size.y<=1: printerr("EMPTY TILE ",page,k);quit(2);return
			im=im.get_region(rect)
			var dim:=im.get_size()
			var scale:=minf(336./dim.x,248./dim.y)
			im.fix_alpha_edges()
			im.resize(roundi(dim.x*scale),roundi(dim.y*scale),Image.INTERPOLATE_LANCZOS)
			im.save_png(folder+page+str(k)+".png")
			print(page,k," ",dim," -> ",im.get_size())
	quit()
