extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var g=load("res://scripts/main.gd").new()
	root.add_child(g)
	AudioServer.set_bus_mute(0,true)
	var m=g.hell_meld
	m.start(g)
	m.run.stage=3
	m.support.pending=false
	m.round_intro=false
	var combo:={"gain":10,"kind":"set"}
	for owner in 2:
		m.support.slots[owner]=[22]
		m.support.editions[owner]={22:2}
		for level in range(1,5):
			m.support.stats[owner].barrel=2
			var preview: Dictionary=m.support.score(m,owner,[0,0],combo,false)
			assert(preview.bonus==[26,29,31,32][level-1])
			assert(m.support.score(m,owner,[0,0],combo,false,true)==preview)
			if level<4: assert(m.support.upgrade_edition(owner,22,2))
		assert(not m.support.upgrade_edition(owner,22,2))
		assert(m.support.upgrade_edition(owner,22,5))
		assert(m.support.edition_level(owner,22)==1)
	# Full slots can open a crate, inspect its choice, then trade without a payout.
	m.progression.active=true
	m.progression.enabled=true
	m.progression.credits=[40,40]
	m.progression.packs_bought.clear()
	m.support.slots[0]=[22,2,13,1,5]
	m.support.stats[0].barrel=2
	assert(m.progression.open_pack(m,0))
	m.progression.pack_age=5
	m.progression.pack_choices=[{"id":44,"edition":2}]
	assert(m.progression.choose_pack(m,0))
	assert(m.progression.pack_swap==0 and m.support.has(0,22))
	m.run.path="user://repeat-upgrades-test.cfg"
	m.run.save_run(m)
	assert(m.run.resume(g,m))
	assert(m.progression.pack_swap==0)
	assert(m.support.edition_level(1,22)==1)
	var money: int=m.progression.credits[0]
	assert(m.progression.trade_pack_joker(m,0,m.progression.pack_choices[0],0))
	assert(m.support.slots[0]==[44,2,13,1,5])
	assert(m.progression.credits[0]==money)
	assert(not m.support.stats[0].has("barrel"))
	assert(not m.support.edition_levels[0].has(22))
	# The saved strength survives resume, not just its visual edition.
	m.support.editions[0][44]=2
	m.support.edition_levels[0][44]=3
	m.progression.pack_swap=-1
	m.progression.pack_kind=-1
	m.run.save_run(m)
	assert(m.run.resume(g,m))
	assert(m.support.edition_level(0,44)==3)
	# One placement and one score hit per card; audio randomness is separate.
	m.progression.active=false
	m.support.pending=false
	m.round_over=false
	m.side=0
	m.melds.clear()
	m.hands[0]=[0,0,0,0,0]
	m.sound_cues.clear()
	assert(m.play(0,[0,1,2,3,4],-1))
	assert(m.sound_cues.filter(func(c): return c.key in ["BL_card1","BL_card3"]).size()==5)
	for cue in m.sound_cues:
		if cue.key in ["BL_card1","BL_card3"]:
			assert(cue.volume>=0 and cue.delay>=m.PLACE_TRAVEL,"Card flaps must be audible and timed to landing")
	assert(m.sound_cues.filter(func(c): return c.key in ["BL_multhit1","BL_multhit2"]).size()==5)
	var cpu=load("res://scripts/hell_meld.gd").new()
	cpu.next_round()
	cpu.run.enabled=true
	cpu.run.stage=3
	cpu.random.seed=9042
	cpu.support.slots[1]=[22,2,13,1,5]
	cpu.support.editions[1]={22:2,2:2,13:2,1:2,5:2}
	var repeated:=false
	for shop in 30:
		cpu.progression.credits[1]=40
		cpu.progression.cpu_shop(cpu)
		assert(cpu.progression.credits[1]>=0 and cpu.support.slots[1].size()==5)
		for id in cpu.support.slots[1]:
			assert(cpu.support.edition_level(1,id)<=4)
			if cpu.support.edition_level(1,id)>1: repeated=true
	assert(repeated,"CPU must actually use repeat upgrades")
	m.run.enabled=false
	for path in [m.run.path,m.run.path+".tmp"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS: both-side diminishing upgrades, level cap, edition replacement, full-slot trades, save/resume and five card/score sounds")
	quit()
