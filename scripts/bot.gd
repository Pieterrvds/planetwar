class_name Bot
extends RefCounted
## The computer opponent. Plays by the same rules as you.

## The bot keeps its buildings roughly in this proportion.
const MIX := {Balance.Kind.HOUSE: 1.0, Balance.Kind.SOLAR: 1.0, Balance.Kind.CANNON: 1.15}

var planet: Planet
var _build_wait := 4.0
var _fire_wait := 0.0


func _init(own_planet: Planet) -> void:
	planet = own_planet


## Returns true when the bot wants to fire.
func tick(delta: float) -> bool:
	_build_wait -= delta
	if _build_wait <= 0.0:
		var free := planet.free_slots()
		var kind := _next_kind()
		if not free.is_empty() and planet.can_afford(kind):
			planet.start_building(kind, free.pick_random())
			_build_wait = randf_range(Balance.BOT_BUILD_PAUSE.x, Balance.BOT_BUILD_PAUSE.y)
	if planet.loaded_cannons().is_empty() or planet.energy < Balance.SHOT_ENERGY:
		_fire_wait = randf_range(Balance.BOT_FIRE_PAUSE.x, Balance.BOT_FIRE_PAUSE.y)
		return false
	_fire_wait -= delta
	return _fire_wait <= 0.0


func _next_kind() -> Balance.Kind:
	var best := Balance.Kind.SOLAR
	var lowest := INF
	for kind: Balance.Kind in [Balance.Kind.SOLAR, Balance.Kind.CANNON, Balance.Kind.HOUSE]:
		var share: float = planet.count(kind, false) / MIX[kind]
		if share < lowest:
			lowest = share
			best = kind
	return best
