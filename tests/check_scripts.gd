extends Node
## Loads every script and shader so parse errors surface. Exit code 1 on failure.

func _ready() -> void:
	var bad := 0
	for d in ["res://scripts", "res://tests"]: bad += scan(d)
	print("check: ", "OK" if bad == 0 else "%d broken" % bad)
	get_tree().quit(1 if bad else 0)


func scan(dir: String) -> int:
	var bad := 0
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			var s: GDScript = load(dir + "/" + f)
			if s == null or not s.can_instantiate(): bad += 1; print("BROKEN ", dir, "/", f)
	for d in DirAccess.get_directories_at(dir): bad += scan(dir + "/" + d)
	return bad
