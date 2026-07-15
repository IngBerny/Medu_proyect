extends Area2D
## Obstacle.gd
## Nodo raíz: Area2D (grupo "obstacle" asignado en el editor o por código)
## Hijos esperados:
##   - Sprite2D / AnimatedSprite2D
##   - CollisionShape2D
##
## Este script está diseñado para funcionar con Object Pooling:
## en vez de destruirse con queue_free(), se "duerme" (hide + monitoring=false)
## y el ObstacleSpawner lo reactiva más adelante. Esto evita instanciar/liberar
## nodos constantemente, lo cual es costoso en Android de gama baja.

enum ObstacleType { MINE, TRASH, FISH }

@export var type: ObstacleType = ObstacleType.MINE
@export var damage: int = 1
@export var points_value: int = 20

# Qué tipo de ataque puede destruir este obstáculo
@export var destructible_by_dash: bool = true
@export var destructible_by_shock: bool = true

var is_active: bool = false

@onready var sprite: Node = $Sprite2D  # cambiar a AnimatedSprite2D si se usa animación

func _ready() -> void:
	add_to_group("obstacle")
	monitoring = false
	hide()

func _process(delta: float) -> void:
	if not is_active or not GameManager.is_running:
		return
	# El obstáculo se mueve hacia la izquierda según la velocidad global del juego
	position.x -= GameManager.game_speed * delta

	# Si salió de la pantalla por la izquierda, vuelve al pool
	if position.x < -100:
		deactivate()

## Llamado por el Spawner al sacar este obstáculo del pool
func activate(spawn_position: Vector2) -> void:
	position = spawn_position
	is_active = true
	monitoring = true
	show()

## Vuelve al estado "dormido" dentro del pool (NO se libera de memoria)
func deactivate() -> void:
	is_active = false
	monitoring = false
	hide()

## Intento de destrucción por parte del jugador (dash o shock)
## attack_type: "dash" | "shock"
func try_destroy(attack_type: String) -> void:
	if not is_active:
		return
	var can_be_destroyed := false
	if attack_type == "dash" and destructible_by_dash:
		can_be_destroyed = true
	elif attack_type == "shock" and destructible_by_shock:
		can_be_destroyed = true

	if can_be_destroyed:
		GameManager.add_score(points_value)
		# Aquí se podría instanciar un efecto de partículas antes de desactivar
		deactivate()

## Llamado desde Player.gd cuando el jugador choca sin destruir el obstáculo
func hit_player() -> void:
	if is_active:
		deactivate()  # el obstáculo desaparece tras el impacto (o quitar esta línea si quieres que persista)
