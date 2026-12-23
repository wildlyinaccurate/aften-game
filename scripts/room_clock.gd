class_name RoomClock
extends RefCounted

signal recharged

const DURATION := 4.0
const RECHARGE := 6.0
const RATE := 0.3

var elapsed := 0.0
var remaining := 0.0
var cooldown := 0.0


func activate() -> bool:
	if remaining > 0.0 or cooldown > 0.0:
		return false

	remaining = DURATION

	return true


func advance(delta: float) -> float:
	var slowed := minf(remaining, delta)
	var normal := delta - slowed

	if remaining > 0.0:
		remaining = maxf(remaining - delta, 0.0)

		if is_zero_approx(remaining):
			remaining = 0.0
			cooldown = RECHARGE

	if cooldown > 0.0:
		cooldown -= normal

		if cooldown < 0.0 or is_zero_approx(cooldown):
			cooldown = 0.0
			recharged.emit()

	var motion := normal + slowed * RATE
	elapsed += motion

	return motion
