extends SceneTree
func _initialize() -> void: run.call_deferred()
func shot(name: String) -> void:
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://captures/"+name+".png")
func run() -> void:
 var g=load("res://scripts/main.gd").new()
 root.add_child(g)
 AudioServer.set_bus_mute(0,true)
 g.frontend.open_tutorial(g,0,false)
 for page in 3:
  g.frontend.tutorial_page=page
  await shot("tutorial-0-"+str(page))
 g.frontend.tutorial_click(g,Vector2(1050,740))
 assert(g.modal=="home")
 g.guided_tutorial.progress_path="user://tutorial-render-progress.cfg"
 g.frontend.open_tutorial(g,1,false)
 for page in g.guided_tutorial.LESSONS.size():
  g.guided_tutorial.jump(page)
  g.queue_redraw()
  await shot("guided-tutorial-"+str(page))
 g.guided_tutorial.finish(g)
 assert(g.modal=="home")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(g.guided_tutorial.progress_path))
 print("PASS: Hell Deck quick-start and every guided Hellatro chapter renders; manual completion returns home")
 quit()
