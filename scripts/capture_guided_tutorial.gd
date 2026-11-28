extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var g=load("res://scripts/main.gd").new()
 root.add_child(g)
 AudioServer.set_bus_mute(0,true)
 g.frontend.open_tutorial(g,1,false)
 for page in [0,2,14,15,18,27]:
  g.guided_tutorial.jump(page)
  await create_timer(0.75).timeout
  g.queue_redraw()
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://captures/training-"+str(page)+".png")
 print("CAPTURED: guided course welcome, drag lesson, editions, packs, boss and completion")
 quit()
