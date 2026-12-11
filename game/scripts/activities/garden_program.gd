extends RefCounted
## Bounded in-game commands. Programs never execute engine or system code.

const PUZZLES = [
 {
  "id":"first_bloom", "name":"First bloom", "rows":["~LL"], "target":9,
  "goal":"Harvest both lilies beside the spring.",
  "hints":["Pondbot starts with an empty tank. The blue tile under it is a spring.",
           "Try fill() as your first line, then Step to see what changes. A watered lily needs another action before it is ripe."],
 },
 {
  "id":"around_the_stones", "name":"Around the stones", "rows":["~.L#", "##.L", "..L."], "target":16,
  "goal":"Reach and harvest the three lilies between the stones.",
  "hints":["A stone blocks a hop, but Pondbot can cross a plot after gathering its lily.",
           "Trace a walkable route between the plots. Check the movement on its own before you add the growing actions."],
 },
 {
  "id":"a_second_drink", "name":"A second drink", "rows":["~.H.", "##.#", ".HL."], "target":21,
  "goal":"Harvest all three lilies, including two that need extra water.",
  "hints":["Check how many drinks the double lilies ask for. The tank holds only three.",
           "Plan where Pondbot can refill. Water stays in the soil while you make a trip back to the spring."],
 },
 {
  "id":"twin_terraces", "name":"Twin terraces", "unlock_lilies":2, "rows":[".##", "~LL", "~LL"], "target":19,
  "goal":"Harvest the four lilies on the twin terraces.",
  "hints":["Look for work that repeats within a terrace and work that repeats between terraces.",
           "Try writing a function for one terrace. Think about where Pondbot should be when it returns."],
 },
 {
  "id":"reedbank_loop", "name":"Reedbank loop", "unlock_lilies":2, "rows":["~.H#", ".#..", "L#.L", ".H.."], "target":28,
  "goal":"Harvest four lilies scattered around the reedbank.",
  "hints":["Count water doses before committing to a trip around the rocks.",
           "Look for pairs of plants that fit in one tank. Consider whether you can move while a watered plot ripens."],
 },
 {
  "id":"stone_spillway", "name":"Stone spillway", "unlock_lilies":2, "rows":[".###","~LHL",".###","~LHL"], "target":36,
  "goal":"Harvest both beds along the spillway, six lilies in all.",
  "hints":["One bed needs four doses, which is more than Pondbot can carry.",
           "Separate the job of finishing a ripe plant from the route that keeps the tank supplied."],
 },
 {
  "id":"patchwork_beds", "name":"Patchwork beds", "unlock_lilies":8, "rows":["~L.H",".###","~.HL"], "target":26,
  "goal":"Harvest all four lilies among the empty plots.",
  "hints":["Walking across the two beds is similar. The plants underfoot can be different.",
           "Use the crop tests to decide which actions belong on the current tile. Try your plant routine on one bed first."],
 },
 {
  "id":"forked_banks", "name":"Forked banks", "unlock_lilies":8, "rows":["~.L#",".###","~#H#","...#"], "target":20,
  "goal":"Harvest the two lilies on banks with different paths.",
  "hints":["The same hop can work at one spring and fail at the other.",
           "A direction check like clear(east) can help a route function decide whether to take a detour."],
 },
 {
  "id":"lantern_rows", "name":"Lantern rows", "unlock_lilies":8, "rows":["~.L.L",".####","~.H##"], "target":22,
  "goal":"Harvest three lilies across a short row and a long row.",
  "hints":["The rows have different lengths. Find a condition that tells you when a row ends.",
           "A while loop can stop when the path closes. Keep the walking rule separate from the plant checks."],
 },
 {
  "id":"spring_relay", "name":"Spring relay", "unlock_lilies":8, "rows":["~LHL.",".####","~.HL."], "target":35,
  "goal":"Harvest all five lilies with refills along the spring column.",
  "hints":["The larger bed alone needs more than one tankful.",
           "Before continuing a sweep, check both the path and the water level. Use crop tests when revisiting worked ground."],
 },
 {
  "id":"side_channels", "name":"Side channels", "unlock_lilies":18, "rows":["##L#L","~....","#L#L#"], "target":31,
  "goal":"Harvest four lilies tucked beside the center path.",
  "hints":["The center path is a useful place to look for side plots.",
           "Pass a direction to lily() to inspect a neighboring plot before you leave the path."],
 },
 {
  "id":"compass_banks", "name":"Compass banks", "unlock_lilies":18, "rows":["L####","..~..","####H"], "target":17,
  "goal":"Harvest the lilies on opposite sides of the spring.",
  "hints":["The two paths share a shape but face different directions.",
           "Try passing directions into a function so the same idea works on both sides."],
 },
 {
  "id":"low_water_row", "name":"Low water row", "unlock_lilies":18, "rows":["~LLHL"], "target":25,
  "goal":"Harvest the four lilies despite the small tank.",
  "hints":["The water supply can run out halfway through a plot.",
           "Separate skipping an already tended plot from ending a sweep that needs a refill. Python has continue and return for those choices."],
 },
 {
  "id":"nursery_beds", "name":"Nursery beds", "unlock_lilies":26, "rows":["~B.BL"], "target":16,
  "goal":"Raise and harvest the two empty beds and the lily already planted.",
  "hints":["The brown tiles are prepared beds, and the bare path is just a path.",
           "Use empty_bed() to find a place for plant(). An already planted lily does not need that step."],
 },
 {
  "id":"switchback_beds", "name":"Switchback beds", "unlock_lilies":26, "target":36,
  "rows":["#L##H", "#.##.", "..~..", ".##.#", "H##L#"],
  "goal":"Harvest all four lilies reached by the spurs off the causeway.",
  "hints":["From the causeway, different stops lead to plots on different sides. Each spur is two hops deep.",
           "A loop index or position reading can help choose a direction. Try sharing one function for visiting a spur and returning."],
 },
 {
  "id":"paired_springs", "name":"Paired springs", "unlock_lilies":36, "target":24,
  "rows":["~LB..", ".###.", "~BH.."],
  "goal":"Raise and harvest four lilies across two beds with separate springs.",
  "hints":["The two banks have different mixes of seedbeds and lilies. Check their water needs separately.",
           "A hop or another growing action can give a watered lily time to ripen. Look for useful work while you wait."],
 },
 {
  "id":"spur_survey", "name":"Spur survey", "unlock_lilies":42, "target":31,
  "rows":["#L#B#", "~....", "##H#L"],
  "goal":"Raise and harvest four plots branching from the footpath.",
  "hints":["A side plot might be empty or already planted. Look ahead before leaving the path.",
           "Try one function for a side trip. Give it directions for leaving the path and getting back."],
 },
 {
  "id":"causeway_circuit", "name":"Causeway circuit", "unlock_lilies":48, "target":41,
  "rows":[".HL~.", ".###.", "L...B", ".###.", ".~BH."],
  "goal":"Raise and harvest six lilies across both banks and the middle causeway.",
  "hints":["The springs sit at opposite ends of the garden. Decide which plots belong to each tankful.",
           "Separate movement between beds from tending a plot. A function can handle empty beds, doubles and plants that are already ripe."],
 },
]
const OPEN_NURSERY := {
 "id":"open_nursery", "name":"Open nursery", "unlock_lilies":26, "practice":true,
 "rows":[".BB","~..",".BB"],
 "goal":"Keep the four seedbeds producing new harvests.",
 "hints":["A harvested seedbed is ready for another planting.",
          "Try automating one bed from planting to gathering. Then ask how the program can get back to a spring and repeat."],
}
const WILLOW_NURSERY := {
 "id":"willow_nursery", "name":"Willow nursery", "practice":true,
 "rows":[".BBB","~...",".B.B"],
 "goal":"Keep harvesting from both banks around the gap in the south row.",
 "hints":["Which positions along the center path line up with beds?",
          "Before attempting to plant, look for an empty bed. Plan a refill if a single tank cannot cover the beds you chose."],
}
const LOTUS_MARSH := {
 "id":"lotus_marsh", "name":"Lotus marsh", "practice":true,
 "rows":[".XB.","~...",".BX."],
 "goal":"Farm both lotuses and lilies to reach the harvest target.",
 "hints":["A lotus needs two doses and earns three nursery lilies when gathered.",
          "A lotus needs three more actions after its final watering. See what work you can do at another crop during that time."],
}
const STONE_RING_NURSERY := {
 "id":"stone_ring_nursery", "name":"Stone ring nursery", "practice":true,
 "rows":["BXXB#", "....~", ".###.", "~....", "#BXXB"],
 "goal":"Automate repeated harvests around the ring of beds.",
 "hints":["Each bank needs a full reservoir. There are two springs around the ring.",
          "Consider letting crops ripen while Pondbot visits the opposite bank. Use crop tests so the next lap can harvest and replant."],
}
const ALDER_CROSSING := {
 "id":"alder_crossing", "name":"Alder Crossing", "practice":true,
 "rows":[".BXX#", "~...B", "##.#.", "...~.", "BXB##"],
 "goal":"Keep the two banks productive through repeated crossings.",
 "hints":["The banks have different shapes and need different amounts of water.",
          "Try making a route that starts and ends at a spring. Use your position to decide which bank to handle next."],
}
const POND_CAMPAIGN := {
 "id":"pond_campaign", "name":"Pond campaign", "practice":true, "campaign":true,
 "rows":["~R"],
 "goal":"Gather reeds to fund a larger garden.",
 "hints":["The reed east of the spring starts ripe. It grows back after two more actions.",
          "Check ripe() before gathering. A loop can wait while the reed grows."],
}
const GARDENS := PUZZLES + [OPEN_NURSERY, WILLOW_NURSERY, LOTUS_MARSH, STONE_RING_NURSERY, ALDER_CROSSING, POND_CAMPAIGN]
const DIRECTIONS = {"north":Vector2i(0,-1), "east":Vector2i(1,0), "south":Vector2i(0,1), "west":Vector2i(-1,0)}
const CONDITIONS := ["always", "spring", "has_water", "empty_bed", "lily", "thirsty", "growing", "ripe", "has_reach_tool", "has_harvest_hook"]
const NUMERIC_SENSORS := ["water_level", "tank_capacity", "row", "column", "harvest_count", "action_count", "harvest_target"]
const COMPARISONS := ["<", "<=", "==", "!=", ">=", ">"]
const NEIGHBOR_ACTIONS := ["plant", "water", "gather"]
const LOTUS_BED := "X"
const REED_PLOT := "R"
const ROOT_BED := "T"
const MARSHROOT := "marshroot"
const WATERMINT := "watermint"
const CAMPAIGN_CROPS := {
 MARSHROOT:{"name":"Marshroot", "reeds":1, "water":2, "ripen":1},
 WATERMINT:{"name":"Watermint", "reeds":2, "water":1, "ripen":2},
}
const SEEDBEDS := ["B", LOTUS_BED, ROOT_BED]
const PLOT_DOSES := {"B":1, "L":1, "H":2, LOTUS_BED:2, REED_PLOT:0, ROOT_BED:CAMPAIGN_CROPS[MARSHROOT].water}
const EMPTY_BED := "Empty bed"
const UNTILLED_SOIL := "Untilled soil"
const CAMPAIGN_FIELD := ["~R.", ".T."]
const CAMPAIGN_BANK_FIELD := ["~R..", ".T.T"]
const REED_CELL := Vector2i(1, 0)
const ROOT_CELL := Vector2i(1, 1)
const BANK_ROOT_CELL := Vector2i(3, 1)
const EXPANSION_COST := 3
const EXPANSION := "expansion"
const CISTERN := "cistern"
const EAST_BANK := "east_bank"
const CISTERN_CAPACITY := 5
const CAMPAIGN_RESEARCH := {
 CISTERN:{"name":"Cistern", "cost":2, "effect":"Fill at the spring for %d doses." % CISTERN_CAPACITY},
 EAST_BANK:{"name":"East bank", "cost":3, "effect":"Open a second bed and unlock watermint."},
}
const CAPACITY = 3
const RESERVOIR_CAPACITY := 6
const DEFAULT_HARVEST_TARGET := 32
const MAX_HARVEST_TARGET := 999
const MAX_STEPS = 256
const MAX_WHILE_ITERATIONS := 16
const MAX_FOR_ITERATIONS := 16
const MAX_COMPUTATION_STEPS := MAX_STEPS * MAX_WHILE_ITERATIONS
const MIN_VALUE := -2147483648
const MAX_VALUE := 2147483647
const MAX_OUTPUT_MESSAGES := 32
const MAX_OUTPUT_LENGTH := 1024
const PYTHON_COMPILER := "res://scripts/activities/garden_python.py"
var rows: Array = []
var plants: Dictionary = {}
var practice := false
var campaign := false
var campaign_expanded := false
var research: Array[String] = []
var reeds := 0
var marshroots := 0
var watermint := 0
var cell := Vector2i.ZERO
var tank := 0
var water_capacity := CAPACITY
var reach_tool := false
var harvest_hook := false
var turn := 0
var harvested := 0
var starting_turn := 0
var starting_harvest := 0
var run_water_used := 0
var run_fills := 0
var harvest_target := DEFAULT_HARVEST_TARGET
var runtime_error := ""
var runtime_error_line := -1
var loop_entries: Dictionary = {}
var output: Array[Dictionary] = []
var variables: Dictionary = {}
var local_frames: Array[Dictionary] = []
var call_revision := 0
var variable_revision := 0
var track_variable_sources := false
var variable_sources: Dictionary = {}
var module_revision := 0

