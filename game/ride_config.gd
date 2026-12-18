extends Resource

const TICKS_PER_SECOND: int = 60
const STEP: float = 1.0 / TICKS_PER_SECOND

@export var starting_speed: float = 45.0
@export var starting_height: float = 0.53
@export var starting_gap: float = 0.32
@export var drop_power: float = 24.0
@export var climb_cost: float = 18.0
@export var drag: float = 3.2
@export var pocket_push: float = 11.5
@export var climb_rate: float = 0.33
@export var drop_rate: float = 0.29
@export var speed_to_gap: float = 0.0032
@export var safe_line_grace: float = 0.72
@export var carve_speed: float = 30.0
@export var snap_speed: float = 45.0
@export var barrel_speed: float = 55.0
@export var carve_cost: float = 20.0
@export var snap_cost: float = 25.0
@export var barrel_hold: float = 0.7
@export var move_cooldown: float = 0.46
