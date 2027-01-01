extends Node
## audio_sys.gd - fully procedural audio (no imported assets).
## Synthesises the soundtrack, city ambience and interface sound effects at
## runtime with an additive/subtractive mini synth.

const MIX_RATE := 16000
const MUSIC_RATE := 11025

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_is_a := true
var _sfx_players: Array = []
var _ambience_player: AudioStreamPlayer
var _engine_player: AudioStreamPlayer
var _cache := {}
var _current_music := ""
var _current_ambience := ""
var _music_bus := 0
var _sfx_bus := 0
var _amb_bus := 0
var _sfx_index := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_bus = _ensure_bus("Music")
	_sfx_bus = _ensure_bus("SFX")
	_amb_bus = _ensure_bus("Ambience")

	_music_a = _make_player(_music_bus)
	_music_b = _make_player(_music_bus)
	_music_b.volume_db = -60.0
	_ambience_player = _make_player(_amb_bus)
	_engine_player = _make_player(_sfx_bus)

	for i in range(10):
		_sfx_players.append(_make_player(_sfx_bus))

	_engine_player.stream = _engine_stream()
	_engine_player.volume_db = -80.0
	_engine_player.pitch_scale = 1.0
	_engine_player.play()

	apply_settings(GameState.settings)


func _make_player(bus: int) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = AudioServer.get_bus_name(bus)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p)
	return p


func _ensure_bus(bus_name: String) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx != -1:
		return idx
	AudioServer.add_bus()
	var new_idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(new_idx, bus_name)
	AudioServer.set_bus_send(new_idx, "Master")
	return new_idx


func apply_settings(settings: Dictionary) -> void:
	AudioServer.set_bus_volume_db(_music_bus, _linear_to_db(float(settings.get("music", 0.7))))
	AudioServer.set_bus_volume_db(_sfx_bus, _linear_to_db(float(settings.get("sfx", 0.85))))


func _linear_to_db(v: float) -> float:
	return linear_to_db(clampf(v, 0.0001, 1.0))


# ---------------------------------------------------------------------------
# Stream helpers
# ---------------------------------------------------------------------------
func _wav(samples: PackedFloat32Array, loop: bool, rate := MIX_RATE) -> AudioStreamWAV:
	var frames := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	for i in range(frames):
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = frames
	return wav


func _osc(kind: int, phase: float) -> float:
	var p := fmod(phase, 1.0)
	match kind:
		0:
			return sin(p * TAU)
		1:
			return 2.0 * p - 1.0
		2:
			return 1.0 - 4.0 * absf(p - 0.5)
		3:
			return sin(p * TAU) * 0.7 + sin(p * TAU * 2.0) * 0.2 + sin(p * TAU * 3.0) * 0.1
		_:
			return sin(p * TAU)


# ---------------------------------------------------------------------------
# Music
# ---------------------------------------------------------------------------
func _music_params(kind: String) -> Dictionary:
	match kind:
		"title":
			return {"bpm": 92.0, "scale": [0, 3, 5, 7, 10], "root": 45, "pad": 3, "arp": 3, "bass": 1, "perc": 0.5, "bright": 1.15}
		"city":
			return {"bpm": 118.0, "scale": [0, 2, 3, 7, 8], "root": 48, "pad": 3, "arp": 2, "bass": 1, "perc": 1.0, "bright": 1.0}
		"night":
			return {"bpm": 84.0, "scale": [0, 2, 5, 7, 9], "root": 43, "pad": 3, "arp": 0, "bass": 1, "perc": 0.35, "bright": 0.8}
		"mansion":
			return {"bpm": 76.0, "scale": [0, 2, 4, 7, 9], "root": 50, "pad": 3, "arp": 3, "bass": 0, "perc": 0.0, "bright": 0.75}
		"underwater":
			return {"bpm": 60.0, "scale": [0, 3, 7, 10, 12], "root": 41, "pad": 3, "arp": 0, "bass": 1, "perc": 0.0, "bright": 0.55}
		"space":
			return {"bpm": 64.0, "scale": [0, 5, 7, 12, 14], "root": 40, "pad": 3, "arp": 3, "bass": 0, "perc": 0.0, "bright": 0.7}
		_:
			return {"bpm": 100.0, "scale": [0, 2, 4, 7, 9], "root": 48, "pad": 3, "arp": 3, "bass": 1, "perc": 0.6, "bright": 1.0}


