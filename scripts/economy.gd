extends RefCounted

const NAMES := ["Güneş Paneli", "Oksijen Tesisi", "Sera Gazı Üretici", "Toprak Tarımı Serası",
	"Hayvancılık Serası", "Alg Biyoreaktörü", "Tıklama Gücü", "Kritik Şansı", "Otomasyon Hızı",
	"Kobalt Kruvazörü", "Plazma Ocağı", "İyon Filosu", "Yıldız Dövümhanesi",
	"Nötron Sondası", "Tekillik İstasyonu", "Kritik Hasar", "Cevher Aktarımı", "Derin Uzay Lojistiği","Cam Yaşam Alanı","Astronot"]
const COLONY := [0,1,2,3,4,5,18,19]
# Preserve the original nine save slots.
const UNITS := [0,1,2,3,4,5,9,10,11,12,13,14]
const UPGRADES := [6,7,8,15,16,17]
const GROWTH := [2.1, 2.35, 3.2, 5.0, 6.0, 7.0]
const BASE := [25, 200, 1800, 15000, 150000, 1500000, 65, 240, 900, 45e6, 1.8e9, 90e9, 5e12, 350e12, 30e15, 8000, 75000, 30e6, 4e6, 8e6]
const RATE := [2, 14, 110, 900, 8500, 82000, 0, 0, 0, 400000, 9e6, 240e6, 8e9, 340e9, 16e12]
const LIMIT := [1500, 1500, 1500, 1500, 1500, 1500, 180, 15, 180, 1500,1500,1500,1500,1500,1500, 10, 10, 15, 1500, 1500]
const SUFFIX := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
const THRESHOLD := 250_000_000.0
const OFFLINE_LIMIT := 8 * 3600
var cycles := 0
var credits := 30.0
var earned := 0.0
var quantum := 0
var levels := [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]

static func fmt(value: float) -> String:
	var unit := 0
	while value >= 999.95:
		value /= 1000.0
		unit += 1
	var suffix := str(SUFFIX[unit]) if unit < SUFFIX.size() else "e%d" % (3 * unit)
	var number := "%.1f" % value
	return number.trim_suffix(".0") + suffix

func sector() -> int:
	for i in range(UNITS.size()-1, -1, -1):
		if levels[UNITS[i]] > 0:
			return i + 1
	return 0

func unlocked(i: int) -> bool:
	if i >= 18:
		return levels[5 if i == 18 else 18] > 0
	return i in UPGRADES or i == 0 or levels[UNITS[UNITS.find(i)-1]] > 0

func multiplier() -> float:
	return 1.0 + 0.3 * log(1.0 + quantum) / log(2.0)

func critical() -> int:
	return 5 + int(levels[15])

func target() -> float:
	return THRESHOLD * pow(20, mini(8, cycles)) * (1 + maxi(0, cycles-8))

func required_sector() -> int:
	return mini(12, 7 + cycles)

func chance() -> int:
	return 5 + 3 * int(levels[7])

func speed() -> float:
	return 1.0 + 0.25 * levels[8]

static func milestone(level: int) -> float:
	# 25, 50, 100, 200, 300, ...
	return pow(2, int(level >= 25) + int(level >= 50) + floori(level / 100.0))

func production(i: int, level: int) -> float:
	return RATE[i] * level * milestone(level) * speed() * multiplier() * (1 + levels[17] * .15 if i >= 9 else 1)

# Supply and demand, in kW, L/s, crop and protein portions/day, beds.
func resources() -> Array:
	var people: int = levels[19]
	return [[levels[0]*12, people*3], [oxygen(), people*4],
		[mini(levels[2],levels[3])*8, people*2],
		[levels[4]*4, people], [levels[18]*4, people]]

func habitability() -> float:
	var ratio := 1.0
	for row in resources():
		# Before arrival show readiness for the first astronaut.
		ratio = minf(ratio, float(row[0])/maxi(1,row[1]))
	return ratio

func crew_bonus() -> float:
	return 1.0 + levels[19]*habitability()*.1

func income() -> float:
	var total := 0.0
	for i in UNITS:
		total += production(i, levels[i])
	return total * crew_bonus()

func oxygen() -> int:
	# Solar capacity limits electrolysis. CO2 supply limits crop output.
	return mini(levels[0],levels[1])*2 + mini(levels[2],levels[3])*4 + levels[5]*10

func development() -> int:
	return oxygen() + mini(levels[3],levels[4])*5

func power() -> float:
	var base: float = 5.0 * pow(1.65, levels[6]) * multiplier() + income() * (.02 + .003 * levels[16])
	return base * (1.0 + development()*.01)

func gain(amount: float) -> void:
	credits += amount
	earned += amount

func mine(critical: bool) -> float:
	var amount := power() * (self.critical() if critical else 1)
	gain(amount)
	return amount

func cost(i: int, count: int) -> float:
	var ratio: float = 1.15 if i in UNITS or i in COLONY else GROWTH[UPGRADES.find(i)]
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
	if sector() < required_sector() or earned < target():
		return 0
	return 1 + mini(2, floori(log(earned / target()) / log(10.0)))

func prestige() -> bool:
	var points := reward()
	if points <= 0:
		return false
	quantum += points
	cycles += 1
	levels.fill(0)
	credits = 30.0
	earned = 0.0
	return true

func offline(seconds: float) -> float:
	var amount := clampf(seconds, 0, OFFLINE_LIMIT) * income()
	gain(amount)
	return amount

func snapshot(now: float) -> Dictionary:
	return {"v": 3, "cycles": cycles, "credits": credits, "earned": earned, "quantum": quantum,
		"levels": levels.duplicate(), "time": now}

static func valid_number(n: Variant, limit: float) -> bool:
	return (n is float or n is int) and is_finite(n) and n >= 0 and n <= limit

func restore(data: Dictionary) -> bool:
	if (data.get("v") != 1 and data.get("v") != 2 and data.get("v") != 3) or not data.get("levels") is Array or data.levels.size() != [0,9,18,20][int(data.v)]:
		return false
	if not valid_number(data.get("credits"), 1e130) or not valid_number(data.get("earned"), 1e130):
		return false
	if not valid_number(data.get("time"), 1e12) or not valid_number(data.get("quantum"), 1e9):
		return false
	for i in data.levels.size():
		if not valid_number(data.levels[i], LIMIT[i]):
			return false
	if not valid_number(data.get("cycles", 0), 1e8):
		return false
	cycles = int(data.get("cycles", 0))
	levels.fill(0)
	credits = data.credits
	earned = data.earned
	quantum = int(data.quantum)
	for i in data.levels.size():
		levels[i] = int(data.levels[i])
	return true
