# Play Lily Code Garden

[Places](PLACES.md#lily-code-garden) · [Lily Code Garden roadmap](LILY_CODE_GARDEN_ROADMAP.md)

## Open the editor

Lily Code Garden opens each new board with a **Goal** and an empty Python
editor. Choose **Show hint** or press **F6** for a clue, and choose **Next hint**
if you need more help. **Commands** opens the language reference. Drafts you
write save automatically. Press **Tab** to indent or **Shift+Tab** to unindent.

## Pond campaign

Choose **Pond campaign** from the board selector to start a
garden that carries over between programs and sessions. Gather three reeds to
unlock an expansion, then grow your first marshroot on the new soil. The goal
updates as you progress, and hints explain how each crop works. The campaign
saves its field, inventory, research, and draft separately from lesson and
nursery progress. Spend marshroots in **Research** to fit a five-dose cistern
or open a second growing bed and unlock watermint. The cistern increases
capacity at your next fill.

Python programs can read the campaign inventory with `stock("reeds")` or
`stock("marshroots")`. Pass a quoted research name to `research_cost()`,
`researched()`, or `can_research()` to check the cost, ownership, or whether
it can be bought now. `buy_research()` spends one turn on a successful
purchase. The names are `"expansion"` for the reed purchase and `"cistern"`
or `"east_bank"` for marshroot purchases. **Check** and **Review** simulate
these purchases on a copy of the field.

Either prepared bed can grow either crop once **East bank** is unlocked.
`seed_cost()` gives the price in reeds and `crop_is()` checks the current
bed. Use `stock("watermint")` to read the new harvest balance.

| Python call | Reeds to plant | Water doses | Actions to ripen after the final watering |
| --- | --- | --- | --- |
| `plant("marshroot")` or `plant()` | 1 | 2 | 1 |
| `plant("watermint")` | 2 | 1 | 2 |

## Run, preview, and debug a draft

Use **Check** to forecast your program. Check starts lessons from a fresh
board and previews nurseries and the campaign from their current state. It reports the expected
harvest and action count or marks the command that would fail. Open **Review**
and use the slider or **Left/Right** to see Pondbot's position, water supply,
and plants after each action. Choose **Back to board** to return to play.
Use **Run / Ctrl+Enter** to run or pause, **Step / F10** for one command, and
**F9** to place a breakpoint at the cursor. **Stop** lets you edit while keeping
the current board visible. **Reset board** returns it to its starting state.
**Esc** closes the editor.

In **Review** or **Best program**, choose **Play** or press **Space** with the timeline focused to watch the preview advance. Choose **Pause** or move the slider to stop at an action. Playing again at the end restarts the preview.

**Compare drafts** also has **Play** and **Pause**. Both drafts advance on the shared timeline. A shorter or blocked draft holds its last board while the other continues. Turn on **Pause at differences** to stop at each new difference in the selected view. Press **Space** with the timeline focused to continue to the next difference.

Review, Best program, and Compare drafts share a playback speed of **0.5×**, **1×**, **2×**, or **4×**. Choose a speed beside **Play** or press **F8** with the timeline focused. The speed can change during playback.

Place the cursor on a board command and press **Ctrl+F10** to run until just before that command. This works from a new or paused run in either language. If an earlier breakpoint pauses the run, use **Resume** to continue toward the cursor line. The temporary stop is used once. **Stop** and **Reset board** clear it.

To reproduce a specific preview step on the live board, run **Check**, open **Review**, and select an action. Choose **Run to action** or press **Ctrl+F10** with the timeline focused. The draft runs from its normal starting board and pauses after that action. Use **Resume** to continue past an earlier breakpoint. If the action ends the program, the run finishes normally.

In **Review**, use **Previous breakpoint** and **Next breakpoint** to jump between actions on marked lines. With the timeline focused, use **Shift+Page Up** and **Shift+Page Down**. Turn on **Pause at breakpoints** to stop playback after each marked action, including repeated visits in a loop. Press **Space** with the timeline focused to resume. During a live run, a breakpoint pauses before its command.

Breakpoints save with each draft and return when you reopen it. A new copy starts with its own empty breakpoint list.

Choose **Breakpoints** or press **Ctrl+F9** to list all the marks in the current draft. Use **Up/Down** to select one, **Enter** to open its source line, or **Delete** to remove it. **Esc** closes the focused panel.

Choose **Mute all** in the panel to skip line breakpoints during live runs. You can still navigate the marks in Review and use temporary stops such as **Run to action**. Choose **Unmute** or close the editor to restore the pauses.

## Lessons and Python commands

The first three lessons are available when you arrive. A completed puzzle adds its lilies to the garden total once. Later sets open at **2**, **8**, **18**, and **26** earned lilies. **Paired springs**, **Spur survey**, and **Causeway circuit** unlock at **36**, **42**, and **48** earned lilies. The lesson list shows the requirement beside each locked puzzle. After a clear, press **Ctrl+Page Down** or choose **Next lesson** to open the first available unfinished puzzle. Earlier drafts and completed boards stay accessible.

Lily Code Garden uses Python 3.10 or newer to parse the garden language. The supported subset includes Pondbot calls, `def`, `if` / `elif` / `else`, `while`, `for` with `range()`, `break`, and `continue`. The game interprets these through Pondbot's board simulator. The Python executable is found on `PATH`. Set `FROG_GARDEN_PYTHON` to its full path if needed.

Use `hop(east)` to move one tile. The game provides `north`, `east`, `south`, and `west` as direction values. Use `has_water()` to check the tank. The tile tests `spring()`, `lily()`, `thirsty()`, `growing()`, and `ripe()` inspect the current tile by default. Pass a direction to inspect the neighboring tile, as in `lily(north)`. Use `clear(east)` before hopping into an unfamiliar tile. Combine tests with `not`, `and`, `or`, and parentheses.

In **Nursery beds**, sow a lily on a prepared brown bed with `plant()`. Test for a bed with `empty_bed()` or look ahead with `empty_bed(east)`. A new lily needs water before it can grow. The harvest target includes both seedbeds and lilies already planted.

**Switchback beds** opens at 26 earned lilies. Its spurs branch off a central
causeway, and its action target is 36.

## Nurseries and upgrades

**Open nursery** also opens at 26 earned lilies. Harvested beds can be planted
again. Write a program that can keep producing, or set a **Harvest target**
and see how efficiently Pondbot can reach it. New runs start from the current
position and crops. **Reset board** clears the board and returns Pondbot to the
spring. **Check** previews up to 256 actions on a copy of the live board.

Live nursery harvests build a shared balance for upgrades. While Pondbot is
stopped in Open nursery, spend **12 nursery lilies** to unlock **Willow
nursery**, with five renewable beds and a gap in the south row. First clears of
scored puzzles fund lesson unlocks.

After unlocking Willow nursery, spend **24 nursery lilies** on the reservoir upgrade. The next fill gives Pondbot six doses in every nursery. Willow nursery's five beds can be watered from one full reservoir. Scored lessons use a three-dose tank.

After fitting the reservoir, spend **32 nursery lilies** on the reach tool. It lets Pondbot plant or water an adjacent bed in the nurseries. A lily watered before a hop can ripen during the hop. Use `has_reach_tool()` to check availability in Python. Classic Pondbot uses commands such as `plant east` and `water east`.

```python
if has_reach_tool() and empty_bed(east) and has_water():
    plant(east)
    water(east)
    hop(east)
    gather()
```

Spend **40 nursery lilies** after buying the reach tool to unlock **Lotus marsh**. Its purple lotus beds need two water doses and ripen three actions after their final watering. A ripe lotus adds three nursery lilies to your balance.

After opening Lotus marsh, spend **56 nursery lilies** on the harvest hook. Use `gather(direction)` from the neighboring tile when a crop is ripe. Check ownership with `has_harvest_hook()` in Python. Classic Pondbot uses commands such as `gather north`.

After buying the harvest hook, spend **72 nursery lilies** to unlock **Stone
ring nursery**. Each bank has two lotus beds and two lily beds, which need six
doses of water in total. There are two springs on the circuit.

After unlocking Stone ring nursery, spend **96 nursery lilies** on **Speed control**. In any nursery, choose 1×, 2×, or 4× beside **Run**, or press **F8** to cycle through them. You can change speed during a run. Crops still ripen after the same number of actions, and **Step** and breakpoints work at every speed.

After fitting speed control, spend **128 nursery lilies** to unlock **Alder
Crossing**. The two banks have different shapes and different water needs.

Use `harvest_count()` for lilies earned by the current program and `action_count()` for completed board actions. A new run starts both at zero even when the nursery already has crops. Pausing, stepping, or resuming an active run keeps its counts. A lotus adds three to the harvest count. Check and Review use their own preview counts. In Classic Pondbot, use `harvest_count` and `action_count` in comparisons.

Set **Harvest target** in a nursery and read it with `harvest_target()` in Python or `harvest_target` in Classic Pondbot. Each nursery remembers its own target. Read the target from your program so you can reuse the same code with a new quota. Decide where to check it and when to end the run. Scored lessons report the board's required harvest.

Nursery summaries show how many lilies the program gathered, how many actions it completed, whether it met the target, and how many water doses and fills it used. Check reports the preview. Run and Stop report the live program. In Review, scrub through the preview to see its water use and fills at each step. Every successful `fill()` counts, including top-ups.

### Personal bests and draft comparison

For a nursery personal best, use **Reset board**, then complete a live program that meets the harvest target. Records compare runs with the same starting board, target, and nursery tools. Fewer actions win, followed by fewer water doses and fewer fills. **Check** shows the differences from the saved best when the preview reaches the same target from a reset board. Personal bests save locally across restarts. Open **Best program** to read the saved code and replay it from a fresh board. The live nursery and current draft stay available when you return. Choose **Edit a copy** to make a saved, editable copy in the recorded language.

In the editor, choose **Duplicate draft** to save the code you’re editing as a new copy and open it. You can duplicate the main draft or any copy. Use the draft menu above the editor to switch between the main draft and copies. Choose **Rename** to name the selected copy, then press **Enter** or **Save name**. An empty name restores its numbered label. Each board and language remembers its selected draft when you return or restart.

Choose **Compare drafts** to preview the current draft alongside a saved draft or your **Personal best** in the same language. Nursery bests match the current board, tools, and harvest target. Selecting one starts both previews from **Fresh nursery**. In the Source view, choose **Edit a copy** to edit the best program as a new draft.

Both forecasts start from the same board. In nurseries, choose **Live nursery** to use the current beds and tank or **Fresh nursery** to preview a reset with your current tools and harvest target. Lessons always start fresh. The comparison shows harvest, actions, water use, and errors without running either draft on the board. Drag the shared slider or focus it and use **Left/Right** to see both routes at the same action count. Each preview shows its command, location, tank, and a board with the same symbols as the live garden. Gold outlines mark tiles where Pondbot or the plants differ between drafts. Select **First difference** to jump to the earliest different command, direction, or stopping point in the preview. Use **Previous** and **Next** to move between differences, or press **Page Up/Page Down** while the slider has focus. A shorter route holds its ending state. Nursery comparisons begin with a 256-action limit. **Extend preview** doubles the limit for both drafts up to 4,096 actions without moving the slider. The comparison remembers the extended limit for the session.

Use the view menu below the previews to switch between **Boards** and **Source** at the selected action. Source shows both drafts side by side and marks the action or error line. Select **Edit current draft** or **Edit other draft** to open that draft at the preview cursor. Switching drafts saves your current edits. During the session, reopening **Compare drafts** restores the drafts, starting board choice, view, and action and refreshes both previews. If you edit the other draft, it becomes the left pane. If the new previews end sooner, the slider stops at the last available action.

**Results** shows the lilies harvested, actions, water doses, and fills for both previews. Its target row shows the first action where each draft reaches the harvest goal. Select that action to move the shared slider there. In the **Totals at** menu, use **Selected action** to follow the slider or **First target action** to see each draft’s costs when it first reaches the goal. A draft that has yet to reach the goal has no totals in that mode. The difference column subtracts the current draft from the other draft. In **Selected action** mode, use the difference buttons to jump to changes in the totals.

In Python comparisons, the menu also offers **Variables** and **Print output**. In Source, the difference buttons jump between different board actions and stopping points. In Variables and Print output, they jump between Python differences. Variables align by name and highlight different values or missing assignments in gold. Print output highlights different messages emitted at the selected action. The preview scrolls to the first highlighted line.

Scroll the right sidebar to see the command guide on taller boards. Older score-only records gain code when matched or improved. For runs longer than 4,096 actions the replay shows the first 4,096, and the entire source stays available.

## Python output and inspectors

Use Python `print("Tank ready", has_water())` to show messages and sensor readings with their source line numbers. **Program output** shows the live run, and **Check output** shows the final messages from the preview. **Review** and **Best program** show the latest 32 messages at the selected action, so rewinding brings earlier output back into view. Use **Previous print** and **Next print**, or **Alt+Page Up/Page Down** with the timeline focused, to jump between actions that printed messages. Turn on **Pause on print** to stop playback when new output appears. Messages printed together share a stop, and printing costs no board actions.

`water_level()` returns the remaining doses and `tank_capacity()` returns the tank's limit. `column()` counts from the left edge and `row()` counts from the top, both starting at zero. Print the readings with `print(column(), row(), water_level())` or compare them in a route. For example, use `while column() < 2 and clear(east):` with an indented `hop(east)` to move toward column 2. Use `spring() and water_level() < tank_capacity()` in an `if` before filling. Classic Pondbot uses comparisons such as `if water_level < tank_capacity`.

Save a numeric reading or a Boolean in a Python variable, such as `start = column()` or `had_water = has_water()`. Assign values with `=` and update counters with `+=` or `-=`. Assignments and named loop counters inside a function belong to that call. If a function assigns a name anywhere in its body, initialize that local value before reading it. Functions can read other variables from the main program. Run and Check each start with fresh variables, and Resume keeps the current values.

Press **F7** or choose **Variables** to inspect the current Python values. The panel labels local variables with their function name. **Check** shows the final simulated values. In **Review** and **Best program**, move the action slider to see which values the program had at each point. The initial position includes assignments made before Pondbot's first action.

Press **Shift+F7** or choose **Call stack** in the inspector to see the active Python functions, with the innermost call first. Each entry gives the line where that function was called, including functions with no local variables. In **Review** and **Best program**, the call stack follows the action slider. Press **F7** to return to variable values.

Double-click a call stack entry to open the call site in the source. From the open stack, press **Shift+F7** again to focus the list, then use **Up/Down** and **Enter**. **Esc** returns focus to the source. Opening a call site keeps the execution marker and replay position in place.

Select a call to see its local variables beside the stack. The selection follows that call as you step or scrub while it stays active. Press **F7** to see all active local values and top-level variables together.

Press **Ctrl+F7** or choose **Changes** in the inspector to see assignments, value changes, and locals that went out of scope after the last board action. **Check** shows the last previewed action. In **Review** and **Best program**, each slider position compares with the preceding action, so rewinding shows the same changes as stepping forward. Choose **Previous change** or **Next change** to skip unchanged actions. With the slider focused, use **Page Up/Page Down** to jump between changes or **Left/Right** to move one action at a time.

In a replay, choose a variable from **All variables** to filter the Changes list and jump only to changes for that name. Local names include their function, so you can follow a local independently of a top-level variable. The filter keeps your current action selected and returns to **All variables** if the next replay has no matching name.

Choose **History** beside a followed variable to see its starting value and every change. Double-click an entry to jump to that action, or press **Ctrl+Shift+F7** to focus History and use **Up/Down** and **Enter**. **Esc** returns focus to the timeline, and **Ctrl+F7** switches back to the changes for the current action.

Select a History entry and choose **Source line** or press **F12** with the list focused to open the Python line responsible for the change. Parameter assignments and scope exits point to the call site. This keeps the replay position and execution marker in place.

In **Review**, follow a variable and choose **Run to change** to start the draft on the live board. Pondbot pauses after the first completed action that changes the value, assigns it, or takes it out of scope. A change on the final action still lets the program finish normally. Earlier breakpoints pause before their commands, and **Resume** keeps watching. After a variable stop, **Resume** runs normally. **Step** cancels a pending stop. **Stop** and **Reset board** clear the followed variable from the live run.

Once a live run has a followed variable, choose **Next change** while paused to watch the same variable again from the current board. **Ctrl+Shift+Enter** works for both **Run to change** and **Next change**. You can step between stops and continue watching later in the same run.

During any paused Python run, open the inspector with **F7** and use **Watch** to choose a variable for **Next change**. **Ctrl+Shift+F7** focuses the Watch menu. Choosing a variable keeps the board paused and replaces the previous selection. Choose **Off** to clear it. A watched local stays available when it goes out of scope, so you can watch for its next assignment.

Use **Stop when** to choose **Equals**, **At least**, or **At most**, enter a value, then choose **Next match** or press **Ctrl+Shift+Enter**. **Equals** accepts a signed 32-bit integer or Python's `True` and `False`. **At least** and **At most** compare integers. Pondbot pauses when the condition becomes true after a board action. If it's already true when you resume, it must become false before it can trigger again.

To preview a condition, follow a variable in **Review** or **Best program** and set **Stop when** there. **Previous match**, **Next match**, and **Page Up/Page Down** jump to the actions that make the condition true. In **History**, turn on **Matches only** to list those actions. Press **Enter** on a match to jump to it, or **F12** to open its Python source line. Choose **Run to match** in Review to use the same condition on the live board.

Turn on **Pause on match** to stop preview playback at each action where the condition becomes true. With **Stop when** set to **Changes**, use **Pause on change**. Press **Space** with the timeline focused to resume.

After a live variable stop, choose **Source line** in the inspector or press **F12** from the editor to open the assignment or call site that triggered it. Pondbot stays paused at the next board command.

While paused inside a Python function, press **Shift+F11** in the editor to **Step out**. Pondbot finishes that call and pauses before the next board command so you can see the caller's variables and any returned value. If a breakpoint pauses the run before the function returns, choose **Resume** to continue stepping out. **Step**, **Stop**, and **Reset board** clear the request.

### Loops and functions

```python
start = column()
hops = 0
while hops < 2 and clear(east):
    hop(east)
    hops += 1
print("Started at", start, "and hopped", hops, "times")
```

Use `for bed in range(2):` to count from zero or `for bed in range(2, 0, -1):` to count down. A range takes up to 16 iterations, excludes its stop value, and reads its bounds once on entry. Bounds can come from variables or garden readings. Use `for _ in range(...):` when you just need repetition.

Define reusable functions above their first call. Functions can accept direction parameters, as in `def seek(heading):` with `hop(heading)` inside. `seek(north)` then uses north for that call. Use a bare `return` to end a function early and resume just after its call.

Use `int` for whole-number parameters and `bool` for parameters that accept `True` or `False`. Leave direction parameters unannotated. A call evaluates its inputs before running the function, so the same route can take a different direction, count, or sensor result each time.

```python
def walk(heading, count: int):
    for _ in range(count):
        if not clear(heading):
            return
        hop(heading)

walk(east, 2)
walk(west, 1)
```

To use a function's result, return a whole number or a Boolean and assign the call to a variable. A call used in an assignment must return a value on the path it takes. Here, `ready` stores the reading from `clear(east)`.

```python
def can_hop(heading):
    return clear(heading)

ready = can_hop(east)
if ready:
    hop(east)
```

`break` exits the innermost loop and `continue` advances it. A `while` loop stops with a line error if it repeats without an action or a change to a variable. Scored puzzles allow up to 16 iterations of each `while` loop and 256 board actions. Programs that keep computing without an action also have an instruction limit.

## Scores and saves

Each board has an action target and saves your fewest actions for a completed run. Open **Best program** to read and replay the source that earned the score. Use **Back to draft** or **Esc** to return to the editor. Select **Classic Pondbot** in the language menu to open an earlier draft written with commands such as `hop east` and `repeat 2`. The two formats have separate drafts and share each puzzle's score. Drafts, completed puzzles, and best programs save locally across restarts.
