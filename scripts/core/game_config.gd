class_name GameConfig
extends RefCounted

## Viewport logic size (9:16 portrait)
const VIEWPORT_WIDTH := 540.0
const VIEWPORT_HEIGHT := 960.0

## Fixed physics constants
const FIXED_DT := 1.0 / 60.0
const GRAVITY := 1550.0

## One-finger drag & launch bounds
const DRAG_MIN_PX := 18.0
const DRAG_MAX_PX := 190.0
const LAUNCH_SPEED_MIN := 360.0
const LAUNCH_SPEED_MAX := 980.0
const LAUNCH_ANGLE_MIN_DEG := 22.0
const LAUNCH_ANGLE_MAX_DEG := 80.0

## Short trajectory preview (~30% initial arc)
const PREVIEW_TICKS := 22
const PREVIEW_DOT_STEP := 4

## World geometry (2D side-view)
const WATER_Y := 760.0
const PAD_Y_MIN := 360.0
const PAD_Y_MAX := 620.0
const PAD_WIDTH_START := 148.0
const PAD_WIDTH_SAFE := 120.0
const PAD_WIDTH_RISKY := 80.0

## Landing classification ratios (from pad center, relative to half-width)
const RATIO_PERFECT := 0.28
const RATIO_NORMAL := 0.80
const RATIO_EDGE_SAVE := 1.08

## Sinking timer (seconds) & warning phase thresholds
const SINK_DURATION_BASE := 3.0
const SINK_DURATION_MIN := 2.2
const WARN_PHASE_2_RATIO := 0.45
const WARN_PHASE_3_RATIO := 0.75

## Scoring & rewards
const PIXELS_PER_METER := 100.0
const FIREFLIES_PERFECT_BONUS := 1
const FIREFLIES_FAR_PAD_PICKUP := 2

## Save file path
const SAVE_PATH := "user://save_v1.json"
const SAVE_VERSION := 1
