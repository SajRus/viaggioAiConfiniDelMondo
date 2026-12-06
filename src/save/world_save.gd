class_name WorldSave
extends RefCounted

## Format version the save was read from; 0 for a world that was never saved.
var source_version: int = 0
var world_seed: int = 0
## Chunks per side of [member blocks]; 0 keeps the size of the world scene.
var chunks_per_side: int = 0
## Every block of the world, chunk after chunk. Empty when the terrain must be generated.
var blocks: PackedByteArray = PackedByteArray()
var has_player_position: bool = false
var player_position: Vector3 = Vector3.ZERO
## Version 1 saves only: edits to reapply over the generated terrain.
var diffs: BlockDiffLog = BlockDiffLog.new()
## Survival only: a save without these is a creative world.
var survival: bool = false
var health: int = Health.MAX
var hunger: int = Hunger.MAX
## One entry per inventory slot, or empty for an empty inventory.
var inventory_items: PackedInt32Array = PackedInt32Array()
var inventory_counts: PackedInt32Array = PackedInt32Array()
## Survival only: the journey of the 5b.
var dragon_defeated: bool = false
## The Border Gem won from the dragon, still waiting for room in the inventory.
var border_gem_pending: bool = false
var gems_placed: bool = false
var bearer_defeated: bool = false
## Survival only: the victory gems (RF-37) still to hand over, one bit per gem
## of [constant Altar.GEMS].
var gifts_pending: int = 0
## Survival only: the tamed boars (RF-36), at most four: the form and the feet of each.
var pet_forms: PackedInt32Array = PackedInt32Array()
var pet_feet: PackedVector3Array = PackedVector3Array()
## Survival only: seconds of play, counted while the game is not paused.
var play_seconds: int = 0
## Seconds since the start of dawn, in both modes.
var day_seconds: int = int(DayCycle.START)


## Empty text picks a random seed; anything that is not a number is hashed.
static func seed_from_text(text: String) -> int:
	var trimmed: String = text.strip_edges()
	if trimmed.is_empty():
		return randi()
	if trimmed.is_valid_int():
		return trimmed.to_int()
	return trimmed.hash()
