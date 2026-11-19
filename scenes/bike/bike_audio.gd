class_name BikeAudio
extends Node
## The motorcycle's sounds: an engine that purrs at idle and climbs in pitch
## and loudness with speed, tyres crunching when drifting or off the road, a
## rising whoosh when the turbo kicks in, and a thud for bumps and landings.
## The sounds are synthesized by tools/make_sounds.py into audio/sfx/; with
## any of them missing the game simply runs without it.
## Pauses with the game, like the bike it belongs to.

const ENGINE_DB := -9.0  ## the engine is always on, so it sits well back
const SKID_DB := -11.0
const REV_GAP := 0.6  ## seconds between turbo whooshes
const THUD_GAP := 0.15

var bike: Bike

var _engine: AudioStreamPlayer
var _skid: AudioStreamPlayer
var _revs := 0.0  ## engine speed, 0 (idle) to about 1.2 (flat out on turbo)
var _grit := 0.0  ## tyre noise loudness, 0..1
var _was_boosting := false
var _next_rev := 0.0
var _next_thud := 0.0
var _clock := 0.0


func _ready() -> void:
	_engine = _loop(&"engine")
	_skid = _loop(&"skid")
	if bike != null:
		bike.bumped.connect(_on_thump)
		bike.landed.connect(_on_thump)


func _process(dt: float) -> void:
	if bike == null:
		return
	_clock += dt
	var speed := absf(bike.speed())
	var pace := clampf(speed / bike.cruise_speed, 0.0, 1.5)
	var airborne := bike.air_time > 0.12

	# Revs follow speed, jump up a little on the turbo and spin up in the
	# air with the back wheel free. They rise quicker than they fall.
	var want := pace * 0.8
	if bike.boosting:
		want += 0.2
	if airborne:
		want += 0.15
	var rate := 6.0 if want > _revs else 3.0
	_revs = lerpf(_revs, want, 1.0 - exp(-rate * dt))
	if _engine != null:
		_engine.pitch_scale = lerpf(0.8, 1.9, clampf(_revs / 1.2, 0.0, 1.0))
		_engine.volume_db = ENGINE_DB + lerpf(-7.0, 0.0, clampf(_revs, 0.0, 1.0))

	if _skid != null:
		var grit := 0.0
		if not airborne and speed > 1.5:
			match bike.surface:
				&"grass":
					grit = lerpf(0.25, 0.6, minf(pace, 1.0))
				&"mud":
					grit = lerpf(0.3, 0.75, minf(pace, 1.0))
			if bike.drifting:
				grit = maxf(grit, lerpf(0.5, 1.0, minf(pace, 1.0)))
			# Sliding sideways for any reason crunches too.
			grit = maxf(grit, clampf(absf(bike.side_speed) / 8.0, 0.0, 0.8))
		_grit = lerpf(_grit, grit, 1.0 - exp(-10.0 * dt))
		_skid.volume_db = linear_to_db(maxf(_grit, 0.0001)) + SKID_DB
		_skid.pitch_scale = lerpf(0.8, 1.2, minf(pace, 1.0)) * (0.8 if bike.surface == &"mud" else 1.0)

	if bike.boosting and not _was_boosting and _clock >= _next_rev:
		_next_rev = _clock + REV_GAP
		Sfx.play(&"rev", -4.0, randf_range(0.95, 1.08))
	_was_boosting = bike.boosting


## A sound that loops, started silent; _process sets how loud it is.
func _loop(id: StringName) -> AudioStreamPlayer:
	var sound := Sfx.stream(id)
	if sound == null:
		return null
	sound = sound.duplicate()
	if sound is AudioStreamWAV:
		var wav := sound as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * wav.mix_rate))
	elif sound is AudioStreamOggVorbis:
		(sound as AudioStreamOggVorbis).loop = true
	elif sound is AudioStreamMP3:
		(sound as AudioStreamMP3).loop = true
	var player := AudioStreamPlayer.new()
	player.stream = sound
	player.volume_db = -80.0
	add_child(player)
	player.play()
	return player


func _on_thump(strength: float) -> void:
	if _clock < _next_thud:
		return
	_next_thud = _clock + THUD_GAP
	var hit := clampf(strength / 12.0, 0.2, 1.0)
	Sfx.play(&"thud", lerpf(-12.0, -2.0, hit), randf_range(0.9, 1.1))
