extends GutTest


func test_threat_frame_events_starts_empty() -> void:
	var events: ThreatFrameEvents = ThreatFrameEvents.new()
	assert_true(events.is_empty())
	assert_eq(events.telegraph_started.size(), 0)
	assert_eq(events.attack_launched.size(), 0)
	assert_eq(events.reclassified_passive.size(), 0)
	assert_eq(events.projectiles_spawned.size(), 0)
	assert_eq(events.ufo_hits.size(), 0)


func test_threat_frame_events_records_entries_and_is_not_empty() -> void:
	var events: ThreatFrameEvents = ThreatFrameEvents.new()
	(
		events
		. telegraph_started
		. append(
			{
				"threat_id": &"cat_1",
				"threat_kind": ThreatState.ThreatKind.LEAPER,
				"position": Vector2(10.0, 20.0),
			}
		)
	)
	assert_false(events.is_empty())
