extends Node
func _ready() -> void:
	for d in ["data", "src"]: for f in DirAccess.get_files_at("res://" + d): if f.ends_with(".gd"): var s = load("res://%s/%s" % [d, f]); if s == null or not s.can_instantiate(): print("FALHA ", f)
	print("chk ok"); get_tree().quit()
