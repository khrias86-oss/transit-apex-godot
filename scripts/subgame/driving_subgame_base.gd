class_name DrivingSubGameBase
extends Node

# ==============================================================================
# TRANSIT APEX — Extensible Direct-Driving Sub-Game Plugin Architecture
# ==============================================================================
# Any future specialized simulator (Realistic Train Cab Sim, Highway Truck Sim,
# Container Ship Bridge Sim, Jet Cockpit Flight Sim, Hyperloop Telemetry Pod)
# simply extends DrivingSubGameBase and implements start_session / stop_session!

signal session_started(vehicle_data: Dictionary)
signal session_telemetry(telemetry: Dictionary)
signal session_completed(result: Dictionary)

var is_active: bool = false
var active_vehicle: Dictionary = {}
var active_route: Dictionary = {}

func get_plugin_id() -> String:
	return "base_driving_plugin"

func supports_mode(_mode: String) -> bool:
	return true

func start_session(_vehicle: Dictionary, _route: Dictionary, _curve: LanePath, _camera: Camera3D) -> void:
	is_active = true
	active_vehicle = _vehicle
	active_route = _route
	session_started.emit(_vehicle)

func set_throttle(_val: float) -> void:
	pass

func set_brake(_val: float) -> void:
	pass

func trigger_horn() -> void:
	pass

func finish_and_exit() -> void:
	is_active = false
