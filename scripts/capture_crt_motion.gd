extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var g = load("res://scripts/main.gd").new()
 root.add_child(g)
 await process_frame
 g.frontend.at_home = false
 g.modal = "hell_meld"
 g.hell_meld.start(g)
 g.hell_meld.round_intro = false
 g.hell_meld.support.pending = false
 g.crt_enabled = true
 g.apply_options()
 await create_timer(1.0).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://captures/crt-motion-v2.png")
 print("CAPTURED CRT preview")
 quit()
