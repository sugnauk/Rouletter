## Saves that survive a crash or a quit in the middle of writing.
## A save is written to `<path>.tmp` first; only once that is complete does it replace `<path>`,
## and the save it replaces is kept as `<path>.bak`. Loading falls back to the `.bak` when the
## main file is missing or can't be read.
extends RefCounted


## Write `data` (a String saved as text, anything else with store_var) to `path` safely.
static func write(path: String, data) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	if data is String:
		f.store_string(data)
	else:
		f.store_var(data)
	f.flush()
	var err := f.get_error()
	f.close()
	if err != OK:
		DirAccess.remove_absolute(_abs(tmp))
		return false
	var bak := path + ".bak"
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(_abs(bak))
		if DirAccess.rename_absolute(_abs(path), _abs(bak)) != OK:   # couldn't move it aside: overwrite in place
			DirAccess.remove_absolute(_abs(path))
	return DirAccess.rename_absolute(_abs(tmp), _abs(path)) == OK


static func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p)


## The files to try when loading `path`, best first: the save itself, then its backup.
static func candidates(path: String) -> Array:
	var out := []
	for p in [path, path + ".bak"]:
		if FileAccess.file_exists(p):
			out.append(p)
	return out


## The parsed JSON dictionary from `path` (or its backup), or null if neither reads.
static func read_json(path: String):
	for p in candidates(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
		if parsed is Dictionary:
			return parsed
	return null


## The stored dictionary (store_var) from `path` (or its backup), or null if neither reads.
static func read_var(path: String):
	for p in candidates(path):
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var d = f.get_var()
		f.close()
		if d is Dictionary:
			return d
	return null


## Delete a save with its backup and any half-written temp file.
static func remove(path: String) -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(_abs(p))


static func exists(path: String) -> bool:
	return not candidates(path).is_empty()
