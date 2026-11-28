extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var g = load("res://scripts/main.gd").new()
 root.add_child(g)
 await process_frame
 await process_frame
 assert(is_instance_valid(g.crt_overlay))
 assert(g.crt_overlay.mouse_filter==Control.MOUSE_FILTER_IGNORE)
 assert(g.crt_overlay.size.x>0 and g.crt_overlay.size.y>0)
 g.crt_enabled = false
 g.apply_options()
 assert(not g.crt_overlay.visible)
 g.crt_enabled = true
 g.apply_options()
 assert(g.crt_overlay.visible)
 var tilt = preload("res://scripts/card_tilt.gd")
 var a: Transform2D = tilt.pose(Vector2(500,500),0.0,false,0.0,0.0,2)
 var b: Transform2D = tilt.pose(Vector2(500,500),0.0,false,0.0,2.0,2)
 assert(a!=b)
 for t in range(100):
  var pose: Transform2D = tilt.pose(Vector2(500,500),0.0,false,0.0,t*0.1,2)
  assert(pose.origin.distance_to(Vector2(500,500))<1.4)
  assert(absf(pose.get_rotation())<0.06)
  assert(pose.determinant()>0.95)
 g.hell_meld.run.enabled = false
 print("PASS: subtle continuous card poses, CRT overlay sizing and click-through, Options toggle")
 g.queue_free()
 await process_frame
 quit()
