extends SceneTree
func _initialize() -> void:
	var path:="res://assets/jokers/helmet_doomguy.tres"
	print("HELMET_RESOURCE_IN_PACK: ",ResourceLoader.exists(path))
	print("HELMET_FRAME_IN_PACK: ",ResourceLoader.exists("res://assets/jokers/helmet_doomguy/0.png"))
	quit()
