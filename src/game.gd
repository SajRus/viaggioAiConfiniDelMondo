extends Node3D

const MAIN_MENU_SCENE: String = "res://src/ui/main_menu.tscn"
const MESSAGE_SECONDS: float = 3.0

## Null in creative.
var inventory: Inventory = null
var health: Health = Health.new()
var hunger: Hunger = Hunger.new()
var air: Air = Air.new()
var gifts: VictoryGifts = VictoryGifts.new()
var altar: Altar = Altar.new()
## Survival only: counted while the game is not paused.
var play_seconds: float = 0.0

var _session: WorldSave
var _message_left: float = 0.0

@onready var _world: World = $World
@onready var _player: Player = $Player
@onready var _interaction: BlockInteraction = $Player/Interaction
@onready var _hotbar_view: HotbarView = $Hud/Hotbar
@onready var _health_view: StatBar = $Hud/Health
@onready var _hunger_view: StatBar = $Hud/Hunger
@onready var _air_view: StatBar = $Hud/Air
@onready var _loading: Label = $Hud/Loading
@onready var _loading_screen: Control = $Hud/LoadingScreen
@onready var _message: Label = $Hud/Message
@onready var _compass: Label = $Hud/Compass
@onready var _underwater: ColorRect = $Hud/Underwater
@onready var _pause: PauseMenu = $PauseLayer/Pause
@onready var _inventory_view: InventoryView = $InventoryLayer/Inventory
@onready var _death: DeathScreen = $DeathLayer/Death
@onready var _victory: VictoryScreen = $VictoryLayer/Victory
@onready var _arena: DragonArena = $DragonArena
@onready var _bearer: BearerSpawner = $BearerSpawner
@onready var _day_night: DayNight = $DayNight
@onready var _boars: BoarSpawner = $BoarSpawner
@onready var _torches: TorchLights = $TorchLights
@onready var _camera: Camera3D = $Player/Head/Camera


func _ready() -> void:
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_session = SaveSystem.take_request()
	if _session.survival:
		_setup_survival()
	_player.can_fly = not _session.survival
	_hotbar_view.setup(_interaction.hotbar, inventory)
	_world.loaded.connect(_on_world_loaded)
	_pause.save_requested.connect(_on_save_requested)
	_pause.main_menu_requested.connect(_on_main_menu_requested)
	_pause.quit_requested.connect(_on_quit_requested)
	if _session.chunks_per_side > 0:
		_world.chunks_per_side = _session.chunks_per_side
	# Version 1 saves hold only edits, made over the MVP terrain.
	var terrain: int = TerrainGenerator.VERSION_MVP if _session.source_version == 1 else TerrainGenerator.LATEST_VERSION
	_world.start_generation(_session.world_seed, _session.blocks, _session.diffs, terrain)
	_day_night.cycle = DayCycle.new(_session.day_seconds)
	_day_night.apply()
	_session.blocks = PackedByteArray()


func _process(delta: float) -> void:
	_message_left = maxf(0.0, _message_left - delta)
	_message.visible = _message_left > 0.0
	if not _world.is_ready_to_play():
		_loading.text = "Generazione del mondo... %d%%" % roundi(_world.load_progress() * 100.0)
		return
	_compass.text = Compass.text(_player.yaw, _player.global_position, _player.flying)
	_underwater.visible = _world.is_water_at(_camera.global_position)
	_day_night.advance(delta)
	_torches.update(_camera.global_position)
	if inventory != null:
		_boars.blocked = _arena.dragon != null or _bearer.bearer != null
		gifts.deliver(inventory)
		air.update(delta, _underwater.visible, health)
		hunger.update(delta, health)
		health.update(delta, hunger.allows_regen())
		play_seconds += delta


func is_survival() -> bool:
	return inventory != null


func _setup_survival() -> void:
	inventory = Inventory.new()
	inventory.load_slots(_session.inventory_items, _session.inventory_counts)
	health.restore(_session.health)
	hunger.restore(_session.hunger)
	play_seconds = _session.play_seconds
	_interaction.inventory = inventory
	_interaction.hunger = hunger
	_interaction.boars = _boars
	_health_view.setup(health.changed, health.points, Health.MAX)
	_health_view.visible = true
	_hunger_view.setup(hunger.changed, hunger.points, Hunger.MAX)
	_hunger_view.visible = true
	_air_view.setup(air.changed, air.points, Air.MAX)
	air.changed.connect(_on_air_changed)
	_inventory_view.setup(inventory)
	_inventory_view.opened.connect(_set_pause_enabled.bind(false))
	_inventory_view.closed.connect(_set_pause_enabled.bind(true))
	health.died.connect(_on_died)
	_death.respawn_requested.connect(_on_respawn_requested)
	_player.landed.connect(_on_player_landed)
	_arena.hit_player.connect(_on_boss_hit)
	_interaction.altar_used.connect(_on_altar_used)
	_interaction.notice.connect(show_message)
	altar.gems_placed.connect(_bearer.summon)
	_bearer.hit_player.connect(_on_boss_hit)
	_bearer.bearer_defeated.connect(_on_bearer_defeated)
	_boars.hit_player.connect(_on_boss_hit)
	_victory.continue_requested.connect(_on_continue_requested)


