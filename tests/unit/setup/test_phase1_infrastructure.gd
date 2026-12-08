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


func test_default_bus_layout_defines_master_music_and_sfx_buses() -> void:
	assert_true(
		FileAccess.file_exists("res://default_bus_layout.tres"),
		"default_bus_layout.tres must exist at repository root"
	)
	if not FileAccess.file_exists("res://default_bus_layout.tres"):
		return

	var loaded_resource: Resource = ResourceLoader.load(
		"res://default_bus_layout.tres", "AudioBusLayout"
	)
	assert_not_null(loaded_resource, "default_bus_layout.tres must load as a valid Resource")
	assert_true(
		loaded_resource is AudioBusLayout,
		"default_bus_layout.tres must be an AudioBusLayout resource"
	)
	if loaded_resource is AudioBusLayout:
		var layout: AudioBusLayout = loaded_resource
		AudioServer.set_bus_layout(layout)
		assert_eq(AudioServer.bus_count, 3, "AudioBusLayout must define exactly 3 buses")
		assert_eq(AudioServer.get_bus_name(0), "Master", "Bus 0 must be Master")
		assert_eq(AudioServer.get_bus_name(1), "Music", "Bus 1 must be Music")
		assert_eq(AudioServer.get_bus_send(1), &"Master", "Music bus must send to Master")
		assert_eq(AudioServer.get_bus_name(2), "SFX", "Bus 2 must be SFX")
		assert_eq(AudioServer.get_bus_send(2), &"Master", "SFX bus must send to Master")


func test_gdlintrc_exists_and_configures_canonical_rules() -> void:
	assert_true(
		FileAccess.file_exists("res://.gdlintrc"), ".gdlintrc must exist at repository root"
	)
	if not FileAccess.file_exists("res://.gdlintrc"):
		return

	var lint_cfg: String = FileAccess.get_file_as_string("res://.gdlintrc")
	assert_true(
		lint_cfg.contains("max-line-length:"),
		".gdlintrc must configure max-line-length matching gdformat"
	)
	assert_true(
		lint_cfg.contains("class-definitions-order:"),
		".gdlintrc must enforce canonical class-definitions-order"
	)


func test_main_scene_provides_screen_host_and_overlay_layer_without_domain_logic() -> void:
	assert_true(
		FileAccess.file_exists("res://scenes/main/Main.tscn"),
		"Main.tscn must exist at res://scenes/main/Main.tscn"
	)
	assert_true(
		FileAccess.file_exists("res://scenes/main/main.gd"),
		"main.gd must exist at res://scenes/main/main.gd"
	)
	if not FileAccess.file_exists("res://scenes/main/Main.tscn"):
		return

	var packed_res: Resource = ResourceLoader.load("res://scenes/main/Main.tscn", "PackedScene")
	assert_true(packed_res is PackedScene, "Main.tscn must load as a PackedScene")
	if not (packed_res is PackedScene):
		return

	var packed: PackedScene = packed_res
	var root_node: Node = packed.instantiate()
	add_child(root_node)

	assert_true(root_node is Node2D, "Main root must be a 2D node (Node2D)")
	var screen_host: Node = root_node.get_node_or_null("%ScreenHost")
	var overlay_layer: Node = root_node.get_node_or_null("%OverlayLayer")
	assert_not_null(screen_host, "Main.tscn must expose unique node %ScreenHost")
	assert_not_null(overlay_layer, "Main.tscn must expose unique node %OverlayLayer")
	assert_true(overlay_layer is CanvasLayer, "%OverlayLayer must be a CanvasLayer")

	var main_source: String = FileAccess.get_file_as_string("res://scenes/main/main.gd")
	assert_false(
		main_source.contains("res://src/core/"),
		"main.gd must remain a pure shell without direct src/core domain coupling"
	)

	remove_child(root_node)
	root_node.free()
