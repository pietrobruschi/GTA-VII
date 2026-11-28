extends RefCounted
## Original synthesized, non-vocal meow. No recordings or cloned voices.

static func make_meow() -> AudioStreamWAV:
	const RATE: int = 22050
	const DURATION: float = 0.43
	var count: int = int(RATE * DURATION)
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for index: int in range(count):
		var t: float = float(index) / RATE
		var normalized: float = t / DURATION
		var pitch: float = 470.0 + 260.0 * sin(normalized * PI) - 150.0 * normalized
		phase += TAU * pitch / RATE
		var envelope: float = sin(PI * normalized) * minf(1.0, normalized * 18.0)
		var value: float = (sin(phase) * .58 + sin(phase*2.03) * .18 + sin(phase*3.97) * .08) * envelope
		var sample_value: int = int(clampf(value, -1.0, 1.0) * 24000.0)
		data.encode_s16(index * 2, sample_value)
	var sound: AudioStreamWAV = AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.stereo = false
	sound.data = data
	return sound