## Shows [param text] at the top of the screen for [constant MESSAGE_SECONDS].
func show_message(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS
	_message.visible = true


func _on_world_loaded() -> void:
	_interaction.setup(_world.data, _world.manager)
	_player.blocks = _world.data
	_torches.find_torches(_world.data)
	_world.manager.block_changed.connect(_torches.on_block_changed)
	if is_survival():
		_arena.setup(_world.data, _world.arena_center(), TerrainGenerator.ARENA_HALF, inventory, _player)
		_bearer.setup(_world.data, _world.manager, _player)
		_boars.setup(_world.data, _player, _day_night.cycle, inventory)
		_restore_journey()
	var feet: Vector3 = _session.player_position if _session.has_player_position else _world.spawn_point()
	if not Player.fits_at(_world.data, feet):
		# Saved inside the ground or under the world: back to the start.
		feet = _world.spawn_point()
		show_message("Eri finito dentro il terreno: riparti dal punto di partenza")
	_player.teleport(feet)
	if is_survival():
		for pet: int in _session.pet_forms.size():
			_boars.restore_pet(_session.pet_feet[pet], _session.pet_forms[pet] as BoarBrain.Form)
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_player.human_controlled = true
	_loading.visible = false
	_loading_screen.visible = false
	_pause.enabled = true
	_inventory_view.enabled = is_survival()
	# An older save is rewritten at once, while the world it describes is still
	# the one this version can rebuild. SaveSystem.read() kept a backup.
	if _session.source_version != 0 and _session.source_version != SaveCodec.VERSION:
		_save()


func _restore_journey() -> void:
	_arena.defeated = _session.dragon_defeated
	_arena.gem_pending = _session.border_gem_pending
	altar.placed = _session.gems_placed
	if altar.placed:
		_bearer.restore(_world.altar_position(), _session.bearer_defeated)
	gifts.pending = _session.gifts_pending
	_interaction.gems_placeable = _session.bearer_defeated


func _on_player_landed(fall_height: float) -> void:
	health.damage(Health.fall_damage(fall_height))


## The bar shows only while some air is missing.
func _on_air_changed(_points: int) -> void:
	_air_view.visible = not air.is_full()


func _on_altar_used(cell: Vector3i) -> void:
	show_message(altar.offer(inventory, cell))


func _on_bearer_defeated() -> void:
	gifts.grant_all(inventory)
	_interaction.gems_placeable = true
	_interaction.release_break()
	_pause.enabled = false
	_inventory_view.enabled = false
	_victory.open(floori(play_seconds))


func _on_continue_requested() -> void:
	_victory.close()
	show_message("Le 7 gemme sono tue: ora puoi piazzarle come blocchi")
	_pause.enabled = true
	_inventory_view.enabled = true


func _on_boss_hit(damage: int, push: Vector3) -> void:
	if health.is_dead():
		return
	_player.push(push)
	health.damage(damage)


func _on_died() -> void:
	_interaction.release_break()
	_pause.enabled = false
	_inventory_view.enabled = false
	_death.open()


func _on_respawn_requested() -> void:
	health.restore()
	hunger.restore()
	air.restore()
	_arena.calm()
	_bearer.calm()
	_boars.calm()
	_player.teleport(_world.spawn_point())
	_death.close()
	_pause.enabled = true
	_inventory_view.enabled = true


func _set_pause_enabled(value: bool) -> void:
	_pause.enabled = value


func _on_save_requested() -> void:
	_pause.show_status("Partita salvata" if _save() else "Salvataggio non riuscito")


func _save() -> bool:
	var state: WorldSave = WorldSave.new()
	state.world_seed = _session.world_seed
	state.chunks_per_side = _world.chunks_per_side
	state.blocks = _world.data.to_bytes()
	state.has_player_position = true
	state.player_position = _player.global_position
	state.day_seconds = floori(_day_night.cycle.seconds)
	if is_survival():
		state.survival = true
		state.health = health.points
		state.hunger = hunger.points
		state.inventory_items = inventory.items
		state.inventory_counts = inventory.counts
		state.dragon_defeated = _arena.defeated
		state.border_gem_pending = _arena.gem_pending
		state.gems_placed = altar.placed
		state.bearer_defeated = _bearer.defeated
		state.gifts_pending = gifts.pending
		state.play_seconds = floori(play_seconds)
		for pet: Boar in _boars.pets:
			state.pet_forms.append(pet.brain.form)
			state.pet_feet.append(pet.feet())
	return SaveSystem.write(state)


func _on_main_menu_requested() -> void:
	_pause.close()
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_quit_requested() -> void:
	get_tree().quit()
