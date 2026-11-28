extends SceneTree
func _initialize() -> void: run.call_deferred()
func press(g,m,p: Vector2) -> void:
 var event := InputEventMouseButton.new()
 event.button_index=MOUSE_BUTTON_LEFT
 event.pressed=true
 event.position=p
 m.handle(g,event)
func run() -> void:
 var g=load("res://scripts/main.gd").new()
 root.add_child(g)
 AudioServer.set_bus_mute(0,true)
 var m=g.hell_meld
 m.start(g)
 g.modal="hell_meld"
 g.frontend.started=true
 m.support.pending=false
 m.progression.open_shop(m)
 var shop=m.progression
 shop.shop_tab=1
 # Inspect every corner and centre, especially the old invisible Menu overlap.
 for kind in 3:
  var box: Rect2=shop.stock_action(kind)
  for pos in [box.position+Vector2(2,2),box.end-Vector2(2,2),box.get_center(),Vector2(box.end.x-2,box.position.y+2),Vector2(box.position.x+2,box.end.y-2)]:
   shop.preview_pack=-1
   press(g,m,pos)
   assert(shop.preview_pack==kind)
   assert(g.modal=="hell_meld")
 shop.preview_pack=-1
 # The area outside Inspect must also have no hidden Menu action in the shop.
 press(g,m,Vector2(1300,850))
 assert(g.modal=="hell_meld")
 assert(shop.preview_pack==-1)
 # Real visible sidebar Menu and reward-screen Menu still work.
 press(g,m,Vector2(180,800))
 assert(g.modal=="leave_match")
 g.modal="hell_meld"
 shop.pack_kind=2
 press(g,m,shop.PACK_MENU_RECT.get_center())
 assert(g.modal=="leave_match")
 m.run.enabled=false
 print("PASS: all Inspect button edges, no invisible Menu hit area, visible Menu buttons preserved")
 quit()
