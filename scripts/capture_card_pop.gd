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
 m.support.pending=false
 m.progression.active=false
 m.round_intro=false
 m.draw_flights.clear()
 m.hands[0]=[0,0,0,0,0]
 m.side=0
 m.melds.clear()
 assert(m.play(0,[0,1,2,3,4],-1))
 m.cpu_wait=99
 for delay in [0.19,0.16,0.24]:
  await create_timer(delay).timeout
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://captures/card-pop-"+str(delay)+".png")
 var head=g.get_children().filter(func(n): return n.get_script()==load("res://scripts/tip_head.gd"))[0]
 head.showing=true
 head.flyby=true
 head.age=2.5
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://captures/guide-flyby.png")
 m.run.enabled=false
 print("CAPTURED: sequential landing and guide fly-by")
 quit()
