extends Node2D
## ObstacleSpawner.gd
## Nodo raíz: Node2D, ubicado en el borde derecho de la pantalla
##
## Implementa Object Pooling manual: pre-instancia un número fijo de obstáculos
## de cada tipo al iniciar, y los reutiliza en vez de crear/destruir instancias
## en tiempo real. Esto es clave para rendimiento fluido en gama baja.

@export var obstacle_scenes: Array[PackedScene] = []  # asignar en el editor: Mine.tscn, Trash.tscn, Fish.tscn
@export var pool_size_per_type: int = 6                # cuántos obstáculos de cada tipo pre-instanciar
@export var base_spawn_interval: float = 1.4           # segundos entre spawns al inicio
@export var min_spawn_interval: float = 0.5            # límite mínimo (máxima dificultad)

@onready var spawn_timer: Timer = $SpawnTimer

var _pools: Dictionary = {}  # { scene_index: [obstacle_instances...] }
var _viewport_size: Vector2

func _ready() -> void:
	_viewport_size = get_viewport_rect().size
	_build_pools()

	spawn_timer.one_shot = false
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)

	GameManager.game_started.connect(_on_game_started)
	GameManager.game_over.connect(_on_game_over)

## Pre-instancia todos los obstáculos necesarios UNA sola vez al cargar la escena
func _build_pools() -> void:
	for i in obstacle_scenes.size():
		var scene := obstacle_scenes[i]
		var instances: Array = []
		for j in pool_size_per_type:
			var obstacle = scene.instantiate()
			add_child(obstacle)
			obstacle.deactivate()  # arranca "dormido"
			instances.append(obstacle)
		_pools[i] = instances

func _on_game_started() -> void:
	# Reiniciar todos los obstáculos al estado dormido por si quedó alguno activo
	for pool in _pools.values():
		for obstacle in pool:
			obstacle.deactivate()
	spawn_timer.wait_time = base_spawn_interval
	spawn_timer.start()

func _on_game_over() -> void:
	spawn_timer.stop()

func _on_spawn_timer_timeout() -> void:
	_spawn_random_obstacle()
	_update_difficulty()

## Busca en el pool correspondiente un obstáculo inactivo y lo reutiliza.
## Si todos están ocupados (raro, pero posible), no hace nada ese ciclo.
func _spawn_random_obstacle() -> void:
	if _pools.is_empty():
		return
	var scene_index := randi() % _pools.size()
	var pool: Array = _pools[scene_index]

	for obstacle in pool:
		if not obstacle.is_active:
			var random_y := randf_range(40, _viewport_size.y - 40)
			var spawn_pos := Vector2(_viewport_size.x + 60, random_y)
			obstacle.activate(spawn_pos)
			return
	# Si llega aquí, el pool de ese tipo está lleno; se podría aumentar pool_size_per_type

## Dificultad progresiva: el intervalo entre spawns se reduce a medida que
## GameManager.game_speed aumenta, hasta un mínimo para mantenerlo jugable.
func _update_difficulty() -> void:
	var speed_ratio: float = (GameManager.game_speed - GameManager.starting_speed) / (GameManager.max_speed - GameManager.starting_speed)
	speed_ratio = clamp(speed_ratio, 0.0, 1.0)
	var new_interval: float = lerp(base_spawn_interval, min_spawn_interval, speed_ratio)
	spawn_timer.wait_time = new_interval
