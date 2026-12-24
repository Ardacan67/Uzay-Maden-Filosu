extends RefCounted

const NAMES := ["Lazer Sondaj", "Madenci Drone", "Nakliye Mekiği", "Eritme Rafinerisi",
	"Asteroit Yakalayıcı", "Dyson Hasat Halkası", "Tıklama Gücü", "Kritik Şansı", "Otomasyon Hızı"]
const BASE := [25, 200, 1800, 15000, 150000, 1500000, 65, 240, 900]
const RATE := [2, 14, 110, 900, 8500, 82000]
const LIMIT := [1500, 1500, 1500, 1500, 1500, 1500, 180, 15, 180]
const SUFFIX := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
const THRESHOLD := 10_000_000.0
const OFFLINE_LIMIT := 8 * 3600
const CRIT := 5
var credits := 30.0
var earned := 0.0
var quantum := 0
var levels := [0, 0, 0, 0, 0, 0, 0, 0, 0]

static func fmt(value: float) -> String:
	var unit := 0
	while value >= 999.95:
		value /= 1000.0
		unit += 1
	var suffix := str(SUFFIX[unit]) if unit < SUFFIX.size() else "e%d" % (3 * unit)
	var number := "%.1f" % value
	return number.trim_suffix(".0") + suffix

func sector() -> int:
	for i in range(5, -1, -1):
		if levels[i] > 0:
			return i + 1
	return 0

func unlocked(i: int) -> bool:
	return i == 0 or i >= 6 or levels[i - 1] > 0

func multiplier() -> float:
	return 1.0 + quantum * 0.5

func chance() -> int:
	return 5 + 3 * int(levels[7])

func speed() -> float:
	return pow(1.4, levels[8])

static func milestone(level: int) -> float:
	# 25, 50, 100, 200, 300, ...
	return pow(2, int(level >= 25) + int(level >= 50) + floori(level / 100.0))

func production(i: int, level: int) -> float:
	return RATE[i] * level * milestone(level) * speed() * multiplier()

func income() -> float:
	var total := 0.0
	for i in 6:
		total += production(i, levels[i])
	return total

func power() -> float:
	return 5.0 * pow(1.65, levels[6]) * multiplier() + income() * 0.05

func gain(amount: float) -> void:
	credits += amount
	earned += amount

func mine(critical: bool) -> float:
	var amount := power() * (CRIT if critical else 1)
	gain(amount)
	return amount

func cost(i: int, count: int) -> float:
	var ratio := 1.15 if i < 6 else [2.1, 2.35, 2.6][i - 6] as float
	var first: float = BASE[i] * pow(ratio, levels[i])
	return ceil(first * (pow(ratio, count) - 1.0) / (ratio - 1.0) - 0.000001)

func quantity(i: int, mode: int) -> int:
	var remaining: int = LIMIT[i] - levels[i]
	if mode > 0:
		return mini(mode, remaining)
	var low := 0
	var high := remaining
	while low < high:
		var mid := ceili((low + high) / 2.0)
		if cost(i, mid) <= credits:
			low = mid
		else:
			high = mid - 1
	# Display the next price when even one unit is out of reach.
	return mini(remaining, maxi(1, low))

func buy(i: int, mode: int) -> bool:
	if not unlocked(i):
		return false
	var count := quantity(i, mode)
	var price := cost(i, count)
	if count <= 0 or credits < price:
		return false
	credits -= price
	levels[i] += count
	return true

func reward() -> int:
	return mini(1_000_000_000 - quantum, int(sqrt(minf(earned / THRESHOLD, 1e18))))

func prestige() -> bool:
	var points := reward()
	if points <= 0:
		return false
	quantum += points
	levels.fill(0)
	credits = 30.0
	earned = 0.0
	return true

func offline(seconds: float) -> float:
	var amount := clampf(seconds, 0, OFFLINE_LIMIT) * income()
	gain(amount)
	return amount

func snapshot(now: float) -> Dictionary:
	return {"v": 1, "credits": credits, "earned": earned, "quantum": quantum,
		"levels": levels.duplicate(), "time": now}

static func valid_number(n: Variant, limit: float) -> bool:
	return (n is float or n is int) and is_finite(n) and n >= 0 and n <= limit

func restore(data: Dictionary) -> bool:
	if data.get("v") != 1 or not data.get("levels") is Array or data.levels.size() != 9:
		return false
	if not valid_number(data.get("credits"), 1e130) or not valid_number(data.get("earned"), 1e130):
		return false
	if not valid_number(data.get("time"), 1e12) or not valid_number(data.get("quantum"), 1e9):
		return false
	for i in 9:
		if not valid_number(data.levels[i], LIMIT[i]):
			return false
	credits = data.credits
	earned = data.earned
	quantum = int(data.quantum)
	for i in 9:
		levels[i] = int(data.levels[i])
	return true