func _gen_music(kind: String) -> AudioStreamWAV:
	var p := _music_params(kind)
	var bpm := float(p["bpm"])
	var beat := 60.0 / bpm
	var bars := 4
	var beats_per_bar := 4
	var total_beats := bars * beats_per_bar
	var seconds := beat * float(total_beats)
	var frames := int(seconds * MUSIC_RATE)
	var out := PackedFloat32Array()
	out.resize(frames)

	var scale: Array = p["scale"]
	var root_note := int(p["root"])
	var bright := float(p["bright"])
	var arp_kind := int(p["arp"])
	var pad_kind := int(p["pad"])
	var perc := float(p["perc"])
	var use_bass := int(p["bass"]) == 1

	# Pre-compute a chord per bar (4 chords across the loop).
	var chords := []
	for b in range(bars):
		var deg: int = scale[(b * 2) % scale.size()]
		var chord_root: int = root_note + deg
		chords.append([chord_root, chord_root + int(scale[2]), chord_root + int(scale[3]), chord_root + 12])

	# Arpeggio pattern (8th notes).
	var arp_notes := []
	var arp_steps := total_beats * 2
	for s in range(arp_steps):
		var bar := int(float(s) / float(beats_per_bar * 2)) % bars
		var chord: Array = chords[bar]
		var idx: int = (s * 3) % chord.size()
		arp_notes.append(int(chord[idx]) + 12)

	var two_pi := TAU
	var lp_state := 0.0
	var hat_lp := 0.0
	for i in range(frames):
		var t := float(i) / float(MUSIC_RATE)
		var beat_pos := t / beat
		var bar := int(beat_pos / float(beats_per_bar)) % bars
		var chord: Array = chords[bar]
		var value := 0.0

		# Warm pad: three detuned oscillators over the chord.
		var pad_phase := t * 0.5
		for n in range(3):
			var freq := _note_freq(int(chord[n]))
			value += _osc(pad_kind, t * freq + float(n) * 0.31) * 0.055
		var pad_swell := 0.6 + 0.4 * sin(t * 0.6)
		value *= 1.0  # keep pad as is
		value += sin(two_pi * _note_freq(int(chord[3])) * t) * 0.02 * pad_swell

		# Arpeggio / melody
		if arp_kind == 3:
			var step := int(beat_pos * 2.0)
			var note: int = arp_notes[step % arp_notes.size()]
			var step_t := fmod(beat_pos * 2.0, 1.0)
			var env := exp(-step_t * 5.0)
			value += _osc(3, t * _note_freq(note)) * 0.085 * env * bright
		elif arp_kind == 2:
			var step2 := int(beat_pos * 4.0)
			var note2: int = arp_notes[step2 % arp_notes.size()]
			var step_t2 := fmod(beat_pos * 4.0, 1.0)
			var env2 := exp(-step_t2 * 7.0)
			value += _osc(2, t * _note_freq(note2)) * 0.05 * env2 * bright
		elif arp_kind == 0:
			var lfo := 0.5 + 0.5 * sin(t * 0.35)
			value += _osc(3, t * _note_freq(int(chord[1]) + 12)) * 0.03 * lfo

		# Bass line
		if use_bass:
			var bass_note: int = int(chord[0]) - 12
			var bass_env := 0.5 + 0.5 * cos(fmod(beat_pos, 1.0) * TAU)
			value += _osc(1, t * _note_freq(bass_note)) * 0.07 * bass_env

		# Percussion
		if perc > 0.01:
			var beat_frac := fmod(beat_pos, 1.0)
			if beat_frac < 0.12:
				var kick := exp(-beat_frac * 28.0)
				value += sin(two_pi * (58.0 - beat_frac * 90.0) * t) * 0.22 * kick * perc
			var half := fmod(beat_pos, 2.0)
			if half > 0.95 and half < 1.12:
				var sn := exp(-(half - 0.95) * 26.0)
				var noise := randf() * 2.0 - 1.0
				hat_lp = lerpf(hat_lp, noise, 0.45)
				value += hat_lp * 0.09 * sn * perc
			var eighth := fmod(beat_pos * 2.0, 1.0)
			if eighth < 0.06:
				var noise2 := randf() * 2.0 - 1.0
				hat_lp = lerpf(hat_lp, noise2, 0.7)
				value += hat_lp * 0.05 * (1.0 - eighth / 0.06) * perc

		# Gentle low-pass and fade edges of the loop for a seamless join.
		lp_state = lerpf(lp_state, value, 0.55)
		var fade := 1.0
		var edge := int(0.02 * MUSIC_RATE)
		if i < edge:
			fade = float(i) / float(edge)
		elif i > frames - edge:
			fade = float(frames - i) / float(edge)
		out[i] = lp_state * fade * 0.92

	return _wav(out, true, MUSIC_RATE)


