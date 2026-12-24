extends SceneTree

const E := preload("res://scripts/economy.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var g := E.new()
	check(g.power() == 5 and g.chance() == 5, "starting stats")
	check(g.mine(false) == 5 and g.mine(true) == 25, "critical hit")
	check(g.credits == 60 and g.earned == 30, "starting credits excluded from prestige")
	check(not g.prestige(), "premature prestige")
	g.gain(2e6)
	check(not g.buy(5, 1), "locked unit")
	for i in 6:
		check(g.buy(i, 1) and g.sector() == i + 1, "sector %s" % i)
	check(g.income() == 91526, "aggregate production")
	check(g.buy(8, 1) and is_equal_approx(g.income(), 91526 * 1.4), "automation")
	check(g.buy(6, 1) and is_equal_approx(g.power(), 8.25 + g.income() * .05), "active scaling")
	check(g.offline(-20) == 0, "backwards clock")
	check(g.offline(36_000) == g.income() * 28_800, "offline cap")
	check(E.milestone(24) == 1 and E.milestone(25) == 2, "level 25")
	check(E.milestone(50) == 4 and E.milestone(100) == 8 and E.milestone(200) == 16, "later milestones")
	g = E.new()
	var ten := g.cost(0, 10)
	g.credits = ten - 1
	check(not g.buy(0, 10) and g.quantity(0, 0) == 9, "no partial x10")
	g.credits = ten
	check(g.buy(0, 10) and g.credits == 0 and g.levels[0] == 10, "exact x10")
	check(g.cost(0, 1) == ceil(25 * pow(1.15, 10)), "cost growth")
	for amount in [1e3, 1e9, 1e24]:
		g.credits = amount
		var count := g.quantity(0, 0)
		check(g.cost(0, count) <= amount and g.cost(0, count+1) > amount, "MAX boundary")
		check(g.buy(0, 0) and g.credits >= 0, "MAX price")
	g.credits = 1e12
	check(g.buy(7, 0) and g.chance() == 50 and not g.buy(7, 1), "critical cap")
	g.earned = 40e6
	check(g.reward() == 2 and g.prestige(), "prestige award")
	check(g.multiplier() == 2 and g.credits == 30 and g.earned == 0 and g.income() == 0, "reset")
	check(g.power() == 10 and g.buy(0, 1) and g.income() == 4, "permanent bonus")
	var other := E.new()
	var record: Dictionary = JSON.parse_string(JSON.stringify(g.snapshot(12345)))
	check(other.restore(record) and other.income() == 4 and other.credits == 5, "round trip")
	check(other.offline(25) == 100 and other.earned == 100, "offline income")
	record.levels[0] = -1
	check(not other.restore(record) and other.income() == 4, "reject invalid level")
	check(not other.restore({}), "invalid record")
	check(E.fmt(1200) == "1.2K" and E.fmt(1e21) == "1Sx", "currency format")
	print("%d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))
