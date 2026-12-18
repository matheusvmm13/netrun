@tool
class_name HandTiers
extends Resource
## Percentage of the remaining Main Server score. Clearing is always Critical.

@export_range(0, 100) var solid_at_percent: int
@export_range(0, 100) var strong_above_percent: int


func style_for(gain: int, remaining: int) -> StringName:
	if remaining <= 0 or gain <= 0:
		return &"HandWeak"
	if gain >= remaining:
		return &"HandCritical"
	if gain * 100 >= remaining * strong_above_percent:
		return &"HandStrong"
	if gain * 100 >= remaining * solid_at_percent:
		return &"HandSolid"
	return &"HandWeak"
