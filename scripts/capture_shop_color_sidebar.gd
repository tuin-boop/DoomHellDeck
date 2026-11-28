extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var g=load("res://scripts/main.gd").new()
 root.add_child(g)
 AudioServer.set_bus_mute(0,true)
 g.frontend.at_home=false
 g.modal="hell_meld"
 g.ui_text_scale=1.3
 g.ui_help.hide()
 g.ui_help.set_process(false)
 var m=g.hell_meld
 m.start(g)
 m.run.stage=3
 m.round_number=3
 m.support.pending=false
 m.round_intro=false
 m.support.slots[0]=[22,28,2]
 m.progression.open_shop(m)
 m.progression.credits=[34,28]
 m.progression.shop_tab=0
 await create_timer(0.4).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://captures/shop-color-sidebar.png")
 g.modal="options"
 await create_timer(0.2).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://captures/options-color-buttons.png")
 g.modal="home"
 g.frontend.at_home=true
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://captures/home-color-buttons.png")
 print("CAPTURED: filled shop, options and main menu buttons")
 m.run.enabled=false
 quit()
