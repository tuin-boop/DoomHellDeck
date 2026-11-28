extends SceneTree
func _initialize() -> void:
 assert(not FileAccess.file_exists("res://assets/runtime/DOOM2.WAD"),"Commercial IWAD must not be bundled")
 assert(ResourceLoader.exists("res://scripts/guided_tutorial.gd"))
 assert(ResourceLoader.exists("res://assets/models/tuin-head.glb"))
 assert(ResourceLoader.exists("res://assets/jokers/helmet_doomguy.tres"))
 print("PASS: public package has training, 3D guide and animated Helmet artwork; IWAD is excluded")
 quit()
