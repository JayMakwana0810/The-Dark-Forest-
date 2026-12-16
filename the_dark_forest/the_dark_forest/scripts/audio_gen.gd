class_name AudioGen
extends RefCounted
## Generates every sound effect procedurally, so the game needs no external audio files.

const RATE := 22050
static var _cache: Dictionary = {}


static func get_sound(sound_name: String) -> AudioStreamWAV:
	if _cache.has(sound_name):
		return _cache[sound_name]
	var s: AudioStreamWAV
	match sound_name:
		"ambience": s = _ambience()
		"growl": s = _growl()
		"screech": s = _screech()
		"pickup": s = _pickup()
		"victory": s = _victory()
		"footstep": s = _footstep()
		"monster_step": s = _monster_step()
		"heartbeat": s = _heartbeat()
		"click": s = _click()
		"creak": s = _creak()
		"locked": s = _locked()
		"howl": s = _howl()
		"snap": s = _snap()
		"owl": s = _owl()
		_:
			push_error("AudioGen: unknown sound " + sound_name)
			s = _click()
	_cache[sound_name] = s
	return s


static func _finish(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v: float = clampf(samples[i], -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = samples.size()
	return s


static func _buffer(duration: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(RATE * duration))
	return a


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


static func _ambience() -> AudioStreamWAV:
	var dur := 8.0
	var out := _buffer(dur)
	var r := _rng(11)
	var lp := 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var drone: float = sin(TAU * 55.0 * t) * 0.25
		drone += sin(TAU * 82.0 * t + sin(TAU * 0.25 * t) * 2.0) * 0.12
		drone += sin(TAU * 110.0 * t) * 0.05 * (0.5 + 0.5 * sin(TAU * 0.125 * t))
		lp += (r.randf_range(-1.0, 1.0) - lp) * 0.03
		var gust: float = 0.5 + 0.5 * sin(TAU * 0.25 * t - 1.0)
		out[i] = drone * 0.6 + lp * 5.0 * gust * 0.4
	return _finish(out, true)


static func _growl() -> AudioStreamWAV:
	var dur := 1.8
	var out := _buffer(dur)
	var r := _rng(7)
	var phase := 0.0
	var lp := 0.0
	var lp2 := 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var f: float = 58.0 + 12.0 * sin(TAU * 4.5 * t) + 10.0 * sin(TAU * 0.9 * t)
		phase += f / RATE
		var saw: float = fmod(phase, 1.0) * 2.0 - 1.0
		lp += (saw * 0.8 + r.randf_range(-1.0, 1.0) * 0.5 - lp) * 0.12
		lp2 += (lp - lp2) * 0.25
		out[i] = lp2 * pow(sin(PI * t / dur), 0.6) * 2.4
	return _finish(out)


static func _screech() -> AudioStreamWAV:
	var dur := 1.3
	var out := _buffer(dur)
	var r := _rng(3)
	var phase := 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var f: float = lerpf(1100.0, 380.0, t / dur) + 70.0 * sin(TAU * 18.0 * t)
		phase += f / RATE
		var tone: float = sin(TAU * phase) * 0.45 + (fmod(phase, 1.0) * 2.0 - 1.0) * 0.3
		var env: float = minf(t / 0.02, 1.0) * exp(-t * 2.2)
		out[i] = (tone + r.randf_range(-1.0, 1.0) * 0.3) * env
	return _finish(out)


static func _pickup() -> AudioStreamWAV:
	var out := _buffer(0.8)
	for i in out.size():
		var t: float = float(i) / RATE
		var v: float = sin(TAU * 880.0 * t) * exp(-t * 6.0) * 0.4
		if t > 0.12:
			var d: float = t - 0.12
			v += sin(TAU * 1318.0 * d) * exp(-d * 5.0) * 0.4
		out[i] = v
	return _finish(out)


static func _victory() -> AudioStreamWAV:
	var out := _buffer(3.2)
	var notes: Array = [[392.0, 0.0], [494.0, 0.35], [587.0, 0.7], [784.0, 1.05]]
	for i in out.size():
		var t: float = float(i) / RATE
		var v := 0.0
		for n in notes:
			var d: float = t - float(n[1])
			if d >= 0.0:
				v += sin(TAU * float(n[0]) * d) * exp(-d * 1.4) * 0.22
		out[i] = v
	return _finish(out)


static func _footstep() -> AudioStreamWAV:
	var out := _buffer(0.2)
	var r := _rng(21)
	var lp := 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		lp += (r.randf_range(-1.0, 1.0) - lp) * 0.25
		out[i] = lp * exp(-t * 28.0) * 1.6 + sin(TAU * 80.0 * t) * exp(-t * 35.0) * 0.6
	return _finish(out)


static func _monster_step() -> AudioStreamWAV:
	var out := _buffer(0.4)
	var r := _rng(5)
	var lp := 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		lp += (r.randf_range(-1.0, 1.0) - lp) * 0.15
		out[i] = sin(TAU * 45.0 * t) * exp(-t * 11.0) * 1.0 + lp * exp(-t * 18.0) * 1.2
	return _finish(out)


static func _heartbeat() -> AudioStreamWAV:
	var out := _buffer(1.0)
	for i in out.size():
		var t: float = float(i) / RATE
		var v: float = sin(TAU * 52.0 * t) * exp(-t * 18.0)
		if t >= 0.3:
			var d: float = t - 0.3
			v += sin(TAU * 48.0 * d) * exp(-d * 18.0) * 0.7
		out[i] = v * 0.9
	return _finish(out, true)


static func _click() -> AudioStreamWAV:
	var out := _buffer(0.06)
	var r := _rng(9)
	for i in out.size():
		var t: float = float(i) / RATE
		out[i] = r.randf_range(-1.0, 1.0) * exp(-t * 90.0) * 0.6 + sin(TAU * 1800.0 * t) * exp(-t * 120.0) * 0.4
	return _finish(out)


static func _creak() -> AudioStreamWAV:
	var dur := 2.0
	var out := _buffer(dur)
	var phase := 0.0
	var lp := 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var f: float = 140.0 + 60.0 * sin(TAU * 0.7 * t) + 30.0 * sin(TAU * 5.3 * t)
		phase += f / RATE
		lp += ((fmod(phase, 1.0) * 2.0 - 1.0) - lp) * 0.2
		out[i] = lp * sin(PI * t / dur) * 0.9
	return _finish(out)


static func _locked() -> AudioStreamWAV:
	var out := _buffer(0.55)
	var r := _rng(13)
	for i in out.size():
		var t: float = float(i) / RATE
		var v := 0.0
		for s in [0.0, 0.12, 0.26]:
			var d: float = t - float(s)
			if d >= 0.0:
				v += sin(TAU * 1500.0 * d) * exp(-d * 40.0) * 0.4 + r.randf_range(-1.0, 1.0) * exp(-d * 80.0) * 0.3
		out[i] = v
	return _finish(out)


static func _howl() -> AudioStreamWAV:
	var dur := 3.2
	var out := _buffer(dur)
	var phase := 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var f: float = 420.0 - 140.0 * (t / dur) + 12.0 * sin(TAU * 5.0 * t)
		phase += f / RATE
		var v: float = sin(TAU * phase) + 0.4 * sin(TAU * phase * 2.0)
		out[i] = v * pow(sin(PI * t / dur), 1.5) * 0.4
	return _finish(out)


static func _snap() -> AudioStreamWAV:
	var out := _buffer(0.2)
	var r := _rng(17)
	var lp := 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var n: float = r.randf_range(-1.0, 1.0)
		lp += (n - lp) * 0.4
		var v: float = (n - lp) * exp(-t * 35.0)
		if t > 0.06:
			v += (n - lp) * exp(-(t - 0.06) * 50.0) * 0.6
		out[i] = v
	return _finish(out)


static func _owl() -> AudioStreamWAV:
	var out := _buffer(1.3)
	for i in out.size():
		var t: float = float(i) / RATE
		var v := 0.0
		for start in [0.0, 0.55]:
			var d: float = t - float(start)
			if d >= 0.0 and d < 0.4:
				v += sin(TAU * (520.0 * d - 40.0 * d * d)) * sin(PI * d / 0.4) * 0.35
		out[i] = v
	return _finish(out)
