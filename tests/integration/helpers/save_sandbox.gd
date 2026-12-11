class_name SaveSandbox
extends RefCounted

const TEST_SAVE_PREFIX: String = "user://test_saves_"

var _save_dir: String = ""


func _init(save_dir: String = "") -> void:
	if save_dir.is_empty():
		_save_dir = "%s%d" % [TEST_SAVE_PREFIX, Time.get_ticks_usec()]
	else:
		_save_dir = save_dir


func make_store() -> SaveStore:
	return SaveStore.new(_save_dir)


func get_dir() -> String:
	return _save_dir


func cleanup() -> void:
	if not DirAccess.dir_exists_absolute(_save_dir):
		return
	_remove_recursive(_save_dir)


func _remove_recursive(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return
	if dir.list_dir_begin() != OK:
		return
	var entry: String = dir.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var full_path: String = path.path_join(entry)
			if dir.current_is_dir():
				_remove_recursive(full_path)
			elif DirAccess.remove_absolute(full_path) != OK:
				push_warning("Could not remove sandbox file: %s" % full_path)
		entry = dir.get_next()
	dir.list_dir_end()
	if DirAccess.remove_absolute(path) != OK:
		push_warning("Could not remove sandbox dir: %s" % path)