static func _instruction_count(instructions: Array) -> int:
 # A scope used only to track a call does not consume the program's instruction budget.
 var count := 0
 for instruction: Dictionary in instructions:
  if not instruction.has("debug_boundary"):
   count += 1
 return count

static func compile(source: String, case_sensitive := false, details: Dictionary = {}, track_calls := false) -> Dictionary:
 if source.length() > 8192:
  return {"error":"Programs can contain up to 8,192 characters.", "line":0}
 var blocks: Array[Dictionary] = [{"steps":[]}]
 var routines: Dictionary = {}
 var parameters := PackedStringArray()
 var lines := source.split("\n")
 for index in lines.size():
  var text := lines[index].get_slice("#", 0).strip_edges().replace("\t", " ")
  if not case_sensitive:
   text = text.to_lower()
  var words := text.split(" ", false)
  if words.is_empty():
   continue
  var command := words[0]
  var detail: Dictionary = details.get(str(index), {})
  if command == "routine":
   if blocks.size() != 1:
    return _error(index, "Define routines at the top level of the program.")
   if words.size() < 2 or not words[1].is_valid_ascii_identifier():
    return _error(index, "Use routine NAME with letters, digits, or underscores. Start the name with a letter or underscore.")
   if routines.has(words[1]):
    return _error(index, "Routine %s is already defined." % words[1])
   var value_parameters: Dictionary = detail.get("value_parameters", {})
   var direction_parameters := PackedStringArray()
   for parameter in words.slice(2):
    if not parameter.is_valid_ascii_identifier() or DIRECTIONS.has(parameter) or parameter in ["not", "and", "or"]:
     return _error(index, "Use a parameter name like heading or return_path.")
    if parameter in parameters:
     return _error(index, "Parameter %s is already listed." % parameter)
    parameters.append(parameter)
    if not value_parameters.has(parameter):
     direction_parameters.append(parameter)
   blocks.append({"steps":[], "routine":words[1], "line":index, "local_scope":detail.get("local_scope", false),
                  "parameters":parameters, "value_parameters":value_parameters})
   parameters = direction_parameters
   continue
  if command in ["repeat", "if", "while"] or (command == "for" and detail.has("range")):
   var block_limit := 6 if blocks.size() > 1 and blocks[1].has("routine") else 5
   if blocks.size() >= block_limit:
    return _error(index, "Nest up to four condition and loop blocks.")
   if command == "repeat":
    if words.size() != 2 or not words[1].is_valid_int() or int(words[1]) not in range(1, 17):
     return _error(index, "Use repeat 1–16.")
    blocks.append({"steps":[], "times":int(words[1]), "line":index})
   elif command == "for":
    blocks.append({"steps":[], "range":detail.range, "line":index, "loop":true})
   else:
    var test: Variant = detail.get("test")
    if test == null:
     var expression := _parse_condition(words.slice(1), parameters)
     if expression.has("error"):
      return _error(index, expression.error)
     test = expression.clauses
    blocks.append({"steps":[], "test":test, "line":index, "loop":command == "while"})
   continue
  if command == "else":
   if words.size() != 1:
    return _error(index, "Put else on its own line.")
   var branch: Dictionary = blocks.back()
   if not branch.has("test") or branch.loop or branch.has("then_steps"):
    return _error(index, "Use one else inside an if block.")
   if branch.steps.is_empty():
    return _error(branch.line, "Add at least one command before else.")
   branch.then_steps = branch.steps
   branch.steps = []
   branch.else_line = index
   continue
  if command == "end" and words.size() == 1:
   if blocks.size() == 1:
    return _error(index, "There is no block to close.")
   var inner: Dictionary = blocks.pop_back()
   if inner.has("routine"):
    if inner.steps.is_empty():
     return _error(inner.line, "Add at least one action to this routine.")
    var returns_value := _resolve_returns(inner.steps)
    routines[inner.routine] = {"steps":inner.steps, "parameters":inner.parameters,
                              "value_parameters":inner.value_parameters, "scope":inner.local_scope or returns_value}
    parameters = PackedStringArray()
    continue
   var outer: Array = blocks.back().steps
   if inner.has("test") or inner.has("range"):
    var has_else := inner.has("then_steps")
    var is_loop: bool = inner.loop
    var kind := "for" if inner.has("range") else ("while" if is_loop else "if")
    if inner.steps.is_empty():
     if has_else:
      return _error(inner.else_line, "Add at least one command after else.")
     return _error(inner.line, "Add at least one command inside this %s block." % kind)
    var then_steps: Array = inner.get("then_steps", inner.steps)
    var else_steps: Array = inner.steps if has_else else []
    var skip := then_steps.size() + int(has_else or is_loop)
    var count := _instruction_count(outer) + 1 + _instruction_count(then_steps) + int(has_else or is_loop) + _instruction_count(else_steps)
    if count > MAX_STEPS:
     return _error(index, "This %s block exceeds the 256-instruction limit." % kind)
    # Relative jumps still work when a repeat or routine copies these instructions.
    var header := {"skip":skip, "line":inner.line}
    if inner.has("range"):
     header.range = inner.range
    else:
     header.test = inner.test
     header.loop = is_loop
    outer.append(header)
    if is_loop:
     _append_loop_body(outer, then_steps, outer.size() + skip, true)
     outer.append({"back":skip, "line":inner.line})
    else:
     outer.append_array(then_steps)
     if has_else:
      outer.append({"skip":else_steps.size(), "line":inner.else_line})
      outer.append_array(else_steps)
    continue
   var loop_end: int = outer.size() + inner.steps.size() * inner.times
   if _instruction_count(outer) + _instruction_count(inner.steps) * int(inner.times) > MAX_STEPS:
    return _error(index, "This loop expands beyond 256 instructions.")
   for count in inner.times:
    _append_loop_body(outer, inner.steps, loop_end)
   continue
  var steps: Array = blocks.back().steps
  if command == "call":
   if words.size() < 2 or not words[1].is_valid_ascii_identifier():
    return _error(index, "Use call NAME with a routine name.")
   if not routines.has(words[1]):
    return _error(index, "Define routine %s before calling it." % words[1])
   var routine: Dictionary = routines[words[1]]
   var targets: PackedStringArray = routine.parameters
   var arguments := words.slice(2)
   if arguments.size() != targets.size():
    var unit := "argument" if targets.size() == 1 else "arguments"
    var kind := " direction" if routine.value_parameters.is_empty() else ""
    return _error(index, "Routine %s expects %d%s %s." % [words[1], targets.size(), kind, unit])
   var capture: Dictionary = detail.get("capture", {})
   var keeps_scope: bool = routine.scope or not capture.is_empty()
   if _instruction_count(steps) + _instruction_count(routine.steps) + 2 * int(keeps_scope) > MAX_STEPS:
    return _error(index, "This call expands the program beyond 256 instructions.")
   var bindings: Dictionary = {}
   var value_args: Dictionary = detail.get("value_args", {})
   var inputs: Array[Dictionary] = []
   for argument_index in arguments.size():
    var parameter := targets[argument_index]
    if routine.value_parameters.has(parameter):
     var key := str(argument_index)
     if not value_args.has(key):
      return _error(index, "Supply a value for parameter %s." % parameter)
     inputs.append({"name":parameter, "kind":routine.value_parameters[parameter], "value":value_args[key]})
     continue
    var argument := arguments[argument_index]
    if not _is_direction(argument, parameters):
     return _error(index, "Argument %s needs a compass direction or a routine parameter." % parameter)
    bindings[parameter] = argument
   var debug_scope := track_calls and not keeps_scope
   if keeps_scope or debug_scope:
    var enter := {"enter_scope":words[1], "inputs":inputs, "line":index}
    if debug_scope:
     enter.debug_boundary = true
    steps.append(enter)
   steps.append_array(_bind_directions(routine.steps, bindings))
   if keeps_scope or debug_scope:
    var leave := {"leave_scope":true, "capture":capture, "line":index}
    if debug_scope:
     leave.debug_boundary = true
    steps.append(leave)
   continue
  var instruction := {"command":command, "direction":"", "line":index}
  if (command == "diagnostic" and detail.has("output")) or (command == "assign" and detail.has("assign")):
   instruction = detail.merged({"line":index})
  elif command == "hop":
   if words.size() != 2 or not _is_direction(words[1], parameters):
    return _error(index, "Use hop with north, east, south, west, or a routine parameter.")
   instruction.direction = words[1]
  elif command in NEIGHBOR_ACTIONS and words.size() == 2:
   if not _is_direction(words[1], parameters):
    return _error(index, "Use a compass direction or a routine parameter with %s." % command)
   instruction.direction = words[1]
  elif command == "buy_research" and words.size() == 1 and detail.has("research_id"):
   instruction.research_id = detail.research_id
  elif command == "plant" and words.size() == 1 and detail.has("crop_id"):
   instruction.crop_id = detail.crop_id
  elif command in ["break", "continue"]:
   if words.size() != 1 or not blocks.any(func(block): return block.has("times") or block.get("loop", false)):
    return _error(index, "Put %s on its own line inside a loop." % command)
   instruction = {"loop_control":command, "line":index}
  elif command == "return" and detail.has("return"):
   if blocks.size() < 2 or not blocks[1].has("routine"):
    return _error(index, "Use return inside a function.")
   instruction = detail.merged({"line":index})
  elif words.size() != 1 or command not in ["fill", "plant", "water", "wait", "gather", "till"]:
   return _error(index, "Use hop, fill, till, plant, water, wait, gather, repeat, routine, call, if, while, break, or continue.")
  if _instruction_count(steps) >= MAX_STEPS:
   return _error(index, "Programs can contain up to 256 instructions after expansion.")
  steps.append(instruction)
 if blocks.size() > 1:
  var unclosed: Dictionary = blocks.back()
  var kind := "routine" if unclosed.has("routine") else "repeat block"
  if unclosed.has("test"):
   kind = "while block" if unclosed.loop else "if block"
  elif unclosed.has("range"):
   kind = "for block"
  return _error(unclosed.line, "Close this %s with end." % kind)
 if blocks[0].steps.is_empty():
  return _error(0, "Add at least one action.")
 return {"steps":blocks[0].steps}

