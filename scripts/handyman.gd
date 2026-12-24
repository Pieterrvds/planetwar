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


func _stop() -> void:
	site = null
	at_work = false
	_rest = hut.stats.rest
	_target = Planet.beside(hut.dir, dir)
	_pause = 0.0


func _next_stroll() -> Vector3:
	# Potters around his own hut.
	return Planet.beside(hut.dir, Planet.random_dir())
