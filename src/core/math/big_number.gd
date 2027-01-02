class_name BigNumber
extends RefCounted

const MAX_SIGNIFICANT_EXP_DIFF: int = 17
const DISPLAY_SUFFIX_EXP_THRESHOLD: int = 3
const DISPLAY_SCIENTIFIC_EXP_THRESHOLD: int = 15
const DISPLAY_SUFFIXES: Array[String] = ["K", "M", "B", "T"]

var _mantissa: float = 0.0
var _exponent: int = 0


static func zero() -> BigNumber:
	return BigNumber.new()


static func try_parse(mantissa_val: float, exponent_val: int) -> BigNumber:
	if is_nan(mantissa_val) or is_inf(mantissa_val) or mantissa_val < 0.0:
		return null
	if mantissa_val == 0.0:
		return zero()
	return _create_normalized(mantissa_val, exponent_val)


static func from_non_negative(value: float) -> BigNumber:
	if is_nan(value) or is_inf(value):
		return null
	if value <= 0.0:
		return zero()
	return _create_normalized(value, 0)


static func max_val(a: BigNumber, b: BigNumber) -> BigNumber:
	if a.gte(b):
		return a
	return b


static func min_val(a: BigNumber, b: BigNumber) -> BigNumber:
	if a.lte(b):
		return a
	return b


func mantissa() -> float:
	return _mantissa


func exponent() -> int:
	return _exponent


func is_zero() -> bool:
	return _mantissa == 0.0


func eq(other: BigNumber) -> bool:
	if other == null:
		return false
	if is_zero() and other.is_zero():
		return true
	return _exponent == other.exponent() and is_equal_approx(_mantissa, other.mantissa())


func gt(other: BigNumber) -> bool:
	return _compare_to(other) > 0


func gte(other: BigNumber) -> bool:
	return _compare_to(other) >= 0


func lt(other: BigNumber) -> bool:
	return _compare_to(other) < 0


func lte(other: BigNumber) -> bool:
	return _compare_to(other) <= 0


func add(other: BigNumber) -> BigNumber:
	if other == null or other.is_zero():
		return _clone()
	if is_zero():
		return _create_normalized(other.mantissa(), other.exponent())

	var exp_diff: int = _exponent - other.exponent()
	if exp_diff > MAX_SIGNIFICANT_EXP_DIFF:
		return _clone()
	if exp_diff < -MAX_SIGNIFICANT_EXP_DIFF:
		return _create_normalized(other.mantissa(), other.exponent())

	if exp_diff >= 0:
		var scaled_other: float = other.mantissa() * pow(10.0, float(-exp_diff))
		return _create_normalized(_mantissa + scaled_other, _exponent)

	var scaled_self: float = _mantissa * pow(10.0, float(exp_diff))
	return _create_normalized(other.mantissa() + scaled_self, other.exponent())


func sub_clamped(other: BigNumber) -> BigNumber:
	if other == null or other.is_zero():
		return _clone()
	if lte(other):
		return zero()

	var exp_diff: int = _exponent - other.exponent()
	if exp_diff > MAX_SIGNIFICANT_EXP_DIFF:
		return _clone()

	var scaled_other: float = other.mantissa() * pow(10.0, float(-exp_diff))
	var raw_diff: float = _mantissa - scaled_other
	if raw_diff <= 0.0:
		return zero()
	return _create_normalized(raw_diff, _exponent)


func mul(other: BigNumber) -> BigNumber:
	if other == null or is_zero() or other.is_zero():
		return zero()
	return _create_normalized(_mantissa * other.mantissa(), _exponent + other.exponent())


func mul_scalar(factor: float) -> BigNumber:
	if is_nan(factor) or is_inf(factor) or factor < 0.0:
		return null
	if factor == 0.0 or is_zero():
		return zero()
	return _create_normalized(_mantissa * factor, _exponent)


func div(other: BigNumber) -> BigNumber:
	if other == null or other.is_zero():
		return null
	if is_zero():
		return zero()
	return _create_normalized(_mantissa / other.mantissa(), _exponent - other.exponent())