static func compile_python(source: String) -> Dictionary:
 if source.length() > 8192:
  return _error(0, "Programs can contain up to 8,192 characters.")
 var compiler := ProjectSettings.globalize_path(PYTHON_COMPILER)
 var python := OS.get_environment("FROG_GARDEN_PYTHON")
 if OS.has_feature("frog_portable"):
  var runtime := OS.get_executable_path().get_base_dir().path_join("runtime")
  compiler = runtime.path_join("garden_python.py")
  if python.is_empty():
   python = runtime.path_join("python.exe")
 if not FileAccess.file_exists(compiler):
  return _error(0, "The garden Python compiler is missing from this installation.")
 var temporary := FileAccess.create_temp(FileAccess.WRITE, "frog-garden", "py", true)
 if temporary == null:
  return _error(0, "Could not prepare this draft for Python.")
 var draft_path := temporary.get_path_absolute()
 temporary.store_string(source)
 var write_error := temporary.get_error()
 temporary.close()
 if write_error != OK:
  DirAccess.remove_absolute(draft_path)
  return _error(0, "Could not prepare this draft for Python.")
 if python.is_empty():
  python = "python.exe" if OS.get_name() == "Windows" else "python3"
 var output: Array = []
 var status := OS.execute(python, ["-I", "-S", compiler, draft_path], output)
 DirAccess.remove_absolute(draft_path)
 if status != 0 or output.is_empty():
  return _error(0, "Could not start the garden compiler. Put Python 3.10 or newer on PATH.")
 var lowered: Variant = JSON.parse_string(output[0])
 if not lowered is Dictionary:
  return _error(0, "The Python compiler returned an unreadable result.")
 if lowered.has("error"):
  return _error(int(lowered.line), lowered.error)
 var locations: Array = lowered.lines
 var result := compile(lowered.source, true, lowered.get("details", {}), true)
 if result.has("error"):
  var index: int = result.line
  var message: String = result.error.trim_prefix("Line %d · " % (index + 1))
  return _error(int(locations[index]) if index < locations.size() else 0, message)
 # Repeat copies can share an instruction. Remap its source line on a fresh copy.
 for index in result.steps.size():
  var instruction: Dictionary = result.steps[index].duplicate()
  instruction.line = int(locations[instruction.line])
  result.steps[index] = instruction
 return result

