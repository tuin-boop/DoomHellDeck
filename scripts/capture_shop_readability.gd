extends SceneTree
func _initialize() -> void: run.call_deferred()
func shot(name: String) -> void:
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://captures/"+name+".png")
func run() -> void:
 var g = load("res://scripts/main.gd").new()
 root.add_child(g)
 AudioServer.set_bus_mute(0,true)
 g.frontend.at_home = false
 g.modal = "hell_meld"
 var m = g.hell_meld
 m.start(g)
 m.run.stage = 4
 m.profile.highest_stage = 4
 m.support.pending = false
 m.round_intro = false
 m.support.slots[0] = [285,275,28,22,2]
 m.support.editions[0] = {22:2}
 m.progression.open_shop(m)
 m.progression.credits[0] = 30
 m.progression.shop_tab = 1
 await shot("shop-large-packs")
 m.progression.shop_tab = 0
 await shot("shop-large-jokers")
 m.progression.shop_tab = 1
 var event := InputEventMouseButton.new()
 event.button_index = MOUSE_BUTTON_LEFT
 event.pressed = true
 event.position = m.progression.stock_box(0).get_center()
 m.progression.handle(g,m,event)
 assert(m.progression.preview_pack==0)
 await shot("shop-pack-inspect-large")
 m.progression.preview_pack = -1
 assert(m.progression.open_pack(m,1,2))
 m.progression.pack_age = 6
 await shot("shop-large-rewards")
 m.progression.pack_kind = -1
 m.progression.active = false
 g.modal = "options"
 await shot("options-large-text")
 print("PASS: pack tab, inspect click, Legendary pack and all layout captures")
 m.run.enabled = false
 quit()
