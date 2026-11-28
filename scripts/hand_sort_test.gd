extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var g = load("res://scripts/main.gd").new()
 root.add_child(g)
 var m = g.hell_meld
 m.start(g)
 m.hands[0] = [m.POOL[8],m.POOL[0],m.POOL[4],m.POOL[0],m.JOKER]
 var selected_id: int = m.hands[0][0]
 m.selected = [0]
 m.draw_flights.clear()
 m.sort_age = 1.0
 m.sort_hand("value")
 assert(m.hands[0][-1]==m.JOKER)
 assert(m.hands[0][m.selected[0]]==selected_id)
 for i in range(1,4): assert(m.card_data(m.hands[0][i-1]).cost<=m.card_data(m.hands[0][i]).cost)
 assert(m.hand_hit(m.hand_center(0,5))==-1)
 assert(m.sorted_card_center(0)==m.sort_origins[0])
 m.sort_age = 1.0
 m.sort_hand("type")
 var types := ["FIRE","BULLET","ENERGY","ROCKET","MELEE"]
 for i in range(1,4):
  var a: Dictionary = m.card_data(m.hands[0][i-1])
  var b: Dictionary = m.card_data(m.hands[0][i])
  assert(types.find(a.type)<=types.find(b.type))
  if a.type==b.type: assert(a.cost<=b.cost)
 assert(m.hands[0][m.selected[0]]==selected_id)
 m.sort_age = 1.0
 assert(m.sorted_card_center(0)==m.hand_center(0,5))
 m.run.enabled = false
 print("PASS: both sort modes, duplicate cards, Romero last, selection and animation endpoints")
 quit()
