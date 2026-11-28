extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var g=load("res://scripts/main.gd").new()
 root.add_child(g)
 AudioServer.set_bus_mute(0,true)
 var m=g.hell_meld
 m.start(g)
 g.modal="hell_meld"
 g.frontend.at_home=false
 g.set_process(false)
 m.support.pending=false
 m.progression.active=false
 m.round_intro=false
 m.round_over=false
 m.draw_flights.clear()
 m.banner_age=99
 m.support.slots[1]=[57]
 m.support.art[57]=null
 m.support.drawer[1]=1
 g.ui_help.hide()
 g.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 await process_frame
 await RenderingServer.frame_post_draw
 assert(m.support.art[57]!=null)
 root.get_texture().get_image().save_png("res://captures/cpu-helmet-and-sort-colours.png")
 m.run.enabled=false
 print("PASS: CPU Helmet portrait draws even after a stale null cache")
 quit()
