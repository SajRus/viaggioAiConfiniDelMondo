class_name VictoryGifts
extends RefCounted

## The seven gems the player wins with the world-bearer (RF-37). Those that do
## not fit in the inventory wait, and come as soon as there is room.

## One bit per gem of [constant Altar.GEMS] still to hand over.
const ALL: int = (1 << 7) - 1

var pending: int = 0


## The world-bearer is defeated: every gem is due, and handed over now if it fits.
func grant_all(inventory: Inventory) -> void:
	pending = ALL
	deliver(inventory)


## Hands over the gems that fit in [param inventory].
func deliver(inventory: Inventory) -> void:
	if pending == 0:
		return
	for index: int in Altar.GEMS.size():
		if pending & (1 << index) and inventory.add(Altar.GEMS[index], 1) == 1:
			pending &= ~(1 << index)
