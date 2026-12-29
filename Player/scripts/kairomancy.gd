class_name Kairomancy extends Node
# Holds the player's sand and ephemera, and runs the spells they pay for.
# Weapons earn them by hitting enemies, see "gives_resources" in damage_area.gd


#region / export variables
@export_group("Spells")
@export var bask : SpellData
@export var radiate : SpellData

@export_group("Sand")
@export var max_sand : float = 60.0

# For each enemy hit, so one swing through three enemies gives three times this
@export var sand_per_hit : float = 8.5

@export_group("Ephemera")
@export var max_ephemera : float = 60.0
@export var ephemera_per_hit : float = 8.5
#endregion


#region / standard variables
# Every spell that is running, and how many seconds each one has left
var active_spells : Dictionary[SpellData, float] = {}

var sand : float = 0.0 :
	set(value):
		sand = clampf(value, 0, max_sand)
		Messages.player_sand_changed.emit(sand, max_sand, sand_locked)

var ephemera : float = 0.0 :
	set(value):
		ephemera = clampf(value, 0, max_ephemera)
		Messages.player_ephemera_changed.emit(ephemera, max_ephemera, ephemera_locked)

# True while a spell is using that resource, so it can't be gained or spent
var sand_locked : bool = false :
	set(value):
		sand_locked = value
		Messages.player_sand_changed.emit(sand, max_sand, sand_locked)

var ephemera_locked : bool = false :
	set(value):
		ephemera_locked = value
		Messages.player_ephemera_changed.emit(ephemera, max_ephemera, ephemera_locked)
#endregion


#region / on-ready variables
@onready var player: Player = get_parent()

# Only the player's sword, so cannon shots and spikes never give anything
@onready var attack_area: AttackArea = $"../AttackArea"
@onready var weapons: PlayerWeapons = %PlayerWeapons
#endregion


func _ready() -> void:
	# A level's extra player gets deleted (see player.gd), so it can't change the HUD
	if(get_tree().get_first_node_in_group("Player") != get_parent()):
		return

	# Setting them tells the HUD, so a new game doesn't show the last one's amounts
	sand = 0
	ephemera = 0

	attack_area.hit_landed.connect(_on_hit_landed)


func _physics_process(delta : float) -> void:
	if(active_spells.is_empty()):
		return

	if(player.hp <= 0):
		stop_spells()
		return

	# keys() is a copy, so spells can be removed during the loop
	for spell in active_spells.keys():
		run_spell(spell, delta)


# Returns false if the player can't pay for it, or something it needs is in use
func cast(spell : SpellData) -> bool:
	if(player.hp <= 0 || !can_spend(spell.sand_cost, spell.ephemera_cost)):
		return false

	active_spells[spell] = spell.duration

	if(spell.sand_cost > 0):
		sand_locked = true

	if(spell.ephemera_cost > 0):
		ephemera_locked = true

	return true


func run_spell(spell : SpellData, delta : float) -> void:
	# The last step can be shorter, so the spell never costs or heals too much
	var time : float = minf(delta, active_spells[spell])

	# How much of the whole spell happens in this step
	var part : float = time / spell.duration

	if(spell.sand_cost > 0):
		sand -= spell.sand_cost * part

	if(spell.ephemera_cost > 0):
		ephemera -= spell.ephemera_cost * part

	if(spell.heal_percent > 0):
		player.hp += player.max_hp * spell.heal_percent * part

	active_spells[spell] -= time
	if(active_spells[spell] <= 0):
		stop_spell(spell)


func stop_spell(spell : SpellData) -> void:
	active_spells.erase(spell)

	if(spell.sand_cost > 0):
		sand_locked = false

	if(spell.ephemera_cost > 0):
		ephemera_locked = false


func stop_spells() -> void:
	for spell in active_spells.keys():
		stop_spell(spell)


# 1 = normal damage. Read at the start of every swing (see player_weapons.gd)
func get_damage_multiplier() -> float:
	var multiplier : float = 1.0
	for spell in active_spells:
		multiplier += spell.extra_damage

	return multiplier


func gain_sand(amount : float) -> void:
	if(sand_locked):
		return

	sand += amount


func gain_ephemera(amount : float) -> void:
	if(ephemera_locked):
		return

	ephemera += amount


# A cost of 0 means the spell doesn't use that resource, so its lock doesn't matter
func can_spend(sand_cost : float, ephemera_cost : float) -> bool:
	if(sand_cost > 0 && (sand_locked || sand < sand_cost)):
		return false

	if(ephemera_cost > 0 && (ephemera_locked || ephemera < ephemera_cost)):
		return false

	return true


# Runs once for every target the swing hits, so more enemies give more
func _on_hit_landed(damage_area : DamageArea) -> void:
	if(!damage_area.gives_resources):
		return

	if(weapons.swing_slot == PlayerWeapons.Slot.SAND):
		gain_sand(sand_per_hit)
	else:
		gain_ephemera(ephemera_per_hit)
