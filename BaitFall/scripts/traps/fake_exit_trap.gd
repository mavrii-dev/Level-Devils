class_name FakeExitTrap
extends FakeDoor
## A decoy exit that is even less polite than the ordinary fake door: after it
## sinks and taunts, a row of hidden fangs bursts out of the floor where it stood.
## The fangs keep their own telegraph, so a quick jump clears them.

@onready var fangs: PopSpikes = get_node_or_null("Fangs") as PopSpikes


func _ready() -> void:
	if fangs != null:
		fangs.auto_trigger = false
		fangs.reset_trap()
	super._ready()
	if fangs != null:
		fangs.auto_trigger = false
		fangs.trigger.set_deferred("monitoring", false)


func _on_sunk() -> void:
	super._on_sunk()
	if _state == State.DONE and fangs != null:
		fangs.trigger_now()


func reset_trap() -> void:
	super.reset_trap()
	if fangs != null:
		fangs.auto_trigger = false
		fangs.reset_trap()
