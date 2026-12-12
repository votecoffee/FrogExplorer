# Echo Valley assessment and curriculum roadmap

**Design proposal · paper pilot first.** An older reader can start with unfamiliar words and spelling, get a short, explainable plan and practice at an appropriate level without replaying the alphabet. An adult can select a goal directly. This document describes work to build. The [existing outpost roadmap](../ECHO_VALLEY_ROADMAP.md) describes current game features.

| Start here | Use it for |
| --- | --- |
| [Starting check](assessment.md) | Two adult-led forms, fresh follow-up items, marking examples and routing rules |
| [Curriculum](curriculum.md) | Ten units, separate reading and spelling routes, ten field notes, transfer words and sample plans |
| [First playable milestone](#first-playable-milestone) | The smallest end-to-end test of the placement idea in the existing game |

## What the learner should experience

1. In **Learning Center**, choose **Find my starting point**, **Choose my own focus**, or continue a saved plan. Explain that a helper can listen and dictate. The current listening, sound-counting and spelling checks remain available.
2. Pick the short check, specific rows, or a direct target suggested by a teacher. Lead with six spelling prompts followed by six oral prompts. Offer four optional pairs, a break and follow-ups only where needed. Present one word at a time. Do not expose a word during its dictation or play a reference before oral reading.
3. A helper records observations. A learner working alone can browse, use existing independent activities or defer the adult-led parts. Never turn a self-rating, multiple choice, reference playback or automatic speech result into unaided oral-reading evidence.
4. Show **Try next**, **Worth checking again** and **Not sampled**, with separate Read and Spell lines and the two observations behind each suggested route. Offer an optional field note even when everything sampled was independent. No grade, percentage rank or skill lock.
5. Let the family accept, defer or replace recommendations. Keep previously selected goals intact. Present one primary and at most one secondary unit in the current plan. Finish one short lesson, try the pattern in text and revisit with fresh words on another day.

### Example result

> **Try next · Spell words ending in -ing**
>
> You read *skidding* on your own. When you wrote *hopping* and *cutting*, one consonant was missing before *-ing*. Practice when to double it.
>
> **Worth checking again · Read words with ai**
>
> You needed help once, then read the next word independently. Try a fresh word next time.

The spelling observation leads to U09 spelling only. U03 stays under review. A family-selected target keeps its place until someone changes it. Only the original helper or an explicit feature-level judgment can support a message as specific as “one consonant was missing.” Otherwise say which words needed practice.

## First playable milestone

Build **one complete route** before scaling the bank. Use U03 (AI) and U07 (two closed parts) as a deliberately limited pilot with existing practice. A helper can dictate from the paper key. The game need only collect judgments, keep state, show reasons and launch the correct activity. No new recordings, microphone, network connection or external account is required.

- U03 reading → Decode Trail, `decode / long-a-ai`. U03 spelling → Word Dictation, `dictation / long-a-ai`.
- U07 reading → Decode Trail, `syllables / decode-closed`. U07 spelling → the paper exercise until a corresponding in-game dictation set exists. Never substitute an unrelated one-syllable dictation.
- A reader with U03 spelling H/H, U03 reading I and U07 reading H/H should see two proposed units. Accepting only U07 adds only the longer-word route. Restart, verify the plan and family choices, then return directly to the chosen set.
- Before presenting the whole short check in-game, make every resulting direction actionable in the game or explicitly label it as a helper-led paper activity.

## Build order

| Phase | Deliverable and dependencies | Ready when |
| --- | --- | --- |
| 0 · Review the paper check | Try A with a willing reader and helper. Have an educator check invented words, acceptable variants, teaching order and the two-observation rule. | Log confusing items, reasons for passes, actual time, accessibility issues and whether two helpers agree on a few sample responses. Revise any ambiguous prompt before relying on it. |
| 1 · Define the content | After review, give each form, item, feature, direction and teaching unit a stable ID. Write a content validator and synthetic examples. | Both forms resolve to the same ten units. Printed and spoken prompts are separate. Follow-ups stay fresh. Every route has a real destination or explicit paper fallback. |
| 2 · Test the first route | Implement U03 and U07 end to end. Use a separate check state and the existing practice screens. | Confirm the example above, a manual-only plan, skipped responses, a cancelled retake, offline restart and two independent player saves. No learner score or reward changes during the check. |
| 3 · Complete the starting check | Add U04, U08, U09 and U10. Add optional U01, U02, U05 and U06. Include a meaning prompt and the short passage as distinct observations. | All 20 unit/direction pairs can be followed. A fresh player is never forced through letter lessons. A missed question about meaning cannot block decoding progress. |
| 4 · Deliver the curriculum | Build missing practice in three batches below. Add the field notes, prompts, new example banks and feedback. | Each unit supports Read, Spell and Apply, a worked example, an unprompted attempt, a correction and an unseen transfer task. Content review includes alternate pronunciations and homophones. |
| 5 · Revisit and evaluate | Add a second visit, transfer review and targeted Form B recheck. Compare by feature and direction. Try with intended users before setting defaults. | Separate rehearsal, help and transfer. Users can explain a recommendation, override it and continue their saved plan. Evaluate the review rule against observed performance before wider release. |

### Curriculum batches

| Batch | Current building blocks | New work |
| --- | --- | --- |
| A · U01–U03 and U07 | `initial-blends`, `silent-e`, `long-a-ai`, `long-a-ay`, `long-o-oa`, `long-o-ow`, `long-e-ee`, `long-e-ea`, `decode-closed`, `decode-closed-silent-e` | Add targeted contrasts, spelling of longer words and field notes. A silent-E set includes several vowels, so label it as broader practice for U02. |
| B · U08–U10 | `decode-prefix-ing` already models longer words with parts. It mixes re- and un-. | Add exact prefix practice, spelling of full derived words, suffix changes and Greek/Latin word families. Ask separately what the base and affixes mean. |
| C · U04–U06 | The lesson and sound-group structures can be reused. No exact starter target exists for these three units. | Add r-controlled patterns and final tch/dge contrasts. Review sound-to-letter mappings, regional pronunciations and spelling exceptions. |

Batch order favors useful existing routes. Family requests or frequent paper observations can move an unmet unit earlier. The batch sequence never determines a learner’s placement.

## Data and integration decisions

The design builds on Word Study Focus in `b090a3a` and [local player slots](../../game/scripts/player_saves.gd) in `86a4307`. The fields below describe the proposed design. Reuse the journal opened for the active slot and keep the original Player 1 file in place.

| Area | Design contract |
| --- | --- |
| Item | Use an immutable ID such as `v1.A.03.spell.first` for row 3. Store unit `U07` separately. Include form, stage, direction, target feature, learner prompt, private context/key, allowed variants and follow-up ID. Version changed evidence. |
| Observation | Save item ID, code I/H/O/S, feature affected, support and input mode. Keep raw spelling optional and local. Do not collect a diagnosis, a professional report or a voice recording. Never infer a target error from plain string inequality alone. |
| Attempt | Hold draft and completed states separately in the active player’s journal. Save a partial attempt explicitly. Preserve previous observations for untouched directions and distinguish old evidence by date. Cancelling, skipping all or switching players must not replace a completed plan. |
| Plan | Recompute recommendations from the most recent usable evidence for each direction. Keep the originating attempt and reasons. Never combine unrelated H marks across versions, attempts or skills. Show mixed or incomplete evidence separately. Preserve family choices even if a subsequent check is independent. |
| Practice | Track first try, cue, retry, transfer word and visit separately. Do not award mastery for using a reference, replaying a known word or completing a round. If an item has already been shown, label it rehearsal or substitute a vetted fresh item. |
| Privacy and compatibility | Reuse the active player’s save path. Never create a second player registry. Validate unknown IDs and versions. Older journals without the new section continue to open. Keep observation details out of existing exports unless the family explicitly chooses to include them. |

**Routing priority.** Keep all family choices. Offer the first two selected units in family order, then fill any empty places with repeated needs in both directions, then single-direction needs in unit order. Merge two directions into one unit card and preserve their separate tasks. A family can reorder, temporarily hide or defer a unit. Any unselected recommendations remain available. The learner’s current checkpoint and due reviews retain their existing paths.

**Retake rule.** Replace a direction only with usable evidence from that direction. If a previous H/H is followed by one independent observation, show improvement to verify on fresh practice. Do not silently clear the selected target. Preserve the date and reason for any older recommendation still displayed. A new H followed by I is mixed and cannot borrow an old H to turn into a repeated difficulty.

### Places to integrate

- [Lesson loader](../../game/scripts/activities/echo_valley_lessons.gd) and [lesson data](../../game/data/echo_valley_lessons.json) own current exercise generation. Keep the original ten starter IDs, order, `starter_count` and existing check samples stable. Isolate assessment-only items from practice selection.
- [Learning Center panel](../../game/scripts/activities/echo_valley_panel.gd) owns **Check where to start**, **Practice plan** and **Word Study Focus**. Add a small dedicated check view, reuse controls and preserve back navigation. Require an explicit action to add a suggestion to focus.
- [Progress journal](../../game/scripts/activities/echo_valley_progress.gd) owns persistence and `add_study_focus`. Use the save path supplied by [activities](../../game/scripts/activities/activities.gd). Keep recommendations distinct from saved selections, listening placement and reward totals.
- [Decode Trail](../../game/data/echo_valley_syllables.json) and [Story Trail](../../game/data/echo_valley_stories.json) supply patterns for chunking and evidence-linked text. A new transfer prompt needs its own ID and support state.
- [Echo Valley smoke tests](../../game/scripts/activities/echo_valley_smoke.gd) exercise the panel and journal. Add small tests for routing, then extend the [player save checks](../../game/scripts/player_saves_smoke.gd) to cover switching slots with a draft or a saved plan.

## Acceptance cases

| Fixture | Expected result |
| --- | --- |
| H/H in spelling, I in reading for the same unit | Offer spelling only with the two reasons visible. |
| H/H in both directions | One unit, two activities. Already selected activities are not duplicated. |
| H/I, H/O, skipped, or two different features missed | Review or incomplete, never automatic placement. |
| Clean core, optional rows unseen | Offer extension text. No blanket mastery, grade claim or forced starter lesson. |
| No helper or no input device | Allow family selection and current practice. Preserve unfinished observations for later. |
| Prior plan, cancelled retake, switch players, restart | Prior results and focus persist for the correct player only. |
| Valid legacy journal, malformed new data, retired IDs | Load unaffected progress. Ignore or flag unusable entries without routing by array position. |
| Replayed model, typing aid, prompted correction | Show support. No unassisted oral or spelling credit. |
| Existing completed starter check, checkpoint, review or reward | No mutation from taking the new check. Old menus and export shapes continue to work. |
| Keyboard and gamepad at the target viewport | Reach every action, move back safely, keep private prompts hidden, and type letters without triggering shortcuts. |

For release, run the repository’s Python suite and hygiene check, Godot import and Echo Valley smoke test with isolated saves, and the platform installer smoke test. Verify actual family usability, controller handling and Raspberry Pi performance separately. Revisit error patterns, form difficulty, time to first useful activity and the effect of hints after the pilot. These are future acceptance checks.