static func _resolve_returns(body: Array) -> bool:
 var returns_value := false
 for index in body.size():
  var instruction: Dictionary = body[index]
  if instruction.has("return"):
   # Relative bounds keep the return inside its own call when the body is copied.
   var resolved := {"from_start":index, "return_offset":body.size() - index, "line":instruction.line}
   if instruction.has("value"):
    resolved.value = instruction.value
    returns_value = true
   body[index] = resolved
 return returns_value

static func _append_loop_body(outer: Array, body: Array, loop_end: int, has_loop_header := false) -> void:
 var start := outer.size()
 for instruction: Dictionary in body:
  if not instruction.has("loop_control"):
   outer.append(instruction)
   continue
  # Continue reaches the next repeat copy or the loop's back edge.
  var leaving: bool = instruction.loop_control == "break"
  var destination := loop_end if leaving else start + body.size()
  var jump := {"skip":destination - outer.size() - 1, "line":instruction.line}
  if leaving and has_loop_header:
   jump.leave_loop = outer.size() - start + 1
  outer.append(jump)

static func _is_direction(word: String, parameters: PackedStringArray) -> bool:
 return DIRECTIONS.has(word) or word in parameters

static func _bind_directions(instructions: Array, bindings: Dictionary) -> Array:
 if bindings.is_empty():
  return instructions
 # Each call gets independent directions while retaining source lines and relative jumps.
 var expanded: Array[Dictionary] = []
 for original: Dictionary in instructions:
  var instruction := original.duplicate(true)
  if instruction.has("direction"):
   instruction.direction = bindings.get(instruction.direction, instruction.direction)
  elif instruction.has("test"):
   if instruction.test is Dictionary:
    _bind_expression(instruction.test, bindings)
   else:
    for clause: Array in instruction.test:
     for test: Dictionary in clause:
      _bind_expression(test, bindings)
  elif instruction.has("output"):
   for value: Dictionary in instruction.output:
    _bind_expression(value, bindings)
  elif instruction.has("range"):
   _bind_expression(instruction.range, bindings)
  elif instruction.has("inputs"):
   for input: Dictionary in instruction.inputs:
    _bind_expression(input.value, bindings)
  elif instruction.has("value"):
   _bind_expression(instruction.value, bindings)
  expanded.append(instruction)
 return expanded

static func _bind_expression(value: Dictionary, bindings: Dictionary) -> void:
 if value.has("direction"):
  value.direction = bindings.get(value.direction, value.direction)
 for child: Dictionary in value.get("args", []):
  _bind_expression(child, bindings)

static func _is_numeric_operand(word: String) -> bool:
 return word in NUMERIC_SENSORS or (word.length() <= 11 and word.is_valid_int() and int(word) >= MIN_VALUE and int(word) <= MAX_VALUE)

