extends RefCounted
## Helpers for the tests of the rules: hub/specs/time-and-moon.md, section 10.
## Not a test itself. Use: const Helper := preload("res://tests/sim_helper.gd")

const SEEDS_TO_TRY := 100000


## A generator whose next draws of randi_range(1, 100) fall in the [low, high]
## ranges of wanted, in turn. Returns null if no seed fits; the test then fails.
## Its seed can be read from rng.seed, for made_draws().
static func rng_for(wanted: Array) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	for i in SEEDS_TO_TRY:
		rng.seed = hash(i)
		if _fits(rng, wanted):
			rng.seed = hash(i)  # the draws start over
			return rng
	printerr("rng_for: no seed fits %s" % [wanted])
	return null


## Whether exactly count draws were made from rng since it was given seed_used.
static func made_draws(rng: RandomNumberGenerator, seed_used: int, count: int) -> bool:
	var second := RandomNumberGenerator.new()
	second.seed = seed_used
	for i in count:
		second.randi_range(1, 100)
	return rng.state == second.state


static func _fits(rng: RandomNumberGenerator, wanted: Array) -> bool:
	for limits: Array in wanted:
		var roll := rng.randi_range(1, 100)
		if roll < limits[0] or roll > limits[1]:
			return false
	return true
