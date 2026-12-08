extends GutTest


func test_gut_addon_and_headless_config_are_configured() -> void:
	assert_true(
		FileAccess.file_exists("res://addons/gut/plugin.cfg"),
		"GUT plugin.cfg must exist in res://addons/gut/"
	)
	assert_true(
		FileAccess.file_exists("res://.gutconfig.json"),
		".gutconfig.json must exist at repository root"
	)

	var raw_text: String = FileAccess.get_file_as_string("res://.gutconfig.json")
	var json_parser: JSON = JSON.new()
	var parse_err: Error = json_parser.parse(raw_text)
	assert_eq(parse_err, OK, ".gutconfig.json must parse without JSON syntax errors")
	assert_eq(
		typeof(json_parser.data),
		TYPE_DICTIONARY,
		".gutconfig.json root value must be a JSON object"
	)
	assert_true(
		raw_text.contains('"res://tests/unit"'),
		".gutconfig.json dirs must include res://tests/unit"
	)
	assert_true(
		raw_text.contains('"include_subdirs": true'), ".gutconfig.json must enable include_subdirs"
	)
	assert_true(
		raw_text.contains('"should_exit": true'),
		".gutconfig.json must enable should_exit for headless CI"
	)