static func _parse_condition(words: PackedStringArray, parameters: PackedStringArray) -> Dictionary:
 # Each clause is a group of AND tests. Any matching clause satisfies the expression.
 var clauses: Array[Array] = []
 var clause: Array[Dictionary] = []
 var index := 0
 while index < words.size():
  var negated := words[index] == "not"
  index += int(negated)
  if index == words.size():
   break
  var condition := words[index]
  index += 1
  if condition in NUMERIC_SENSORS or condition.is_valid_int():
   if not _is_numeric_operand(condition) or index + 1 >= words.size() or words[index] not in COMPARISONS or not _is_numeric_operand(words[index + 1]):
    return {"error":"Compare whole numbers or numeric readings. Try water_level >= 2."}
   clause.append({"left":condition, "comparison":words[index], "right":words[index + 1], "negated":negated})
   index += 2
  else:
   var direction := ""
   if condition == "clear":
    if index == words.size() or not _is_direction(words[index], parameters):
     return {"error":"Use clear with north, south, east, west, or a routine parameter."}
    direction = words[index]
    index += 1
   elif condition not in CONDITIONS:
    return {"error":"Expected a condition. Try spring, has_water, empty_bed, lily north, thirsty, growing, ripe, or clear east."}
   elif index < words.size() and _is_direction(words[index], parameters):
    if condition == "has_water":
     return {"error":"Use has_water without a direction. It checks Pondbot's tank."}
    if condition in ["has_reach_tool", "has_harvest_hook"]:
     return {"error":"Use %s without a direction." % condition}
    if condition == "always":
     return {"error":"Use always without a direction."}
    direction = words[index]
    index += 1
   clause.append({"condition":condition, "direction":direction, "negated":negated})
  if index == words.size():
   clauses.append(clause)
   return {"clauses":clauses}
  match words[index]:
   "and":
    pass
   "or":
    clauses.append(clause)
    clause = []
   _:
    return {"error":"Join conditions with 'and' or 'or'."}
  index += 1
 return {"error":"Expected a condition. Try thirsty or not has_water."}

static func _error(line: int, message: String) -> Dictionary:
 return {"error":"Line %d · %s" % [line + 1, message], "line":line}

static func puzzle_lilies(puzzle: Dictionary) -> int:
 var total := 0
 for row: String in puzzle.rows:
  for plot: String in PLOT_DOSES:
   total += row.count(plot)
 return total

func load_puzzle(index: int, has_reservoir := false, has_reach_tool := false, has_harvest_hook := false) -> void:
 var item: Dictionary = GARDENS[index]
 rows = item.rows
 practice = item.get("practice", false)
 campaign = item.get("campaign", false)
 campaign_expanded = false
 research.clear()
 reeds = 0
 marshroots = 0
 watermint = 0
 plants.clear()
 tank = 0
 configure_nursery_tools(has_reservoir, has_reach_tool, has_harvest_hook)
 turn = 0
 harvested = 0
 reset_program()
 for y in rows.size():
  for x in rows[y].length():
   var location := Vector2i(x, y)
   var plot := tile(location)
   if plot == "~":
    cell = location
   elif PLOT_DOSES.has(plot):
    var planted := plot not in SEEDBEDS
    plants[location] = {"need":PLOT_DOSES[plot] if planted else 0, "ready":0 if plot == REED_PLOT else -1, "harvested":false, "planted":planted}

func _expand_campaign_field() -> void:
 rows = CAMPAIGN_FIELD
 campaign_expanded = true
 _add_root_bed(ROOT_CELL)

func _add_root_bed(location: Vector2i) -> void:
 plants[location] = {"need":0, "ready":-1, "harvested":false, "planted":false, "tilled":false, "crop":""}

func campaign_goal_met() -> bool:
 return marshroots > 0 or not research.is_empty() if campaign_expanded else reeds >= EXPANSION_COST

func expand_campaign() -> bool:
 if not can_buy_research(EXPANSION):
  return false
 reeds -= EXPANSION_COST
 _expand_campaign_field()
 return true

func research_cost(id: String) -> int:
 if id == EXPANSION:
  return EXPANSION_COST
 if CAMPAIGN_RESEARCH.has(id):
  return CAMPAIGN_RESEARCH[id].cost
 return -1

func has_researched(id: String) -> bool:
 return campaign_expanded if id == EXPANSION else id in research

func can_buy_research(id: String) -> bool:
 if not campaign or has_researched(id):
  return false
 if id == EXPANSION:
  return reeds >= EXPANSION_COST
 return campaign_expanded and CAMPAIGN_RESEARCH.has(id) and marshroots >= research_cost(id)

func buy_research(id: String) -> bool:
 if id == EXPANSION:
  return expand_campaign()
 if not can_buy_research(id):
  return false
 marshroots -= int(CAMPAIGN_RESEARCH[id].cost)
 _unlock_research(id)
 return true

func _script_research(id: String) -> String:
 if not campaign:
  return "Research is available in Pond campaign."
 var cost := research_cost(id)
 if cost < 0:
  return "Unknown research option '%s'." % id
 if has_researched(id):
  return "Research '%s' is already unlocked." % id
 if id != EXPANSION and not campaign_expanded:
  return "Expand the garden before buying '%s'." % id
 if not buy_research(id):
  return "Research '%s' costs %d %s." % [id, cost, "reeds" if id == EXPANSION else "marshroots"]
 return ""

func _unlock_research(id: String) -> void:
 research.append(id)
 if id == CISTERN:
  water_capacity = CISTERN_CAPACITY
 elif id == EAST_BANK:
  rows = CAMPAIGN_BANK_FIELD
  _add_root_bed(BANK_ROOT_CELL)

func campaign_snapshot() -> Dictionary:
 var beds: Array[Dictionary] = []
 for location in [ROOT_CELL, BANK_ROOT_CELL]:
  if plants.has(location):
   beds.append(plants[location].duplicate())
 return {"version":3, "expanded":campaign_expanded, "position":[cell.x, cell.y],
         "turn":turn, "tank":tank, "harvested":harvested, "reeds":reeds, "marshroots":marshroots, "watermint":watermint,
         "reed_ready":plants[REED_CELL].ready, "beds":beds, "research":research.duplicate()}

static func _save_integer(value: Variant, minimum: int, maximum: int) -> bool:
 return (value is int or value is float) and value >= minimum and value <= maximum and value == floor(value)

