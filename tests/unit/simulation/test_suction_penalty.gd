extends GutTest


func test_constants_match_data_model() -> void:
	assert_almost_eq(SuctionPenalty.PENALTY_SLOPE, 0.90, 1e-6)
	assert_almost_eq(SuctionPenalty.PENALTY_CAP, 0.90, 1e-6)
	assert_almost_eq(SuctionPenalty.MIN_LIFT_FRACTION, 0.10, 1e-6)
	assert_almost_eq(SuctionPenalty.LIGHT_RATIO_THRESHOLD, 0.10, 1e-6)


func test_is_overloaded_binary_threshold_preserved() -> void:
	assert_false(SuctionPenalty.is_overloaded(0.0, 1.0), "zero weight is never overloaded")
	assert_false(SuctionPenalty.is_overloaded(0.10, 0.10), "w == c is not overloaded")
	assert_false(SuctionPenalty.is_overloaded(1.0, 1.0), "ratio == 1.0 is not overloaded")
	assert_true(SuctionPenalty.is_overloaded(1.001, 1.0), "ratio > 1.0 is overloaded (SB-003)")
	assert_true(SuctionPenalty.is_overloaded(2.0, 1.0), "ratio > 1.0 is overloaded")


func test_is_overloaded_sanitizes_non_finite_or_negative_weight() -> void:
	assert_true(SuctionPenalty.is_overloaded(NAN, 1.0), "NaN weight -> overloaded (FR-012)")
	assert_true(SuctionPenalty.is_overloaded(INF, 1.0), "INF weight -> overloaded (FR-012)")
	assert_true(SuctionPenalty.is_overloaded(-1.0, 1.0), "negative weight -> overloaded (FR-012)")


func test_is_overloaded_sanitizes_invalid_capacity() -> void:
	assert_true(SuctionPenalty.is_overloaded(0.5, NAN), "NaN capacity -> overloaded (FR-012)")
	assert_true(SuctionPenalty.is_overloaded(0.5, INF), "INF capacity -> overloaded (FR-012)")
	assert_true(SuctionPenalty.is_overloaded(0.5, 0.0), "zero capacity -> overloaded (FR-012)")
	assert_true(SuctionPenalty.is_overloaded(0.5, -1.0), "negative capacity -> overloaded (FR-012)")


func test_compute_penalty_fraction_canonical_curve() -> void:
	assert_almost_eq(SuctionPenalty.compute_penalty_fraction(0.0, 1.0), 0.0, 1e-6)
	assert_almost_eq(SuctionPenalty.compute_penalty_fraction(0.10, 1.0), 0.09, 1e-6)
	assert_almost_eq(SuctionPenalty.compute_penalty_fraction(0.5, 1.0), 0.45, 1e-6)
	assert_almost_eq(SuctionPenalty.compute_penalty_fraction(1.0, 1.0), 0.90, 1e-6)


func test_compute_penalty_fraction_ratio_boundaries() -> void:
	var at_threshold: float = SuctionPenalty.compute_penalty_fraction(0.10, 1.0)
	var above_threshold: float = SuctionPenalty.compute_penalty_fraction(0.11, 1.0)
	assert_lte(at_threshold, 0.09 + 1e-6, "ratio <= 0.10 => penalty <= 9% (SC-004)")
	assert_almost_eq(at_threshold, 0.09, 1e-6)
	assert_gt(above_threshold, at_threshold, "penalty must grow monotonically past the threshold")


func test_compute_penalty_fraction_invalid_inputs_return_cap() -> void:
	assert_almost_eq(SuctionPenalty.compute_penalty_fraction(NAN, 1.0), 0.90, 1e-6)
	assert_almost_eq(SuctionPenalty.compute_penalty_fraction(INF, 1.0), 0.90, 1e-6)
	assert_almost_eq(SuctionPenalty.compute_penalty_fraction(0.5, NAN), 0.90, 1e-6)
	assert_almost_eq(SuctionPenalty.compute_penalty_fraction(0.5, 0.0), 0.90, 1e-6)
	assert_almost_eq(SuctionPenalty.compute_penalty_fraction(-1.0, 1.0), 0.90, 1e-6)
	assert_almost_eq(SuctionPenalty.compute_penalty_fraction(1.001, 1.0), 0.90, 1e-6)


func test_lift_speed_multiplier_canonical_curve() -> void:
	assert_almost_eq(SuctionPenalty.lift_speed_multiplier(0.0, 1.0), 1.0, 1e-6)
	assert_almost_eq(SuctionPenalty.lift_speed_multiplier(0.10, 1.0), 0.91, 1e-6)
	assert_almost_eq(SuctionPenalty.lift_speed_multiplier(0.5, 1.0), 0.55, 1e-6)
	assert_almost_eq(SuctionPenalty.lift_speed_multiplier(1.0, 1.0), 0.10, 1e-6)


func test_lift_speed_multiplier_floor_guaranteed_at_ratio_one() -> void:
	assert_almost_eq(
		SuctionPenalty.lift_speed_multiplier(1.0, 1.0),
		0.10,
		1e-6,
		"ratio == 1.0 => exact 10% floor"
	)
	assert_gte(
		SuctionPenalty.lift_speed_multiplier(1.001, 1.0),
		0.10 - 1e-6,
		"overloaded ratio must still floor at 10%"
	)


func test_lift_speed_multiplier_light_ratio_at_least_91_percent() -> void:
	assert_gte(SuctionPenalty.lift_speed_multiplier(0.10, 1.0), 0.91 - 1e-6)
	assert_gte(SuctionPenalty.lift_speed_multiplier(0.05, 1.0), 0.91 - 1e-6)
	assert_gte(SuctionPenalty.lift_speed_multiplier(0.0, 1.0), 0.91 - 1e-6)


func test_recalc_increasing_capacity_reduces_penalty_and_raises_multiplier() -> void:
	var weight: float = 100.0
	var small_cap_mult: float = SuctionPenalty.lift_speed_multiplier(weight, 100.0)
	var big_cap_mult: float = SuctionPenalty.lift_speed_multiplier(weight, 200.0)
	assert_gt(
		big_cap_mult, small_cap_mult, "growing capacity must raise lift multiplier (FR-014/SC-005)"
	)
	var small_cap_penalty: float = SuctionPenalty.compute_penalty_fraction(weight, 100.0)
	var big_cap_penalty: float = SuctionPenalty.compute_penalty_fraction(weight, 200.0)
	assert_lt(big_cap_penalty, small_cap_penalty, "growing capacity must reduce penalty")


func test_sanitization_zero_nan_inf_negatives() -> void:
	assert_false(is_nan(SuctionPenalty.compute_penalty_fraction(NAN, 1.0)))
	assert_false(is_nan(SuctionPenalty.compute_penalty_fraction(1.0, NAN)))
	assert_false(is_nan(SuctionPenalty.lift_speed_multiplier(1.0, 0.0)))
	assert_false(is_inf(SuctionPenalty.compute_penalty_fraction(INF, 1.0)))
	assert_false(is_inf(SuctionPenalty.lift_speed_multiplier(-1.0, 1.0)))
	assert_false(is_inf(SuctionPenalty.compute_penalty_fraction(0.5, 0.0)))
	assert_false(is_nan(SuctionPenalty.lift_speed_multiplier(0.5, -5.0)))
