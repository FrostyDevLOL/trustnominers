extends Node2D

class_name Passenger

# Passenger data
var is_impostor: bool = false
var flaw_type: String = ""

# Child nodes
@onready var shadow: Sprite2D = $Shadow
@onready var sprite: Sprite2D = $Sprite2D
@onready var blink_timer: Timer = $BlinkTimer
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var twitch_timer: Timer = $TwitchTimer

var blink_enabled: bool = true
var sway_time: float = 0.0
var twitch_offset: Vector2 = Vector2.ZERO

# Available miner variations
const SAFE_MINER = "res://normal.svg"
const IMPOSTOR_VARIATIONS = [
	"res://beard.svg",
	"res://beardcolor.svg",
	"res://eyes.svg",
	"res://goofyeyes.svg",
	"res://morehair.svg",
	"res://nose.svg",
	"res://smile.svg"
]

func _ready():
	# Start blinking animation for normal passengers
	if blink_enabled and not is_impostor:
		blink_timer.start()

	# Random subtle movements
	twitch_timer.timeout.connect(_on_twitch_timer_timeout)
	twitch_timer.start()

	# Scale up for better visibility
	scale = Vector2(2.5, 2.5)

func _process(delta):
	# Breathing effect
	var breath = sin(sway_time * 2.0) * 0.02 + 1.0
	sprite.scale.y = breath

	# Impostor has more unsettling movement
	if is_impostor:
		var jitter = sin(sway_time * 8.0) * 0.5
		sprite.position.x = jitter + twitch_offset.x
		sprite.position.y = twitch_offset.y

	sway_time += delta

func setup(impostor: bool, flaw: String):
	is_impostor = impostor
	flaw_type = flaw

	# Load miner variation based on impostor status
	var miner_texture
	if is_impostor:
		# Impostors use the variations
		miner_texture = load(IMPOSTOR_VARIATIONS.pick_random())
	else:
		# Safe miners always use normal.svg
		miner_texture = load(SAFE_MINER)

	# Ensure nodes are ready
	if not is_node_ready():
		await ready

	sprite.texture = miner_texture
	shadow.texture = miner_texture

	# Apply the flaw visual
	apply_flaw()

func apply_flaw():
	# No flaws needed - the different SVG is the flaw itself
	pass

func _on_blink_timer_timeout():
	if blink_enabled and animation_player:
		animation_player.play("blink")
	# Random interval between blinks
	blink_timer.wait_time = randf_range(2.0, 5.0)
	blink_timer.start()

func _on_twitch_timer_timeout():
	# Subtle random movements
	if is_impostor:
		# Impostors twitch more
		twitch_offset = Vector2(randf_range(-2, 2), randf_range(-2, 2))
		twitch_timer.wait_time = randf_range(0.1, 0.3)
	else:
		# Normal humans barely move
		twitch_offset = Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5))
		twitch_timer.wait_time = randf_range(0.5, 1.5)
