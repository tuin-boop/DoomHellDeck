extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var g=load("res://scripts/main.gd").new()
 root.add_child(g)
 AudioServer.set_bus_mute(0,true)
 g.modal="home"
 var head=g.get_children().filter(func(n): return n.get_script()==load("res://scripts/tip_head.gd"))[0]
 head.set_process(false)
 head.showing=true
 head.flyby=true
 head.age=2.5
 head.view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 var sample:=0
 for yaw in [-0.55,0.0,0.55]:
  head.pivot.rotation=Vector3(0.15,yaw,0.10)
  head.queue_redraw()
  await process_frame
  await RenderingServer.frame_post_draw
  await process_frame
  await RenderingServer.frame_post_draw
  var img: Image=head.view.get_texture().get_image()
  var light:=0.0
  var pixels:=0
  for y in img.get_height():
   for x in img.get_width():
    var color:=img.get_pixel(x,y)
    if color.a>0.8:
     light+=(color.r+color.g+color.b)/3.0
     pixels+=1
  assert(pixels>1000 and light/pixels>0.08,"Guide must stay visible at every fly-by angle")
  img.save_png("res://captures/guide-lit-"+str(sample)+".png")
  sample+=1
 root.get_texture().get_image().save_png("res://captures/guide-lit-flyby.png")
 print("PASS: guide texture visible at all three fly-by angles")
 g.hell_meld.run.enabled=false
 quit()
