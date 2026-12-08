class_name Checksum
extends RefCounted

const SHA256_HEX_LENGTH: int = 64


static func sha256_hex(text: String) -> String:
	var ctx: HashingContext = HashingContext.new()
	if ctx.start(HashingContext.HASH_SHA256) != OK:
		return ""
	if ctx.update(text.to_utf8_buffer()) != OK:
		return ""
	return ctx.finish().hex_encode().to_lower()


static func verify_sha256(text: String, expected_hex: String) -> bool:
	if expected_hex.length() != SHA256_HEX_LENGTH:
		return false
	var actual: String = sha256_hex(text)
	if actual.length() != SHA256_HEX_LENGTH:
		return false
	var diff: int = 0
	for i: int in range(SHA256_HEX_LENGTH):
		diff |= actual.unicode_at(i) ^ expected_hex.unicode_at(i)
	return diff == 0
