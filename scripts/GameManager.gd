extends Node
## GameManager.gd
## Autoload (Singleton). Configurar en: Proyecto > Ajustes del Proyecto > Autoload
## Nombre del autoload: "GameManager"
##
## Controla el estado global del juego: puntuación, vidas, high score persistente,
## y el aumento progresivo de dificultad (velocidad del juego).

# --- Señales (para que Player, UI y Spawner reaccionen sin acoplarse directamente) ---
signal score_changed(new_score: int)
signal lives_changed(new_lives: int)
signal game_over
signal game_started

# --- Configuración de dificultad progresiva ---
@export var starting_speed: float = 200.0      # velocidad inicial de scroll (px/seg)
@export var max_speed: float = 650.0           # tope de velocidad para que no se vuelva injugable
@export var speed_increase_per_second: float = 3.5  # cuánto sube la velocidad cada segundo

# --- Estado del juego ---
var score: int = 0
var high_score: int = 0
var lives: int = 3
var max_lives: int = 3
var game_speed: float = 200.0
var is_running: bool = false

const SAVE_PATH := "user://medu_savegame.save"

func _ready() -> void:
	load_high_score()

func _process(delta: float) -> void:
	if not is_running:
		return
	# Puntos por tiempo sobrevivido (10 puntos por segundo aprox.)
	add_score(int(10 * delta))
	# Dificultad progresiva: la velocidad sube gradualmente con un tope máximo
	game_speed = min(max_speed, game_speed + speed_increase_per_second * delta)

## Llamar al iniciar partida (botón Play o al reiniciar tras Game Over)
func start_game() -> void:
	score = 0
	lives = max_lives
	game_speed = starting_speed
	is_running = true
	emit_signal("score_changed", score)
	emit_signal("lives_changed", lives)
	emit_signal("game_started")

## Sumar puntos (por sobrevivir o por destruir obstáculos)
func add_score(amount: int) -> void:
	score += amount
	emit_signal("score_changed", score)

## Restar una vida. Devuelve true si el jugador murió (Game Over)
func lose_life() -> bool:
	lives -= 1
	emit_signal("lives_changed", lives)
	if lives <= 0:
		end_game()
		return true
	return false

func end_game() -> void:
	is_running = false
	if score > high_score:
		high_score = score
		save_high_score()
	emit_signal("game_over")

## --- Persistencia del High Score en el dispositivo ---
func save_high_score() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_var({"high_score": high_score})
		file.close()

func load_high_score() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		high_score = 0
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file:
		var data = file.get_var()
		file.close()
		if typeof(data) == TYPE_DICTIONARY and data.has("high_score"):
			high_score = data["high_score"]
