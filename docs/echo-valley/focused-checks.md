# Echo Valley focused checks and practice

**For a family or tutor** · Pick a single question about the reader’s work. The fieldbook gives the helper a private prompt, a teaching example and a way to try it again in context. A result can suggest the next few minutes of practice. These materials have yet to undergo educator review, form comparison or trials with readers.

**For the game developer** · The data extension covers the 52 decisions marked Hold in the [lesson review](lesson-audit.md). Ten lessons have 27 narrower checks. The remaining 42 have guided practice cards and observation only. The [game contract](#game-contract) describes the optional addition to the current Word Study Course. The offline helper implements this behavior. The game’s existing chapter checks run separately.

## One short visit

1. Open the built fieldbook and choose **Focused checks**. The first ten buttons lead to the narrower checks. The remaining buttons open practice without a test. Use the existing six starting settings if you need help choosing a lesson.
2. Select the exact focus from the menu. Use **Private printable sheet** for paper administration. Keep it with the helper. For reading, copy just one unmarked item or the sentence with all three choices. The screen version also has a learner view. For spelling, keep the print covered. Use the exact prompt for a letter task.
3. Choose A for a first visit. Use B on another day. Check prior exposure to the actual word with the family. For both directions, dictate first. Say the target, the context and the target again. Leave a sound, meaning or task that cannot be interpreted open. Stop when requested.
4. Use H only after an unaided attempt shows the named difficulty. Offer the second item before modeling. Two H marks on that same focus, direction and form can suggest practice. A different error is O. I is independent, including spontaneous correction. S leaves a skipped or inaccessible item open. R records rehearsal. Play and individual memory words have separate rules below.
5. Finish before teaching. **My plan** lists the focus, direction, items and marks. **Choose practice** pins a family choice. **Defer** takes the suggestion off the active list while retaining the observations. Print the plan privately and add the date, actual response, earlier exposures and help given. Refreshing or closing the tab clears the record.

If a direction is unclear, teach one example together and arrange a later observation. Never require a learner to finish both directions. A child can point, build a response with tiles or use familiar communication supports. Separate access, vocabulary, articulation and accent from the spelling decision. For older beginners, use an age-appropriate purpose such as editing a field note, a map label or a report.

## Which decision can this turn support?

| Lesson and keys | What to do | Example and limit |
| --- | --- | --- |
| O08 · `last`, `middle` | Offer two playful prompts on the same position. P records an invitation. Record the actual response on paper. | Listen for the end in *bus* and *fan*. The vowel in *map* is a different activity. A gesture is welcome. No achievement score. |
| LC · `c`, LK · `k` | Say the whole known word. Ask for its first written letter. For reading, show a case alone. Record case and naming separately. | The initial sound alone admits either spelling. For *cub* accept a plausible sound analysis while identifying the conventional first letter. Accept a different real sound for c and ask for another possibility. |
| LQ · `qu` | For *quill* ask for both first letters. Show the full pair to read it. | A reader can name q and still need help finding the two sounds in *queen*. The check addresses the familiar pair. |
| F016 · `initial`, `final` | Attend to sh only in the selected position. Begin with a simple word before adding other demands. | A correct ending in *rash* gives no initial evidence. A different vowel error with intact sh is O. For unfamiliar words such as *shad*, skip the check and teach the meaning. |
| F073 · `aw`, `au` | Select one written team. Both forms stay on that team. Respect the local vowel. | Writing *aw* in place of *au* twice on clear, familiar au dictations can support au spelling practice. An error on each team remains unresolved. Accept a plausible homophone when the intended meaning is unclear. |
| F089 · `join` | Start with the unmarked whole. If needed, check each part in the same direction after the attempt. H requires intact parts and a lost or reordered part on joining. | Losing *nic* from *picnic* after both parts work alone raises a joining question. Use C when a component needs checking. Natural reduction is acceptable. This does not assess all syllable division or stress. |
| F109 · `plural`, `one`, `many` | Ask about number and ownership. For a written choice, show only the sentence and three alternatives. Ask the learner to point or select and explain. Dictation uses the target noun in its phrase. | Accept a straight or curly apostrophe. Oral *cats* alone leaves punctuation open. Use M for uncertain meaning. A clear owner with repeated misplaced apostrophes supports written practice. Keep irregular plurals separate. |
| F124 · `said was does have some the is has` and F125 · `could would should people enough friend` | Choose one word and one direction. A gives one sample. Build and cover the word after the check. Consult the dated record before confirming B on a later day, before a model. | Independent spelling of *said* later is evidence about that word in spelling. Only compare retention in a direction previously tried. No H pair, generalization, class-wide score or credit for another word. Select practice manually. |

### A worked decision

A reader chooses F073 au spelling. Both spoken words are familiar. The reader writes *hawnt* for *haunt*, then *mawl* for the wooden tool *maul*. Both vowel spellings warrant attention. Keep any accurate sound analysis visible. Practice au in *sauce*, then write *haul* in a phrase. On another day try the au spelling form B before teaching. If the second original response had been *maul* or an unrelated final-letter slip, record H/I or H/O and keep the question open. If the learner did not know the tool, use S.

### Teaching after a broad observation

The 42 cards each have a question, a model or contrast and a short application. They are available from **Focused checks**, the parent lesson and the observation record. They never assign a lesson automatically. A reader who encounters F121 can compare *microscope* and *telescope*, locate the shared part and label a microscope image. Keep other Greek combining forms open. For F007, isolate a single vowel in a fixed frame before trying a new frame.

## Game contract

Use the existing [game guide](game-guide.md) for player storage and the controller interface. Use the following rules for a focused session.

- Read `checks.focus.version == 1`. The outer course and checks versions remain 1. Preserve the existing `words`, `oral`, `letters`, `pilot`, `starts`, `contrasts` and `novel` records and all past results. A client without this extension can keep its prior course behavior. If focused data are incomplete, withhold focused recommendations and keep practice available.
- Resolve `focus.routes[focus_id]` by the complete key, for example `F073.au`. The portion before the dot links to the teaching lesson. Show `title` in setup, `criterion` privately and `teach` and `transfer` after the check. For `focus.review_only`, use `focus.review_cards[lesson_id]` with `look`, `teach` and `apply`. Preserve voluntary practice even after H/H.
- Read `forms[form][direction][index]`. Index 0 starts the check. Index 1 follows an eligible H in that same direction. For play it is an optional invitation. For recall there is no second item. For mapping use `example` as the spelling context. For joining keep `parts` private until the whole attempt. Never infer pedagogy from the order of JSON object keys.
- The permitted directions are `play` for play, `spell` and `meaning` for ownership, and `spell` and `read` for mapping, pattern, join and recall. In recall select only one direction per visit. For `meaning` draw `word` with its blank and all `options`. The helper sees `answer` and `cue`. A spoken response alone cannot result in a punctuation mark. A client with no written-choice view should offer dictation only.
- Store the version, full key, form, direction, prompt index, presented word or choices, visit, support, marks and status separately from legacy results. Scope records and resume state per player. C terminates the joining question for a component check. M terminates ownership for meaning review. O, mixed, interrupted, rehearsed and skipped turns provide no new automatic practice recommendation. A prior suggestion survives until reviewed. Do not merge across visits, spelling variants or directions.
- Consult actual presentation history before each prompt. Record presented choices and printed practice, including apostrophes. Resuming the current turn should preserve its initial exposure flag. Distinguish a repeated within-visit exposure from planned recall on a later visit. A letter presented in another case is a case observation. Save old drafts under their original bank version. A missing item on resume should offer a new check without converting old evidence.
- The offline helper conservatively flags opened words, choices, teaching text and repeated prompts within the tab. Adult wording can cause false alarms. It cannot inspect another tab or game, verify dates or identify every spoken cue. Ask the helper about previous use. Letter case displays and play prompts can repeat by design. A web page with a private view still requires the helper to control the screen.

### Developer acceptance

From the repository root, run the following in PowerShell. Use `--sync-game-data` when publishing a changed authoring pair to the game data directory.

```powershell
python -B scripts/echo_course.py --html "$env:TEMP\Echo-Valley-Focused-Fieldbook.html"
node tests/echo_course_helper.cjs "$env:TEMP\Echo-Valley-Focused-Fieldbook.html"
python -B -m unittest discover -s tests -p "test_echo_course*.py" -v
python -B scripts/echo_course_audit.py
```

In the game, repeat the worked au trace and its H/O alternative, a C after one join difficulty, an M in written choice, a skipped play turn, an attempted second recall direction and a voluntary F121 card. Interrupt a follow-up, resume the same item, then switch players. A previously displayed option should trigger rehearsal in a new independent check for the first player only. Restore an old F089 draft and confirm the original form, plan and rewards survive. Run keyboard and controller paths and verify private keys never appear on learner screens.

## What still needs evidence

The source review, rationale and longer sequence are in the [roadmap](roadmap.md) and [evidence notes](evidence.md). The new cards are original teaching drafts. The checks narrow the intended claim. They have no established equivalence, grade norms, diagnostic accuracy or outcome evidence. Review each prompt for familiarity, pronunciation and competing spelling demands. Reserve alternatives for exposed words. Verify interpretation and accessibility with helpers and readers in all six settings before expanding recommendations.
