# res://scripts/controllers/music_controller.gd
class_name MusicController extends Node

## Controller de música con sistema de crossfade automático
##
## Características:
## - Reproduce tracks de juego con selección aleatoria sin repeticiones
## - Crossfade automático entre tracks (5 segundos antes del fin)
## - Track especial de victoria
## - Sistema de dos AudioStreamPlayers para transiciones suaves
##
## Uso:
## ```gdscript
## var music := MusicController.new()
## add_child(music)
## music.start_game_music()
## # ...
## music.play_win_track()
## ```

# ═══════════════════════════════════════════════════════════════════════════
# CONSTANTES
# ═══════════════════════════════════════════════════════════════════════════

## Tracks de música del juego (reproducción aleatoria)
const GAME_TRACKS: Array = [
	"res://assets/audio/bataz-game-01.ogg",
	"res://assets/audio/bataz-game-02.ogg",
	"res://assets/audio/bataz-game-03.mp3",
	"res://assets/audio/bataz-game-04.mp3",
]

## Track de victoria
const WIN_TRACK := "res://assets/audio/bataz-win.ogg"

## Duración del crossfade entre tracks (segundos)
const CROSSFADE_DURATION := 5.0

## Volumen objetivo (dB)
const TARGET_VOLUME_DB := -6.0

# ═══════════════════════════════════════════════════════════════════════════
# VARIABLES
# ═══════════════════════════════════════════════════════════════════════════

## Dos reproductores para crossfade suave
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer

## Referencias al reproductor activo y pendiente
var _active: AudioStreamPlayer
var _pending: AudioStreamPlayer

## Índice del último track reproducido (para evitar repeticiones)
var _last_track_idx: int = -1

## Flag de crossfade en progreso
var _crossfading: bool = false

## Flag para detectar si el juego terminó
var _game_over: bool = false

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS
# ═══════════════════════════════════════════════════════════════════════════

func _init() -> void:
	# Crear los dos reproductores de audio
	_music_a = AudioStreamPlayer.new()
	_music_b = AudioStreamPlayer.new()
	add_child(_music_a)
	add_child(_music_b)
	_active = _music_a
	_pending = _music_b

## Inicia la reproducción de música del juego
##
## Comienza con un track aleatorio y continúa con crossfade automático.
func start_game_music() -> void:
	_game_over = false
	_play_next_track_on(_active, TARGET_VOLUME_DB)

## Reproduce el track de victoria
##
## Detiene la música del juego y reproduce el track especial de victoria.
func play_win_track() -> void:
	_game_over = true
	_crossfading = true
	if is_instance_valid(_active):
		_active.stop()
	if is_instance_valid(_pending):
		_pending.stop()
	if is_instance_valid(_active):
		_active.stream = load(WIN_TRACK)
		_active.volume_db = TARGET_VOLUME_DB
		_active.play()

## Detiene toda la música
func stop() -> void:
	_game_over = true
	_crossfading = true
	if is_instance_valid(_active):
		_active.stop()
	if is_instance_valid(_pending):
		_pending.stop()

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PRIVADAS
# ═══════════════════════════════════════════════════════════════════════════

func _process(_delta: float) -> void:
	# No hacer nada si está crossfadeando, juego terminó, o no hay reproductor activo
	if _crossfading or _game_over or not is_instance_valid(_active) or not _active.playing:
		return

	# Calcular tiempo restante del track actual
	var stream_len: float = _active.stream.get_length()
	if stream_len <= 0.0:
		return
	var remaining: float = stream_len - _active.get_playback_position()

	# Si quedan menos de CROSSFADE_DURATION segundos, iniciar crossfade
	if remaining <= CROSSFADE_DURATION:
		_do_crossfade()

## Reproduce el siguiente track aleatorio en el reproductor especificado
##
## Evita repetir el último track reproducido.
##
## @param player: AudioStreamPlayer donde reproducir
## @param start_volume: Volumen inicial (dB)
func _play_next_track_on(player: AudioStreamPlayer, start_volume: float) -> void:
	# Seleccionar track aleatorio diferente al último
	var idx := _last_track_idx
	while idx == _last_track_idx:
		idx = randi() % GAME_TRACKS.size()
	_last_track_idx = idx

	# Cargar y reproducir
	player.stream = load(GAME_TRACKS[idx])
	player.volume_db = start_volume
	player.play()

## Ejecuta el crossfade entre el reproductor activo y el pendiente
##
## Fade out del activo, fade in del pendiente, luego intercambia referencias.
func _do_crossfade() -> void:
	_crossfading = true

	# Iniciar siguiente track en volumen mínimo
	_play_next_track_on(_pending, -80.0)

	# Crear tween paralelo para ambos fades
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_active, "volume_db", -80.0, CROSSFADE_DURATION)
	tween.tween_property(_pending, "volume_db", TARGET_VOLUME_DB, CROSSFADE_DURATION)
	await tween.finished

	# Detener el anterior y swap referencias
	_active.stop()
	var tmp := _active
	_active = _pending
	_pending = tmp
	_crossfading = false
