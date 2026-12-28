extends Node
func _ready():
	for f in DirAccess.get_files_at("res://src"):
		if f.ends_with(".gd"): load("res://src/"+f)
	get_tree().quit()