func restore_campaign(snapshot: Dictionary) -> bool:
 var version: Variant = snapshot.get("version")
 var expanded: Variant = snapshot.get("expanded")
 if not campaign or not _save_integer(version, 1, 3) or not expanded is bool:
  return false
 var unlocks: Variant = [] if version == 1 else snapshot.get("research")
 if not unlocks is Array or (not expanded and not unlocks.is_empty()):
  return false
 var checked_unlocks: Array[String] = []
 for id in unlocks:
  if not id is String or not CAMPAIGN_RESEARCH.has(id) or id in checked_unlocks:
   return false
  checked_unlocks.append(id)
 var capacity := CISTERN_CAPACITY if CISTERN in checked_unlocks else CAPACITY
 if not _save_integer(snapshot.get("tank"), 0, capacity):
  return false
 for key in ["turn", "harvested", "reeds", "marshroots", "reed_ready"]:
  if not _save_integer(snapshot.get(key), 0, MAX_VALUE):
   return false
 var bank := EAST_BANK in checked_unlocks
 var mint_stock: Variant = 0 if version < 3 else snapshot.get("watermint")
 if not _save_integer(mint_stock, 0, MAX_VALUE if bank else 0):
  return false
 var field: Array = CAMPAIGN_BANK_FIELD if bank else CAMPAIGN_FIELD if expanded else POND_CAMPAIGN.rows
 var position = snapshot.get("position")
 if not position is Array or position.size() != 2:
  return false
 if not _save_integer(position[0], 0, field[0].length() - 1) or not _save_integer(position[1], 0, field.size() - 1):
  return false
 var beds: Variant = snapshot.get("beds")
 if version == 1:
  beds = [snapshot.get("root")] if expanded else []
 var locations: Array[Vector2i] = []
 if expanded:
  locations.append(ROOT_CELL)
 if bank:
  locations.append(BANK_ROOT_CELL)
 if not beds is Array or beds.size() != locations.size():
  return false
 var checked_beds: Array[Dictionary] = []
 for stored in beds:
  if not stored is Dictionary:
   return false
  var root: Dictionary = stored.duplicate()
  if version < 3:
   root.crop = MARSHROOT if root.get("planted") == true else ""
  if not _valid_root_bed(root, bank):
   return false
  checked_beds.append(root)
 load_puzzle(GARDENS.find(POND_CAMPAIGN))
 if expanded:
  _expand_campaign_field()
 for id in checked_unlocks:
  _unlock_research(id)
 for index in locations.size():
  var root: Dictionary = checked_beds[index]
  plants[locations[index]] = {"need":int(root.need), "ready":int(root.ready), "harvested":false,
                              "planted":root.planted, "tilled":root.tilled, "crop":root.crop}
 cell = Vector2i(int(position[0]), int(position[1]))
 turn = int(snapshot.turn)
 tank = int(snapshot.tank)
 harvested = int(snapshot.harvested)
 reeds = int(snapshot.reeds)
 marshroots = int(snapshot.marshroots)
 watermint = int(mint_stock)
 plants[REED_CELL].ready = int(snapshot.reed_ready)
 reset_program()
 return true

static func _valid_root_bed(root: Dictionary, bank: bool) -> bool:
 if not (root.get("tilled") is bool and root.get("planted") is bool and root.get("crop") is String):
  return false
 if not _save_integer(root.get("ready"), -1, MAX_VALUE) or root.get("harvested") != false:
  return false
 if not root.planted:
  return root.crop.is_empty() and _save_integer(root.get("need"), 0, 0) and root.ready == -1
 if not CAMPAIGN_CROPS.has(root.crop) or (root.crop == WATERMINT and not bank):
  return false
 return root.tilled and _save_integer(root.get("need"), 0, CAMPAIGN_CROPS[root.crop].water) and (root.need == 0) == (root.ready >= 0)

func reset_program() -> void:
 starting_turn = turn
 starting_harvest = harvested
 run_water_used = 0
 run_fills = 0
 runtime_error = ""
 runtime_error_line = -1
 loop_entries.clear()
 output.clear()
 variables.clear()
 local_frames.clear()
 call_revision = 0
 variable_revision = 0
 variable_sources = {}
 module_revision = 0

func run_harvest_count() -> int:
 return harvested - starting_harvest

func run_action_count() -> int:
 return turn - starting_turn

func inspect_variables() -> Dictionary:
 var visible_values := variables.duplicate()
 for frame: Dictionary in local_frames:
  var prefix := local_variable_prefix(frame.function)
  for variable: String in frame.locals:
   visible_values[prefix + variable] = frame.locals[variable]
 return visible_values

static func local_variable_prefix(function_name: String) -> String:
 return "%s() · " % function_name

func inspect_call_stack() -> Array[Dictionary]:
 var calls: Array[Dictionary] = []
 for index in range(local_frames.size() - 1, -1, -1):
  var frame := local_frames[index]
  calls.append({"function":frame.function, "line":frame.line})
 return calls

func configure_nursery_tools(has_reservoir: bool, has_reach_tool: bool, has_harvest_hook: bool) -> void:
 water_capacity = RESERVOIR_CAPACITY if practice and not campaign and has_reservoir else CAPACITY
 if campaign and CISTERN in research:
  water_capacity = CISTERN_CAPACITY
 reach_tool = practice and not campaign and has_reach_tool
 harvest_hook = practice and not campaign and has_harvest_hook
 tank = mini(tank, water_capacity)

func copy_board() -> RefCounted:
 var copy = get_script().new()
 copy.rows = rows
 copy.plants = plants.duplicate(true)
 copy.practice = practice
 copy.campaign = campaign
 copy.campaign_expanded = campaign_expanded
 copy.research.assign(research)
 copy.reeds = reeds
 copy.marshroots = marshroots
 copy.watermint = watermint
 copy.cell = cell
 copy.tank = tank
 copy.water_capacity = water_capacity
 copy.reach_tool = reach_tool
 copy.harvest_hook = harvest_hook
 copy.turn = turn
 copy.harvested = harvested
 copy.starting_turn = starting_turn
 copy.starting_harvest = starting_harvest
 copy.run_water_used = run_water_used
 copy.run_fills = run_fills
 copy.harvest_target = harvest_target
 return copy

func tile(location: Vector2i) -> String:
 if location.y < 0 or location.y >= rows.size() or location.x < 0 or location.x >= rows[location.y].length():
  return "#"
 return rows[location.y][location.x]

func crop_at(location: Vector2i) -> String:
 return plants.get(location, {}).get("crop", "")

func plant_status(location: Vector2i) -> String:
 var plant: Dictionary = plants.get(location, {})
 if plant.is_empty():
  return ""
 if not plant.planted:
  if tile(location) == ROOT_BED and not plant.tilled:
   return UNTILLED_SOIL
  return EMPTY_BED
 if plant.harvested:
  return "Gathered"
 if plant.need > 0:
  return "Thirsty ×%d" % plant.need
 return "Ripe" if turn >= plant.ready else "Growing"

func is_complete() -> bool:
 return not practice and harvested == plants.size()

