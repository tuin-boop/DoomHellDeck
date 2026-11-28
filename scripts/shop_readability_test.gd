extends SceneTree
func _initialize() -> void: run.call_deferred()
func click(g,m,p: Vector2) -> void:
 var e := InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT
 e.pressed=true
 e.position=p
 m.progression.handle(g,m,e)
func run() -> void:
 var g=load("res://scripts/main.gd").new()
 root.add_child(g)
 AudioServer.set_bus_mute(0,true)
 var m=g.hell_meld
 m.start(g)
 m.round_number=5
 m.support.pending=false
 m.support.slots[0]=[285]
 m.progression.open_shop(m)
 m.progression.credits[0]=40
 click(g,m,Vector2(170,440))
 assert(m.progression.shop_tab==1)
 click(g,m,m.progression.stock_box(1).get_center())
 assert(m.progression.preview_pack==1)
 var before: int=m.progression.credits[0]
 click(g,m,Vector2(1020,730))
 assert(m.progression.pack_kind==1)
 assert(m.progression.credits[0]==before-3)
 m.progression.pack_age=6
 click(g,m,m.progression.pack_box(0).get_center())
 assert(m.progression.apply_edition>0)
 m.progression.apply_edition=-1
 m.progression.pack_kind=-1
 m.progression.preview_pack=-1
 m.progression.shop_tab=0
 before=m.support.slots[0].size()
 click(g,m,m.progression.stock_action(0).get_center())
 assert(m.support.slots[0].size()==before+1)
 before=m.support.slots[0].size()
 click(g,m,Vector2(m.progression.owned_box(0).position.x+40,417))
 assert(m.support.slots[0].size()==before-1)
 assert(not Rect2(800,825,235,55).intersects(Rect2(1060,825,265,40)))
 m.progression.replace_warning=false
 m.progression.upgrade_target=-1
 g.frontend.at_home=true
 g.modal="options"
 g.ui_text_scale=1.3
 var e:=InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT
 e.pressed=true
 e.position=Vector2(300,710)
 g.frontend.click(g,e.position)
 assert(g.ui_text_scale==1.5)
 print("PASS: shop tabs, pack inspection and purchase, reward selection, buy/sell hit boxes, text size control")
 m.run.enabled=false
 quit()
