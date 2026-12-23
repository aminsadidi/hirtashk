class_name PassKey
extends RefCounted
## رمز عبور هیچ‌وقت از گوشی بیرون نمی‌رود: از آن یک کلید (PBKDF2-HMAC-SHA256) ساخته می‌شود و فقط همان به سرور می‌رسد؛
## سرور هم آن را دوباره با نمک تصادفی درهم می‌کند (password.ts). SALT و ROUNDS عوض شوند، هیچ رمزی دیگر کار نمی‌کند.

const SALT: String = "hirtashk-account-v1"
const ROUNDS: int = 50000
const MIN_LENGTH: int = 8
const MAX_LENGTH: int = 64
## تکه‌هایی که رمز را لو می‌دهند؛ رمزی که بیشترش همین‌ها باشد پذیرفته نیست.
const COMMON: Array[String] = [
	"password", "passw0rd", "qwerty", "asdfgh", "zxcvbn", "1q2w3e", "iloveyou", "admin", "welcome", "hirtashk", "rostam", "simorgh", "iran", "tehran", "persepolis", "esteghlal",
	"mohammad", "mohamad", "hossein", "hosein", "fatemeh", "zahra", "reza", "mahdi", "amir", "maryam", "salam", "khoda", "abcd",
	"هیرتاشک", "سیمرغ", "رستم", "ایران", "تهران", "پرسپولیس", "استقلال", "محمد", "حسین", "فاطمه", "زهرا", "رضا", "مهدی", "امیر", "علی", "سلام", "خدا", "رمز",
]


## رقم فارسی و عربی، و «ي» و «ك» عربی، با هر صفحه‌کلیدی همان رمز می‌شوند.
static func clean(password: String) -> String:
	var out: String = ""
	for ch: String in password.strip_edges():
		var c: int = ch.unicode_at(0)
		if c >= 0x6F0 and c <= 0x6F9:
			out += str(c - 0x6F0)
		elif c >= 0x660 and c <= 0x669:
			out += str(c - 0x660)
		else:
			out += ch
	return out.replace("ي", "ی").replace("ك", "ک").replace("\u200c", "").replace("\u200f", "").replace("\u200e", "")


## کلید متنِ ایراد رمز یا خالی اگر خوب است. سرور رمز را نمی‌بیند، پس فقط اینجا می‌شود جلوی رمز ضعیف را گرفت.
static func weakness(password: String, player: String) -> String:
	var p: String = clean(password).to_lower()
	if p.length() < MIN_LENGTH or p.length() > MAX_LENGTH:
		return "ACCOUNT_ERR_PASS_SHORT"
	if p.is_valid_int() or not _has_digit_or_sign(p):
		return "ACCOUNT_ERR_PASS_MIX"
	var rest: String = p
	var who: String = clean(player).to_lower().replace(" ", "")
	if who.length() >= 3:
		rest = rest.replace(who, "")
	for word: String in COMMON:
		rest = rest.replace(word, "")
	if _surprises(rest) < 5:
		return "ACCOUNT_ERR_PASS_EASY"
	return ""


static func _has_digit_or_sign(p: String) -> bool:
	for ch: String in p:
		if ch.to_upper() == ch.to_lower() and (ch.unicode_at(0) < 0x600 or ch.unicode_at(0) > 0x6FF):
			return true
	return false


## نویسه‌هایی که از قبلی حدس زده نمی‌شوند (نه تکرار، نه دنباله‌ی ۱۲۳ یا ۳۲۱).
static func _surprises(p: String) -> int:
	var n: int = 0
	for i: int in p.length():
		if i == 0 or absi(p.unicode_at(i) - p.unicode_at(i - 1)) > 1:
			n += 1
	return n


## ۶۴ نویسه‌ی هگز. روی گوشی حدود نیم ثانیه طول می‌کشد؛ عمدی است تا حدس زدن گران باشد.
static func make(password: String, rounds: int = ROUNDS, salt: String = SALT) -> String:
	var crypto: Crypto = Crypto.new()
	var secret: PackedByteArray = clean(password).to_utf8_buffer()
	var u: PackedByteArray = salt.to_utf8_buffer()
	u.append_array(PackedByteArray([0, 0, 0, 1]))
	var words: Array[int] = [0, 0, 0, 0]
	for _i: int in rounds:
		u = crypto.hmac_digest(HashingContext.HASH_SHA256, secret, u)
		for k: int in 4:
			words[k] ^= u.decode_s64(k * 8)
	var out: PackedByteArray = PackedByteArray()
	out.resize(32)
	for k: int in 4:
		out.encode_s64(k * 8, words[k])
	return out.hex_encode()
