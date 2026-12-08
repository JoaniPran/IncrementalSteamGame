extends GutTest

const VERIFIER_PATH: String = "res://tests/tools/verify_core_coverage.gd"
const CI_WORKFLOW_PATH: String = "res://.github/workflows/ci.yml"

var _temp_root: String = ""


func before_each() -> void:
	_temp_root = "user://test_cov_%d" % Time.get_ticks_usec()
	assert_eq(DirAccess.make_dir_recursive_absolute(_temp_root.path_join("core")), OK)
	assert_eq(DirAccess.make_dir_recursive_absolute(_temp_root.path_join("tests")), OK)


func after_each() -> void:
	_remove_dir_recursive(_temp_root)


func test_verifier_script_and_ci_workflow_exist() -> void:
	assert_true(
		FileAccess.file_exists(VERIFIER_PATH),
		"Coverage verifier must exist at res://tests/tools/verify_core_coverage.gd"
	)
	assert_true(
		FileAccess.file_exists(CI_WORKFLOW_PATH),
		"GitHub Actions CI workflow must exist at .github/workflows/ci.yml"
	)
	if not FileAccess.file_exists(CI_WORKFLOW_PATH):
		return

	var ci_yaml: String = FileAccess.get_file_as_string(CI_WORKFLOW_PATH)
	assert_true(ci_yaml.contains("gdformat --check"), "ci.yml must run gdformat --check")
	assert_true(ci_yaml.contains("gdlint"), "ci.yml must run gdlint")
	assert_true(ci_yaml.contains("gut_cmdln.gd"), "ci.yml must run GUT headless suite")
	assert_true(
		ci_yaml.contains("verify_core_coverage.gd"),
		"ci.yml must enforce 100% core coverage gate via verify_core_coverage.gd"
	)


func test_verifier_passes_on_empty_core_and_detects_uncovered_methods_or_impure_nodes() -> void:
	assert_true(FileAccess.file_exists(VERIFIER_PATH), "Verifier script must exist")
	if not FileAccess.file_exists(VERIFIER_PATH):
		return

	var verifier_script: GDScript = load(VERIFIER_PATH) as GDScript
	assert_not_null(verifier_script, "Verifier must load as GDScript")

	var core_dir: String = _temp_root.path_join("core")
	var tests_dir: String = _temp_root.path_join("tests")

	var empty_ok: bool = _call_audit_passed(verifier_script, core_dir, tests_dir)
	assert_true(empty_ok, "Empty src/core directory must pass 100% coverage audit")

	var sample_core_src: String = (
		"\n"
		. join(
			[
				"extends RefCounted",
				"func compute_a() -> int:",
				"\treturn 1",
				"func compute_b() -> int:",
				"\treturn 2",
			]
		)
	)
	_write_text(core_dir.path_join("sample_calc.gd"), sample_core_src)

	var partial_test_src: String = (
		"\n"
		. join(
			[
				"extends GutTest",
				"func test_only_a() -> void:",
				"\tvar c = load('sample_calc.gd').new()",
				"\tc.compute_a()",
			]
		)
	)
	_write_text(tests_dir.path_join("test_sample_calc.gd"), partial_test_src)
	var partial_ok: bool = _call_audit_passed(verifier_script, core_dir, tests_dir)
	assert_false(partial_ok, "Uncovered public method compute_b must fail the 100% gate")

	var full_test_src: String = (
		"\n"
		. join(
			[
				"extends GutTest",
				"func test_both() -> void:",
				"\tvar c = load('sample_calc.gd').new()",
				"\tc.compute_a()",
				"\tc.compute_b()",
			]
		)
	)
	_write_text(tests_dir.path_join("test_sample_calc.gd"), full_test_src)
	var full_ok: bool = _call_audit_passed(verifier_script, core_dir, tests_dir)
	assert_true(full_ok, "100% covered public methods in RefCounted core script must pass")

	_write_text(
		core_dir.path_join("impure_service.gd"), "extends Node\nfunc ping() -> void:\n\tpass\n"
	)
	_write_text(
		tests_dir.path_join("test_impure.gd"),
		"extends GutTest\nfunc test_p() -> void:\n\tload('impure_service.gd').new().ping()\n"
	)
	var impure_ok: bool = _call_audit_passed(verifier_script, core_dir, tests_dir)
	assert_false(impure_ok, "Any core script extending Node must fail pure-domain gate")


func _call_audit_passed(script_obj: GDScript, core_dir: String, tests_dir: String) -> bool:
	var result: Variant = script_obj.call("is_core_fully_covered", core_dir, tests_dir)
	if result is bool:
		return result
	return false


func _write_text(path: String, content: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	assert_true(f.store_string(content))
	f.close()


func _remove_dir_recursive(dir_path: String) -> void:
	if dir_path.is_empty() or not DirAccess.dir_exists_absolute(dir_path):
		return
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null or dir.list_dir_begin() != OK:
		return
	var entry: String = dir.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var full: String = dir_path.path_join(entry)
			if dir.current_is_dir():
				_remove_dir_recursive(full)
			elif DirAccess.remove_absolute(full) != OK:
				push_warning("Could not remove temp file: %s" % full)
		entry = dir.get_next()
	dir.list_dir_end()
	if DirAccess.remove_absolute(dir_path) != OK:
		push_warning("Could not remove temp dir: %s" % dir_path)
