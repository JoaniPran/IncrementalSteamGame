class_name CanonicalJson
extends RefCounted


static func stringify(value: Variant) -> String:
	match typeof(value):
		TYPE_NIL:
			return "null"
		TYPE_BOOL:
			return "true" if value else "false"
		TYPE_INT:
			return str(value)
		TYPE_FLOAT:
			var f_val: float = value
			if is_nan(f_val) or is_inf(f_val):
				return "null"
			if floor(f_val) == f_val and absf(f_val) <= 9007199254740991.0:
				return str(int(f_val))
			return JSON.stringify(f_val)
		TYPE_STRING, TYPE_STRING_NAME:
			return JSON.stringify(str(value))
		TYPE_ARRAY:
			var arr: Array = value
			var parts: Array[String] = []
			for item: Variant in arr:
				parts.append(stringify(item))
			return "[%s]" % ",".join(PackedStringArray(parts))
		TYPE_DICTIONARY:
			var dict: Dictionary = value
			var string_keys: Array[String] = []
			var key_map: Dictionary = {}
			for raw_key: Variant in dict.keys():
				var key_str: String = str(raw_key)
				string_keys.append(key_str)
				key_map[key_str] = raw_key
			string_keys.sort()
			var entries: Array[String] = []
			for key_str: String in string_keys:
				var raw_key: Variant = key_map[key_str]
				entries.append("%s:%s" % [JSON.stringify(key_str), stringify(dict[raw_key])])
			return "{%s}" % ",".join(PackedStringArray(entries))
		_:
			return JSON.stringify(value)


static func encode_big_number(value: BigNumber) -> Dictionary:
	if value == null or value.is_zero():
		return {"e": 0, "m": "0"}
	return {"e": value.exponent(), "m": _format_canonical_mantissa(value.mantissa())}


static func decode_big_number(data: Variant) -> BigNumber:
	if not (data is Dictionary):
		return null
	var dict: Dictionary = data
	if not dict.has("e") or not dict.has("m"):
		return null

	var raw_e: Variant = dict["e"]
	var exp_val: int = 0
	if raw_e is int:
		exp_val = raw_e
	elif raw_e is float:
		var e_float: float = raw_e
		if is_nan(e_float) or is_inf(e_float) or floor(e_float) != e_float:
			return null
		exp_val = int(e_float)
	else:
		return null

	var raw_m: Variant = dict["m"]
	if not (raw_m is String):
		return null
	var m_str: String = raw_m
	if not m_str.is_valid_float():
		return null
	var m_val: float = m_str.to_float()
	return BigNumber.try_parse(m_val, exp_val)


static func _format_canonical_mantissa(mantissa: float) -> String:
	var formatted: String = "%.14f" % mantissa
	if formatted.contains("."):
		while formatted.ends_with("0"):
			formatted = formatted.left(formatted.length() - 1)
		if formatted.ends_with("."):
			formatted = formatted.left(formatted.length() - 1)
	if formatted.is_empty() or formatted == "-0":
		return "0"
	return formatted
