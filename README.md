# El Ataque del Medu — Guía de Implementación (Godot 4 / GDScript)

## 0. Cómo generar el APK instalable

Este chat no puede compilar el APK directamente (no hay editor gráfico de Godot
ni SDK de Android disponibles en este entorno). El proyecto que descargaste ya
viene completamente armado (escenas + scripts conectados), así que solo te
faltan estos pasos, elige uno de los dos caminos:

### Opción A — En tu computadora (recomendada para probar y ajustar el juego)
1. Descarga **Godot Engine 4.x** (versión "Standard", no la de .NET) desde
   godotengine.org — es gratis y sin instalador, es un solo .exe/.app.
2. Abre Godot → **Importar** → selecciona la carpeta `medu_project` (el
   archivo `project.godot`).
3. Presiona el botón ▶ (Play) arriba a la derecha para probarlo en tu PC
   (usa el mouse como si fuera el dedo: mantener click = nadar).
4. Ve a **Editor → Administrar Plantillas de Exportación** y descarga las
   plantillas correspondientes a tu versión de Godot (necesario una sola vez).
5. Instala **Android Studio** (trae el SDK de Android y Java/JDK
   automáticamente) — solo necesitas abrirlo una vez para que descargue el SDK.
6. En Godot: **Proyecto → Exportar → Añadir → Android**. En "Custom Template"
   deja vacío (usa las plantillas por defecto). Si Godot te pide un
   "Debug Keystore", puedes dejar que lo genere automáticamente
   (Editor → Editor Settings → Export → Android → Debug Keystore).
7. Click en **Exportar Proyecto**, elige "Exportación de depuración (Debug)",
   guarda el archivo `medu.apk`.
8. Copia el `.apk` a tu teléfono (por USB, Google Drive, o `adb install medu.apk`
   si tienes el teléfono conectado con depuración USB activada), y ábrelo en
   el teléfono. Android te pedirá permitir "instalar apps de origen desconocido"
   la primera vez.

### Opción B — En la nube con GitHub Actions (no instalas nada en tu PC)
Ya incluí el archivo `.github/workflows/build-apk.yml` y `export_presets.cfg`
en el proyecto. Pasos:
1. Crea un repositorio nuevo en GitHub y sube esta carpeta completa
   (`git init`, `git add .`, `git commit -m "proyecto inicial"`,
   `git push` a la rama `main`).
2. Ve a la pestaña **Actions** de tu repositorio en GitHub: el workflow
   "Build Android APK" se ejecutará automáticamente.
3. Cuando termine (unos minutos), entra al resultado del workflow y descarga
   el artefacto `el-ataque-del-medu-apk` — ahí está tu `medu.apk` listo.
4. Pásalo a tu teléfono e instálalo igual que en el paso 8 de la Opción A.

> Nota: el workflow genera una build de **depuración (debug)**, ideal para
> probar el prototipo. Para publicarlo en Google Play necesitarías una build
> de **release** firmada con tu propio keystore — dime si llegas a ese punto
> y te explico ese proceso con detalle (es más largo por los requisitos de
> firma y de la Play Console).

## 1. Por qué Godot para este prototipo
- Exportación nativa y gratuita a Android (APK/AAB) sin licencias.
- Motor 2D ligero: bajo overhead comparado con Unity para juegos simples tipo runner.
- GDScript permite iterar rápido en un prototipo.
> Si prefieres Unity, la misma arquitectura (GameManager singleton, Object Pooling,
> Area2D → Collider2D) se traduce casi 1 a 1 a C# con MonoBehaviours + un
> GameManager estático o patrón Singleton.

## 2. Estructura de carpetas del proyecto

```
res://
├── scenes/
│   ├── Main.tscn              # Escena principal (juego)
│   ├── Player.tscn
│   ├── obstacles/
│   │   ├── Mine.tscn
│   │   ├── Trash.tscn
│   │   └── Fish.tscn
│   └── UI.tscn
├── scripts/
│   ├── GameManager.gd          # Autoload (singleton)
│   ├── Player.gd
│   ├── Obstacle.gd
│   ├── ObstacleSpawner.gd
│   └── UIManager.gd
├── assets/
│   ├── sprites/
│   ├── audio/
│   └── fonts/
└── project.godot
```

## 3. Configurar el Autoload (Singleton)
1. Ve a **Proyecto → Ajustes del Proyecto → Autoload**.
2. Selecciona `scripts/GameManager.gd`.
3. Nombre del nodo: `GameManager`. Marca **Enable**.
4. Esto permite llamar `GameManager.add_score(10)` desde cualquier script sin
   necesidad de referencias manuales.

## 4. Árbol de nodos de la escena `Main.tscn`

```
Main (Node2D)
├── Background (ParallaxBackground)         -> capas de fondo marino (parallax)
│   ├── ParallaxLayer (fondo lejano, scroll lento)
│   └── ParallaxLayer (fondo cercano, scroll rápido)
├── Player (CharacterBody2D)                -> instancia de Player.tscn
├── ObstacleSpawner (Node2D)                 -> script ObstacleSpawner.gd
│   └── SpawnTimer (Timer)
└── UI (CanvasLayer)                         -> instancia de UI.tscn, script UIManager.gd
```

