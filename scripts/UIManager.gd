extends CanvasLayer
## UIManager.gd
## Nodo raíz: CanvasLayer, hijo directo de la escena Main
## Estructura de nodos esperada (ver README para el árbol completo):
##
## CanvasLayer (este script)
##  ├── HUD (Control)
##  │    ├── ScoreLabel (Label)
##  │    ├── HighScoreLabel (Label)
##  │    └── HeartsContainer (HBoxContainer)   -> 3 TextureRect (corazones)
##  ├── StartScreen (Control)
##  │    └── PlayButton (TouchScreenButton o Button)
##  └── GameOverScreen (Control)
##       ├── FinalScoreLabel (Label)
##       ├── HighScoreLabel2 (Label)
##       └── RetryButton (TouchScreenButton o Button)

@onready var hud: Control = $HUD
@onready var score_label: Label = $HUD/ScoreLabel
@onready var high_score_label: Label = $HUD/HighScoreLabel
@onready var hearts_container: HBoxContainer = $HUD/HeartsContainer

@onready var start_screen: Control = $StartScreen
@onready var game_over_screen: Control = $GameOverScreen
@onready var final_score_label: Label = $GameOverScreen/FinalScoreLabel
@onready var high_score_label_2: Label = $GameOverScreen/HighScoreLabel2

# Textura de corazón lleno/vacío (asignar en el editor o cargar por código)
@export var heart_full_texture: Texture2D
@export var heart_empty_texture: Texture2D

func _ready() -> void:
	GameManager.score_changed.connect(_on_score_changed)
	GameManager.lives_changed.connect(_on_lives_changed)
	GameManager.game_over.connect(_on_game_over)
	GameManager.game_started.connect(_on_game_started)

	hud.hide()
	game_over_screen.hide()
	start_screen.show()
	high_score_label.text = "High Score: %d" % GameManager.high_score

func _on_score_changed(new_score: int) -> void:
	score_label.text = "Score: %d" % new_score

func _on_lives_changed(new_lives: int) -> void:
	for i in hearts_container.get_child_count():
		var heart: TextureRect = hearts_container.get_child(i)
		heart.texture = heart_full_texture if i < new_lives else heart_empty_texture

func _on_game_started() -> void:
	start_screen.hide()
	game_over_screen.hide()
	hud.show()

func _on_game_over() -> void:
	hud.hide()
	final_score_label.text = "Puntaje: %d" % GameManager.score
	high_score_label_2.text = "High Score: %d" % GameManager.high_score
	game_over_screen.show()

## Conectar estos métodos al "pressed" de PlayButton y RetryButton en el editor
func _on_play_button_pressed() -> void:
	GameManager.start_game()

func _on_retry_button_pressed() -> void:
	GameManager.start_game()
