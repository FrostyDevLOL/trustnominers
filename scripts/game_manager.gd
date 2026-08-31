extends Node

# Game state
var score: int = 0
var lives: int = 3
var current_round: int = 1
var time_left: float = 30.0
var game_over: bool = false
var passenger_ready: bool = false

# Current passenger
var current_passenger: Passenger = null

# Spooky effects
var flicker_intensity: float = 0.0
var breathing_time: float = 0.0

# References
@onready var passenger_generator = PassengerGenerator.new()
@onready var passenger_container: Node2D = $PassengerContainer
@onready var score_label: Label = $HUD/ScoreLabel
@onready var lives_label: Label = $HUD/LivesLabel
@onready var timer_label: Label = $HUD/TimerLabel
@onready var feedback_label: Label = $FeedbackLabel
@onready var button_box: TextureRect = $ButtonPanel/ButtonBox
@onready var admit_button: Button = $ButtonPanel/ButtonBox/AdmitButton
@onready var reject_button: Button = $ButtonPanel/ButtonBox/RejectButton
@onready var game_over_panel: Panel = $GameOverPanel
@onready var final_score_label: Label = $GameOverPanel/FinalScoreLabel
@onready var flicker_timer: Timer = $FlickerTimer
@onready var vignette: ColorRect = $Vignette
@onready var spotlight: ColorRect = $SpotlightEffect

# Button textures
var button_normal: Texture2D
var button_green: Texture2D
var button_red: Texture2D

func _ready():
	# Load button textures
	button_normal = load("res://nobuttonpressed.svg")
	button_green = load("res://greenbuttonpressed.svg")
	button_red = load("res://redbuttonpressed.svg")

	# Connect buttons
	admit_button.pressed.connect(_on_admit_pressed)
	reject_button.pressed.connect(_on_reject_pressed)
	admit_button.button_down.connect(_on_admit_down)
	admit_button.button_up.connect(_on_admit_up)
	reject_button.button_down.connect(_on_reject_down)
	reject_button.button_up.connect(_on_reject_up)
	flicker_timer.timeout.connect(_on_flicker_timer_timeout)

	# Hide game over panel
	game_over_panel.visible = false
	feedback_label.visible = false

	# Start first round
	spawn_passenger()

func _on_admit_down():
	button_box.texture = button_green

func _on_admit_up():
	button_box.texture = button_normal

func _on_reject_down():
	button_box.texture = button_red

func _on_reject_up():
	button_box.texture = button_normal

func _process(delta):
	if game_over:
		# Creepy game over breathing effect
		breathing_time += delta * 2.0
		var pulse = sin(breathing_time) * 0.5 + 0.5
		game_over_panel.modulate.a = 0.95 + pulse * 0.05
		return

	# Wait for passenger to be ready before starting timer
	if not passenger_ready:
		return

	# Update timer
	time_left -= delta
	if time_left <= 0:
		time_left = 0
		# Time's up - auto reject
		_on_reject_pressed()

	# Breathing/pulsing vignette effect
	breathing_time += delta
	var breath = sin(breathing_time * 0.8) * 0.1 + 0.7
	vignette.color.a = breath

	# Spotlight flicker
	spotlight.color.a = 0.08 + flicker_intensity * 0.04

	update_hud()

func update_hud():
	score_label.text = "Rejected: %d" % score

	# Show hearts for lives
	var hearts = ""
	for i in range(lives):
		hearts += "♥"
	for i in range(3 - lives):
		hearts += "♡"
	lives_label.text = hearts

	timer_label.text = "Time: %d" % int(time_left)

	# Pulse timer when low
	if time_left < 10:
		var pulse = sin(Time.get_ticks_msec() * 0.01) * 0.3 + 0.7
		timer_label.modulate = Color(1, 0.2, 0.1) * pulse
		# Make everything more tense
		vignette.color.a = 0.8
	elif time_left < 20:
		timer_label.modulate = Color(0.9, 0.3, 0.2)
	else:
		timer_label.modulate = Color(0.85, 0.2, 0.1)

func spawn_passenger():
	# Disable passenger ready flag
	passenger_ready = false
	admit_button.disabled = true
	reject_button.disabled = true

	# Remove old passenger
	if current_passenger:
		current_passenger.queue_free()

	# Generate new passenger
	current_passenger = passenger_generator.generate_passenger()
	passenger_container.add_child(current_passenger)

	# Wait a moment for setup to complete
	await get_tree().create_timer(0.1).timeout

	# Reset timer
	time_left = 30.0
	current_round += 1
	passenger_ready = true

	# Enable buttons
	admit_button.disabled = false
	reject_button.disabled = false

func _on_admit_pressed():
	make_decision(true)

func _on_reject_pressed():
	make_decision(false)

func make_decision(admit: bool):
	# Disable buttons during feedback
	admit_button.disabled = true
	reject_button.disabled = true

	if admit:
		# Admitted the passenger
		if current_passenger.is_impostor:
			# Bad! Admitted an impostor
			lives -= 1
			show_feedback("WRONG! That was an impostor!", false)
		else:
			# Good! Admitted a real human
			score += 1
			show_feedback("CORRECT! Safe to admit.", true)
	else:
		# Rejected the passenger
		if current_passenger.is_impostor:
			# Good! Rejected an impostor
			score += 1
			show_feedback("CORRECT! Impostor rejected!", true)
		else:
			# Bad! Rejected a real human
			lives -= 1
			show_feedback("WRONG! That was a real human.", false)

	# Check game over
	if lives <= 0:
		end_game()
	else:
		# Wait a bit then spawn next passenger
		await get_tree().create_timer(2.0).timeout
		feedback_label.visible = false
		spawn_passenger()

func show_feedback(text: String, correct: bool):
	feedback_label.text = text
	feedback_label.visible = true

	if correct:
		feedback_label.modulate = Color(0.2, 0.7, 0.2)  # Dark green
		# Brief relief - reduce vignette
		vignette.color.a = 0.5
	else:
		feedback_label.modulate = Color(1, 0.1, 0.1)  # Blood red
		# Flash red on wrong answer
		vignette.modulate = Color(1, 0.2, 0.2)
		await get_tree().create_timer(0.15).timeout
		vignette.modulate = Color.WHITE
		# Intense vignette
		vignette.color.a = 0.85

func end_game():
	game_over = true
	game_over_panel.visible = true

	# Creepy game over messages
	var messages = [
		"THEY GOT IN...\n\nThey found us.\nScore: %d",
		"THE MINE IS LOST\n\nImpostors among us.\nScore: %d",
		"YOU FAILED\n\nWe trusted you...\nScore: %d",
		"IT'S TOO LATE\n\nThe screaming has stopped.\nScore: %d"
	]

	var msg = messages[randi() % messages.size()] % score
	final_score_label.text = msg

	# Darken everything
	vignette.color = Color(0, 0, 0, 0.95)

	# Hide current passenger
	if current_passenger:
		current_passenger.visible = false

# Light flicker effect
func _on_flicker_timer_timeout():
	# Random flicker intensity
	flicker_intensity = randf_range(-1.0, 1.0)

	# Occasional strong flicker
	if randf() < 0.1:
		spotlight.visible = false
		await get_tree().create_timer(0.05).timeout
		spotlight.visible = true

	# Vary flicker speed
	flicker_timer.wait_time = randf_range(0.08, 0.25)
