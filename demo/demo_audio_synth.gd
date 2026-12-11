# What: A tiny sound synthesizer that creates 3 crisp sound effects (hit, explosion, ui_pop) in
# memory as Godot AudioStreamWAV resources.

# Why: Our GFAudio feedback gets real, punchy audio with random pitch variation—with zero .wav
# files needed!

extends RefCounted
## Generates lightweight procedural AudioStreamWAV effects for the demo scene
## so the repository stays 100% self-contained with zero binary audio assets.

const MIX_RATE: int = 22050


## Creates a snappy low-mid impact thud + short crunch burst (0.14s).
static func make_hit_sfx() -> AudioStreamWAV:
	var duration: float = 0.14
	var samples: int = int(float(MIX_RATE) * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	var phase: float = 0.0

	for i: int in range(samples):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-t * 24.0)
		var freq: float = lerpf(190.0, 55.0, minf(t / duration, 1.0))
		phase += TAU * freq / float(MIX_RATE)
		var tone: float = sin(phase) * 0.72
		var crack: float = randf_range(-1.0, 1.0) * exp(-t * 55.0) * 0.45
		var val: float = clampf((tone + crack) * env, -1.0, 1.0)
		data.encode_s16(i * 2, int(val * 28000.0))

	return _wrap_wav(data)


## Creates a deep explosion boom with rumbling decay (0.38s).
static func make_explosion_sfx() -> AudioStreamWAV:
	var duration: float = 0.38
	var samples: int = int(float(MIX_RATE) * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	var phase: float = 0.0
	var smooth_noise: float = 0.0

	for i: int in range(samples):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-t * 6.5)
		var freq: float = lerpf(110.0, 32.0, minf(t / duration, 1.0))
		phase += TAU * freq / float(MIX_RATE)
		smooth_noise = lerpf(smooth_noise, randf_range(-1.0, 1.0), 0.18)
		var val: float = clampf((sin(phase) * 0.55 + smooth_noise * 0.85) * env, -1.0, 1.0)
		data.encode_s16(i * 2, int(val * 30000.0))

	return _wrap_wav(data)


## Creates a tactile Nintendo-style UI button pop chirp (0.09s).
static func make_ui_pop_sfx() -> AudioStreamWAV:
	var duration: float = 0.09
	var samples: int = int(float(MIX_RATE) * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	var phase: float = 0.0

	for i: int in range(samples):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-t * 34.0)
		var freq: float = lerpf(420.0, 880.0, minf(t / duration, 1.0))
		phase += TAU * freq / float(MIX_RATE)
		var val: float = clampf(sin(phase) * env * 0.65, -1.0, 1.0)
		data.encode_s16(i * 2, int(val * 24000.0))

	return _wrap_wav(data)


static func _wrap_wav(pcm_data: PackedByteArray) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = pcm_data
	return wav
