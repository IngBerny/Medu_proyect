extends CharacterBody2D
## Player.gd
## Nodo raíz: CharacterBody2D
## Hijos esperados:
##   - AnimatedSprite2D (o Sprite2D)          -> visual de la medusa
##   - CollisionShape2D                        -> colisión física del cuerpo
##   - Area2D "Hurtbox" + CollisionShape2D     -> detecta choques con obstáculos
##   - Area2D "AttackArea" + CollisionShape2D  -> zona de ataque frontal (desactivada por defecto)
##   - Area2D "ShockArea" + CollisionShape2D   -> zona de descarga eléctrica (desactivada por defecto)
##   - Timer "InvulnerabilityTimer"
##   - Timer "AttackTimer"
##   - Timer "ShockCooldownTimer"

# --- Física / movimiento tipo "nado" ---
@export var swim_force: float = -900.0       # impulso hacia arriba al mantener presionado
@export var gravity: float = 650.0           # "gravedad" o resistencia del agua hacia abajo
@export var max_rise_speed: float = -420.0   # velocidad máxima subiendo (negativo = arriba)
@export var max_fall_speed: float = 420.0    # velocidad máxima cayendo

# --- Combate ---
@export var attack_duration: float = 0.15
@export var shock_cooldown: float = 2.5
@export var invulnerability_duration: float = 1.0

var is_holding_swim: bool = false
var is_invulnerable: bool = false
var can_shock: bool = true

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var attack_area: Area2D = $AttackArea
@onready var shock_area: Area2D = $ShockArea
@onready var invuln_timer: Timer = $InvulnerabilityTimer
@onready var attack_timer: Timer = $AttackTimer
@onready var shock_cooldown_timer: Timer = $ShockCooldownTimer

func _ready() -> void:
	attack_area.monitoring = false
	shock_area.monitoring = false
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	invuln_timer.wait_time = invulnerability_duration
	invuln_timer.one_shot = true
	invuln_timer.timeout.connect(func(): is_invulnerable = false)

	attack_timer.wait_time = attack_duration
	attack_timer.one_shot = true
	attack_timer.timeout.connect(func(): attack_area.monitoring = false)

	shock_cooldown_timer.wait_time = shock_cooldown
	shock_cooldown_timer.one_shot = true
	shock_cooldown_timer.timeout.connect(func(): can_shock = true)

	GameManager.game_started.connect(_on_game_started)

func _on_game_started() -> void:
	position = Vector2(200, get_viewport_rect().size.y / 2.0)
	velocity = Vector2.ZERO
	is_invulnerable = false

func _physics_process(delta: float) -> void:
	if not GameManager.is_running:
		return

	# --- Movimiento vertical tipo "nado" ---
	if is_holding_swim:
		# swim_force ya es negativo, así que sumarlo empuja hacia arriba (eje Y invertido en Godot)
		velocity.y += swim_force * delta
	else:
		velocity.y += gravity * delta
		velocity.y = min(velocity.y, max_fall_speed)

	velocity.y = clamp(velocity.y, max_rise_speed, max_fall_speed)
	velocity.x = 0  # el personaje no se mueve en X, el mundo se mueve hacia él

	move_and_slide()

	# Evitar que salga de la pantalla (límites simples)
	var viewport_height = get_viewport_rect().size.y
	position.y = clamp(position.y, 20, viewport_height - 20)

## --- INPUT TÁCTIL ---
## Estas funciones se conectan desde TouchScreenButton nodes en la escena UI
## (ver guía de configuración). Botón "SwimButton" cubre la pantalla principal.

func _on_swim_button_pressed() -> void:
	is_holding_swim = true

func _on_swim_button_released() -> void:
	is_holding_swim = false

## Botón de ataque rápido frontal (destruye basura/peces con contacto directo)
func _on_attack_button_pressed() -> void:
	if not GameManager.is_running:
		return
	attack_area.monitoring = true
	attack_timer.start()
	if sprite.has_method("play"):
		sprite.play("attack")

## Botón secundario: descarga eléctrica (radio amplio, con cooldown)
func _on_shock_button_pressed() -> void:
	if not GameManager.is_running or not can_shock:
		return
	can_shock = false
	shock_cooldown_timer.start()
	shock_area.monitoring = true
	# La zona de shock se desactiva casi inmediatamente: es un "pulso" instantáneo
	await get_tree().create_timer(0.2).timeout
	shock_area.monitoring = false

## --- Colisiones ---

## Cuando el hurtbox del jugador choca con un Area2D de un obstáculo
func _on_hurtbox_area_entered(area: Area2D) -> void:
	if not area.is_in_group("obstacle"):
		return
	if is_invulnerable:
		return
	# El obstáculo se encarga de decidir si hace daño (Obstacle.gd)
	var obstacle = area.get_parent()
	if obstacle.has_method("hit_player"):
		obstacle.hit_player()
	_take_damage()

func _take_damage() -> void:
	is_invulnerable = true
	invuln_timer.start()
	var died := GameManager.lose_life()
	# Parpadeo simple de invulnerabilidad
	_flash_invulnerability()

func _flash_invulnerability() -> void:
	var tween := create_tween()
	tween.set_loops(4)
	tween.tween_property(sprite, "modulate:a", 0.3, 0.1)
	tween.tween_property(sprite, "modulate:a", 1.0, 0.1)

## Llamado por AttackArea/ShockArea (conectar sus señales "area_entered" en el editor
## a estas funciones, o hacerlo por código en _ready si prefieres todo centralizado)
func _on_attack_area_entered(area: Area2D) -> void:
	if area.is_in_group("obstacle"):
		var obstacle = area.get_parent()
		if obstacle.has_method("try_destroy"):
			obstacle.try_destroy("dash")

func _on_shock_area_entered(area: Area2D) -> void:
	if area.is_in_group("obstacle"):
		var obstacle = area.get_parent()
		if obstacle.has_method("try_destroy"):
			obstacle.try_destroy("shock")
