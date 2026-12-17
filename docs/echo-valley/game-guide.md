# Echo Valley game implementation guide

## Assessment handoff after the eight curriculum revisions

The fieldbook and Godot game now offer all eight sections below. Use the fieldbook as a reference for the expanded visits. Keep these observations separate from the original scored checks, adaptive Bee rounds and word-family queues.

| Source under `checks.focus` | What to implement in the game | First acceptance case |
| --- | --- | --- |
| [play_cards](focused-checks.md#shared-play-handoff) | [Available in the game](#story-and-sound-play) for all 12 oral and print lessons. | Resume the second O02.return invitation through the cover. Leave all scoring unchanged. |
| [first_steps](focused-checks.md#first-steps-handoff) | [Available in the game](#letters-and-first-words) for 26 letters and eight first-word lessons. | A known reading mapping does not establish dictation. |
| [consonants](focused-checks.md#consonant-handoff) | [Available in the game](#consonants-and-spelling-choices) for 20 lessons and 76 features. | Record a dropped component separately from the target consonant. |
| [vowels](focused-checks.md#vowel-handoff) | [Available in the game](#long-vowels-and-final-e-checks) for 19 lessons and 49 features. | Check F044.long before the short i reading comparison. Check F045.switch before dictating by meaning. |
| [alternatives](focused-checks.md#alternating-vowel-handoff) | [Available in the game](#alternating-vowels-and-r-checks) for nine lessons and 35 features. | Resume *read* by sentence order. Check an optional related spelling before the next family. |
| [syllables](focused-checks.md#longer-word-handoff) | [Available in the game](#syllables-and-longer-words) for seven lessons, 22 features and 14 reports. | Keep a second showing of the same report as practice. |
| [endings](focused-checks.md#word-ending-handoff) | [Available in the game](#word-endings-and-contractions) for eight lessons, 29 features and 124 sentences. | Resume at turn two of F102.review. F102.dictate must retain its own set. |
| [derivation](focused-checks.md#derivation-handoff) | [Available in the game](#prefixes-and-word-families) for six lessons, 32 features and 24 short reports. | Keep D47 contextual. Compare a known prefix with an unfamiliar technical word. |

**Integration checks.** Export a read-only list from `coverage.lesson_sources` in the [audit](../../scripts/echo_course_audit.py) and compare it with the catalog. Resolve a visit by player, content version, section, full card key, form, direction and turn. Validate the selected card before saving or revealing anything. Keep one lesson entry for O08, LC, LK and LQ, each with both available routes. Match the 163 IDs and reject unknown IDs. Preserve the original 219 focused routes for the 52 Hold lessons.

Use the O02 print tracking visit to check the private handoff. Try a two-word F097 spelling check and F116.apply reading. Verify the learner screen with text scaling and assistive navigation. Restore a partial visit after restarting with an isolated profile. Confirm a second profile sees no notes. Record the first response, assistance and actual displays separately. Compare the observations with the fieldbook across the table.

Finally exercise every supported direction, prior exposures, mixed turns, skips and missing optional save fields. Verify that the same word cannot produce independent evidence twice. Retain the existing practice choice when no conclusion is available. Require classroom review of comparable forms before adding automatic placement rules. The [release checklist](roadmap.md#release-checks) covers the remaining tests.

**Spelling Bee** has its own [skill bank, caller’s sheet and test guide](spelling-bee.md). Choose a pattern for four words, one skill for eight words or a mix of eight skills. Each skill supports [three eight-word rounds](spelling-bee.md#practice-eight-words-at-a-time) without repeated targets. The [mixed visit records](spelling-bee.md#follow-a-skill-across-mixed-visits) map every answer to a skill card. Use a level’s record for its 24 fixed visits. For the offline caller’s shuffled rounds use the key below that preview. The live game uses its own word rotation. Use **Mix two patterns** for two words per group in shuffled order. Give the group names, separate unaided counts and the model sentence on the results screen. **Practice only** revisits one side. **Mix** on a focused result returns to a comparison. Each of the 222 patterns supports three consecutive rounds of four. Every comparison supports six rounds of four. Draw from the least recently used words on each side. Short pattern rounds share the ordinary rotation and review lists. They leave bests and adaptive difficulty unchanged.

[Sentence practice](spelling-bee.md#sentence-practice) is available from a level or a mixed comparison result. Use **Read and cover** for study or have a helper read the matching sentence card aloud. Ask for both missing words in order. Check them together, then invite a sentence of the learner’s own. Use B on a later visit. The activity leaves the review schedule and paused adaptive round intact.

**Review my words** retries individual words. **Review due words** returns successful retries at increasing intervals. Use each word’s own follow-up step to alternate the two sentences, even in a mixed review. Keep the assigned sentence intact. The [printed clue](spelling-bee.md#practice-the-exact-word) uses a blank for the answer and an ellipsis for other pending spellings. Keep those other spellings covered on the results screen until attempted. Both modes allow one to eight words and keep per-player lists independent of the regular rotation, high scores and assessments. Comparisons and links to related practice appear after the last answer. **Try related words** on a review result offers one different target per successful practice group. Count those words in the library rotation as shown, keep the source schedule intact and present comparisons and writing ideas after the last answer.

**Word families** is a separate reading and letter-building activity with a per-player queue. Shared play puts the helper’s sound prompt and Next word first. Family review mixes familiar spellings with longer forms. Both use the existing practice queue and leave placement alone. See the [data contract and tests](word-families.md#for-game-and-curriculum-development) before extending the same vocabulary into another activity.

**For the ROS 2 frog developer** · The game has the original U03/U07 Word Study Check and a separate **Word Study Course**. The course offers 125 word lessons and helper-led word checks by chapter. Each session samples up to two lessons in reading, paper spelling, or both. The offline helper fieldbook also includes oral and letter routes, invented items, and contrast cards.

## First visit reference for the game

Open **Learning Center → Word Study Course → Plan a first visit → Open with helper**. Use the [six starting points](course.md#plan-a-first-visit) to agree on one question. Start with Form A. Use **Later day · Form B** only after checking the date and previous use, including paper and other devices. For F001 use **Check letter history** to review the requested direction. To resume, choose the same player and open **My Course Plan → Review first visits → Open with helper**.

The [planner](../../game/scripts/activities/echo_valley_visit_guide_view.gd) opens the existing play, letter, word and subject screens. It passes the selected form and direction. It keeps age labels private and writes no grade, suggestion or extra copy of the visit. The review list uses the existing records for the 14 activities, including visits opened from a lesson. It also offers paused play and subject work. Finish a paused subject visit before opening an unrelated subject record.

For the eight directional pairs, the [guidance rules](../../game/scripts/activities/echo_valley_visit_guide.gd) use the current record’s outcome. Compare the fieldbook’s `visitOutcome` and `visitAdvice`. The same advice appears when reopening a record elsewhere in the course. A letter observation applies to that action alone. Play ideas require a response note. A subject visit keeps its own observations. Persist the raw turns, form, direction, exposure, card revision and helper choices per player. Recompute advice after an edit. Keep the old observation if its card revision is unavailable and withhold new advice. Store a missing turn as open. A helper preview does not count as presentation. Dictation starts privately and is counted as possible exposure immediately.

| Rehearsal for the developer | Expected result |
| --- | --- |
| Give O05.choose by pointing. Stop after one invitation. | Keep the response and any support. Offer optional play only. |
| Open F001 spelling with only reading history. | Offer guided practice. Keep letter and spelling histories separate. |
| Pause after one F043.long reading and reopen the private plan. | Preserve form and first response. Hide the unused word. Do not combine it with another visit. |
| Change only final e in two fresh F043.long spellings, then edit the second to change only the vowel. | First suggest final e in spelling. Withdraw the suggestion after the edit. Leave any manual choice intact. |
| Repeat a pair in the opposite direction, or supply a word. | Repeated material stays practice. A supported attempt cannot generate independent evidence. |
| Read F116.ion with one unfamiliar spoken word. Later discuss F123.fieldSteady. | Leave the pair open. The new passage keeps separate observations for reading, meaning and related forms. |

**Headless checks.** Run the [planner test](../../tests/echo_visit_guide.gd) from the repository root with Godot and Node.js on PATH. Set `$RunFolder` to a disposable directory. Use the same path for the restart and a fresh path for the inventory and [fieldbook comparison](../../tests/echo_visit_guide_reference.cjs).

```powershell
$Test = (Resolve-Path tests/echo_visit_guide.gd).Path
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("guide-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session | Out-Host
if ($LASTEXITCODE -ne 0) { throw "First visit session failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --verify-guide-reload | Out-Host
if ($LASTEXITCODE -ne 0) { throw "First visit restart failed" }
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("inventory-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --all-guides | Out-Host
if ($LASTEXITCODE -ne 0) { throw "First visit inventory failed" }
node tests/echo_visit_guide_reference.cjs "$env:ECHO_VALLEY_TEST_SAVE.reference"
if ($LASTEXITCODE -ne 0) { throw "Fieldbook cases failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --compare-guides | Out-Host
if ($LASTEXITCODE -ne 0) { throw "First visit comparison failed" }
```

Require `GUIDE_VISITS`, `GUIDE_RESTART`, `GUIDE_INVENTORY` and `GUIDE_REFERENCE` without failures or engine errors. The inventory opens 44 routes across both forms. It checks 32 word pairs by direction, six play invitations, two letter menus and four subject visits. The comparison runs 2,984 pair cases, 216 letter cases and nine play cases against the fieldbook code. It uses simulated observations. Check [subject passages separately](#subject-reading-and-observer-review). Confirm actual screen reader output, physical controller use and agreement between educators in the pilot. The two-sheet tool remains in the offline fieldbook.

### Story and sound play

Open **Learning Center → Word Study Course → Story and sound play**. Choose one of the [32 activities](focused-checks.md#shared-play) and Form A or B. Read the preparation and older-reader suggestion privately. Use familiar objects or another language when needed. Leave the second invitation open if the learner wants to stop.

| Lesson | Learner materials | What stays with the helper |
| --- | --- | --- |
| O01 | Spoken story or acting it out, with no learner board | Story prompts and what to observe |
| O02 | One picture and two lines of English print | The tracking action, starting point or return to the next line |
| O05.choose and O07.match | Two pictures in the original order with accessible names | The anchor word, answer position and reason |
| Other O03–O12 invitations | Blank counters with add, remove and clear controls | The target sound, beat or word count |
| O09–O12 after listening | Optional letter tiles. O11 shows the starting word and result. O12 starts with the original word and lets the learner change one selected tile. | The requested change, teaching example and response notes |

**Back to helper** puts up a neutral cover. Turn the device away before selecting **Resume with helper**. **All done → Finish with helper** closes the visit. To pause instead, use **Save and pause** on the helper screen. The same player can resume at the same invitation through the cover. For another day or another form, finish the current visit first.

**Private records.** Use **Play notes → Open private play notes** to review finished visits. The game saves the date, activity, form, turn, response mode, support and materials opened. A blank row remains open. **Skipped** records a declined turn. Typed first and later responses are limited to 160 characters each. They stay in memory unless the helper selects **Save private text for both invitations**. That action copies the current text into the local player journal. Later edits require another explicit save. To remove stored text while the visit is open, clear it and save again. Keep names and identifying details out of responses.

**Practice and print.** Choosing a play activity adds it to **My Course Plan → Chosen play activities**. A choice is independent of spelling and reading goals. A displayed page or letters can make a later check familiar. Spoken words, picture names and private prompts alone do not flag print. Opening a board records the material, never an answer. Ask what the learner actually saw.

**Developer checks.** The catalog matches play cards to the separate oral lesson list. `echo_valley_play.gd` maintains `course_v1.play` with `draft`, `visits` and `choices`. A visit has an ID, day, full key, form, current turn and two independent rows. `echo_valley_play_view.gd` builds fresh controls when switching between helper and learner. Keep these records separate from focused marks, rewards and placement.

Run the [play test](../../tests/echo_shared_play.gd) from the repository root with Godot on PATH and an existing disposable `$RunFolder`. Use the same save path for the first two commands. Reserve its `.paused` copy for the restart check.

```powershell
$PlayTest = (Resolve-Path tests/echo_shared_play.gd).Path
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("play-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $PlayTest -- --test-session | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Visit test failed" }
godot --headless --audio-driver Dummy --path game --script $PlayTest -- --test-session --verify-play-reload | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Restart test failed" }
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("boards-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $PlayTest -- --test-session --all-play-cards | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Board test failed" }
```

Require `PLAY_VISITS`, `PLAY_RESTART` and `PLAY_CARDS` with no failures or engine errors. The first two runs exercise file persistence and interruption. The last uses an in-memory journal for all 128 invitations and a JSON round trip for all 64 visits. Follow with actual device and learner trials, especially for large type, symbol recognition, assistive input and the return cover.

### Letters and first words

Open **Learning Center → Word Study Course → Letters and first words → Open with helper**. Keep this screen private. Start with one relevant question. Older readers can go directly to a word pair. Use a familiar response method and stop whenever needed. See the [lesson decisions](focused-checks.md#letters-and-first-words) for examples.

**One letter at a time.** Choose a form and letter, then one task under lowercase or uppercase. Ask for a sound before supplying the letter name or an example. The six tasks separate sound production, choosing by sound, finding by name, matching cases, naming and forming a letter from memory. The sound tasks use *qu* while naming uses *q*. The extra LX task asks for the final two sounds in order, without showing print. Alternative pronunciations and motor barriers can leave the question open. Form B varies anchors and positions but repeats the letter. No action changes a mapping history.

**One word pair.** Choose **Reading history** or **Spelling history** and select only mappings the learner has used in that direction. **Include first seven** adds m, a, s, t, i, p and n to that list. Select a mapping again to remove it. Choose **Review reading pairs** or **Review spelling pairs**.

| Lesson | Required mappings for the selected pair | Observe |
| --- | --- | --- |
| F001 | All seven, even if these words use fewer | Blending or representing three sounds in order |
| F002–006 | The letters in these two words | The named short vowel across different consonants |
| F008 | qu | The opening pair only |
| F010 | y | The initial consonant only |

1. Preview the two words privately. Confirm spoken familiarity and check for earlier teaching, testing or print, including paper and other devices. Choose **Practice or prior exposure** if uncertain. Keep B for a later day. The game blocks a fresh B if this player opened A for this lesson today or on a later recorded date. Confirm the timing yourself when earlier evidence is elsewhere.
2. For reading, **Show learner card** reveals just one word. For dictation, the private script gives the word, its meaning cue and the word again. Say them aloud and select **Cover screen** before handing over the device. Use paper, tiles or a keyboard. **Back to helper** and controller Back on a learner card both show a neutral cover. Turn the screen away before **Resume with helper**.
3. Record the first attempt, response method and one observation. **Target difficulty** means an unaided difficulty with the named feature. Use **Other feature**, **With support** or the appropriate open observation otherwise. **Save and pause** leaves a turn unmarked. After one mark, **Continue turn 2** starts the second question. **Pause or finish** leaves unasked words untouched. Return through **Resume visit** or **Visit notes and corrections**. Use **Correct turn** to amend a response without presenting another trial.
4. Read both observations before choosing instruction. Two independent successes describe this pair only. Two unaided difficulties with the target suggest focused practice. A mix of marks, support, language or access concerns, or a newly discovered unfamiliar word leaves the decision open. An unconfirmed or previously exposed pair stays rehearsal. No result sets placement, awards fireflies or edits the scored course queue.
5. **Choose this practice** adds a voluntary activity to **My Course Plan → Chosen letter and word practice**. **Model and practice** opens the lesson examples and records possible exposure. For words, model one, work through the guided example, offer the repair if needed and read the short line together. Supply unfamiliar words in the line. Try the transfer suggestion in another setting.

**Privacy and persistence.** The game stores the activity, date, form, case or direction, starting history, ordered words, marks, modes and exposure per player. Typed text stays in memory by default. **Save private text for this turn** copies just that response, up to 160 characters, to the local journal. Clear the field and save again to remove it. A later edit needs its own save. Keep identifying details out of the notes. The cover helps with a shared screen. It does not lock the player journal.

**Developer handoff.** [First steps](../../game/scripts/activities/echo_valley_first_steps.gd) stores histories, visits and choices under `course_v1.first_steps`. The [view](../../game/scripts/activities/echo_valley_first_steps_view.gd) uses separate controls for private and learner screens. Index the first-word targets alongside other course exposure words. Previewing a pair leaves both unused. Opening dictation, showing a reading card or marking a turn records the current word. Reopening that turn keeps its original status. A different activity can make a still-unopened word familiar during a pause. The catalog validates optional cards individually. A saved visit whose card revision no longer matches is retained without fresh advice.

Run the [isolated test](../../tests/echo_first_steps.gd) in the same environment as the play test. The first two runs use a real disposable player journal, a paused copy and a second profile. The inventory uses an in-memory journal.

```powershell
$FirstTest = (Resolve-Path tests/echo_first_steps.gd).Path
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("first-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $FirstTest -- --test-session | Out-Host
if ($LASTEXITCODE -ne 0) { throw "First visit test failed" }
godot --headless --audio-driver Dummy --path game --script $FirstTest -- --test-session --verify-first-reload | Out-Host
if ($LASTEXITCODE -ne 0) { throw "First visit reload failed" }
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("inventory-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $FirstTest -- --test-session --all-first-steps | Out-Host
if ($LASTEXITCODE -ne 0) { throw "First steps inventory failed" }
```

Require `FIRST_VISITS`, `FIRST_RESTART` and `FIRST_INVENTORY` without failures or engine errors. The full run covers 626 letter tasks across cases and forms, including the two oral x prompts, and 32 pairs containing 64 words. Check touch, screen reader announcements, physical controller navigation and actual learner responses separately.

### Consonants and spelling choices

Open **Learning Center → Word Study Course → Consonants and spelling choices → Open with helper**. Use the [lesson list](focused-checks.md#what-each-lesson-covers) to pick one feature. Start with reading or switch to spelling. Have a pencil, tiles or an accessible communication method ready. Only the helper records observations.

1. **Reserve a pair.** The private preview shows both items. Ask about spoken familiarity and earlier practice. Check paper, other devices and other activities. A form uses the same words for reading and spelling. If either word has been shown, tested or taught, choose **Practice or prior exposure**. Use B on a later day. The game checks recorded A attempts for this feature and asks the helper to confirm timing.
2. **Present one item.** For reading, **Show learner card** displays an unmarked word or sentence. For spelling, say the word, the private cue and the word again. Ask for the whole spelling and check only the indicated part. Use **Cover screen** before passing the device. **Back to helper** shows a neutral cover. Turn the device away before resuming.
3. **Describe the first attempt.** Select a response method. Where parts are listed, mark each preserved part **Observed**, each different part **Changed** and any uncertain part open or unclear. Use **With support** after a clue. Then record the whole attempt. For *three*, observe th and r separately. For *squid*, listen for s, k and w. Accept local pronunciations.
4. **Pause or continue.** A first mark unlocks **Continue turn 2**. Pausing leaves the next word unused. The same player can return through **Resume visit** or **Visit notes and corrections**. **Correct turn** amends the same record without showing a new card. Print encountered during a pause can make an untouched item familiar.
5. **Teach after both turns.** Open **Model, repair and transfer** privately. Use the model and guided example, then show the short transfer line. Under F028 compare either end of either word separately. Under F020 and F021, **Mix four vowels after teaching** offers practice across the four endings. Opening examples can make future items familiar. **Choose this practice** adds the specific feature to **My Course Plan → Chosen consonant practice**. A helper may remove it independently of any marks.

| Example | How to interpret the visit |
| --- | --- |
| F021.onk with *bonk* and *honk* | If the vowel and nasal sound are observed twice and only the final k changes twice, two unaided **Target difficulty** marks suggest practicing last k. Different changes, missing evidence or a supplied answer leave the question open. |
| F028.open with *plant* and *plump* | Keep the two edges separate and describe each word individually. After both turns, try the opening of *plump* in *plum* or the ending of *plant* in *hunt*. |
| F029.c with *cot* and *cup* | Reading gives individual word observations. On a fresh spelling pair the same initial spelling can be compared across both attempts. |
| F040.old with *gold* and *fold* | Two ending changes with the vowel preserved call for checking the ending separately. Keep the vowel decision open. |
| F040.wind | Reading only. Record each sentence’s pronunciation and meaning in order. B reverses the senses. Neither visit suggests placement. |

**Saved observations.** The game keeps marks, parts, mode, date and exposure for each turn. It keeps the practice displays and response separate. Typed text stays in memory unless the helper chooses **Save private text for this turn** or **Save private practice text**. Each action saves just that field, up to 160 characters. Clear and save again to remove it. Omit personal details. No response changes rewards, placement or the scored course queue.

**Implementation.** [Shared visits](../../game/scripts/activities/echo_valley_pair_visits.gd) and the [shared view](../../game/scripts/activities/echo_valley_pair_view.gd) also serve first steps. The [consonant rules](../../game/scripts/activities/echo_valley_consonants.gd) validate optional cards and interpret their positions. The [consonant view](../../game/scripts/activities/echo_valley_consonant_view.gd) handles private previews, comparisons and transfer. Use the [handoff contract](focused-checks.md#consonant-handoff) when extending these screens. Store the feature key, direction, mode, revision, form, visit ID and turn in `course_v1.consonants`. Use turn order to distinguish repeated spellings. Keep older records with unavailable revisions out of current advice.

**Headless checks.** Use the repository root, a disposable `$RunFolder`, Godot on PATH and Node.js for the optional comparison. The [panel test](../../tests/echo_consonants.gd) exercises the controls. The [comparison script](../../tests/echo_consonant_reference.cjs) runs the fieldbook’s own functions with fictional observations.

```powershell
$Test = (Resolve-Path tests/echo_consonants.gd).Path
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("consonants-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Consonant visit test failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --verify-consonant-reload | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Consonant reload failed" }
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("compare-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --all-consonants | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Consonant inventory failed" }
node tests/echo_consonant_reference.cjs "$env:ECHO_VALLEY_TEST_SAVE.reference"
if ($LASTEXITCODE -ne 0) { throw "Fieldbook comparison generation failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --compare-consonants | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Fieldbook comparison failed" }
```

Require `CONSONANT_VISITS`, `CONSONANT_RESTART`, `CONSONANT_INVENTORY` and `CONSONANT_REFERENCE` without engine errors or failures. Each form has 76 reading and 75 spelling visits. Across both forms, 220 visits compare a feature, 80 record individual words and two compare meaning in context. Check classroom interpretation, screen reader order, touch, physical controls and legibility separately.

### Long vowels and final e checks

Open **Learning Center → Word Study Course → Long vowels and final e checks → Open with helper**. The separate **Long vowels & final e** menu opens practice sentences. To keep a new word available for an independent attempt, start with the check. The [lesson list](focused-checks.md#long-vowels-and-final-e) explains which contrast each card samples.

1. **Choose one feature privately.** Pick reading or spelling and a form. Confirm spoken familiarity and check paper records and other devices. Reading and spelling share the same words. Keep B for a later day. If either word has appeared before, use practice.
2. **Check earlier reading when asked.** F044.short follows F044.long. F045.meaning follows F045.switch. Both earlier readings must be independent and every sound observed. A helper can verify an earlier record elsewhere or choose guided practice. A learner may point to a clue or need help explaining a correct reading. Record that help separately.
3. **Show one item at a time.** Reading shows a plain word or sentence. For spelling, keep the screen private, dictate the word, give the meaning cue and repeat the word. Use paper, tiles or the usual response method. Cover the screen before passing it back. Mark each relevant part and the whole attempt separately.
4. **Review both turns.** A change to final e twice can suggest that feature if the other letters stayed intact. A vowel change on one turn and a missing e on the other leaves the question open. F049.ce and F049.ge separate the vowel from the final consonant. F057 reading leaves written i open. Keep local speech and explanations separate from accuracy.
5. **Teach after the check.** Open **Model, repair and transfer** for the private examples and any base or explanation. Show the transfer line after teaching. Practice responses and first attempts stay separate. Use **Choose this practice** to add the feature to **My Course Plan → Chosen vowel practice**. The two text fields save only on explicit request. No score or automatic placement changes.

| Try this | Expected record |
| --- | --- |
| Read *not* and *note* independently, then choose **Try spelling by meaning**. | The earlier reading visit is identified. A supported second reading requires another verified record or guided practice. The helper alone sees the cue for *rode*. |
| Spell *meet* and *meat* under F053.choice. | Each spelling and its other letters stay separate. The comparison gives no general placement. |
| Read the two sentences for *row*. Try a pretend sign under F058. | Keep the two meanings by turn. An invented sign supplies no real-word reading evidence. |
| Leave an ea family reserved and try F054. | **Review ea reservation** returns to the existing reservation. The two ea readings and mixed dictations leave the reserved examples covered. |

**Implementation.** [Feature visits](../../game/scripts/activities/echo_valley_feature_visits.gd) and [feature screens](../../game/scripts/activities/echo_valley_feature_view.gd) serve consonants and vowels. The [vowel rules](../../game/scripts/activities/echo_valley_vowels.gd) validate the permitted directions, private spans and part names. The [vowel screens](../../game/scripts/activities/echo_valley_vowel_view.gd) link related checks. Store `course_v1.vowels` separately for each player. Recheck the recorded source after corrections and reload. A missing or disqualified source keeps the dependent visit as rehearsal. See the [data contract](focused-checks.md#vowel-handoff).

**Headless checks.** From the repository root with Godot and Node.js on PATH, use a disposable `$RunFolder`. The [panel test](../../tests/echo_vowels.gd) needs a new path for each session except the explicit restart. The [fieldbook comparison](../../tests/echo_consonant_reference.cjs) runs on synthetic examples.

```powershell
$Test = (Resolve-Path tests/echo_vowels.gd).Path
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("vowels-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Vowel visits failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --verify-vowel-reload | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Vowel reload failed" }
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("inventory-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --all-vowels | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Vowel inventory failed" }
node tests/echo_consonant_reference.cjs "$env:ECHO_VALLEY_TEST_SAVE.reference" vowels
if ($LASTEXITCODE -ne 0) { throw "Fieldbook cases failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --compare-vowels | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Vowel comparison failed" }
```

Require `VOWEL_VISITS`, `VOWEL_RESTART`, `VOWEL_INVENTORY` and `VOWEL_REFERENCE` with no engine errors. Across both forms there are 88 reading and 78 spelling visits. Of these, 36 allow a narrow suggestion, 94 record individual words, 32 compare examples, two use invented labels and two compare meanings in context. Test screen reader order, physical controls, touch, legibility and agreement between observers with the intended readers and devices.

### Alternating vowels and r checks

Open **Learning Center → Word Study Course → Alternating vowels and r checks → Open with helper**. Choose one [lesson and feature](focused-checks.md#alternating-vowels-and-r). Use **Alternating vowels and r practice** for the nine guided lessons. Start with the check if you need an independent observation. Shared examples can make a later word familiar.

**Reading.** Show just the word or sentence. Cover it before returning the screen to the helper. In F070.place let the reader point to the vowel team or explain its position. Wait until both turns are complete to give the explanation. Use F078, F081 and F082 to record local pronunciation or stress. Check written r in a separate dictation with a fresh word.

**Meaning and stress.** F072.bow, F076.read and F081.perfect each have two sentences per form. The other form reverses the order of meanings. Record what the learner understood separately from the vowel or beat. For D31, a learner might identify *yesterday* correctly while giving *read* the vowel in *seed*. Mark the time observed and the vowel changed. A spelling cannot distinguish these readings.

**Try an optional related spelling.**

1. Choose **Spelling → Form B → F084 → Ear** on a later day with both words unused. Dictate *wear* using the private meaning cue. Cover the screen and record the first response.
2. Choose **Dictate a related word** to try *wears*, or go straight to **Continue turn 2**. The option stays closed after a skip, access barrier or unclear response. Keep the first spelling covered.
3. Mark the base and ending independently. If the learner repeats *wear* for *wears*, the base was retained and the ending changed. Choose **Save and return to visit**. Pausing here keeps the second word covered. Reopening an earlier related record preserves its original exposure status.
4. Continue to *swear*. This is a different family. The related spelling contributes no extra trial or score. Use **Model, repair and transfer** after the two main responses. Keep a chosen feature in **My Course Plan → Chosen alternating vowel practice**.

**Prior encounters.** Review paper work and other devices. The game links four F070 bases to their inflected forms and six F084 words to their related spellings. Seeing *boys* can make *boy* familiar and seeing *stairs* can make *stair* familiar. The optional word gets its own prior-exposure flag. Dictating *wear* immediately before *wears* still allows a first observation of the ending. Earlier use of *wears* makes that observation rehearsal. Use **Review ea reservation** under F076 to return to an active F077 reservation.

**Interpretation.** Only the six reading features listed in the [lesson guide](focused-checks.md#alternating-vowels-and-r) can suggest a narrow practice activity. Both independent attempts must change the same vowel with other sounds intact. The spelling comparisons, local speech notes, invented labels and sentence meanings do not set placement. The older F069 sample with *loin* and the F081 sample reaching isolated *perfect* stay observational. F081 Form B can end after *perch* alone.

**Implementation.** The [card rules](../../game/scripts/activities/echo_valley_alternatives.gd) and [private screens](../../game/scripts/activities/echo_valley_alternative_view.gd) use the [shared vowel checks](../../game/scripts/activities/echo_valley_vowel_features.gd) and [follow-up controls](../../game/scripts/activities/echo_valley_vowel_feature_view.gd). Keep each player's `course_v1.alternatives` separate. The optional `relative` object stores the exact word, replay flag, base and ending. Save exposure before revealing its cue. Restore the main turn independently. The [handoff](focused-checks.md#alternating-vowel-handoff) covers eligibility and the protected examples.

**Headless checks.** Use a disposable `$RunFolder` with Godot and Node.js on PATH. The [panel tests](../../tests/echo_vowels.gd) use `--alternatives` for this bank. The [fieldbook comparison](../../tests/echo_consonant_reference.cjs) accepts `alternatives` as its final argument.

```powershell
$Test = (Resolve-Path tests/echo_vowels.gd).Path
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("alternatives-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --alternatives | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Alternating vowel visits failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --alternatives --verify-vowel-reload | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Alternating vowel restart failed" }
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("inventory-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --alternatives --all-vowels | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Alternating vowel inventory failed" }
node tests/echo_consonant_reference.cjs "$env:ECHO_VALLEY_TEST_SAVE.reference" alternatives
if ($LASTEXITCODE -ne 0) { throw "Fieldbook cases failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --alternatives --compare-vowels | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Alternating vowel comparison failed" }
```

Require `ALTERNATIVE_VISITS`, `ALTERNATIVE_RESTART`, `ALTERNATIVE_INVENTORY` and `ALTERNATIVE_REFERENCE` with no engine errors. Both forms together have 60 reading and 56 spelling visits. Check all 232 main turns and six optional dictations. Compare context, accessibility, pronunciation and spelling decisions with two helpers on the intended devices.

### Syllables and longer words

Open **Learning Center → Word Study Course → Syllables and longer words → Open with helper**. Pick a [lesson and feature](focused-checks.md#syllables-and-longer-words). Use **Longer word practice** for a guided lesson. If you want an independent sample, check before sharing examples.

1. **Start with the whole word.** Check spoken familiarity, other activities, paper work and other devices privately. Show one plain word for reading. For spelling, keep the screen hidden and say the word, the cue and the word again. The two directions share words. Keep B for another day.
2. **Keep the first attempt.** For F090 record where the reader first divided the word, or choose **Read as a whole**. If the reader starts with a short vowel in *lotus*, then changes the grouping unaided, keep the first vowel observation and select **Independent repair** under **Second attempt**. Use **Changed after a cue** when help prompted the change.
3. **Check the rest of the word.** A missing opening in *ignite* calls for checking that part before deciding about final e. A local glide in *bias* gives no evidence about written vowel order. In *hurdle*, distinguish the vowel from the final unit. The separate F089 joining check retains its own cursor and results.
4. **Try a report before teaching.** After two recorded reading turns, choose **Show short report** or **Seen elsewhere · show as rehearsal**. The learner sees two plain sentences. Use **Back to helper** and pass the covered screen back. Ask the private question. Accept an equivalent explanation, gesture or communication aid.
5. **Record reading and meaning separately.** A learner can self-correct *miner* and still need help explaining the lamp. Save both observations. **Review report notes** opens the record privately. **Show report again** records a repeat and preserves the original judgments. Spelling visits have no report.
6. **Teach and revisit.** Use **Model, repair and transfer** after checking. **Choose this practice** keeps the feature in **My Course Plan → Chosen longer word practice**. The first response and practice text save only on explicit request. Neither a repair nor a report changes scores or placement.

**Shared reports.** Each lesson has one report per form. F090.open A and F090.closed A both use the *miner* report. Showing it under a second feature makes that showing rehearsal. The second visit has its own blank observations. Form B uses *nylon*. Every word the learner sees counts toward later checks, including *wall* and *tunnel* in the first report.

**Implementation.** The [syllable rules](../../game/scripts/activities/echo_valley_syllables.gd) and [private report screens](../../game/scripts/activities/echo_valley_syllable_view.gd) use `course_v1.syllables`. Keep the grouping and second attempt on the same row. The optional report stores the target, text revision, prior encounter, outside history, repeat status, reading and meaning. Save the report and exposure together before display. An unavailable report version keeps its record separate from the current question. See the [handoff contract](focused-checks.md#longer-word-handoff).

**Headless checks.** Run the [panel test](../../tests/echo_syllables.gd) from the repository root. Use a disposable `$RunFolder` with Godot and Node.js on PATH. Keep the same path for the restart, then use a fresh path for the inventory and the [fieldbook comparison](../../tests/echo_consonant_reference.cjs).

```powershell
$Test = (Resolve-Path tests/echo_syllables.gd).Path
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("syllables-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Longer word visits failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --verify-syllable-reload | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Longer word restart failed" }
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("inventory-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --all-syllables | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Longer word inventory failed" }
node tests/echo_consonant_reference.cjs "$env:ECHO_VALLEY_TEST_SAVE.reference" syllables
if ($LASTEXITCODE -ne 0) { throw "Fieldbook cases failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --compare-syllables | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Longer word comparison failed" }
```

Require `SYLLABLE_VISITS`, `SYLLABLE_RESTART`, `SYLLABLE_INVENTORY` and `SYLLABLE_REFERENCE` without engine errors. Both forms together have 44 reading and 44 spelling visits. Of these, 40 check a matched feature, 24 compare examples and 24 keep observations word by word. Check physical input, screen reader order, legibility and agreement between helpers separately with the intended readers.

### Word endings and contractions

Open **Learning Center → Word Study Course → Word endings and contractions → Open with helper**. Choose a [lesson and feature](focused-checks.md#word-endings-and-contractions). For teaching without a check, open **Word ending practice**. Use a familiar spoken word and the learner’s usual response method. Reserve the other form for another day.

1. **Listen before asking for the base.** For F097–F102, show the plain sentence. After the first reading, ask for the word without its ending. In spelling, keep the screen covered and dictate the word and sentence before asking about the base. Record the whole response and each part separately. A familiar base such as *seed* can be recorded alongside a first encounter with *seeded*.
2. **Compare three endings later.** In F099 and F102, use the three-word reading review after the individual endings. Switch to spelling for a different three-word set. For example, F102.review A uses *plucked*, *seeded* and *plowed*. F102.dictate A reserves *dented*, *roared* and *whisked*. Finish or skip each turn before moving on. A skipped sentence counts as encountered. An unopened sentence remains available.
3. **Check doubling in spelling.** In F104 ask for the whole spelling, original base and reason. Compare *tagging* with *beeping*. Distinguish the consonant choice from the suffix letters. Keep mixed past-tense examples separate. A repeated isolated change on a fresh matched pair can suggest focused practice. Help, local variation or conflicting evidence keeps the judgment open.
4. **Rebuild the short form in context.** F108 gives the helper the full words and missing letters. In spelling, dictate the expanded sentence. For *she’s eaten*, say *she has eaten*. Offer paper or tiles for an inaccessible apostrophe key. Record a keyboard barrier separately. All contractions are context practice. Use F109 for ownership.
5. **Teach after the last turn.** Open **Model, repair and transfer** or save a feature with **Choose this practice**. Find it under **My Course Plan → Chosen word ending practice**. Typed notes stay in the session unless explicitly saved. No result changes placement or awards points.

**Implementation.** The [ending rules](../../game/scripts/activities/echo_valley_endings.gd) and [private screens](../../game/scripts/activities/echo_valley_ending_view.gd) use `course_v1.endings`. Each opened row stores its day, earlier whole-word encounter and, where applicable, prior base familiarity. Record every word in the original sentence in both directions. A prior reading of the same target makes spelling rehearsal. Check the [handoff contract](focused-checks.md#word-ending-handoff) for validation and resume rules.

**Headless checks.** Run the [panel test](../../tests/echo_endings.gd) from the repository root with Godot and Node.js on PATH. Set `$RunFolder` to a disposable directory. Use the same synthetic profile for the restart and a new path for the inventory and [fieldbook comparison](../../tests/echo_consonant_reference.cjs).

```powershell
$Test = (Resolve-Path tests/echo_endings.gd).Path
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("endings-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Word ending visits failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --verify-ending-reload | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Word ending restart failed" }
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("inventory-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --all-endings | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Word ending inventory failed" }
node tests/echo_consonant_reference.cjs "$env:ECHO_VALLEY_TEST_SAVE.reference" endings
if ($LASTEXITCODE -ne 0) { throw "Fieldbook cases failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --compare-endings | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Word ending comparison failed" }
```

Require `ENDING_VISITS`, `ENDING_RESTART`, `ENDING_INVENTORY` and `ENDING_REFERENCE` without engine errors. The two forms cover 54 reading and 54 spelling visits. Of these, 64 check a matched feature, 28 compare examples and 16 use contractions in context. The comparison checks 224 prompts and 51,384 simulated judgments. Check physical controls, screen reader order, readability and agreement between helpers with intended users.

### Prefixes and word families

Open **Learning Center → Word Study Course → Prefixes and word families → Open with helper**. Pick a [lesson and feature](focused-checks.md#prefixes-and-word-families). For teaching alone use **Prefix and suffix practice**. Keep the helper’s screen private. An exact search can locate a word on either form without marking it as seen.

1. **Choose a starting point.** For a beginning reader try acting out an action with *un*. For an older reader choose a familiar subject. Under **Find a word or lesson**, try *overwater*, *inject* or F116. A match for a related word leads to the corresponding card. Check the direction, form and both spoken words. Reserve the second form for a different day.
2. **Take the whole response first.** Show only the sentence or short report for reading. For spelling, say the word, read the text and repeat the word with the display covered. Use the learner’s usual response method. Record the whole attempt and its parts before teaching.
3. **Ask about meaning and family.** Record **Spoken familiarity**, **Meaning in this text** and **Family connection** separately. Reading also has **Pronunciation**. A gesture or paraphrase can convey meaning. For *injection*, compare *inject* with the added *ion*. For *resin*, accept that the opening letters need no split. Keep an independent reading intact if the learner needs help explaining it.
4. **Use the evidence for the right question.** Only a fresh matched pair of known spoken words can suggest a repeated difficulty. Look for the same changed part twice with the rest intact. An unfamiliar word or uncertain local pronunciation leaves the decision open. Keep individual spellings and comparisons descriptive. F112.bridge, F119.rhythm and F119.family always stay in context practice.
5. **Check transfer.** After both turns, use **Model, repair and transfer**. Save the feature with **Choose this practice** and revisit it in **My Course Plan → Chosen prefix and suffix practice**. Each lesson’s **apply** card has two short reports per form. Ask for the subject meaning after the first attempt. A new idea may need teaching even when the reader knows the spelling.

**Example visit.** Search for *overwater* in reading. Open F113.over B. If the learner already knows the spoken word and reads accurately, record an independent reading. If you explain the prefix afterwards, mark the explanation as supported. Pause before *overbook*. A previous encounter with *water* stays separate from the first reading of *overwater*. If *overbook* is unfamiliar, leave the decision open. Later spelling of those same words is rehearsal.

**Implementation.** The [private screens](../../game/scripts/activities/echo_valley_derivation_view.gd) and [family rules](../../game/scripts/activities/echo_valley_derivation.gd) use `course_v1.derivation`. [Sentence handling](../../game/scripts/activities/echo_valley_sentence_visits.gd) validates reviewed spellings, records all words in the presented text and restores opened rows. Keep the related word separate from the spelling span. Follow the [handoff contract](focused-checks.md#derivation-handoff) for exposure, evidence and privacy. Search terms stay out of the save. Typed response notes require explicit saving.

**Headless checks.** Run the [panel test](../../tests/echo_derivation.gd) from the repository root with Godot and Node.js on PATH. Use a disposable directory for `$RunFolder`. Keep the same path for the restart, then use a fresh path for the inventory and the [fieldbook cases](../../tests/echo_consonant_reference.cjs).

```powershell
$Test = (Resolve-Path tests/echo_derivation.gd).Path
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("derivation-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Word family visits failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --verify-derivation-reload | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Word family restart failed" }
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("inventory-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --all-derivations | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Word family inventory failed" }
node tests/echo_consonant_reference.cjs "$env:ECHO_VALLEY_TEST_SAVE.reference" derivation
if ($LASTEXITCODE -ne 0) { throw "Fieldbook cases failed" }
godot --headless --audio-driver Dummy --path game --script $Test -- --test-session --compare-derivations | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Word family comparison failed" }
```

Require `DERIVATION_VISITS`, `DERIVATION_RESTART`, `DERIVATION_INVENTORY` and `DERIVATION_REFERENCE` without engine errors. Both forms together give 64 reading visits and 64 spelling visits. Of these, 60 check a matched feature, 52 compare examples, four preserve word-specific judgments and 12 are context practice. The comparison covers 256 prompts and 45,824 simulated judgments. Physical controls, assistive reading and agreement between helpers need field review.

### Subject reading and observer review

Use [the two-sheet comparison](course.md#compare-two-helper-sheets) to rehearse the observation rules. Print blank copies from the offline fieldbook and use one presentation in either client. This review is separate from student progress. Never import the pair of labels as two attempts. In particular a shared skip, cue, prior exposure or access barrier cannot count toward a placement rule.

**Helper rehearsal.** [Practice observing](course.md#practice-observing) lives in the offline fieldbook. The fictional R01–R24 cases use a full activity key, exact task, section and field name. `rehearsalFields` resolves those names and the worked labels against `sheetSections`. If a label disappears, ask the helper to choose another case. Each case starts with empty selections. An explicit Open is distinct from a missing choice. The second helper gets fresh controls behind a cover. Display the worked labels only after the last helper has submitted.

Keep this route separate from game prompts, saves and comparisons. It has no test form, grade result or exposure event. The [fieldbook test](../../tests/echo_course_helper.cjs) checks 72 decisions in both modes. It checks that the first helper cannot edit the second submission, stale handoffs do nothing and an existing plan, exposure set and review tally survive unchanged. For a visual check, compare R12 at phone width. The written responses should each stay on one line. Then try R06 with only a keyboard, leaving the first selection blank to check focus recovery.

**Later visits.** [Teach and revisit](course.md#teach-and-revisit) uses the observer tasks in the offline fieldbook. The four printed fields identify the full activity key, earlier form, task including direction or letter action and case, and selected feature. Resolve them together against the current task list. An unknown combination stays open. A route restores only a guide. For game integration, keep dated records under the active profile and verify the content revision before comparing labels. Never infer prior exposure, mastery or support from a route.

Keep launch and recording separate. In the fieldbook, `returnGate` checks the later day, material, prior encounters and any letter prerequisites again on launch. It uses the existing private activity or preview. Only real presentations use the normal visit log. `returnReview` describes a separate helper entry. Preserve open turns, changing support, local speech and interrupted sessions. Do not combine two partial visits into a pair.

To check a client, use `F043.long / A / Spell / Final e`. Confirm the same-day hold. On another day present one B word in reading and confirm the spelling route now holds that word for practice. Reload the fieldbook and reenter the printed route. Verify that neither dates nor responses return. Try a second subject word and an uppercase letter action to catch lost task detail. The [headless tests](../../tests/echo_course_helper.cjs) cover all 596 printed routes. Cross-device checks still require the helper’s records.

**Paper workflow.** The [fieldbook](helper.html) generates both copies and both entry screens from `sheetSections`. Each number is local to its row. Transcription keeps the label text. The [agreement tally](course.md#review-agreement-across-visits) uses explicitly selected pairs of completed sheets. Group by full card key, form and exact task, then keep the turn and field separate. Never transfer these counts to a player journal. The [fieldbook test](../../tests/echo_course_helper.cjs) compares printed choices with the entry labels for all 114 combinations. It checks missing and held labels, removal after editing, separate letter cases and the difference between local variation and help.

Open **Word Study Course → Subject vocabulary**. Choose a family and one form. Dictate privately, show the unmarked reading words, then show the passage. Select **Return to helper** and take back the screen before opening private observations. Ask the meaning question. On a transfer card a separate prompt invites the reader to build a related word. Wait for that attempt before showing a possible response. Open **Show reading key privately** to check the first reading. Closing the key keeps any marks already entered.

**From a focused check.** After a root or combining-form check in **Focused checks**, or a stress pair in **Word applications**, choose **Try a subject passage** on the result. Use **View focused visits** for an earlier form. Each eligible visit links to one passage, including a two-turn check. Reading and spelling lead to the same subject record for that card and form. Save any focused review notes before leaving the review screen.

| What the helper sees | What happens |
| --- | --- |
| Try a subject passage | The form on that visit opens at covered dictation. Choosing the link alone presents no target words. |
| Resume subject passage | The same card and form resume the saved step. Private notes reopen behind the cover. |
| Review subject observations | A completed form opens behind the cover for editing. The learner does not repeat the prompts. |
| Another subject visit is paused | Return to **Subject vocabulary** to finish it or deliberately discard the draft. The link never replaces another draft. |

Saving or pausing returns focus to the link that opened the passage. After a restart, use **Saved course check results** or **Subject vocabulary** to resume. A skipped first turn, missing link or mismatch between the saved turn and the selected family leaves the passage unavailable from that visit. Helpers can still choose the family separately.

**Check the two word orders.** On F122.shift B reading, the learner sees *solidity · solid*. Open **Review turn 1 privately** after the response. Record each word’s stress separately. **Show word and comparison** shows beats 2 and 1 in printed order, then explains the comparison starting with the base. The linked F122.fieldShift B passage has a different pair, *practicality · practical*, with beats 3 and 1. These are two separate observations. The focused spelling turn asks about the spelling of the base and has no stress pickers.

The [headless subject test](../../tests/echo_subject_visits.gd) checks the fields and journal round trip for every form. It also drives both forms of F121.hydro, F120.fieldPort, F122.fieldShift, F123.fieldShift and F123.fieldSteady through the interface. It loads the panel and journal directly so you can run it before importing the 3D world. Set `$RunFolder` to an existing disposable directory. Launch from the repository root with the Godot executable on PATH. The second invocation reads the paused and completed test journals in a fresh process.

```powershell
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("subject-" + [guid]::NewGuid().ToString("N") + ".json")
$SubjectTest = (Resolve-Path tests/echo_subject_visits.gd).Path
godot --headless --audio-driver Dummy --path game --script $SubjectTest -- --test-session | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Subject visit test failed" }
godot --headless --audio-driver Dummy --path game --script $SubjectTest -- --test-session --verify-subject-reload | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Subject restart test failed" }
$env:ECHO_VALLEY_TEST_SAVE = Join-Path $RunFolder ("links-" + [guid]::NewGuid().ToString("N") + ".json")
godot --headless --audio-driver Dummy --path game --script $SubjectTest -- --test-session --all-subject-links | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Subject link test failed" }
```

The third command runs the longer interface test in a separate disposable journal. Require `SUBJECT_LINKS` with 56 combinations and no failures. For each case it starts from a fresh history, opens the matching passage, checks the private dictation and learner screens, saves only a word-building observation and returns to results.

Require `SUBJECT_VISITS` and `SUBJECT_RESTART` with no failures and check the engine logs for script errors. The test compares all 26 catalog cards with the bundled source. It reopens the journal during a passage and again during a private note, verifies the return cover, checks a second profile, and preserves a preexisting F050 draft and reading goal. Two synthetic version 1 cases cover a journal without subject data and an older six-field record with an original response. Reserve the original test path and both `.paused` and `.linked` files for the restart run. The linked test checks 14 families across two forms and two directions. It follows F122.shift B through pause, reopen, save and review.

On F120.fieldPort B and F122.fieldShift B, the test sends controller events from **Show answer privately** to **Save observations**. It opens and closes the reading key, checks that each picker scrolls into view and changes every mark to **Independent** and back to **Open**. Repeat with a physical controller and a screen reader before signing off on accessibility.

| Fieldbook label | Game key | Synthetic result |
| --- | --- | --- |
| Spelling | `spelling` | Independent |
| Whole-word reading | `word_reading` | Rehearsal |
| Meaningful parts | `parts` | Uncertain |
| Stress | `stress` | Skipped |
| Passage reading | `passage_reading` | Needed support |
| Meaning | `meaning` | Independent on transfer B, otherwise Open |

**Additional observations.** `secondary_reference(id, form)` in the course catalog checks the private material for the selected form. `secondary_domains` in the course state supplies the names for the controls and saved notes. A record belongs to one player, full card key and form. **Review Form A observations** edits that record. Select **Open** and save to clear one mark.

| Private source on the form | Saved note keys | Acceptance case |
| --- | --- | --- |
| `reading_parts` on F120 and F121 | `target_letters`, `other_part` | The three literal strings before, within and after the target must join to `read[0]`. Only the middle string is highlighted in private. Keep the other letters together for the note, even when they surround the target. |
| `reading_beats` on F122 and F123 | `first_reading`, `second_reading`, `first_stress`, `second_stress` | The two one-based beat numbers align with the two displayed words. F122.fieldShift B uses [3, 1]. One word can be read independently while its stress is uncertain and the second word remains unasked. |
| `build` and `example` on the 14 transfer cards | `related_word` | Ask after the passage. Reveal the possible response only on helper request. Leave word building open when only meaning was observed. |

All marks are optional. Only selected marks are stored, including in a paused draft. Older records open with their original fields intact. A missing or inconsistent reference suppresses the affected controls and leaves the other tasks available. When revising a pair, update the reviewed word order and beats in both `scripts/echo_course.py` and `SECONDARY_BEATS` in the game catalog. Test A and B separately. Check learner text and accessibility labels for accidental hints. Return through the cover with all answers hidden. Never infer stress, reading, mastery or a goal from another mark.

## Reproduce the reference behavior

From the repository root run the following commands. In PowerShell the second command stages an offline copy in the current user's temporary folder.

```powershell
python -B scripts/echo_course.py
python -B scripts/echo_course.py --html "$env:TEMP\Echo-Valley-Fieldbook.html"
```

With Node available, run `node tests/echo_course_helper.cjs "$env:TEMP\Echo-Valley-Fieldbook.html"` to exercise the embedded session logic against a simulated page. Test focus and layout in a browser separately.

Open the generated file. Choose Word study. Select only F050 and F089. Choose Form A and both directions. Mark F050 spelling H then H, F089 spelling I, F050 reading I and F089 reading H then H. Continue after the optional break. Expect F050 spelling and F089 reading, each with its own reason. Open the lesson and use My plan to return. Repeat the form. Repeated items are rehearsal. The page is a reference for content, helper turns and recommendations. Its memory lasts only until reload. Godot should persist drafts and choices per player.

## Source of truth and delivery

| File under docs/echo-valley | Purpose |
| --- | --- |
| [course.json](course.json) | Teaching content with stable IDs, 12 oral activities, 26 letters, 125 word lessons, 12 chapter readings, 46 groups and 120 source index references |
| [checks.json](checks.json) | Six starting samples, crosswalk from the 30 original pilot units, paired prompts, dictation contexts, optional invented words and contrast cards |
| [course.md](course.md) | Administration, specific teaching decisions, practice order, cumulative reading and interpretation |
| [helper.html](helper.html) | Offline reference template. The [build script](../../scripts/echo_course.py) embeds both data files. No game code depends on the browser. |

1. When changing the course or check bank, run `python -B scripts/echo_course.py --sync-game-data`. It validates both version 1 source files and refreshes the two tracked copies in `res://data/echo_course/`. The test suite checks byte-for-byte parity. Commit both the source and game copies together.
2. Include the two raw JSON files explicitly in the export or import them as resources and test that same path in the exported game. Keep the authoring files canonical. Exclude draft screen state, names, results and source PDFs from the package.
3. Add a small RefCounted catalogue beside [the lesson loader](../../game/scripts/activities/echo_valley_lessons.gd). Validate types, supported versions, unique IDs, lookups and nonempty prompts once at load. Index by ID. Preserve the on-disk order for browsing. Keep the 16 existing lesson records, ten starter positions and generated checks intact. On malformed data disable only the expanded route with a clear local error.
4. Keep keys separate from display objects. The helper needs private screens. The learner should never see unasked items, spelling answers, rhyme anchors, support text or a predicted correct answer in tooltips, subtitles, accessibility labels or logs.

## Data contract

Use string IDs unchanged. A group such as V07 covers a family. A lesson such as F050 identifies one decision. An item identifies a single presentation. A setting selects tone and subject matter independently from those IDs.

| Lookup | Behavior |
| --- | --- |
| `course.groups[group]` | Show the family name in the helper view. References are curriculum comparisons. Never use them to place a learner. |
| `course.oral[]` and `checks.oral[id][form]` | O01–O12. Model a shared activity. Each form supplies two prompts with observation keys. Offer one or both. Preserve a voluntary play invitation separately from formal checks. |
| `course.letters[]` and `checks.letters[id][form]` | LA–LZ. Use print, model, guide and part. Spell prompts are private anchor words. Ask for the identified sound’s spelling. Read prompts are single letters in alternating case. Treat qu and final x explicitly. Track the particular case and direction. |
| `course.lessons[]` | F001–F125 carry chapter, group, title, model, guided pair, independent read and spell words, sentence and suggested component review ID. Review is optional. Each chapter ID is a two-character string. |
| `course.chapters[]` | Present start, repair, text title and passage. Ask the question after reading. Evidence is a helper cue. Store passage understanding separately from decoding. |
| `checks.starts[setting]` | Choose a short subset from play, first, patterns, study, families or academic. Let the helper add or remove targets. Do not run all 163 in sequence. |
| `checks.words[id][form]` | Each form A/B contains spell and read arrays. Spell entries contain word and context. Read entries are strings. Index 0 starts and index 1 follows a target difficulty. |
| `checks.novel[id][form]` | Optional on 24 targets. Each label has a private rhyme or word-part anchor. Exclude *noil* from F069 Form B. Accept reasonable alternatives. Keep these separate from ordinary reading. |
| `checks.contrasts[]` | D01–D55 each point to a lesson and contain A/B objects with spell, context and read. For D31 use `F076.read` in full sentences for reading only. A single example cannot confirm a pattern. Mark repeats and shared bases. |
| `checks.pilot[legacyId]` | Candidate lesson IDs. Keep original observations under their original IDs. Multiple suggestions require a helper choice. Never copy an old result into every mapped lesson. |

Example input from F050 A follows. Its second spelling prompt is conditional. After spelling, switch to the reading word without showing the helper’s teaching note.

```json
{
  "spell": [
    {"word": "paid", "context": "paid the fee"},
    {"word": "paint", "context": "wet paint"}
  ],
  "read": ["main", "faint"]
}
```

## Suggested game changes in order

### 1. Add a small independent loader and exercise one route

The runtime has the independent loader, word lesson screens, A/B word checks, saved results by lesson and a per-player course plan. The course tracks items revealed in its checks and words displayed in its lesson screens. The outpost panel feeds the same per-player history from printed practice words, story text and displayed choices, dictation reveals and reviewed spellings. This is exact-word appearance history. Think of it as a conservative rehearsal flag for recognizable print. Its scope can grow to cover the world activities and additional forms of supported practice.

F050 and F089 use the reviewed follow-up and practice suggestions from the first course check. The other lessons record helper marks and let families choose course practice. Keep oral reading out of the F109 possessive punctuation check, which requires written spelling. A saved draft from the first course check defaults to spelling followed by reading.

The game's **Focused checks** read pattern, joining and ownership entries from [the focused bank](focused-checks.md). A helper chooses one skill and one or both directions. A second item follows target difficulty in that same skill, direction and form. The journal keeps separate dated visits and the exact target and direction for any practice chosen in My Course Plan.

For F089.join, start with the whole word. The helper can reveal the split afterward and check each part on its own. H records a joining difficulty after the parts work separately. C records a component difficulty in the visit and ends that direction. Two H marks on fresh words can suggest joining practice. Returning to a paused turn opens the whole word view again, with completed part checks and marks retained in the draft.

The three F109 ownership routes offer paper dictation and a written-choice direction. A choice opens a helper key on request. The helper confirms the intended number and owner before marking an independent response or a written-form difficulty. M records unclear meaning and ends that direction. Printed alternatives are tracked as exposures, including apostrophes after a plural s. A paused choice keeps its selection and private review flags.

**Word applications** use the single-example entries from the same bank. Each direction ends after one observation and saves a dated visit. Contextual reading items display the authored lines in order with the target in ordinary text. The helper cue stays behind its own control. All displayed course words count toward the player's exposure history. A family can open the matching guided practice or choose to keep the activity in My Course Plan.

**Mixed visits** use the authored order for the chosen form and one reading or spelling direction. The open draft stores that order so the player can resume the exact item after restart. A paired check keeps its own follow-up rules and an application stays a single example. Finishing early saves completed checks separately and leaves unfinished checks open for a later visit.

**Word recall** uses the exact word in all forms and offers one direction per visit. Form B requires a dated, unaided Form A attempt on an earlier local day in that direction and separate helper confirmation. The game remembers words shown that day and the helper can also flag a word that was seen or cued. Visit history keeps the earlier sample date, direction and each attempt. Guided practice and My Course Plan remain choices for the family.

**Private response review** is available from focused visit history for completed turns with `focus_part`. A helper can save the original response, separate spelling or pronunciation notes, and word meaning. Applicable reading checks also offer a stress observation. **Show word and comparison** reveals the marked letters and optional `after` prompt once the helper chooses to compare. The saved turn keeps its review content and notes, and the original marks and plan remain independent.

For F120 and F121, `other_part` and `part_meaning` describe the rest of the word and the meaning of the target part. For F122 and F123, `first_stress` and `second_stress` follow reading order. Spelling uses `base_spelling`. Keep legacy `base_word` entries under their original label. Store these fields under the focused turn’s `review_notes`. The [linked passage](#subject-reading-and-observer-review) uses separate subject notes, even where the field names match.

**Word-building review** also stores the authored `source_word` when the comparison names it. The helper can record the base or related word from memory, and record spelling change, affix meaning and stress where the activity calls for them. The comparison first appears on **Show word and comparison**. Check setup uses the active player's recorded exposures to distinguish an exact repeat from an earlier related word. A related word prompts a helper check for support. Exact repeats use the existing rehearsal flag.

**Short check sessions** offer a break after two consecutive unaided difficulties when another item is pending. The saved draft retains the break and keeps the upcoming word covered. **Continue check** resumes from that word. **Finish with completed checks** keeps completed lesson and direction pairs in mixed or regular checks. A direction awaiting a follow-up stays unfinished, and any earlier complete observation for it stays in the journal.

**Subject vocabulary** uses the 12 initial and 14 transfer cards in `focus.secondary`. A helper opens dictation privately before the learner screens show the plain words and passage. After the passage, a cover screen lets the helper take over before opening the question or saving [observations and optional details](#subject-reading-and-observer-review). The active step, one editable record per card and form, and any family chosen for **My Course Plan** belong to the active player. These records stand on their own without a score, reward or automatic practice assignment.

**Guided practice** shows the `look`, `teach` and `apply` entries in the 42 review cards, organized by chapter and available without a check. A saved card reopens from **My Course Plan** in the active slot. The original word pairs for these lessons report helper observations. The helper can open the corresponding card and choose whether to save it. A check with a full focused route ID still offers practice for that exact skill and direction when the evidence supports it.

**Reserve an ea family** shows only the two sibling teaching models before a helper confirms earlier history. The active slot retains the first recorded family match, including compounds in course text, choices and practice. Earlier saves contribute their recorded word exposures. The helper checks any exposure outside that history. Opening the bare word or its private dictation key uses that family's opportunity for both directions. Resume keeps the same attempt, and the resulting **Base** record describes that one word independently of course checks and practice choices.

**Find practice** searches lesson IDs, public skill titles, chapter names and group names. Chapter browsing works with the D-pad on the chapter picker. Search comes back to the selected result after a practice card. A helper can add a focused reading, spelling or written-choice direction directly to the active player's plan. Search leaves private check prompts and exposure records untouched until the helper opens a practice activity.

**My Course Plan** groups tasks by exact skill and places the first two units **Up next**. New skills join the end of the queue, and additional units stay under **Saved for later**. **Practice next** places a unit first, and **Move to later** places it at the end. Remove an individual direction using the button beside that task. Course and subject-vocabulary choices share an order saved with the active player. Earlier saves start in their existing selection order.

Add an optional course entry beside Word Study Check in [the Learning Center panel](../../game/scripts/activities/echo_valley_panel.gd). Keep the existing check available. Build F050 and F089 with private dictation and unmarked reading prompts. Use the existing panel’s focus, Back, helper reveal and confirmation patterns. No audio or microphone dependency.

| Course result | Existing destination | What still needs the course panel |
| --- | --- | --- |
| F050 read or spell | `decode / long-a-ai` or `dictation / long-a-ai` | Model, supported practice, sentence and later transfer |
| F088 closed compounds | `syllables / decode-closed` for relevant examples | Compound spelling and words containing other syllable types |
| F089 two closed parts | The compound route can provide easier practice | Teach noncompound words such as rabbit directly. The compound activity cannot establish this result. |
| F091 mixed final e | `syllables / decode-closed-silent-e` for compatible items | Generalization beyond the available examples |
| F110 prefix work | `syllables / decode-prefix-ing` for a matching subset | Other prefixes, contrasts, spelling and whole-word application |

For each link verify the actual activity and topic exist at runtime. Only call `add_study_focus(activity, topic)` for an accepted valid pair. Store course-only goals separately. Do not pass F IDs to the legacy topic list or silently send an unsupported spelling goal to reading.

### 2. Build the adaptive session as a pure state machine

Reuse the responsibilities of [the pilot check](../../game/scripts/activities/echo_valley_word_check.gd) in a separate versioned course session. The pilot’s used-forms list applies to the pilot. With a large bank, opening a single lesson cannot consume every other lesson’s Form A.

```text
choose setting, targets, form and directions
queue play invitations, then all dictations, then all reading prompts
for each target and direction
    reserve the next item for this attempt when actually presented
    mark earlier exposure as rehearsal or offer an unused equivalent
    record I, H, O or S on the first unaided response
    after H alone, offer the same feature and direction on a different item
    require helper confirmation of the same feature before counting H twice
    offer a pause after two consecutive difficulties
finish only completed observations and keep untouched history
show suggested activities, review evidence and unobserved directions
wait for the family to accept, reorder, defer or choose something else
```

An identity such as `course.1.F050.A.spell.0` is stable across devices. Also keep a normalized surface-word history per player across practice, stories, choices and alternate forms. Preserve internal apostrophes and hyphens. A suffix or a different form ID alone cannot prove novelty. For a visible interruption preserve the reserved item in its draft. Resuming it is the same attempt. Abandoning a draft retains exposure without adding a new result.

Use I for independent work including spontaneous correction, H for a target difficulty, O for a different difficulty and S for skipped or inaccessible work. Keep rehearsal as a separate flag. Never treat text inequality as a target-specific error. Use two H responses on the same confirmed feature in one direction for a suggestion. Mixed responses go to review. No automatic placement from supports, gestures, related words or story comprehension. Keep at most two active units, family selections first, then needs in both directions, then single directions in selected order. Merge directions visually and keep both tasks.

### 3. Save and resume per player

Extend [the progress journal](../../game/scripts/activities/echo_valley_progress.gd) with a new optional section, for example the following initial shape. Leave the pilot’s `word_check` section unchanged.

```json
{
  "course_v1": {
    "version": 1,
    "setting": "study",
    "draft": {},
    "exposures": {},
    "observations": {},
    "selected": [],
    "reviews": []
  }
}
```

Persist attempt ID, item ID, content version, direction, marks, assistance, timestamp, selected lesson and evidence link. Save before a player switch, on each mark, on leaving a draft and on acceptance. Follow the journal's existing save error handling. Never acknowledge a save that failed. Keep raw responses optional and local. Omit them from general exports. Continue using the selected [player slot](../../game/scripts/player_saves.gd). No new registry or movement of Player 1.

On restore, validate every ID, type and mark sequence. Quarantine an unsupported section without erasing the rest of the journal. A cancelled retake, an incomplete direction or a rehearsal preserves the prior completed result. A later independent reading result may coexist with a spelling need. Never merge attempts to obtain two H marks.

### 4. Add teaching, transfer and presentation

Render model → guided turn → independent attempt → connected sentence → later check. Give first-attempt feedback, show the relevant repair and let the learner reassemble the complete word. Separate first attempt, cue, retry, known item and later transfer. Preserve existing game rewards, checkpoints and due reviews. A check never changes reward totals.

Add O01 and O05 without typing, LM and LQ for letter behavior, F016 for a digraph, F061 for vowel choice, F106 for suffix changes and F122 for stress shifts. Verify each with a young and an older presentation. Expand to all IDs via data. Keep optional invented words and contrast keys in private helper controls. Offer practice without assessment when no helper is available. Include a way back to the reader’s chosen report after an earlier skill.

## Acceptance tests for the game developer

| Test | Expected result |
| --- | --- |
| Remove one reference, one key or a lesson destination in a fixture | Content validation fails with a useful ID. Existing menus still load. |
| Run the F050 and F089 trace above | Two separate suggestions, one per direction. Neither is pinned without selection. |
| F050 spelling H then I, H then O, skipped or first H alone | Review or incomplete. No automatic assignment. |
| Two different F052 alternatives cause trouble | Confirm no specific eigh recommendation without repeated evidence for it. |
| Read confidently but misunderstand a report | Offer meaning support. No saved phonics deficit. |
| Open F050 A and later F061 A | F061 stays available. A surfaced word in a different mode is still flagged. |
| Resume a draft, cancel it, switch slots, restart | Correct player and prompt. Earlier results preserved. No cross-player exposure. |
| Older journal, invalid course data, simulated write failure | No lost progress or false confirmation. |
| Preschool exit and teen foundational practice | No forced reading, grade label, appearance change or loss of advanced work. |
| Exported game with no docs folder, network or microphone | All keys load. Every accepted goal launches a relevant activity or explicit helper route. |

Run `python -B scripts/echo_course.py`, `python -B -m unittest discover -s tests -v` and `python -B scripts/repo_check.py`. Extend [Echo Valley smoke tests](../../game/scripts/activities/echo_valley_smoke.gd) and [save-slot tests](../../game/scripts/player_saves_smoke.gd) with the cases above. Run the repository's isolated Godot smoke and installer tests before shipping. Check controller focus, privacy, legibility, small viewports and Pi performance separately. Educator review, form comparison and actual learner trials remain release evidence to collect.
