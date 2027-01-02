extends RefCounted
## Short-lived presentation history. Only resolved, manually made decisions
## count toward a streak. No access to strategy forecasts or saved profiles.
var pair := []
var side := ""
var pair_run := 0
var side_run := 0
var previous_round := 0
var last_line := -10
var line := ""
var manual_pair := false
var manual_side := false


func begin_round() -> void:
    manual_pair = false
    manual_side = false
    line = ""


func resolve(state: Dictionary) -> void:
    if state.phase != "resolved" or state.round <= previous_round:
        return
    previous_round = state.round
    var observed: Array = state.pairs[0]
    var withdrawn: String = state.result.withdrawn[0]
    pair_run = (pair_run + 1 if pair == observed else 1) if manual_pair else 0
    side_run = (side_run + 1 if side == withdrawn else 1) if manual_side else 0
    pair = observed.duplicate() if manual_pair else []
    side = withdrawn if manual_side else ""
    line = ""
    if previous_round - last_line < 5:
        return
    if pair_run == 3:
        line = "Three times. Same two hands."
    elif side_run == 4:
        line = "Four times you played the %s." % ("right" if side == "left" else "left")
    elif pair_run == 8:
        line = "Eight times. Still the same."
    if line:
        last_line = previous_round
