extends SceneTree
func _initialize() -> void:
	for owner in 2:
		for count in [0,1,2,3,5]:
			var m=load("res://scripts/hell_meld.gd").new()
			m.next_round()
			m.support.pending=false
			m.support.slots=[[],[]]
			m.side=owner
			m.hands[owner]=[]
			for i in count: m.hands[owner].append(0)
			m.stock=[0,1,2,3,4,5,6,7]
			m.melds=[{"ids":[0,0]}]
			assert(m.draw_one(owner))
			assert(m.hands[owner].size()==maxi(3,count+1))
			assert(m.melds.is_empty() and m.discarded.size()==2 and m.turns[owner]==1)
			assert(m.sound_cues.filter(func(c): return c.key in ["BL_card1","BL_card3"]).size()==maxi(1,3-count))
		var limited=load("res://scripts/hell_meld.gd").new()
		limited.next_round()
		limited.support.pending=false
		limited.side=owner
		limited.hands[owner]=[0]
		limited.stock=[1]
		limited.support.slots[owner]=[18]
		assert(limited.draw_one(owner))
		assert(limited.hands[owner].size()==2 and limited.stock.is_empty())
		assert(not limited.support.stats[owner].edition_draw_ready)
		var extra=load("res://scripts/hell_meld.gd").new()
		extra.next_round()
		extra.support.pending=false
		extra.side=owner
		extra.hands[owner]=[0]
		extra.stock=[1,2,3,4]
		extra.support.slots[owner]=[18]
		assert(extra.draw_one(owner))
		assert(extra.hands[owner].size()==4 and extra.support.stats[owner].edition_draw_ready)
	print("PASS: both-side three-card refills, one-card draws above minimum, table clear, turn cost, per-card sounds, deck exhaustion and extra-draw Joker")
	quit()
