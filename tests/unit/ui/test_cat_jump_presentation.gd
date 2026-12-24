extends GutTest

const ZONE_SCENE: PackedScene = preload("res://src/ui/incursion/IncursionZone1.tscn")

var _zone: Node2D = null


func before_each() -> void:
	_zone = ZONE_SCENE.instantiate() as Node2D
	add_child(_zone)
	_zone.set_process(false)
	_zone.set_process_unhandled_input(false)
	_zone.set_process_input(false)


func after_each() -> void:
	if _zone != null:
		remove_child(_zone)
		_zone.free()
		_zone = null


func test_cat_jump_audio_player_still_fires_with_preserved_pitch() -> void:
	var hiss: AudioStreamPlayer = _zone.get_node("%CatHissSfx") as AudioStreamPlayer
	assert_not_null(hiss)
	assert_not_null(hiss.stream, "Cat jump audio stream must remain configured")
	hiss.stop()
	_zone.call(
		"_on_threat_telegraph_started",
		&"threat_cat_garden_0",
		EntitySpeciesConfig.ThreatKind.LEAPER,
		Vector2(100.0, 500.0)
	)
	assert_almost_eq(hiss.pitch_scale, CatSpriteSheet.CAT_JUMP_AUDIO_PITCH, 1e-6)
	assert_true(hiss.playing, "Cat jump hiss must be triggered by the preserved signal handler")