func pow_int(power: int) -> BigNumber:
	if power < 0:
		return null
	if power == 0:
		return from_non_negative(1.0)
	if is_zero():
		return zero()

	var result: BigNumber = from_non_negative(1.0)
	var base: BigNumber = _clone()
	var remaining: int = power
	while remaining > 0:
		if (remaining & 1) == 1:
			result = result.mul(base)
		remaining >>= 1
		if remaining > 0:
			base = base.mul(base)
	return result


func rounded_min_one() -> BigNumber:
	if is_zero():
		return zero()
	if _exponent < 0:
		return from_non_negative(1.0)
	if _exponent < 6:
		var std_val: float = _mantissa * pow(10.0, float(_exponent))
		return from_non_negative(maxf(roundf(std_val), 1.0))
	return _clone()


func format_display() -> String:
	if is_zero():
		return "0"
	if _exponent < 0:
		return _format_sub_unit()
	if _exponent < DISPLAY_SUFFIX_EXP_THRESHOLD:
		return _format_standard()
	if _exponent < DISPLAY_SCIENTIFIC_EXP_THRESHOLD:
		return _format_suffix()
	return _format_scientific()


static func _create_normalized(positive_mantissa: float, base_exponent: int) -> BigNumber:
	var shift: int = floori(log(positive_mantissa) / log(10.0))
	var norm_m: float = positive_mantissa / pow(10.0, float(shift))
	var norm_e: int = base_exponent + shift

	if norm_m >= 10.0:
		norm_m /= 10.0
		norm_e += 1
	elif norm_m < 1.0:
		norm_m *= 10.0
		norm_e -= 1

	var instance: BigNumber = BigNumber.new()
	instance._mantissa = norm_m
	instance._exponent = norm_e
	return instance


static func _trim_two_decimals(rounded_val: float) -> String:
	var formatted: String = "%.2f" % rounded_val
	while formatted.ends_with("0"):
		formatted = formatted.left(formatted.length() - 1)
	if formatted.ends_with("."):
		formatted = formatted.left(formatted.length() - 1)
	return formatted


func _clone() -> BigNumber:
	if is_zero():
		return zero()
	return _create_normalized(_mantissa, _exponent)


func _compare_to(other: BigNumber) -> int:
	if other == null or other.is_zero():
		return 0 if is_zero() else 1
	if is_zero():
		return -1
	if _exponent != other.exponent():
		return 1 if _exponent > other.exponent() else -1
	if is_equal_approx(_mantissa, other.mantissa()):
		return 0
	return 1 if _mantissa > other.mantissa() else -1


func _format_sub_unit() -> String:
	var small_val: float = _mantissa * pow(10.0, float(_exponent))
	var rounded_small: float = snappedf(small_val, 0.01)
	if rounded_small <= 0.0:
		return "0"
	return _trim_two_decimals(rounded_small)


func _format_standard() -> String:
	var std_val: float = _mantissa * pow(10.0, float(_exponent))
	var rounded_std: float = snappedf(std_val, 0.01)
	if rounded_std >= 1000.0:
		return "1K"
	if is_equal_approx(rounded_std, roundf(rounded_std)):
		return "%d" % int(roundf(rounded_std))
	return _trim_two_decimals(rounded_std)


func _format_suffix() -> String:
	@warning_ignore("integer_division")
	var tier: int = _exponent / 3
	var scaled: float = _mantissa * pow(10.0, float(_exponent - (tier * 3)))
	var rounded_val: float = snappedf(scaled, 0.01)
	if rounded_val >= 1000.0:
		tier += 1
		rounded_val /= 1000.0
	if tier - 1 >= DISPLAY_SUFFIXES.size():
		return "%.2fe%d" % [rounded_val, tier * 3]
	var suffix: String = DISPLAY_SUFFIXES[tier - 1]
	if is_equal_approx(rounded_val, roundf(rounded_val)):
		return "%d%s" % [int(roundf(rounded_val)), suffix]
	return "%s%s" % [_trim_two_decimals(rounded_val), suffix]


func _format_scientific() -> String:
	var rounded_m: float = snappedf(_mantissa, 0.01)
	var adj_exp: int = _exponent
	if rounded_m >= 10.0:
		rounded_m = 1.0
		adj_exp += 1
	return "%.2fe%d" % [rounded_m, adj_exp]