func _note_freq(note: int) -> float:
	return 440.0 * pow(2.0, (float(note) - 69.0) / 12.0)


# ---------------------------------------------------------------------------
# Ambience
# ---------------------------------------------------------------------------
func _gen_ambience(kind: String) -> AudioStreamWAV:
	var seconds := 6.0
	var frames := int(seconds * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(frames)
	var lp := 0.0
	var lp2 := 0.0
	var cutoff := 0.08
	var target_vol := 0.16
	match kind:
		"city_day":
			cutoff = 0.1
			target_vol = 0.18
		"city_night":
			cutoff = 0.05
			target_vol = 0.14
		"underwater":
			cutoff = 0.02
			target_vol = 0.22
		"space":
			cutoff = 0.015
			target_vol = 0.1
		"rain":
			cutoff = 0.4
			target_vol = 0.2
		"wind":
			cutoff = 0.12
			target_vol = 0.14
		"mansion":
			cutoff = 0.06
			target_vol = 0.08
		_:
			cutoff = 0.1
	var edge := int(0.05 * MIX_RATE)
	for i in range(frames):
		var t := float(i) / float(MIX_RATE)
		var noise := randf() * 2.0 - 1.0
		lp = lerpf(lp, noise, cutoff)
		lp2 = lerpf(lp2, lp, 0.3)
		var hum := sin(TAU * 60.0 * t) * 0.02 + sin(TAU * 120.0 * t) * 0.01
		var swell := 0.7 + 0.3 * sin(t * 0.4)
		var v := (lp2 * 1.2 + hum) * target_vol * swell
		var fade := 1.0
		if i < edge:
			fade = float(i) / float(edge)
		elif i > frames - edge:
			fade = float(frames - i) / float(edge)
		out[i] = v * fade
	return _wav(out, true)


func _engine_stream() -> AudioStreamWAV:
	var seconds := 1.0
	var frames := int(seconds * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(frames)
	for i in range(frames):
		var t := float(i) / float(MIX_RATE)
		var v := sin(TAU * 70.0 * t) * 0.16
		v += sin(TAU * 140.0 * t) * 0.08
		v += sin(TAU * 210.0 * t) * 0.04
		v += sin(TAU * 35.0 * t) * 0.1
		out[i] = v
	return _wav(out, true)


# ---------------------------------------------------------------------------
# Sound effects
# ---------------------------------------------------------------------------
func _gen_sfx(sfx_name: String) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	match sfx_name:
		"blip":
			out = _sweep(0.09, 900.0, 1500.0, 0, 0.35)
		"click":
			out = _noise_burst(0.05, 0.3, 0.6)
		"interact":
			out = _sweep(0.12, 700.0, 1100.0, 3, 0.3)
		"door":
			out = _noise_burst(0.45, 0.22, 0.12)
		"door_open":
			out = _sweep(0.5, 240.0, 520.0, 1, 0.16)
		"elevator":
			out = _sweep(0.7, 300.0, 620.0, 0, 0.2)
		"whoosh":
			out = _noise_burst(0.6, 0.28, 0.25)
		"takeoff":
			out = _sweep(1.1, 180.0, 900.0, 2, 0.22)
		"land":
			out = _sweep(0.5, 420.0, 120.0, 0, 0.24)
		"purchase":
			out = _chime([72, 79, 84], 0.45, 0.28)
		"error":
			out = _chime([60, 55], 0.3, 0.3)
		"unlock":
			out = _chime([76, 83, 88], 0.6, 0.25)
		"arrive":
			out = _chime([67, 74, 79, 86], 0.9, 0.24)
		"footstep":
			out = _noise_burst(0.09, 0.16, 0.3)
		"jump":
			out = _sweep(0.18, 400.0, 700.0, 2, 0.2)
		"notify":
			out = _chime([81, 88], 0.35, 0.22)
		"camera":
			out = _noise_burst(0.06, 0.12, 0.7)
		_:
			out = _sweep(0.1, 800.0, 800.0, 0, 0.25)
	return _wav(out, false)


func _sweep(duration: float, f0: float, f1: float, kind: int, gain: float) -> PackedFloat32Array:
	var frames := int(duration * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var t := float(i) / float(frames)
		var freq := lerpf(f0, f1, t)
		phase += freq / float(MIX_RATE)
		var env := sin(PI * t)
		out[i] = _osc(kind, phase) * env * gain
	return out


func _noise_burst(duration: float, gain: float, cutoff: float) -> PackedFloat32Array:
	var frames := int(duration * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(frames)
	var lp := 0.0
	for i in range(frames):
		var t := float(i) / float(frames)
		var noise := randf() * 2.0 - 1.0
		lp = lerpf(lp, noise, cutoff)
		var env := exp(-t * 5.0) * sin(PI * minf(t * 3.0, 1.0))
		out[i] = lp * env * gain * 2.2
	return out


func _chime(notes: Array, duration: float, gain: float) -> PackedFloat32Array:
	var frames := int(duration * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(frames)
	var spacing := duration / float(notes.size() + 1)
	for i in range(frames):
		var t := float(i) / float(MIX_RATE)
		var v := 0.0
		for n in range(notes.size()):
			var start := spacing * float(n)
			if t >= start:
				var local := t - start
				var env := exp(-local * 4.0) * minf(local * 60.0, 1.0)
				v += sin(TAU * _note_freq(int(notes[n])) * local) * env * 0.3
		out[i] = v * gain
	return out


# ---------------------------------------------------------------------------
# Playback API
# ---------------------------------------------------------------------------
func play_sfx(sfx_name: String, volume_db := 0.0, pitch := 1.0) -> void:
	var stream: AudioStream = _cache.get("sfx_" + sfx_name)
	if stream == null:
		stream = _gen_sfx(sfx_name)
		_cache["sfx_" + sfx_name] = stream
	var p: AudioStreamPlayer = _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func play_music(kind: String, fade := 1.4) -> void:
	if kind == _current_music:
		return
	_current_music = kind
	var stream: AudioStream = _cache.get("music_" + kind)
	if stream == null:
		stream = _gen_music(kind)
		_cache["music_" + kind] = stream
	var incoming := _music_b if _music_is_a else _music_a
	var outgoing := _music_a if _music_is_a else _music_b
	_music_is_a = not _music_is_a
	incoming.stream = stream
	incoming.volume_db = -40.0
	incoming.play()
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(incoming, "volume_db", -6.0, fade)
	tw.tween_property(outgoing, "volume_db", -60.0, fade)
	tw.chain().tween_callback(outgoing.stop)


func stop_music(fade := 1.0) -> void:
	_current_music = ""
	var tw := create_tween()
	tw.tween_property(_music_a, "volume_db", -60.0, fade)
	tw.parallel().tween_property(_music_b, "volume_db", -60.0, fade)


func set_ambience(kind: String, fade := 1.5) -> void:
	if kind == _current_ambience:
		return
	_current_ambience = kind
	if kind == "":
		var tw0 := create_tween()
		tw0.tween_property(_ambience_player, "volume_db", -60.0, fade)
		return
	var stream: AudioStream = _cache.get("amb_" + kind)
	if stream == null:
		stream = _gen_ambience(kind)
		_cache["amb_" + kind] = stream
	_ambience_player.stream = stream
	_ambience_player.volume_db = -40.0
	_ambience_player.play()
	var tw := create_tween()
	tw.tween_property(_ambience_player, "volume_db", -14.0, fade)


func engine_active(active: bool, speed_ratio := 0.0) -> void:
	var target := -12.0 + clampf(speed_ratio, 0.0, 1.0) * 6.0
	if not active:
		target = -70.0
	var tw := create_tween()
	tw.tween_property(_engine_player, "volume_db", target, 0.4)
	_engine_player.pitch_scale = lerpf(0.7, 1.9, clampf(speed_ratio, 0.0, 1.0))
