class_name SaveFixtures
extends RefCounted

## Real save files of every format version, in test/save/fixtures/.
## Never regenerate one: a new version adds its own file.

const V1: String = "res://test/save/fixtures/world_v1.sav"
const V2: String = "res://test/save/fixtures/world_v2.sav"
## Version 2 with the survival section of the 5a: health 13, a stone pickaxe,
## 64 dirt, 9 planks in the last hotbar slot and 2 glass in the last slot.
const V2_SURVIVAL: String = "res://test/save/fixtures/world_v2_survival.sav"
## The survival file above with the journey section of the 5b: dragon
## defeated, gems placed, world-bearer still standing, 4321 s of play.
const V2_JOURNEY: String = "res://test/save/fixtures/world_v2_journey.sav"
## The creative version 2 file with the time section of the 5c: 900 s, at night.
const V2_NIGHT: String = "res://test/save/fixtures/world_v2_night.sav"
## The journey file with the sections of the 5c: hunger 5 and 300 s
## into the day.
const V2_HUNGRY: String = "res://test/save/fixtures/world_v2_hungry.sav"
## The hungry file with the tamed boars of the 5d: a day boar at
## (132.5, 45, 126.5) and a night boar at (128.5, 45, 124.5).
const V2_PETS: String = "res://test/save/fixtures/world_v2_pets.sav"
## The pets file with the journey won and the gifts of the 5d: the ruby and
## the Border Gem still to hand over.
const V2_VICTORY: String = "res://test/save/fixtures/world_v2_victory.sav"
const WORLD_SEED: int = 1234
const PLAYER_POSITION: Vector3 = Vector3(130.5, 45.25, 126.5)
## Blocks edited in the version 1 file: a small house and a dug hole.
const V1_EDITS: int = 69
## The saved world, the same in every fixture.
const WORLD_SHA256: String = "76b81094a321ee95e601fc770d9af20398179eadf6cedcfbbebb224486630e5e"
## Terrain of seed 1234 as the MVP generated it. Version 1 saves are rebuilt on it.
const V1_TERRAIN_SHA256: String = "15c8d6a671a187a476b4469837e4e906a3dfff60905d0d701e933e82b51676b5"


static func sha256(bytes: PackedByteArray) -> String:
	var context: HashingContext = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()
