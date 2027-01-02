extends GutTest


func test_zero_canonical_identity_and_components() -> void:
	var z: BigNumber = BigNumber.zero()
	assert_true(z.is_zero(), "BigNumber.zero() must report is_zero() == true")
	assert_eq(z.mantissa(), 0.0, "Canonical zero mantissa must be 0.0")
	assert_eq(z.exponent(), 0, "Canonical zero exponent must be 0")
	assert_eq(z.format_display(), "0", "Zero must display as '0'")

	var parsed_zero: BigNumber = BigNumber.try_parse(0.0, 999)
	assert_true(parsed_zero != null, "try_parse(0.0, 999) must succeed")
	assert_eq(parsed_zero.mantissa(), 0.0, "Zero mantissa normalizes to 0.0")
	assert_eq(parsed_zero.exponent(), 0, "Zero exponent normalizes to 0 regardless of input exp")


func test_try_parse_and_from_non_negative_contracts_for_invalid_inputs() -> void:
	assert_true(BigNumber.try_parse(-1.5, 2) == null, "try_parse must reject negative mantissa")
	assert_true(BigNumber.try_parse(NAN, 0) == null, "try_parse must reject NaN")
	assert_true(BigNumber.try_parse(INF, 0) == null, "try_parse must reject INF")
	assert_true(BigNumber.try_parse(-INF, 0) == null, "try_parse must reject -INF")

	var clamped_neg: BigNumber = BigNumber.from_non_negative(-42.5)
	assert_true(clamped_neg != null, "from_non_negative must clamp negative float to zero")
	assert_true(clamped_neg.is_zero(), "Clamped negative must equal canonical zero")
	assert_true(BigNumber.from_non_negative(NAN) == null, "from_non_negative must reject NaN")
	assert_true(BigNumber.from_non_negative(INF) == null, "from_non_negative must reject INF")
	assert_true(BigNumber.from_non_negative(-INF) == null, "from_non_negative must reject -INF")


func test_normalization_and_immutability_across_arithmetic() -> void:
	var raw: BigNumber = BigNumber.try_parse(250.0, 3)
	assert_almost_eq(raw.mantissa(), 2.5, 1e-9, "250e3 must normalize mantissa to 2.5")
	assert_eq(raw.exponent(), 5, "250e3 must normalize exponent to 5")

	var a: BigNumber = BigNumber.from_non_negative(150.0)
	var b: BigNumber = BigNumber.from_non_negative(50.0)
	var sum_val: BigNumber = a.add(b)
	assert_eq(a.format_display(), "150", "Operand a must remain immutable after add()")
	assert_eq(b.format_display(), "50", "Operand b must remain immutable after add()")
	assert_eq(sum_val.format_display(), "200", "150 + 50 must equal 200")

	var diff_val: BigNumber = a.sub_clamped(b)
	assert_eq(diff_val.format_display(), "100", "150 - 50 must equal 100")
	var clamped_sub: BigNumber = b.sub_clamped(a)
	assert_true(clamped_sub.is_zero(), "50 - 150 must clamp deterministically to 0")