func next_action_index(instructions: Array, first: int) -> int:
 if track_variable_sources:
  variable_sources = {}
 var index := first
 var computed := 0
 while index < instructions.size() and runtime_error.is_empty():
  var instruction: Dictionary = instructions[index]
  var debug_boundary := instruction.has("debug_boundary")
  if not debug_boundary:
   if computed >= MAX_COMPUTATION_STEPS:
    runtime_error = "The program computed too many steps without doing an action."
    runtime_error_line = instruction.line
    break
   computed += 1
  if instruction.has("back"):
   index -= int(instruction.back)
   continue
  if instruction.has("return_offset"):
   if instruction.has("value"):
    var value: Variant = _expression_value(instruction.value)
    if value == null:
     runtime_error_line = instruction.line
     break
    local_frames.back().result = value
   var start := index - int(instruction.from_start)
   var end := index + int(instruction.return_offset)
   for header: int in loop_entries.keys():
    if header >= start and header < end:
     loop_entries.erase(header)
   index = end
   continue
  if instruction.has("enter_scope"):
   # Evaluate each argument in the caller's scope before exposing the new locals.
   var locals := _call_values(instruction.inputs)
   if not runtime_error.is_empty():
    runtime_error_line = instruction.line
    break
   var frame := {"function":instruction.enter_scope, "line":instruction.line, "locals":locals, "revision":0}
   local_frames.append(frame)
   _record_frame_sources(frame, instruction.line)
   call_revision += 1
   if not debug_boundary:
    variable_revision += 1
   index += 1
   continue
  if instruction.has("leave_scope"):
   var frame: Dictionary = local_frames.pop_back()
   _record_frame_sources(frame, instruction.line)
   call_revision += 1
   if not debug_boundary:
    variable_revision += 1
   var capture: Dictionary = instruction.capture
   if not capture.is_empty():
    var value: Variant = frame.get("result")
    if value == null:
     runtime_error = "Function '%s' returned without a number or Boolean." % frame.function
     runtime_error_line = instruction.line
     break
    _set_variable(capture.name, value, capture.local, instruction.line)
   index += 1
   continue
  if instruction.has("output"):
   _append_output(instruction)
   if not runtime_error.is_empty():
    runtime_error_line = instruction.line
   index += 1
   continue
  if instruction.has("assign"):
   var variable: String = instruction["assign"]
   var value: Variant = _expression_value(instruction.value)
   if value == null:
    runtime_error_line = instruction.line
    break
   _set_variable(variable, value, instruction.get("local", false), instruction.line)
   index += 1
   continue
  if not instruction.has("skip"):
   if not practice and turn >= MAX_STEPS:
    runtime_error = "The program reached its %d-action limit." % MAX_STEPS
    runtime_error_line = instruction.line
   break
  if instruction.has("leave_loop"):
   loop_entries.erase(index - int(instruction.leave_loop))
  var passes := false
  if instruction.has("range"):
   passes = _next_counted_iteration(index, instruction.range, instruction.line)
   if not runtime_error.is_empty():
    runtime_error_line = instruction.line
    break
  elif instruction.has("test"):
   if instruction.test is Dictionary:
    var value: Variant = _expression_value(instruction.test)
    if value == null:
     runtime_error_line = instruction.line
     break
    passes = bool(value)
   else:
    passes = _meets_any_clause(instruction.test)
  if instruction.get("loop", false):
   if passes:
    var revision: int = module_revision if local_frames.is_empty() else local_frames.back().revision
    var entry: Dictionary = loop_entries.get(index, {"turn":-1, "revision":-1, "iterations":0})
    if entry.turn == turn and entry.revision == revision:
     runtime_error = "This while loop came back without doing an action."
    elif not practice and entry.iterations >= MAX_WHILE_ITERATIONS:
     runtime_error = "This while loop reached its %d-iteration limit." % MAX_WHILE_ITERATIONS
    if not runtime_error.is_empty():
     runtime_error_line = instruction.line
     break
    loop_entries[index] = {"turn":turn, "revision":revision, "iterations":int(entry.iterations) + 1}
   else:
    loop_entries.erase(index)
  index += 1 if passes else 1 + int(instruction.skip)
 return index if runtime_error.is_empty() else instructions.size()

func _call_values(inputs: Array) -> Dictionary:
 var locals: Dictionary = {}
 for input: Dictionary in inputs:
  var value: Variant = _expression_value(input.value)
  if value == null:
   return {}
  var is_flag: bool = input.kind == "bool"
  if typeof(value) != (TYPE_BOOL if is_flag else TYPE_INT):
   var expected := "True or False" if is_flag else "a whole number"
   runtime_error = "Argument '%s' needs %s." % [input.name, expected]
   return {}
  locals[input.name] = value
 return locals

func _variable_store(local: bool) -> Dictionary:
 return local_frames.back().locals if local else variables

func _record_frame_sources(frame: Dictionary, line: int) -> void:
 if not track_variable_sources:
  return
 var prefix := local_variable_prefix(frame.function)
 for variable: String in frame.locals:
  variable_sources[prefix + variable] = line

func _set_variable(variable: String, value: Variant, local: bool, line: int) -> void:
 var store := _variable_store(local)
 if store.has(variable) and is_same(store[variable], value):
  return
 store[variable] = value
 if track_variable_sources:
  var name := local_variable_prefix(local_frames.back().function) + variable if local else variable
  variable_sources[name] = line
 variable_revision += 1
 if local:
  local_frames.back().revision += 1
 else:
  module_revision += 1

func _next_counted_iteration(index: int, spec: Dictionary, line: int) -> bool:
 var entry: Dictionary = loop_entries.get(index, {})
 if entry.is_empty():
  var args: Array[int] = []
  for operand: Dictionary in spec.args:
   var value: Variant = _expression_value(operand)
   if value == null:
    return false
   args.append(int(value))
  var start := 0 if args.size() == 1 else args[0]
  var stop := args[0] if args.size() == 1 else args[1]
  var stride := args[2] if args.size() == 3 else 1
  if stride == 0:
   runtime_error = "Use a nonzero step in range()."
   return false
  # A value at position 16 still inside the range would require a 17th iteration.
  var next_after_limit := start + stride * MAX_FOR_ITERATIONS
  if _in_range(next_after_limit, stop, stride):
   runtime_error = "Use a range with at most %d iterations." % MAX_FOR_ITERATIONS
   return false
  entry = {"next":start, "stop":stop, "stride":stride}

 var item: int = entry.next
 if not _in_range(item, entry.stop, entry.stride):
  loop_entries.erase(index)
  return false
 if not spec.target.is_empty():
  _set_variable(spec.target, item, spec.get("local", false), line)
 entry.next = item + int(entry.stride)
 loop_entries[index] = entry
 return true

static func _in_range(value: int, stop: int, stride: int) -> bool:
 return value < stop if stride > 0 else value > stop

func _append_output(instruction: Dictionary) -> void:
 var fields := PackedStringArray()
 for expression: Dictionary in instruction.output:
  var value: Variant = _expression_value(expression)
  if value == null:
   return
  fields.append(python_value_text(value))
 var message := " ".join(fields)
 if message.length() > MAX_OUTPUT_LENGTH:
  message = message.left(MAX_OUTPUT_LENGTH - 1) + "…"
 if output.size() >= MAX_OUTPUT_MESSAGES:
  output.pop_front()
 output.append({"line":instruction.line, "turn":turn, "text":message})

static func python_value_text(value: Variant) -> String:
 return ("True" if value else "False") if value is bool else str(value)

func _meets_any_clause(clauses: Array) -> bool:
 for clause: Array in clauses:
  var matches := true
  for test: Dictionary in clause:
   var passes := _compare_numbers(_read_number(test.left), _read_number(test.right), test.comparison) if test.has("comparison") else _meets_condition(test.condition, test.direction)
   if passes == test.negated:
    matches = false
    break
  if matches:
   return true
 return false

func _read_number(operand: String) -> int:
 match operand:
  "water_level":
   return tank
  "tank_capacity":
   return water_capacity
  "row":
   return cell.y
  "column":
   return cell.x
  "harvest_count":
   return run_harvest_count()
  "action_count":
   return run_action_count()
  "harvest_target":
   return harvest_target if practice else plants.size()
  _:
   return int(operand)

