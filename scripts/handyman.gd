class_name Handyman
extends Person
## Lives in a Handyman Hut. Every now and then goes to the most damaged building and fixes it.
## When you tap a building and ask for repairs, he goes there first.

var hut: Building
var _rest := 3.0


func tick(delta: float) -> void:
	_speed = float(hut.stats.walk) * 1.25
	_rest -= delta
	if site != null and (site.ruined or site.health >= 1.0):
		_stop()
	# A request from the player goes before anything else.
	if site == null or not site.wanted:
		var next := _planet.next_repair(self, _rest <= 0.0)
		if next != null and (site == null or next.wanted):
			site = next
	super.tick(delta)
	if at_work:
		site.heal(float(hut.stats.fix) * delta)
		if site.health >= 1.0:
			_stop()


## Seconds until his job is done, the walk included.
func time_left() -> float:
	if site == null:
		return 0.0
	var way := maxf(0.0, dir.angle_to(Planet.beside(site.dir, dir, site.room() + 0.02)) - 0.02)
	var walk := way * Balance.PLANET_RADIUS / (Balance.WALK_SPEED * _speed * 2.0)
	return walk + (1.0 - site.health) * site.max_hp() / float(hut.stats.fix)


func _stop() -> void:
	site = null
	at_work = false
	_rest = hut.stats.rest
	_target = Planet.beside(hut.dir, dir, hut.room() + 0.02)
	_pause = 0.0


func _next_stroll() -> Vector3:
	# Potters around his own hut.
	return Planet.beside(hut.dir, Planet.random_dir(), hut.room() + 0.02)
