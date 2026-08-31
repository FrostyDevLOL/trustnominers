extends Node

## Procedural spooky ambient drone using AudioStreamGenerator.
## Produces a low, eerie drone with occasional high-pitched whispers.

var playback: AudioStreamGeneratorPlayback
var stream: AudioStreamGenerator
var timer: float = 0.0
var phase: float = 0.0
var whisper_timer: float = 0.0
var whisper_active: bool = false
var whisper_freq: float = 800.0
var whisper_amp: float = 0.0

func _ready() -> void:
	stream = AudioStreamGenerator.new()
	stream.mix_rate = 22050
	stream.buffer_length = 0.5
	
	var player = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "Master"
	player.volume_db = -12.0
	add_child(player)
	player.play()
	playback = player.get_stream_playback()

func _process(delta: float) -> void:
	if playback == null:
		return
	
	var frames_available = playback.get_frames_available()
	for i in range(frames_available):
		timer += delta / max(frames_available, 1)
		
		# Base low drone
		var drone = sin(phase * 0.7) * 0.15 + sin(phase * 1.1) * 0.1
		drone += sin(phase * 0.3) * 0.08
		
		# Subtle wobble
		drone *= 1.0 + sin(phase * 0.2) * 0.3
		
		# Occasional whisper/high tone
		whisper_timer -= delta
		if whisper_timer <= 0 and not whisper_active:
			if randf() < 0.02:
				whisper_active = true
				whisper_freq = randf_range(600.0, 1200.0)
				whisper_amp = randf_range(0.02, 0.06)
				whisper_timer = randf_range(0.3, 1.0)
		
		if whisper_active:
			drone += sin(phase * whisper_freq * 0.01) * whisper_amp
			whisper_amp *= 0.995
			if whisper_timer <= 0:
				whisper_active = false
				whisper_timer = randf_range(2.0, 6.0)
		
		# Noise layer
		var noise = randf_range(-0.01, 0.01)
		
		# Mix
		var sample = clampf(drone + noise, -1.0, 1.0)
		playback.push_frame(Vector2(sample, sample))
		
		phase += delta * 2.0