### Árbol de `Player.tscn`
```
Player (CharacterBody2D)  [script: Player.gd]
├── AnimatedSprite2D
├── CollisionShape2D               (colisión física con el "suelo"/límites, opcional)
├── Hurtbox (Area2D)
│   └── CollisionShape2D           -> detecta choques con obstáculos
├── AttackArea (Area2D)            -> desactivada por defecto, zona frontal
│   └── CollisionShape2D
├── ShockArea (Area2D)             -> desactivada por defecto, radio amplio
│   └── CollisionShape2D
├── InvulnerabilityTimer (Timer)
├── AttackTimer (Timer)
└── ShockCooldownTimer (Timer)
```
Conecta en el editor:
- `Hurtbox.area_entered` → `Player._on_hurtbox_area_entered`
- `AttackArea.area_entered` → `Player._on_attack_area_entered`
- `ShockArea.area_entered` → `Player._on_shock_area_entered`

### Árbol de cada obstáculo (ej. `Mine.tscn`)
```
Mine (Area2D)  [script: Obstacle.gd, grupo: "obstacle"]
├── Sprite2D
└── CollisionShape2D
```
Configura en el Inspector: `type = MINE`, `damage = 1`, `points_value = 20`,
`destructible_by_dash` / `destructible_by_shock` según el tipo (ej. una mina
solo se destruye con shock; la basura con el dash).

### Árbol de `UI.tscn`
```
CanvasLayer  [script: UIManager.gd]
├── HUD (Control)
│   ├── ScoreLabel (Label)
│   ├── HighScoreLabel (Label)
│   └── HeartsContainer (HBoxContainer)
│        ├── TextureRect (corazón 1)
│        ├── TextureRect (corazón 2)
│        └── TextureRect (corazón 3)
├── StartScreen (Control)
│   └── PlayButton (Button o TouchScreenButton)
├── GameOverScreen (Control)
│   ├── FinalScoreLabel (Label)
│   ├── HighScoreLabel2 (Label)
│   └── RetryButton (Button o TouchScreenButton)
└── TouchControls (Control)              -> capa de controles táctiles, SIEMPRE visible durante el juego
     ├── SwimButton (TouchScreenButton)  -> ocupa ~70% izquierdo/central de la pantalla
     ├── AttackButton (TouchScreenButton) -> esquina inferior derecha
     └── ShockButton (TouchScreenButton)  -> junto al AttackButton, ícono distinto
```

## 5. Configurar los controles táctiles
1. Añade 3 nodos `TouchScreenButton` (o `Button` normal con
   **Ajustes del Proyecto → Input → Emulate Touch From Mouse** activado para
   probar en PC).
2. `SwimButton`:
   - Conecta la señal `pressed` → `Player._on_swim_button_pressed`
   - Conecta la señal `released` → `Player._on_swim_button_released`
   - (`TouchScreenButton` emite `pressed` y `released` automáticamente)
3. `AttackButton` → señal `pressed` → `Player._on_attack_button_pressed`
4. `ShockButton` → señal `pressed` → `Player._on_shock_button_pressed`
5. Como `Player` no es hijo directo de `UI`, usa el patrón de grupos o
   una referencia exportada: en `UIManager.gd` agrega
   `@onready var player = get_node("../Player")` y reenvía las llamadas,
   o simplemente conecta las señales manualmente desde el editor apuntando
   al nodo `Player` (Godot permite conectar una señal de un nodo a un método
   de otro nodo distinto sin código extra).

## 6. Capas de colisión (Physics Layers)
Ve a **Proyecto → Ajustes del Proyecto → Capas → Física 2D** y define, por ejemplo:
- Capa 1: `Player`
- Capa 2: `Obstacles`
- Capa 3: `PlayerAttacks` (AttackArea / ShockArea)

Configura:
- `Hurtbox` (del Player): Mask = Obstacles
- Cada `Obstacle` (Area2D): Layer = Obstacles, Mask = (ninguna, los obstáculos no detectan nada activamente)
- `AttackArea` / `ShockArea`: Mask = Obstacles

Esto evita cálculos de colisión innecesarios entre capas que no interactúan.

## 7. Parallax de fondo (ambientación submarina)
Usa un nodo `ParallaxBackground` con 2-3 `ParallaxLayer` (corales/rocas lejanas,
algas cercanas) moviendo su `motion_offset.x` en `_process` proporcional a
`-GameManager.game_speed * delta`, con distinto factor de velocidad por capa
para dar sensación de profundidad — sin costo extra de física.

## 8. Exportar a Android
1. Instala los presets de exportación: **Proyecto → Exportar → Añadir → Android**.
2. Configura el SDK de Android y las variables de entorno (Godot te avisa si faltan).
3. En **Ajustes del Proyecto → Pantalla → Ventana**:
   - `Orientation`: landscape (u horizontal, según el diseño del runner).
   - `Stretch Mode`: `canvas_items`
   - `Stretch Aspect`: `expand` (para adaptarse a distintos aspect ratios de móviles)
