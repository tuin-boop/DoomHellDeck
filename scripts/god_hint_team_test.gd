extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var g=load("res://scripts/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	AudioServer.set_bus_mute(0,true)
	var m=g.hell_meld
	m.start(g)
	g.modal="hell_meld"
	m.support.pending=false
	m.round_intro=false
	m.progression.active=false
	m.guide=false
	m.power_panel=false
	m.support.slots=[[],[]]
	m.modifier=-1
	m.relic=-1
	m.boss=-1
	m.side=0
	m.hands[0]=[15,3,15,0,8]
	m.melds.clear()
	m.banner_age=99
	m.draw_flights.clear()
	for letter in "johnromerogod":
		var event:=InputEventKey.new()
		event.pressed=true
		event.unicode=letter.unicode_at(0)
		m.handle(g,event)
	assert(m.cheat_hints)
	m.tick(g,0.016)
	for index in [0,1,2]: assert(m.hint_cards.has(index),"All three squad cards must wiggle")
	assert(m.hint_all.any(func(option): return option.text.begins_with("SUPPRESSION SQUAD /")))
	var checked:=0
	for team in m.TEAMS:
		m.hands[0]=team.ids.duplicate()
		m.melds.clear()
		m.hint_signature=""
		m.tick(g,0.016)
		assert(m.hint_cards.size()==3,team.name+" is missing card hints")
		assert(m.hint_all.any(func(option): return option.text.begins_with(team.name+" /")),team.name+" is missing from combo list")
		checked+=1
	m.hands[0]=[3,15]
	m.melds=[{"ids":[15,3,15],"kind":"team","name":"SUPPRESSION SQUAD","points":35,"starter":1}]
	m.hint_signature=""
	m.tick(g,0.016)
	assert(m.hint_cards.size()==2)
	assert(m.hint_all.any(func(option): return option.text.begins_with("SUPPRESSION SQUAD REINFORCED /")))
	# Audit larger plays: this used to silently stop at six selected cards.
	m.melds.clear()
	m.hands[0]=[0,0,0,0,0,0,0]
	var large: Dictionary=m.best_move(0)
	assert(large.indices.size()==7,"Seven-card combos must be searched")
	m.hands[0]=[1,8,14,16,7,1,8,14,16,7]
	var apocalypse: Dictionary=m.best_move(0)
	assert(apocalypse.indices.size()==10)
	assert(m.evaluate(0,apocalypse.indices).name=="DOUBLE APOCALYPSE")
	for index in m.hands[0].size(): assert(apocalypse.legal.has(index))
	m.support.slots[0]=[48]
	for members in [[15,3,0],[15,15,0]]:
		var recruited: Dictionary=m.Rules.special_pattern(m,0,members,"team")
		assert(recruited.kind=="team" and recruited.points==35 and recruited.name.ends_with(" / RECRUITED"))
		if members==[15,15,0]: assert(recruited.name=="SUPPRESSION SQUAD / RECRUITED")
	assert(m.Rules.special_pattern(m,0,[15,0,6],"team").is_empty(),"Recruiter cannot invent a second Chaingunner")
	m.support.slots=[[],[]]
	var triples:=0
	for a in m.POOL.size():
		for b in range(a,m.POOL.size()):
			for c in range(b,m.POOL.size()):
				m.hands[0]=[m.POOL[a],m.POOL[b],m.POOL[c]]
				var expected: Dictionary=m.evaluate(0,[0,1,2])
				if expected.is_empty(): continue
				var moves: Dictionary=m.best_move(0)
				assert(moves.all.any(func(option): return option.indices.size()==3 and option.text.begins_with(expected.name+" /")))
				for index in 3: assert(moves.legal.has(index))
				triples+=1
	print("AUDITED: ",triples," legal three-card hands including every duplicate arrangement")
	m.run.enabled=false
	print("PASS: typed cheat, Suppression Squad wiggle/list, ",checked," named teams and reinforcement hints")
	quit()
