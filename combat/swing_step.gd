class_name SwingStep
extends Resource
## One swing of a staff combo. A mage's combo is a list of these on its StaffSwing.

## The animation for rigged mages.
@export var move: StringName = &"swing_1"
@export var damage := 1
@export var reach := 2.0
@export_range(0.0, 180.0) var half_angle_degrees := 75.0
## Light enough and the target stays in reach of the next swing. Below 0 pulls it in.
@export var push := 2.0
@export var lift := 1.0
## From the button press to the hit.
@export var windup := 0.08
## Until the next swing can start.
@export var cooldown := 0.3
## Speed of the small step toward a target. No target, no step, so swinging can't walk off a ledge.
@export var lunge := 3.0
## Seconds the body takes to whirl round once. 0 for a swing without a whirl.
@export var whirl := 0.0
## Real seconds the game freezes on a hit.
@export var hit_pause := 0.05

@export_group("Simple staff")
## Where the staff swings from and to, for mages without a rig.
@export var staff_from := Vector3.ZERO
@export var staff_to := Vector3.ZERO
