extends Node

class_name PassengerGenerator

# No more flaws - just the different miner variations
# Impostors will be any variation that's NOT normal.svg

# Passenger scene reference
const PASSENGER_SCENE = preload("res://scenes/passenger.tscn")

# Chance of impostor (0.65 = 65% - very dangerous mine!)
const IMPOSTOR_CHANCE = 0.65

func generate_passenger() -> Passenger:
	var passenger = PASSENGER_SCENE.instantiate()

	# Determine if impostor
	var is_impostor = randf() < IMPOSTOR_CHANCE

	# No flaw type needed - the sprite itself is the indicator
	passenger.setup(is_impostor, "")
	return passenger
