extends SceneTree
var g
func _initialize() -> void: run.call_deferred()
func shot(name: String) -> void:
 g.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://captures/"+name+".png")
func run() -> void:
 g=load("res://scripts/main.gd").new()
 root.add_child(g)
 g.set_process(false)
 AudioServer.set_bus_mute(0,true)
 g.guided_tutorial.progress_path="user://tutorial-animation-capture.cfg"
 g.frontend.open_tutorial(g,1,false)
 var c=g.guided_tutorial
 c.jump(3)
 c.tick(0.8)
 assert(c.effects.is_empty() and c.sandbox.age>0)
 await shot("tutorial-animated-extension-before")
 c.selected=[0]
 c.attempt_play(g)
 assert(c.effects.any(func(e): return e.kind=="place"))
 c.tick(0.1)
 await shot("tutorial-animated-extension-flight")
 c.tick(0.2)
 await shot("tutorial-animated-extension-pop")
 c.tick(0.5)
 assert(c.effects.is_empty() and c.score_gain==20)
 await shot("tutorial-animated-extension-done")
 c.jump(5)
 c.tick(1)
 c.action(g)
 assert(c.effects.filter(func(e): return e.kind=="draw").size()==2)
 c.tick(0.18)
 await shot("tutorial-animated-refill")
 c.tick(0.7)
 assert(c.effects.is_empty() and c.sandbox.hands[0].size()==3)
 await shot("tutorial-animated-refill-done")
 c.jump(23)
 c.tick(1)
 c.action(g)
 c.tick(0.12)
 await shot("tutorial-animated-break")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(c.progress_path))
 print("PASS: live sprites, extension flights/pop/score, refill animation and table break; all settle cleanly")
 quit()
