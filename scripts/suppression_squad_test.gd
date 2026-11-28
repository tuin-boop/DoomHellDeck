extends SceneTree
const Meld = preload("res://scripts/hell_meld.gd")
func _initialize() -> void:
	assert(Meld.pattern([15,3,15]).name=="SUPPRESSION SQUAD")
	assert(Meld.pattern([15,3,15]).points==35)
	assert(Meld.pattern([15,3,15,3]).name=="SUPPRESSION SQUAD REINFORCED")
	assert(Meld.pattern([15,3,15,3]).points==50)
	assert(Meld.pattern([15,3,3]).kind=="type","Two Shotgun Guys do not replace two Chaingunners")
	assert(Meld.pattern([15,3]).is_empty())
	var squad=Meld.new()
	squad.hands[0]=[3,15,15]
	assert(squad.evaluate(0,squad.best_move(0).indices).name=="SUPPRESSION SQUAD")
	squad.melds=[{"kind":"team","name":"SUPPRESSION SQUAD","ids":[15,3,15],"points":35,"starter":1}]
	squad.hands[0]=[3]
	assert(squad.evaluate(0,[0]).points==50)
	for team in Meld.TEAMS:
		assert(Meld.pattern(team.ids).kind=="team")
		assert(Meld.pattern(team.ids+[team.ids[0]]).points==50)
	print("PASS: exact Suppression Squad counts, reinforcement, CPU search, extension and existing named teams")
	quit()
