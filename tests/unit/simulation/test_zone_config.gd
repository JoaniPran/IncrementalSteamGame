extends GutTest


func test_defaults_and_sanitize() -> void:
	var config := ZoneConfig.new()
	assert_eq(config.zone_id, ZoneConfig.DEFAULT_ZONE_ID)
	assert_eq(config.display_name, ZoneConfig.DEFAULT_DISPLAY_NAME)
	assert_eq(config.required_scale, ZoneConfig.MIN_REQUIRED_SCALE)
	assert_almost_eq(config.framing_scale, ZoneConfig.DEFAULT_FRAMING_SCALE, 0.0001)
	assert_eq(config.parallax_profile_id, ZoneConfig.DEFAULT_PARALLAX_PROFILE_ID)
	assert_eq(config.organic_configs.size(), 0)
	assert_eq(config.threat_configs.size(), 0)
	assert_null(config.inorganic_catalog)


func test_sanitize_clamps_invalid_values() -> void:
	var config := ZoneConfig.new()
	config.zone_id = &""
	config.display_name = ""
	config.required_scale = 0
	config.framing_scale = -2.0
	config.parallax_profile_id = &""
	config.organic_configs = [EntitySpeciesConfig.new(), null]
	config.threat_configs = [null, EntitySpeciesConfig.new()]

	config.sanitize()

	assert_eq(config.zone_id, ZoneConfig.DEFAULT_ZONE_ID)
	assert_eq(config.display_name, ZoneConfig.DEFAULT_DISPLAY_NAME)
	assert_eq(config.required_scale, ZoneConfig.MIN_REQUIRED_SCALE)
	assert_almost_eq(config.framing_scale, ZoneConfig.DEFAULT_FRAMING_SCALE, 0.0001)
	assert_eq(config.parallax_profile_id, ZoneConfig.DEFAULT_PARALLAX_PROFILE_ID)
	assert_eq(config.organic_configs.size(), 1)
	assert_eq(config.threat_configs.size(), 1)


func test_sanitize_handles_nan_and_inf_framing_scale() -> void:
	var config := ZoneConfig.new()
	config.framing_scale = NAN
	config.sanitize()
	assert_almost_eq(config.framing_scale, ZoneConfig.DEFAULT_FRAMING_SCALE, 0.0001)

	config.framing_scale = INF
	config.sanitize()
	assert_almost_eq(config.framing_scale, ZoneConfig.DEFAULT_FRAMING_SCALE, 0.0001)
