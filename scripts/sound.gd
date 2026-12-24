extends AudioStreamPlayer

var clips := {}
var enabled := true

func _ready() -> void:
	max_polyphony = 6
	volume_db = -14
	clips.mine = tone(460, 110, .10)
	clips.crit = tone(920, 1370, .18)
	clips.buy = tone(550, 880, .14)
	clips.jump = tone(220, 1760, .45)

func tone(start: float, end: float, length: float) -> AudioStreamWAV:
	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = 22050
	var samples := int(length * audio.mix_rate)
	var bytes := PackedByteArray()
	bytes.resize(samples * 2)
	var phase := 0.0
	for i in samples:
		var k := float(i) / samples
		phase += TAU * lerpf(start, end, k) / audio.mix_rate
		var value := (sin(phase) + .28 * sin(phase * 2)) * minf(1, k * 50) * pow(1-k, 2)
		bytes.encode_s16(i * 2, int(value * 22000))
	audio.data = bytes
	return audio

func cue(key: String) -> void:
	if enabled:
		if stream != clips[key]:
			stream = clips[key]
		play()
