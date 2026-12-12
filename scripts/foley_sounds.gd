extends RefCounted
## Original, one-shot Foley gags. The same object makes the same sound on
## every take. No special "right" jingle gives the game away.
const RATE := 22050
const LENGTH := {
	"spring": 0.78, "duck": 0.43, "zipper": 0.48, "cork": 0.51,
	"bell": 0.84, "plunger": 0.52, "maracas": 0.55, "fan": 0.76,
	"heart": 0.35, "star": 0.39, "pass": 0.47
}
static var _cache := {}

static func effect(icon: String) -> AudioStreamWAV:
	if not LENGTH.has(icon): return null
	if _cache.has(icon): return _cache[icon]
	var count := roundi(RATE * float(LENGTH[icon]))
	var samples := PackedByteArray()
	samples.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 69
	var filtered := 0.0
	for i in count:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		filtered = lerpf(filtered, noise, 0.14)
		var output := _wave(icon, t, noise, filtered)
		# A short ramp suppresses clicks at the splice points.
		var fade := minf(1.0, minf(t * 900.0, (count - 1 - i) * 0.002))
		samples.encode_s16(i * 2, roundi(clampf(output, -1.0, 1.0) * fade * 19660.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = samples
	_cache[icon] = stream
	return stream

static func _wave(icon: String, t: float, noise: float, filtered: float) -> float:
	match icon:
		"spring":
			# Tension drops as the spring rebounds.
			var phase := TAU * (215 * t + 3.5 * sin(39 * t) * exp(-3 * t))
			return (sin(phase) + 0.32 * sin(phase * 2.06)) * 0.7 * exp(-3.6 * t)
		"duck":
			var dt := t if t < 0.22 else t - 0.22
			if dt >= 0.17: return 0
			var peak := 1020.0 if t < 0.22 else 850.0
			var phase := TAU * (peak * dt - 6.0 * sin(37.0 * dt))
			return (sin(phase) + 0.38 * sin(2 * phase) + 0.18 * noise) * sin(PI * dt / 0.17) * 0.47
		"zipper":
			# Each tooth catches, then releases faster as the pull accelerates.
			var teeth := pow(absf(sin(PI * (75 * t + 236 * t * t))), 8)
			return teeth * (0.67 * noise + 0.47 * sin(TAU * 1590 * t)) * sin(PI * t / 0.48)
		"cork":
			var pop := sin(TAU * (165 * t + 5 * (1.0 - exp(-92 * t)))) * exp(-27 * t)
			return pop + (noise - filtered) * 0.27 * exp(-5 * t)
		"bell":
			return _chime(t, 1155, 4.3) + 0.15 * noise * exp(-105 * t)
		"plunger":
			if t < 0.33:
				var draw := TAU * (115 * t + 340 * t * t)
				return (0.49 * sin(draw) + 0.8 * filtered) * sin(PI * t / 0.33)
			var dt := t - 0.33
			return sin(TAU * (106 * dt + 2.8 * (1.0 - exp(-135 * dt)))) * exp(-22 * dt)
		"maracas":
			var dt := fmod(t, 0.19)
			if dt > 0.125: return 0
			return 0.51 * (noise - filtered) * sin(PI * dt / 0.125)
		"fan":
			var motor := TAU * (60 * t + 88 * t * t)
			var air := filtered * (1.0 + 0.45 * sin(motor * 0.5))
			return (0.37 * sin(motor) + air) * sin(PI * t / 0.76)
		"heart", "star", "pass":
			var pitch := 1490.0 if icon == "heart" else 1780.0 if icon == "star" else 795.0
			return _chime(t, pitch, 21) + _chime(t - 0.048, pitch * 1.35, 19) * 0.55 \
				+ _chime(t - 0.125, pitch * 0.84, 16) * 0.7
	return 0.0

static func _chime(t: float, hz: float, decay: float) -> float:
	if t < 0: return 0.0
	var phase := TAU * hz * t
	return (0.58 * sin(phase) + 0.24 * sin(2.68 * phase) + 0.12 * sin(3.87 * phase)) * exp(-decay * t)
