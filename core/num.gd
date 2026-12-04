extends RefCounted
## Big-number display, shared by the rules (log lines, messages) and the UI (P.num).
## Takes run from single digits into the decillions and beyond, so every Take, payment and
## spare-Take figure goes through num(): every digit up to 999,999,999,999,999, then 1.00Q ... 4.20Dc, 1.23e36.
## short() keeps the compact form (453.0K, 1.25M) for slots too small for the full number.

const SUFFIXES := [[1e33, "Dc"], [1e30, "No"], [1e27, "Oc"], [1e24, "Sp"], [1e21, "Sx"], [1e18, "Qi"],
	[1e15, "Q"], [1e12, "T"], [1e9, "B"], [1e6, "M"]]
const CAP := 1e300   ## Takes are clamped here so nothing turns into inf/NaN


const FULL_BELOW := 999999999999999.5   ## Takes below a quadrillion show every digit: 1,000,000


## Every digit with commas (1,000,000) up to just under a quadrillion, then the short form.
static func num(x: float) -> String:
	if not is_nan(x) and absf(x) < FULL_BELOW:
		return ("-" if x < 0.0 and round(absf(x)) > 0.0 else "") + money(int(round(absf(x))))
	return short(x)


## The compact form for tight slots: 950, 12,400, 453.0K, 1.25M, 2.10B ... 4.20Dc, 1.23e36.
static func short(x: float) -> String:
	if is_nan(x):
		return "0"
	var n: float = absf(x)
	var sg := "-" if x < 0.0 else ""
	if is_inf(n) or n >= CAP:
		return sg + "INF"
	if n < 100000.0:
		return sg + money_f(round(n))
	if n < 999950.0:
		return sg + "%.1fK" % (n / 1000.0)
	if n < 1e36:
		for s in SUFFIXES:
			if n >= s[0] * 0.999995:
				return sg + "%.2f%s" % [n / s[0], s[1]]
		return sg + "1.00M"
	# Past decillions: a mantissa and an exponent (Godot's % has no %e).
	var e := int(floor(log(n) / log(10.0)))
	var m: float = n / pow(10.0, e)
	if m >= 9.995:
		m /= 10.0
		e += 1
	return sg + "%.2fe%d" % [m, e]


## Whole numbers with thousands commas, safe for values past the int range.
static func money_f(n: float) -> String:
	if absf(n) < 9.0e18:
		return money(int(n))
	return num(n)


static func money(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