static func _compare_numbers(left: int, right: int, comparison: String) -> bool:
 match comparison:
  "<":
   return left < right
  "<=":
   return left <= right
  "==":
   return left == right
  "!=":
   return left != right
  ">=":
   return left >= right
  ">":
   return left > right
  _:
   return false

func _expression_value(expression: Dictionary) -> Variant:
 var op: String = expression.op
 match op:
  "literal":
   # JSON decodes a numeric literal as a float. Python literals here are bounded integers.
   return expression.value if expression.value is bool else int(expression.value)
  "text":
   return expression.value
  "direction":
   return expression.direction
  "variable":
   var local: bool = expression.get("local", false)
   var store := _variable_store(local)
   if store.has(expression.name):
    return store[expression.name]
   var label := "Local variable" if local else "Variable"
   runtime_error = "%s '%s' has no value yet." % [label, expression.name]
   return null
  "sensor":
   if expression.name in NUMERIC_SENSORS:
    return _read_number(expression.name)
   return _meets_condition(expression.name, expression.direction)
  "campaign_query":
   return _campaign_query(expression.name, expression.item)

 var args: Array = expression.args
 var left: Variant = _expression_value(args[0])
 if left == null:
  return null
 match op:
  "not":
   return not bool(left)
  "and", "or":
   for index in range(1, args.size()):
    if bool(left) == (op == "or"):
     return left
    left = _expression_value(args[index])
    if left == null:
     return null
   return left
  "compare":
   for index in expression.operators.size():
    var right: Variant = _expression_value(args[index + 1])
    if right == null:
     return null
    if not _compare_numbers(int(left), int(right), expression.operators[index]):
     return false
    left = right
   return true
  "+", "-":
   var right: Variant = _expression_value(args[1])
   if right == null:
    return null
   var result := int(left) + int(right) if op == "+" else int(left) - int(right)
   if result >= MIN_VALUE and result <= MAX_VALUE:
    return result
   runtime_error = "The result is outside the 32-bit integer range."
   return null
 return null

func _campaign_query(query: String, item: String) -> Variant:
 if not campaign:
  runtime_error = "Campaign readings are available in Pond campaign."
  return null
 if query == "stock":
  match item:
   "reeds":
    return reeds
   "marshroots":
    return marshroots
   WATERMINT:
    return watermint
  runtime_error = "Unknown stock '%s'. Use reeds, marshroots, or watermint." % item
  return null
 if query in ["seed_cost", "crop_is"]:
  if not CAMPAIGN_CROPS.has(item):
   runtime_error = "Unknown crop '%s'. Use marshroot or watermint." % item
   return null
  return int(CAMPAIGN_CROPS[item].reeds) if query == "seed_cost" else crop_at(cell) == item
 var cost := research_cost(item)
 if cost < 0:
  runtime_error = "Unknown research option '%s'." % item
  return null
 match query:
  "research_cost":
   return cost
  "researched":
   return has_researched(item)
  "can_research":
   return can_buy_research(item)
 return null

func _meets_condition(condition: String, direction: String) -> bool:
 var location := cell
 if not direction.is_empty():
  location += DIRECTIONS[direction]
 match condition:
  "always":
   return true
  "clear":
   return tile(location) != "#"
  "spring":
   return tile(location) == "~"
  "has_water":
   return tank > 0
  "has_reach_tool":
   return reach_tool
  "has_harvest_hook":
   return harvest_hook
  "empty_bed":
   return plant_status(location) == EMPTY_BED
  "lily":
   return plants.has(location) and plants[location].planted and not plants[location].harvested
  "thirsty":
   var plant: Dictionary = plants.get(location, {})
   return int(plant.get("need", 0)) > 0
  "growing":
   return plant_status(location) == "Growing"
  "ripe":
   return plant_status(location) == "Ripe"
  _:
   return false

func _plant_campaign_crop(plant: Dictionary, crop: String) -> String:
 if not CAMPAIGN_CROPS.has(crop):
  return "Unknown crop '%s'. Use marshroot or watermint." % crop
 if crop == WATERMINT and not has_researched(EAST_BANK):
  return "Unlock East bank before planting watermint."
 if not plant.tilled:
  return "Till the soil before planting."
 var spec: Dictionary = CAMPAIGN_CROPS[crop]
 if reeds < spec.reeds:
  return "Planting %s costs %d %s." % [crop, spec.reeds, "reed" if spec.reeds == 1 else "reeds"]
 reeds -= int(spec.reeds)
 plant.crop = crop
 plant.need = spec.water
 return ""

func step(action: Dictionary) -> String:
 var target := cell
 var direction: String = action.get("direction", "")
 if action.command in NEIGHBOR_ACTIONS and not direction.is_empty():
  if action.command == "gather":
   if not harvest_hook:
    return "Gathering from a neighboring bed requires the harvest hook."
  elif not reach_tool:
   return "Tending a neighboring bed requires the reach tool."
  target += DIRECTIONS[direction]
 var plant: Dictionary = plants.get(target, {})
 var plot := tile(target)
 match action.command:
  "hop":
   var next: Vector2i = cell + DIRECTIONS[action.direction]
   if tile(next) == "#":
    return "A stone or the bank blocks this hop."
   cell = next
  "fill":
   if tile(cell) != "~":
    return "Fill at the spring."
   tank = water_capacity
   run_fills += 1
  "buy_research":
   var error := _script_research(action.research_id)
   if not error.is_empty():
    return error
  "till":
   if plot != ROOT_BED or plant.planted or plant.tilled:
    return "Till an unworked campaign bed."
   plant.tilled = true
  "plant":
   if action.has("crop_id") and plot != ROOT_BED:
    return "Choose a crop on a prepared Pond campaign bed."
   if plant.get("planted", true):
    return "Plant on a prepared empty bed."
   if plot == ROOT_BED:
    var error := _plant_campaign_crop(plant, action.get("crop_id", MARSHROOT))
    if not error.is_empty():
     return error
   else:
    plant.need = PLOT_DOSES[plot]
   plant.planted = true
  "water":
   if not plant.get("planted", true):
    return "Plant this bed before watering it."
   if plant.is_empty() or plant.harvested or plant.need == 0:
    return "This plot does not need water."
   if tank == 0:
    return "The tank is empty. Visit the spring."
   tank -= 1
   run_water_used += 1
   plant.need -= 1
   if plant.need == 0:
    if plot == ROOT_BED:
     plant.ready = turn + 1 + int(CAMPAIGN_CROPS[plant.crop].ripen)
    else:
     plant.ready = turn + (4 if plot == LOTUS_BED else 2)
  "gather":
   if plant_status(target) != "Ripe":
    if plot == LOTUS_BED:
     return "Gather a ripe lotus. After its final watering, give it three more actions."
    if plot == REED_PLOT or plot == ROOT_BED:
     return "Wait for this crop to ripen before gathering."
    return "Gather a ripe lily. A freshly watered lily needs one more turn."
   if plot == REED_PLOT:
    reeds += 1
    plant.ready = turn + 3
   elif practice and plot in SEEDBEDS:
    plant.planted = false
    plant.ready = -1
    if plot == ROOT_BED:
     if plant.crop == WATERMINT:
      watermint += 1
     else:
      marshroots += 1
     plant.crop = ""
   else:
    plant.harvested = true
   harvested += 3 if plot == LOTUS_BED else 1
 turn += 1
 return ""
