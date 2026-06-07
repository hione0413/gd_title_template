class_name ProceduralAudio
extends RefCounted

# Procedural audio helpers — generate AudioStreamWAV instances at runtime
# so the template can ship without binary audio assets. Use these for
# placeholder BGM, UI feedback sounds, and option-tab test tones; replace
# the calls with real loaded streams when the game has its own audio.

const SAMPLE_RATE := 22050


# Single sine tone with linear fade in/out (no looping = brief beep).
static func make_sine(freq: float, duration: float, loop: bool = false) -> AudioStreamWAV:
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var phase := 0.0
	var phase_inc := freq / float(SAMPLE_RATE)
	var fade_samples := int(sample_count * 0.05)
	for i in sample_count:
		var envelope := 1.0
		if not loop:
			if i < fade_samples:
				envelope = float(i) / fade_samples
			elif i > sample_count - fade_samples:
				envelope = float(sample_count - i) / fade_samples
		var s := sin(phase * TAU) * envelope
		phase = fmod(phase + phase_inc, 1.0)
		_write_pcm16(data, i, s)
	return _build_stream(data, sample_count, loop)


# Several sines mixed (chord / pad). Average normalized to avoid clipping.
# Pass `loop = true` for ambient BGM-style endless playback.
static func make_chord(freqs: Array, duration: float, loop: bool = false) -> AudioStreamWAV:
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var voices := freqs.size()
	var phases: Array[float] = []
	var phase_incs: Array[float] = []
	for f in freqs:
		phases.append(0.0)
		phase_incs.append(float(f) / float(SAMPLE_RATE))
	var fade_samples := int(sample_count * 0.05)
	for i in sample_count:
		var envelope := 1.0
		if not loop:
			if i < fade_samples:
				envelope = float(i) / fade_samples
			elif i > sample_count - fade_samples:
				envelope = float(sample_count - i) / fade_samples
		var s := 0.0
		for v in voices:
			s += sin(phases[v] * TAU)
			phases[v] = fmod(phases[v] + phase_incs[v], 1.0)
		s = (s / float(voices)) * envelope * 0.8
		_write_pcm16(data, i, s)
	return _build_stream(data, sample_count, loop)


# Short percussive UI click — exponential decay, no fade-in.
static func make_click(freq: float = 1200.0, duration: float = 0.05) -> AudioStreamWAV:
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var phase := 0.0
	var phase_inc := freq / float(SAMPLE_RATE)
	for i in sample_count:
		var t := float(i) / sample_count
		var envelope := exp(-t * 8.0)
		var s := sin(phase * TAU) * envelope
		phase = fmod(phase + phase_inc, 1.0)
		_write_pcm16(data, i, s)
	return _build_stream(data, sample_count, false)


# Sine pluck — quick attack, slower decay. Better than a flat sine for
# SFX-style test tones because the ear hears the volume change more clearly.
static func make_pluck(freq: float, duration: float) -> AudioStreamWAV:
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var phase := 0.0
	var phase_inc := freq / float(SAMPLE_RATE)
	var attack_samples := int(sample_count * 0.02)
	for i in sample_count:
		var envelope: float
		if i < attack_samples:
			envelope = float(i) / attack_samples
		else:
			var t := float(i - attack_samples) / float(sample_count - attack_samples)
			envelope = exp(-t * 3.5)
		var s := sin(phase * TAU) * envelope
		phase = fmod(phase + phase_inc, 1.0)
		_write_pcm16(data, i, s)
	return _build_stream(data, sample_count, false)


# --- helpers -------------------------------------------------------------

static func _write_pcm16(data: PackedByteArray, sample_index: int, value: float) -> void:
	var pcm := clampi(int(value * 32767.0), -32768, 32767)
	data.encode_s16(sample_index * 2, pcm)


static func _build_stream(data: PackedByteArray, sample_count: int, loop: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = sample_count
	return stream
