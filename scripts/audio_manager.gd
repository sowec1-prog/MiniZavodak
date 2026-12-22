extends Node
class_name AudioManager

const SAMPLE_RATE := 22050
# Beethoven's public-domain Ode to Joy, rendered as a small synthetic square-wave motif.
const MUSIC_NOTES := [329.63, 329.63, 349.23, 392.0, 392.0, 349.23, 329.63, 293.66, 261.63, 261.63, 293.66, 329.63, 329.63, 293.66, 293.66]

var _engine_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _engine_ratio: float = 0.0
var _music_volume: float = 0.28
var _effects_volume: float = 0.42

func _ready() -> void:
    if DisplayServer.get_name() == "headless":
        return
    _engine_player = _make_player(_make_loop_stream([73.42], 0.24, 0.20, true))
    _music_player = _make_player(_make_loop_stream(MUSIC_NOTES, 0.20, 0.13, false))
    _music_player.volume_db = linear_to_db(maxf(_music_volume, 0.0001))
    _update_engine_audio()

func _exit_tree() -> void:
    if is_instance_valid(_engine_player):
        _engine_player.stop()
        _engine_player.stream = null
    if is_instance_valid(_music_player):
        _music_player.stop()
        _music_player.stream = null

func set_engine_speed(ratio: float) -> void:
    _engine_ratio = clampf(ratio, 0.0, 1.0)
    _update_engine_audio()

func set_volumes(music: float, effects: float) -> void:
    _music_volume = clampf(music, 0.0, 1.0)
    _effects_volume = clampf(effects, 0.0, 1.0)
    if is_instance_valid(_music_player):
        _music_player.volume_db = linear_to_db(maxf(_music_volume, 0.0001))
    _update_engine_audio()

func _update_engine_audio() -> void:
    if not is_instance_valid(_engine_player):
        return
    _engine_player.pitch_scale = 0.55 + _engine_ratio * 1.65
    var level := _effects_volume * _engine_ratio * 0.34
    _engine_player.volume_db = linear_to_db(maxf(level, 0.0001))

func _make_player(audio_stream: AudioStream) -> AudioStreamPlayer:
    var player := AudioStreamPlayer.new()
    player.stream = audio_stream
    player.bus = "Master"
    add_child(player)
    player.play()
    return player

func _make_loop_stream(notes: Array, seconds_per_note: float, amplitude: float, engine_harmonics: bool) -> AudioStreamWAV:
    var frames_per_note: int = maxi(1, roundi(float(SAMPLE_RATE) * seconds_per_note))
    var frame_count: int = frames_per_note * notes.size()
    var pcm := PackedByteArray()
    pcm.resize(frame_count * 2)
    var byte_index := 0
    for note in notes:
        var frequency: float = float(note)
        for frame in range(frames_per_note):
            var phase := TAU * frequency * float(frame) / float(SAMPLE_RATE)
            var wave := sin(phase)
            if engine_harmonics:
                wave = 0.66 * sin(phase) + 0.24 * sin(phase * 2.0) + 0.10 * sin(phase * 3.0)
            var fade_frames := maxf(1.0, float(frames_per_note) * 0.10)
            var envelope := minf(1.0, minf(float(frame) / fade_frames, float(frames_per_note - frame) / fade_frames))
            var sample: int = clampi(roundi(wave * amplitude * envelope * 32767.0), -32768, 32767)
            var unsigned_sample: int = sample & 65535
            pcm[byte_index] = unsigned_sample & 255
            pcm[byte_index + 1] = (unsigned_sample >> 8) & 255
            byte_index += 2

    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = SAMPLE_RATE
    stream.stereo = false
    stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    stream.loop_begin = 0
    stream.loop_end = frame_count
    stream.data = pcm
    return stream
