extends SceneTree
func _initialize() -> void:
	var results: Array=[]
	for owner in 2:
		var m=load("res://scripts/hell_meld.gd").new()
		m.next_round()
		m.support.slots=[[],[]]
		m.support.slots[owner]=[3]
		m.random.seed=59273+owner
		var reference:=RandomNumberGenerator.new()
		reference.seed=59273+owner
		var combo:={"gain":10,"kind":"set"}
		var hits:=0
		for play in 20000:
			var before: int=m.random.state
			# Searches and repeated hover previews must not consume a roll.
			for preview in (3 if play%11==0 else 1):
				assert(m.support.score(m,owner,[0,0],combo,false).bonus==5)
			assert(m.random.state==before)
			var expected: bool=reference.randf()<0.25
			var actual: Dictionary=m.support.score(m,owner,[0,0],combo,false,true)
			assert(actual.bonus==(20 if expected else 0))
			assert(m.random.state==reference.state,"Exactly one roll per committed scoring play")
			if actual.bonus==20: hits+=1
		var rate: float=hits/20000.0
		assert(absf(rate-0.25)<0.015)
		results.append("%s: %d/20000 = %.2f%%" % ["YOU" if owner==0 else "CPU",hits,rate*100])
	print("PASS: 25% independent Lucky Imp rolls, exactly one per scoring play, previews do not change RNG")
	for result in results: print(result)
	quit()
