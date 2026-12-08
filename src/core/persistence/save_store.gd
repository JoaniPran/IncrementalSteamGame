class_name SaveStore
extends RefCounted

const DEFAULT_SAVE_DIR: String = "user://saves"
const SAVE_FILE_NAME: String = "save.json"
const BACKUP_FILE_NAME: String = "save.bak"
const TEMP_FILE_NAME: String = "save.tmp"

var _save_dir: String = DEFAULT_SAVE_DIR
var _io_hook: Callable = Callable()


func _init(save_dir: String = DEFAULT_SAVE_DIR, io_hook: Callable = Callable()) -> void:
	_save_dir = save_dir if not save_dir.is_empty() else DEFAULT_SAVE_DIR
	_io_hook = io_hook


func get_save_path() -> String:
	return _save_dir.path_join(SAVE_FILE_NAME)


func get_backup_path() -> String:
	return _save_dir.path_join(BACKUP_FILE_NAME)


func get_temp_path() -> String:
	return _save_dir.path_join(TEMP_FILE_NAME)


func write_cycle_update(state: GameState) -> Error:
	var dir_err: Error = _ensure_save_dir()
	if dir_err != OK:
		return dir_err

	var tmp_err: Error = _write_temp_envelope(state)
	if tmp_err != OK:
		_remove_if_exists(get_temp_path())
		return tmp_err

	var save_path: String = get_save_path()
	var bak_path: String = get_backup_path()
	if FileAccess.file_exists(save_path):
		var hook_err: Error = _check_io_hook("rotate_backup")
		if hook_err != OK:
			_remove_if_exists(get_temp_path())
			return hook_err
		var rotate_err: Error = DirAccess.rename_absolute(save_path, bak_path)
		if rotate_err != OK:
			_remove_if_exists(get_temp_path())
			return rotate_err

	var commit_hook_err: Error = _check_io_hook("commit_primary")
	if commit_hook_err != OK:
		_remove_if_exists(get_temp_path())
		return commit_hook_err

	var commit_err: Error = DirAccess.rename_absolute(get_temp_path(), save_path)
	if commit_err != OK:
		_remove_if_exists(get_temp_path())
		return commit_err
	return OK


func write_reset(state: GameState) -> Error:
	var dir_err: Error = _ensure_save_dir()
	if dir_err != OK:
		return dir_err

	var tmp_err: Error = _write_temp_envelope(state)
	if tmp_err != OK:
		_remove_if_exists(get_temp_path())
		return tmp_err

	var commit_hook_err: Error = _check_io_hook("commit_reset")
	if commit_hook_err != OK:
		_remove_if_exists(get_temp_path())
		return commit_hook_err

	var commit_err: Error = DirAccess.rename_absolute(get_temp_path(), get_save_path())
	if commit_err != OK:
		_remove_if_exists(get_temp_path())
		return commit_err

	_remove_if_exists(get_backup_path())
	return OK


func _ensure_save_dir() -> Error:
	var hook_err: Error = _check_io_hook("ensure_dir")
	if hook_err != OK:
		return hook_err
	if DirAccess.dir_exists_absolute(_save_dir):
		return OK
	return DirAccess.make_dir_recursive_absolute(_save_dir)


func _write_temp_envelope(state: GameState) -> Error:
	var hook_err: Error = _check_io_hook("write_tmp")
	if hook_err != OK:
		return hook_err

	var envelope: SaveEnvelope = SaveEnvelope.from_game_state(state)
	var serialized: String = envelope.to_canonical_json()
	var file: FileAccess = FileAccess.open(get_temp_path(), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	if not file.store_string(serialized):
		file.close()
		return ERR_FILE_CANT_WRITE
	file.flush()
	file.close()
	return OK


func _check_io_hook(stage: String) -> Error:
	if _io_hook.is_valid():
		var result: Variant = _io_hook.call(stage)
		if result is int:
			var err_code: int = result
			return err_code as Error
	return OK


func _remove_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		var _remove_err: Error = DirAccess.remove_absolute(path)