func test_extreme_exponent_jumps_and_mul_div_pow() -> void:
	var huge: BigNumber = BigNumber.try_parse(3.4, 120)
	var tiny: BigNumber = BigNumber.from_non_negative(25.0)

	var added: BigNumber = huge.add(tiny)
	assert_true(added.eq(huge), "Adding value >17 orders smaller must preserve dominant magnitude")
	var added_rev: BigNumber = tiny.add(huge)
	assert_true(added_rev.eq(huge), "Commutative add across >17 orders must preserve huge value")
	var subbed: BigNumber = huge.sub_clamped(tiny)
	assert_true(subbed.eq(huge), "Subtracting value >17 orders smaller must preserve huge value")

	var prod: BigNumber = BigNumber.try_parse(2.0, 50).mul(BigNumber.try_parse(5.0, 50))
	assert_almost_eq(prod.mantissa(), 1.0, 1e-9, "2e50 * 5e50 normalizes mantissa to 1.0")
	assert_eq(prod.exponent(), 101, "2e50 * 5e50 normalizes exponent to 101")

	var scaled: BigNumber = BigNumber.from_non_negative(40.0).mul_scalar(2.5)
	assert_eq(scaled.format_display(), "100", "40 * 2.5 must equal 100")
	assert_true(scaled.mul_scalar(-1.0) == null, "mul_scalar must reject negative scalar")
	assert_true(scaled.mul_scalar(0.0).is_zero(), "mul_scalar(0) must yield canonical zero")

	var quot: BigNumber = prod.div(BigNumber.try_parse(2.5, 1))
	assert_almost_eq(quot.mantissa(), 4.0, 1e-9, "1e101 / 25 normalizes mantissa to 4.0")
	assert_eq(quot.exponent(), 99, "1e101 / 25 normalizes exponent to 99")
	assert_true(prod.div(BigNumber.zero()) == null, "Division by zero must return null")
	assert_true(BigNumber.zero().div(tiny).is_zero(), "0 / tiny must return zero")

	var p0: BigNumber = tiny.pow_int(0)
	assert_eq(p0.format_display(), "1", "x^0 must equal 1")
	var p3: BigNumber = BigNumber.from_non_negative(2.0).pow_int(10)
	assert_eq(p3.format_display(), "1.02K", "2^10 must equal 1.02K")
	assert_true(tiny.pow_int(-2) == null, "Negative integer power must return null")


func test_comparisons_and_min_max_helpers() -> void:
	var low: BigNumber = BigNumber.from_non_negative(50.0)
	var high: BigNumber = BigNumber.from_non_negative(80.0)
	var high_copy: BigNumber = BigNumber.from_non_negative(80.0)

	assert_true(low.lt(high) and low.lte(high), "50 < 80 and 50 <= 80")
	assert_true(high.gt(low) and high.gte(low), "80 > 50 and 80 >= 50")
	assert_true(high.eq(high_copy) and high.lte(high_copy) and high.gte(high_copy), "80 == 80")
	assert_true(BigNumber.max_val(low, high).eq(high), "max_val(50, 80) == 80")
	assert_true(BigNumber.min_val(low, high).eq(low), "min_val(50, 80) == 50")


func test_format_display_below_and_above_1e6_including_boundary_promotion() -> void:
	assert_eq(BigNumber.from_non_negative(0.25).format_display(), "0.25")
	assert_eq(BigNumber.from_non_negative(0.5).format_display(), "0.5")
	assert_eq(BigNumber.from_non_negative(0.001).format_display(), "0")
	assert_eq(BigNumber.from_non_negative(999.0).format_display(), "999")
	assert_eq(BigNumber.from_non_negative(999.995).format_display(), "1K")
	assert_eq(BigNumber.from_non_negative(1500.0).format_display(), "1.5K")
	assert_eq(BigNumber.from_non_negative(999995.0).format_display(), "1M")
	assert_eq(BigNumber.from_non_negative(999999.0).format_display(), "1000K" if false else "1M")
	assert_eq(BigNumber.from_non_negative(999999.999).format_display(), "1M")
	assert_eq(BigNumber.try_parse(1.25, 6).format_display(), "1.25M")
	assert_eq(BigNumber.from_non_negative(999995000.0).format_display(), "1B")
	assert_eq(BigNumber.try_parse(2.5, 9).format_display(), "2.5B")
	assert_eq(BigNumber.from_non_negative(999995000000.0).format_display(), "1T")
	assert_eq(BigNumber.try_parse(3.5, 12).format_display(), "3.5T")
	assert_eq(BigNumber.try_parse(9.999, 14).format_display(), "999.9T")
	assert_eq(BigNumber.try_parse(9.99999, 14).format_display(), "1.00e15")
	assert_eq(BigNumber.try_parse(3.4, 120).format_display(), "3.40e120")


func test_rounded_min_one_never_truncates_positive_to_zero() -> void:
	assert_true(BigNumber.zero().rounded_min_one().is_zero())
	assert_eq(BigNumber.from_non_negative(0.1).rounded_min_one().format_display(), "1")
	assert_eq(BigNumber.from_non_negative(0.9).rounded_min_one().format_display(), "1")
	assert_eq(BigNumber.from_non_negative(2.4).rounded_min_one().format_display(), "2")
	assert_eq(BigNumber.from_non_negative(2.6).rounded_min_one().format_display(), "3")