4. En **Ajustes del Proyecto → Input Devices → Pointing**, activa
   `Emulate Touch From Mouse` solo para pruebas en escritorio (no afecta al build final).

## 9. Optimización para Android de gama baja

1. **Object Pooling (ya implementado en `ObstacleSpawner.gd` / `Obstacle.gd`)**
   Nunca uses `instantiate()` / `queue_free()` en el loop de gameplay. Cada
   `instantiate()` reserva memoria y cada `queue_free()` la libera; hacerlo
   varias veces por segundo genera microcortes (stutter), especialmente en
   gama baja. El pool pre-crea los nodos una vez y solo alterna
   `show()/hide()` + `monitoring = true/false`.

2. **Texture Atlas / Sprite Sheets**
   Combina los sprites de obstáculos y medusa en un solo atlas de textura
   (usando `AtlasTexture` o una sprite sheet con `AnimatedSprite2D`). Reduce
   drásticamente el número de "draw calls" y cambios de textura por frame.

3. **Rendering Method**
   En **Ajustes del Proyecto → Rendering → Renderer**, usa **Mobile** o
   **Compatibility** (Godot 4) en vez de Forward+, que está pensado para
   escritorio/consola.

4. **Evita `get_node()` repetido**
   Usa siempre `@onready var` para cachear referencias una sola vez, tal como
   se hizo en los scripts. Llamar `get_node()` en cada `_process` es costoso.

5. **Limita partículas y efectos**
   Si agregas `GPUParticles2D` para explosiones al destruir obstáculos, usa
   `CPUParticles2D` en su lugar para gama baja, o limita la cantidad de
   partículas simultáneas y su `lifetime`.

6. **Desactiva physics/process en nodos inactivos**
   El patrón `is_active` + `monitoring = false` en `Obstacle.gd` asegura que
   los obstáculos "dormidos" no gasten ciclos de colisión, aunque su
   `_process` siga corriendo (se corta con el `if not is_active: return`
   al inicio de la función).

7. **Compresión de texturas**
   En el importador de cada imagen, usa el preset **VRAM Compressed** para
   Android en vez de "Lossless", reduce memoria de video y tiempos de carga.

8. **Audio**
   Usa formato `.ogg` comprimido para música y `.wav` cortos para efectos;
   evita cargar clips largos sin streaming.

9. **Física simple**
   Usar `Area2D` (sin física de colisión "sólida") en vez de `RigidBody2D`
   para obstáculos es más barato — solo se necesita *detección* de
   solapamiento, no resolución física de colisiones.

## 10. Resumen de las mecánicas implementadas

| Mecánica | Script | Función clave |
|---|---|---|
| Nado (mantener presionado) | `Player.gd` | `_physics_process` + `is_holding_swim` |
| Ataque frontal rápido | `Player.gd` / `Obstacle.gd` | `_on_attack_button_pressed` → `try_destroy("dash")` |
| Descarga eléctrica (botón secundario, con cooldown) | `Player.gd` | `_on_shock_button_pressed` + `ShockCooldownTimer` |
| Sistema de 3 vidas | `GameManager.gd` / `Player.gd` | `lose_life()`, `_take_damage()` |
| Generación infinita | `ObstacleSpawner.gd` | Object Pooling + `SpawnTimer` |
| Dificultad progresiva | `GameManager.gd` / `ObstacleSpawner.gd` | `game_speed` incremental + `_update_difficulty()` |
| Score + High Score persistente | `GameManager.gd` | `FileAccess` a `user://medu_savegame.save` |

## 11.5 Sobre los gráficos incluidos
El proyecto usa formas simples (`Polygon2D` de colores) como marcador visual
para la medusa y los obstáculos, para que puedas probar el juego funcionando
de inmediato sin depender de arte todavía. Cuando tengas sprites:
- Reemplaza el nodo `PlaceholderVisual` del jugador por tu `AnimatedSprite2D`
  con los frames de la medusa (ya existe el nodo `AnimatedSprite2D`, solo
  asígnale un recurso `SpriteFrames`).
- Reemplaza el `Polygon2D` llamado `Sprite2D` de cada obstáculo por un
  `Sprite2D` con textura real (mismo nombre de nodo, el script no cambia).
- Los corazones de vida (`HUD/HeartsContainer`) son `TextureRect` vacíos:
  asígnales una textura de corazón lleno/vacío en las propiedades exportadas
  `heart_full_texture` / `heart_empty_texture` del nodo `UI` en el Inspector.

## 12. Próximos pasos sugeridos
- Añadir animaciones distintas por tipo de obstáculo destruido (partícula +
  sonido).
- Añadir un multiplicador de score combo si se destruyen varios obstáculos
  seguidos sin recibir daño.
- Guardar también estadísticas (obstáculos destruidos, tiempo de partida)
  para un futuro sistema de logros.
