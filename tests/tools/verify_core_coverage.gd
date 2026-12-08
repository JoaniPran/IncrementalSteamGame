extends SceneTree

const DEFAULT_CORE_DIR: String = "res://src/core"
const DEFAULT_TESTS_DIR: String = "res://tests/unit"


func _init() -> void:
	var errors: Array[String] = collect_audit_errors(DEFAULT_CORE_DIR, DEFAULT_TESTS_DIR)
	if errors.is_empty():
		print("[CoreCoverageVerifier] PASS: 100.0% coverage & purity in ", DEFAULT_CORE_DIR)
		quit(0)
		return

	for err_msg: String in errors:
		printerr("[CoreCoverageVerifier] FAIL: ", err_msg)
	quit(1)


static func is_core_fully_covered(core_dir: String, tests_dir: String) -> bool:
	var errors: Array[String] = collect_audit_errors(core_dir, tests_dir)
	return errors.is_empty()


static func collect_audit_errors(core_dir: String, tests_dir: String) -> Array[String]:
	var errors: Array[String] = []
	var core_files: Array[String] = _list_gd_files_recursive(core_dir)
	if core_files.is_empty():
		return errors

	var test_files: Array[String] = _list_gd_files_recursive(tests_dir)
	var combined_tests_corpus: String = _read_combined_corpus(test_files)

	var func_regex: RegEx = RegEx.new()
	if func_regex.compile("(?m)^(?:static\\s+)?func\\s+([a-zA-Z0-9_]+)\\s*\\(") != OK:
		errors.append("Failed to compile method audit regex")
		return errors

	var impure_pattern: String = (
		"(?m)^extends\\s+(?:Node|Control|Node2D|CanvasLayer|SceneTree)\\b"
		+ "|\\bget_tree\\s*\\(|\\bEngine\\.get_main_loop\\s*\\("
	)
	var impure_regex: RegEx = RegEx.new()
	if impure_regex.compile(impure_pattern) != OK:
		errors.append("Failed to compile purity audit regex")
		return errors

	var total_methods: int = 0
	var covered_methods: int = 0

	for script_path: String in core_files:
		var source: String = FileAccess.get_file_as_string(script_path)
		var base_name: String = script_path.get_file()

		if impure_regex.search(source) != null:
			errors.append(
				"%s violates Principle I pure-domain boundary (Node/SceneTree)" % base_name
			)

		var has_ref: bool = (
			combined_tests_corpus.contains(base_name)
			or _corpus_has_class_name(source, combined_tests_corpus)
		)
		if not has_ref:
			errors.append("%s is not referenced by any GUT suite under %s" % [base_name, tests_dir])

		var matches: Array[RegExMatch] = func_regex.search_all(source)
		for m: RegExMatch in matches:
			var method_name: String = m.get_string(1)
			if method_name.begins_with("_"):
				continue
			total_methods += 1
			var call_regex: RegEx = RegEx.new()
			if (
				call_regex.compile("\\b" + method_name + "\\s*\\(") == OK
				and call_regex.search(combined_tests_corpus) != null
			):
				covered_methods += 1
			else:
				errors.append("%s::%s is not covered by any GUT test" % [base_name, method_name])

	if total_methods > 0 and covered_methods < total_methods:
		var pct: float = (float(covered_methods) / float(total_methods)) * 100.0
		errors.append(
			(
				"Core public method coverage is %.2f%% (%d/%d), required 100.00%%"
				% [pct, covered_methods, total_methods]
			)
		)

	return errors


static func _corpus_has_class_name(core_source: String, corpus: String) -> bool:
	var cls_regex: RegEx = RegEx.new()
	if cls_regex.compile("(?m)^class_name\\s+([A-Za-z0-9_]+)") != OK:
		return false
	var match_obj: RegExMatch = cls_regex.search(core_source)
	if match_obj == null:
		return false
	var cls_name: String = match_obj.get_string(1)
	return corpus.contains(cls_name)


static func _read_combined_corpus(paths: Array[String]) -> String:
	var chunks: PackedStringArray = PackedStringArray()
	for p: String in paths:
		if not chunks.append(FileAccess.get_file_as_string(p)):
			continue
	return "\n".join(chunks)


static func _list_gd_files_recursive(root_dir: String) -> Array[String]:
	var results: Array[String] = []
	if not DirAccess.dir_exists_absolute(root_dir):
		return results
	var dir: DirAccess = DirAccess.open(root_dir)
	if dir == null or dir.list_dir_begin() != OK:
		return results

	var entry: String = dir.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var full_path: String = root_dir.path_join(entry)
			if dir.current_is_dir():
				results.append_array(_list_gd_files_recursive(full_path))
			elif entry.ends_with(".gd"):
				results.append(full_path)
		entry = dir.get_next()
	dir.list_dir_end()
	results.sort()
	return results
