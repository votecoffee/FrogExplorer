# Echo Valley phonics roadmap

**Implementation update · Batch 5.** The [fieldbook and game handoff](focused-checks.md) now covers 205 routes in 48 of the original 52 Hold lessons. The eight [word change and affix lessons](focused-checks.md#word-changes-and-affixes) add 30 paired checks, 11 word-specific applications and 13 mixed visits. There are now 52 mixed visits and 436 prompt positions with private review. Keep all 42 broad observation cards available. F120–123 retain the [secondary reading pilot](focused-checks.md#secondary-reading-pilot) and family choice. The original register below is the historical baseline.

**Game status.** With the new bank, the Godot catalog and state at `4f085d1` accepted 92 paired patterns, 77 word applications and 27 memory words. Tests covered 368 pattern paths, 308 application paths, 108 recall paths and 208 mixed paths. They exercised resume, evidence separation, voluntary practice and partial visits. Synthetic dates test eligibility only. The game can reveal a comparison on request. The fieldbook also offers separate word change notes and an earlier-relative warning. See the [implementation contract](focused-checks.md#game-contract) for game parity work.

**Game interface check.** On Windows, Godot 4.7.2 headless at `4f085d1` with isolated player data passed 88 panel checks. They covered *bunnies → fairies*, the hidden *bunny* comparison, disk reload, earlier vowel work and the two homophones. Injected input reached all 96 focused entries and 77 applications. The Echo Valley and player-save suites passed 1,357 and 42 checks respectively. Verify rendered legibility, physical controllers and intended devices separately.

**Decision for the next release.** Keep all lessons available for guided practice. Before expanding automatic recommendations, repair the evidence behind them. The 46 group headings and 163 teaching targets establish breadth. They do not establish a complete instructional sequence, equivalent assessment forms or reliable placement. The first priority is to make every suggested lesson traceable to a particular reading or spelling decision.

[Every lesson reviewed](lesson-audit.md) · [Research and curriculum comparisons](evidence.md) · [Teaching manual](course.md) · [Game integration](game-guide.md) · [Earlier implementation plan](implementation.md)

This roadmap supersedes the earlier completeness claims and the old ordering of remaining work. It retains the lesson IDs, the six entry settings and the ability to choose any lesson. The initial audit preserved the original prompts. The focused extension adds new routes alongside them.

## Where the course stands

The content review covers revision `ab1a325`. The game check uses `393a3f4`, which packages the same two JSON sources. The [Godot catalogue](../../game/scripts/activities/echo_valley_course_catalog.gd) has 125 browsable word lessons with F050 and F089 selected for its first checks. The separate fieldbook includes oral, letter and word routes. Assess the claims in each implementation independently.

| Evidence | Finding | Decision |
| --- | --- | --- |
| All 12 oral, 26 letter and 125 word targets | 52 specific conclusions to withhold, 85 tasks to revise, 26 tasks ready for extension. Of the 52, 48 concern word lessons. | Start with the Hold rows in the [complete register](lesson-audit.md). Keep useful examples available. Hold refers to a particular inference, never a prohibition on practice. |
| 1,000 distinct core prompts | 244 also occur in some other checked source, including adult text, context words and choice alternatives. A learner may have seen none of those matches. | Record actual presentation, source and kind of support. One earlier claim about Form B depended on file order. The manual’s order exposes *price* before its F033 follow-up. |
| Two forms for every target | Some forms assess different spellings, stress patterns or syllable counts. F073 changes aw to au. F096 changes el to al. | A later result on a different feature cannot establish progress on the earlier one. Rebuild matched comparisons. |
| 55 contrast cards and 96 candidate unfamiliar strings | Cards can narrow a question. Some reuse the same spelling or base. At least four candidate strings are dictionary entries. | Review real and invented items under different rules. Reserve independent confirmation separately from a teaching contrast. |
| 12 chapter selections, 12 cumulative lines, 10 earlier field notes and eight game stories | The texts offer meaningful practice. Some involve spellings beyond their nominal lesson. | Tag assistance word by word and provide a second independent passage before drawing conclusions about transfer. |
| Published sequences and research | A second sequence comparison finds omissions within and beyond the original 46 groups. Evidence differs for word reading, spelling, fluency, comprehension and different ages. | Use the [source review](evidence.md) to justify the sequence, then test local decisions. No validated screening, grade or diagnostic claims. |

## Build order and accountability

Each row has a lead role, a dependency and a reviewable deliverable. The numbers describe work order. They do not set dates or learner levels. Work on teaching, assessment and implementation can proceed together after their shared skill definitions are agreed.

| Work | Lead and dependency | Deliverable | Exit evidence |
| --- | --- | --- | --- |
| 0 · Preserve a baseline | Curriculum lead and developer, now | Archive the content hashes, group and assessment inventories, lesson decisions, known examples and two saved-player fixtures. Keep the two existing checks compatible. | Reproduce the counts in this review. Verify authoring and shipped data match. Existing saves and the voluntary practice route still open. |
| 1 · Define exactly what is taught | Literacy specialist with assessment lead, after 0 | Split grouped lessons into separately observable decisions. Define pronunciation, spelling, position, syllable load, affix role, relevant exception, accepted variants and prerequisites. | Every one of the 52 Hold decisions has a specific narrower claim, replacement task or explicit practice-only disposition. Log who reviewed each and what changed. |
| 2 · Repair the check | Assessment lead with developer, after 1 for each feature | Rebuild A and B, targeted follow-ups, exposure tracking, alternate answers and a separate exception-word record. Start with the six worked cases below. | Each route has a matched positive and negative example, a same-feature confirmation, a safe uncertain outcome and a usable next activity. No unseen skill gains credit. |
| 3 · Rebuild instruction by strand | Curriculum authors, after 1 | Implement the sequence below with models, guided turns, independent reading and writing, repair, mixed review and new applications. Address all Revise and Extend rows. | A reviewer can teach each target without inventing examples or using assessment material. Every task has a shorter version and a respectful older-reader presentation. |
| 4 · Control text difficulty | Text editor, alongside 2–3 | Mark code, exceptions, supports and meaningful word parts for every teaching sentence and passage. Write independent and supported companion texts. | The selected learner route has no unmarked unknown spelling in a passage presented as independent. A second passage is genuinely new. |
| 5 · Integrate and test | Game developer, per reviewed batch | Import validated pairs, extend the fieldbook and Godot sessions, preserve goals and evidence, introduce accessible settings and rerun parity tests. | Offline and Godot traces agree on decisions, supported work and player isolation. Unavailable directions offer a relevant helper task. |
| 6 · Trial and revise | Educators and evaluation lead, after each complete batch | Run the validation sequence below with all six settings, including older beginners. Record disagreement and where the proposed lesson fails. | Reviewers see the actual observations, the revisions and retest results. Unsupported uses stay explicitly out of scope. |
| 7 · Maintain the course | Curriculum owner with release maintainer, ongoing | Version item changes, record retired items, refresh research and compare results by content revision. | Publish a coverage table, unresolved limitations and release notes with each changed unit. Recheck shared assets and downstream routes. |

## First six repairs

Each case now has an authored fieldbook example. Use the tests below for educator review and client acceptance. Preserve the narrower claims even after a successful software test.

| Case | Change to make | Test that distinguishes a correct implementation |
| --- | --- | --- |
| O08 and LC/LK · ambiguous evidence | Give a second final-sound prompt before moving to medial vowels. Ask for a specific written word before treating c versus k as wrong. | A final error followed by a medial error remains two observations. A plausible letter for a bare sound does not produce a spelling recommendation. |
| F016 · position | Add matched initial sh tasks alongside final sh. Include uncluttered examples before clusters and keep separate position tags. | A reader who handles *fish* but struggles with *shop* receives the initial task. The result cannot mark all sh positions complete. |
| F073 · form mismatch | Separate aw and au. Give both forms comparable positions, length and other spelling demands. Keep a follow-up for the same spelling. | An aw difficulty followed by an au difficulty stays unresolved for each spelling. Two independent au reading difficulties can suggest au reading alone. |
| F089 · syllable structure | Separate complete decoding of each part, joining the parts and using natural stress. Keep compounds distinct from noncompounds. | A reader who reads both parts but loses one on joining receives blending practice. Natural reduction alone earns no penalty. |
| F109 · meaning and print | Use a picture or sentence to distinguish multiple cats, one cat’s toy and several cats’ toys. Ask for a written choice or dictation and an explanation. | Correct oral *cats* alone leaves ownership unobserved. Correct meaning with misplaced punctuation yields a written convention task. |
| F124–125 · individual word memory | Create a word record with familiar and unexpected spellings, model, guided reconstruction, delayed retrieval and a later sentence. | Recognizing *some* does not establish recall of *does*. A later correct spelling of *said* can show retention of said without being labeled unseen transfer. |

**Worked form design.** For F073, reserve different words for each spelling, direction, form and stage. A child struggling to write an aw word gets another aw dictation before any hint. The next visit should sample that same decision with a different word, then mix it with au. If no suitable example remains, show “need another observation.” Do not recycle the demonstration word as new evidence.

**Repeatable overlap review.** Run `python -B scripts/echo_course_audit.py` and inspect `focus` separately from the original 1,000-word report. Flag possible exposures and consult the actual record. These counts overlap and must not be added.

| Inventory | Observed exact matches | Required response |
| --- | --- | --- |
| 736 pattern prompts and eight F089 joining prompts | None in the focused teaching cards, observation cards, after-attempt questions or learner sentences from single-word activities. Of these 744 items, 60 occur in the original core and 166 occur in earlier comparison pools. Their union is 214. | Check the private exposure warning and any earlier visits. Use `pattern_and_join_locations` for both prompt IDs and the matching sources. A fresh response followed by a previously shown word cannot trigger a new suggestion. |
| Focused teaching and observation cards plus private comparisons | 222 core words occur in the combined text, including common words in helper instructions. | Separate learner displays from helper text. Record conservative practice flags and allow a helper to explain possible false alarms. |
| Batch 4 private prompts | All 152 item positions have an exact spelling highlight. The two recall words repeat over four positions each. All 64 new paired items are absent from the original 1,000 core prompts. | Inspect `private_review_targets` by lesson. Check that the comparison stays private, the response belongs to the correct attempt and review notes cannot assign a lesson. |
| Batch 5 word changes | 284 targets and 260 base or related words. Every new mixed visit uses distinct comparison words across its two forms and directions. Across different activities 24 comparison words recur and 45 occur in the original core. Sixteen of the 240 new paired targets also occur in the core. | Use `comparison_words`, `shared_comparison_words` and `comparison_words_in_core` to locate each case. Check *tried* before interpreting *trying*. Distinguish a familiar base from seeing the whole target. |
| Recall and reserved families | Six F075 memory words also appear as F038 applications. All three F077 families have relatives in the original core. The F052 example includes *great* and F123 includes *breakdown*. | Inspect `recall_also_in_applications` and `reserved_family_locations`. Verify actual prior teaching. Use ordinary practice if the history is unclear. A printed or spoken relative can compromise a new-family observation. |
| 76 secondary dictation, isolated reading and passage targets | None in the pilot’s own teaching examples. Four in the core, namely *portable*, *spectator*, *television* and *hydrology*. Five in the earlier cards and 12 in the original comparison pools. | Check the learner’s history before calling a word new. The count omits other words in each passage. A repeated term can still support discussion. |

Letter tasks, play, written choices, deliberately familiar applications and exact recall require their own interpretation. The validator checks every mixed form for a dictation phrase or learner sentence that contains another paired target on that form. For example, *please* must stay out of the earlier instructions in F048.final B because it is a later se reading prompt.

### Progress on the 42 observation cards

Use the specific decision on each [lesson row](lesson-audit.md) as its acceptance case. For every batch, review the current card, choose the smallest useful decision, write comparable A/B prompts with a fresh confirmation for each offered direction, and test both an eligible suggestion and an uncertain result. If a rare word only supports recall, retain a word record. Close each row with the reviewer, evidence and limits. Batches 1–5 have authored replacements. Batch 6 has a pilot and still needs independent confirmation tasks.

| Batch | Lessons | Additional release check |
| --- | --- | --- |
| 1 · Authored and tested in the fieldbook | F007, F009, F024, F030–032 | Review vocabulary and dialect load. Compare A/B difficulty. Test all five short vowels, x, tw versus sw and both sides of k/ck, ch/tch and ge/dge with learners. Check that spelling cues never award reading credit. |
| 2 · Authored and tested in the fieldbook | F034, F036–039, F041–042, F048 | Review familiarity and regional variants, especially quiet l, ch in borrowed words, the vowels before ll and the sound in *version*. Test printed sentence pairs and the F119 teaching link. Check that a single word never triggers a paired recommendation. |
| 3 · Authored and tested in the fieldbook | F052, F055–056, F059, F063, F067, F074–075, F077 | Compare like spellings across forms with learners. Review pronunciation alternatives and familiarity. Check base recovery for *tries* and *ties*. Confirm an F038 exposure affects F075 and an earlier compound prevents an F077 first sample. |
| 4 · Authored and tested in the fieldbook | F079–080, F083, F085–087, F096 | Review across accents. Test here and hear by meaning. Check initial, medial and final weak vowels. In F096, compare a natural final syllable with independently written letters. Have two reviewers distinguish a pronunciation variant from an error using the same record. |
| 5 · Authored and tested in the fieldbook | F103, F105–107, F111, F114, F117–118 | Have two helpers classify a base error, an affix error and a supported attempt independently. Check that local spelling variants, natural reduction, an unfamiliar occupation or a previously taught base never force a recommendation. Review assisted prompts and test transfer to an unfamiliar base. |
| 6 · Secondary pilot authored | F120–123 | Pilot the 12 cards and 24 forms. Obtain independent ratings of the six observation areas. Add confirmation tasks for each root, combining form, stress contrast and writing decision before recommending practice automatically. |

## Instructional sequence to author and verify

These strands can be entered separately. Teach endings as soon as suitable bases are available. Revisit common words throughout the course. The letter and word tables in the [lesson audit](lesson-audit.md) identify the exact existing records to revise.

| Strand and current IDs | Add or repair | Evidence required to move the skill to review |
| --- | --- | --- |
| Shared language and sound play · O01–O12 | Retell two events, track print across a line break, count words, blend and split syllables, use rhyme and onset/rime, isolate sounds by position, build from two sounds to clusters and optionally change one sound. | Descriptive observations across play and a new book or object. Let curiosity lead into print at any point. |
| Alphabet and first words · LA–LZ, F001–010 | Explicit upper/lower forms and letter formation, visual confusions, continuous versus stop sounds, qu and x sound counts, nasal influence on a, and small interleaved sets. Give a first week of words and lines possible from m, a, s, t, i, p and n. | Independently blend and segment with known letters. Teach unintroduced components before using *kit* or *ran* to judge the first set. Verify cases separately. |
| Consonants and clusters · F011–028 | Separate voiced and quiet th, initial and final sh/ch, wh variants, ph, ng versus nk and bunched onsets and endings. Include tw, thr, squ, final pt and both-edge examples. | Observe whether a sound was lost, added, changed or spelled plausibly. Recheck the same position, then a different frame. |
| Spelling choices · F029–041 | Teach the alternative to each default, including final k/ck, ch/tch, ge/dge and exceptions. Add hard/soft c and g, gu, silent letters, alternate ch/gh, special vowel contexts and all/oll/ull. | A mixed sort followed by writing from sound and meaning. Provide unfamiliar regular examples and separate recall of true exceptions. |
| Open syllables and final e · F042–049 | Separate short versus long, the two u readings, limited e patterns and e that preserves v or a soft consonant. Compare adding a suffix when e is retained. | Read and spell minimal contrasts, explain the job of e where meaningful and repeat in a longer word. |
| Long vowels and teams · F050–068 | Compare positional alternatives, including less frequent ey, ie, ei, oe, ue, ew, ui and ou. Add aigh in *straight* and eu in *feud*. Contrast glide and no glide with pronunciation notes. | Confirm one pronunciation at a time, then one sound with several plausible spellings. Mark word-specific alternatives explicitly. |
| Diphthongs and vowel alternatives · F069–077 | Mix oi/oy and ou/ow with known long-o examples. Rebalance au/aw. Split a after w and qu, before l, different ough families, and alternate ea readings. | Use isolated words and a meaning-dependent reading in context. Track transfer to a different base separately from *great/greater*. |
| Vowels with r, stress and reduction · F078–087 | Add matched ore/oar/oor/our, er/ir/ur, war/wor, ear families, ire/ure and weak ar/or in *dollar/actor*. Place weak vowels at the start, middle and end. | Separate acceptable speech variation from written spelling. Relate a stressed form to a reduced one, then spell the new family member. |
| Longer-word analysis · F088–096 | Teach all six syllable types in mixed, noncompound words. Include vowel teams versus adjacent vowels, variable division, stressed and reduced syllables and final le/el/al. Move to three, four and longer syllable strings without printed separators. | Identify the actual breakdown. Read an unfamiliar whole word, spell a different word of comparable structure, then read one in a report. |
| Inflection and spelling changes · F097–109 | Mix the three spoken s and ed endings, including verbs. Compare unchanged, doubled, e dropped or kept, and y/ie changes. Add stress-dependent decisions and contextual contractions, plurals and possession. | Build from a spoken base, recover it from print, spell a new example and use it in a sentence that disambiguates meaning. |
| Derivation and disciplinary words · F110–123 | Teach individual prefixes, suffixes, true and false boundaries, combining vowels, agent er/or/ist, adjective ish/y, number parts uni/bi/tri and classical roots. Pair forms for stress and pronunciation changes. | Apply the part to an untaught base, read and spell the result, then explain its role in a new technical or academic paragraph. |
| Common words · F124–125 throughout | List high-frequency words by first appearance. Map known portions. Distinguish a spelling that becomes predictable later from a lasting exception. Add those first needed by early lines, including *the*, *is* and *has*. | Dated recognition and spelling for the specific word in two contexts, with support recorded. Another exception word never substitutes. |

The new topics above are supported by the [independent sequence comparison](evidence.md#second-comparison-against-ufli). Rare or dialect-dependent cases may merit a short reference card or word record. Log the decision and reason instead of manufacturing a broad rule.

## Placement and individual plans

**Start small.** Select a familiar setting, a reader goal and one to three decisions. These examples are helper choices pending review. They do not assign a grade. A reader can choose any other route or go directly to instruction.

| Setting | First sample | If uncertain | If independent |
| --- | --- | --- | --- |
| Preschool | O01 story or O05 rhyme | Familiar objects, acting or supported shared reading | A sound in a name or a familiar printed letter |
| K–1 | O09 blend, LM and F001 using known letters | Try two sounds, then add counters and a letter. Check individual mappings. | Compare two short vowels, then a new initial digraph |
| Grades 2–3 | F007, F030, F043 after repair | Isolate the vowel and the final consonant choice | F061, F079 or F095, then a short independent selection |
| Grades 4–5 | F050, F078 or F089 | Check whether a part or the join is responsible | A derived word, a spelling change and a field note |
| Grades 6–8 | F087, F106 or F110 after narrowing | Inspect stress, the unaltered base and just the missed affix | A new root family in a transport or science text |
| Grades 9–12 | A reader-chosen term with F116, F121 or F122 | Compare related forms, isolate the unstable part and return to the original term | F123 transfer to a workplace instruction, report or unfamiliar course passage |

1. Determine whether the spoken word is known. For an unfamiliar real word, record vocabulary separately. For a deliberately unfamiliar label, explain the task and allow plausible readings. Keep a cue, scribe, keyboard prediction and prior exposure visible in the record.
2. Dictate privately before showing the reading words. After a target difficulty, offer a different example of that same feature in the same direction before instruction. Pause after successive difficulties or on request. Never require finishing a whole form.
3. The proposed two-observation rule is a heuristic. Two matching difficulties can generate a suggested task. Independent, mixed, different, supported, repeated, unasked and skipped observations remain distinguishable. Never accumulate unrelated errors across versions, forms or visits.
4. Keep one or two active units. Family choices come first. Then prioritize a repeated need in both directions, then one direction. Show the reason, the actual feature and an editable plan. Protect older work on a new route, including an assessment-free route.
5. Model, guide, practice, correct the specific feature, apply it in text and revisit after intervening instruction. A successful retry is useful evidence of supported learning. Verify independent use later. For a persistent difficulty, change the explanation and inspect the prerequisite. Offer an educator-readable history without assigning a diagnosis.
6. Make transfer explicit. Record whether the result concerns a known item, new context, related form, new base or new text. Review an exception by repeating that word. Check a productive pattern with new words. Keep time and speed optional and separate from accuracy and understanding.

## Connected reading, spelling and access

- **Reading supply.** For every reviewed teaching step provide a phrase, a sentence and an opportunity to read connected text. A passage may serve several steps with explicit tags. Pair each cumulative checkpoint with a new application text. Capture *independent with known code*, *previously taught exception*, *supplied vocabulary* and *outside current code* per word. Mark an unreviewed passage as supported.
- **Correction and fluency.** Show the relevant part, blend, return to the whole unmarked word, then reread the sentence. Model phrasing. Compare an initial reading and a purposeful rereading with an unfamiliar passage of comparable demand. A score for speed cannot lower a word-reading decision or mask a comprehension gap.
- **Writing.** Provide sound-to-letter retrieval, word building, word and sentence dictation and an original sentence. Score conventional spelling alongside plausible sound representation, base retention and affix change. Track letter formation, device input and independent spelling separately.
- **Age and subject.** Every foundational route needs an adult-led short version and a private, neutral older-reader version. Add a sustained narrative, science explanation, history comparison and workplace instruction at increasing lengths. Provide a content-equivalent read-aloud or helper version for discussion. Grade 10–12 trials must include unfamiliar discipline vocabulary and older readers revisiting basic code.
- **Language and disability access.** Record accepted pronunciations and alternatives such as pointing, selecting tiles, large print and helper entry. Allow breaks, untimed turns, high contrast and controller, keyboard or touch operation. Mark exactly what was demonstrated. A matching response does not establish spoken production. Use a familiar speaker or educator when local pronunciation is unclear.
- **Engagement.** Let readers choose topics, model privately and return to a meaningful goal. Avoid labels on the learner screen, public comparisons and speed penalties. Preserve access to challenging ideas even when the word-reading task is simplified.

## Implementation backlog for the game team

Use the [developer guide](game-guide.md) for paths and the current game. The [first course catalogue](../../game/scripts/activities/echo_valley_course_catalog.gd) and [session state](../../game/scripts/activities/echo_valley_course_state.gd) are the starting point. Treat this section as the priority order for the next revision.

| Change | Contract and regression test |
| --- | --- |
| Define the feature | Add stable feature and variant IDs under a lesson, applicable position, direction, rule or lexical status, accepted variants, earlier skills, short correction and an explicit assessment purpose. An F ID may contain multiple features. A failed au and a failed aw must not create one repeated-feature observation. |
| Separate presentation and evidence | Key by player, content version, attempt and item. Store first response, support, actual exposure event, source, modality, family relationship and time. A helper-only key, a spoken context, a visible distractor and an unassisted reading are different events. Test the learner view, including help, back navigation and accessibility text. |
| Validate routes | Model hard prerequisites separately from optional review suggestions. Validate circular dependencies, unreachable lessons, costs of fallback, unmapped words and missing directions. Test file order, the manual sequence, voluntary early exceptions and an older reader entering late. |
| Validate forms | Compare initial and follow-up items by feature, position, vocabulary, complexity and direction. Reserve independent material for transfer. Run the word overlap report and review changes. Require explicit handling of repeated words and shared bases. When the pool is exhausted, offer practice or a helper-defined new observation. |
| Preserve saves | Retain the old U03/U07 and course records. Never reinterpret version 1 marks as variant-specific evidence. Keep drafts per slot, preserve prior choices on cancellation, test restart, unknown IDs, retired items, conflicting marks, failed writes and switching players. |
| Check agreement between clients | Test the same session in the offline fieldbook and Godot. Reproduce F050 spelling difficulty with independent reading and F089 reading difficulty with independent spelling. Then test O08, LC/LK, F016, F073, F109 and F124. Distinguish temporary tab memory from saved game history. |
| Publish reviewed batches | Keep authoring files canonical. Compare shipped content hashes. Start with a reviewed foundational and longer-word route, then add other validated sets by feature. Keep unsupported directions visibly helper-led. Leave reward, listening and audio systems independent. |

### Release checks

From the repository root, run these read-only checks. The overlap script prints JSON, including each matched word and prompt. No network or learner data is required.

```text
python -B scripts/echo_course.py
python -B scripts/echo_course_audit.py
python -B -m unittest discover -s tests -v
python -B scripts/repo_check.py
```

When changing the client, rebuild the helper, run its simulated session test, compare the two content copies, run isolated Godot course and player-save tests, then check the exported build, controller focus and small screens on the intended hardware. Record exactly which environments passed. Passing software tests alone cannot establish instructional quality.

## Evaluation plan

| Stage | Participants and task | Evidence to record | What changes the decision |
| --- | --- | --- | --- |
| 1 · Content review | A literacy educator and a second reviewer independently inspect each changed prompt, key, alternative pronunciation, text tag and remediation. Include multilingual and dialect expertise where relevant. | Per-item disagreements, reasons, observed spelling decision, whether the answer is predictable from the prompt, proposed repair and adjudication | Remove or qualify unresolved keys. Repeat review on revised forms and count agreement before discussing differences. |
| 2 · Usability | Learners and helpers from each of the six settings, including a pre-reader, an older beginner, an advanced younger reader, learners with uneven skills and users of alternate input | Time to a useful activity, errors in administering the task, accidental reveals, skips, fatigue, requests for help and whether a family can explain and override the recommendation | Fix any systematic access or privacy barrier. A reader who cannot show a skill through the offered response mode has missing evidence. |
| 3 · Scoring and forms | Have two helpers independently score the same observed responses. Counterbalance A-first and B-first on comparable tasks. Include a comparison without intervening teaching to estimate form differences. | Agreement and uncertainty by feature and direction, task order, difficulty by position, support rate, prior familiarity and form differences. Analyze skipped and inaccessible trials separately. | Revise divergent items, evaluate alternate keys and inspect subgroup patterns before making a default. A/B change with practice alone cannot isolate improvement. |
| 4 · Placement | Compare recommendations to an independent educator judgment using new materials, with reviewers unaware of the game suggestion where feasible. | Suggested versus independently identified needs, missed needs, unnecessary referrals to easier work, unresolved cases, learner burden and differences by setting and language experience | Investigate disagreements individually. Estimate uncertainty and use a separate sample before fixing thresholds. No universal cutoff is justified by this audit. |
| 5 · Retention and transfer | Try the chosen activity and check again on a later day and after intervening lessons. Include familiar words, new bases, unfamiliar text and meaningful writing. | Separate tables for recall, generalization, fluent reading, spelling and understanding, split by support and prior evidence | If gains occur only on practiced items, revise teaching and transfer tasks. A product effectiveness claim requires a suitable comparison design beyond this pilot. |

Before each study agree on the decision, outcomes, sampling and precision needed, how to handle missing data, who can see records and when they are removed. Use voluntary participation, appropriate permissions and minimal data. Collect aggregate information only when explicitly authorized. The pilot can improve materials without becoming a diagnostic or universal screening system.

## What counts as finished

Use a row per feature with the lesson ID, version, owner, prerequisites, model, contrast, correction, reading items, spelling items, supported and independent text, delayed task, pronunciation notes, rubric, test reference, review date and unresolved issue. Record a reason when a field is inapplicable, as for spelling in a story invitation.

1. **Authored** means the teaching and observation materials exist, with a concrete fallback and later use. This is the strongest course-wide claim supported by the current inventory.
2. **Reviewed** means the feature and its variants have appropriate evidence, the audit finding is resolved or the claim narrowed, and an educator has reviewed the content and key.
3. **Playable** means every offered path works in the intended client. Saved plans, input methods and prior exposure are verified in that client.
4. **Tried with learners** means the intended readers used the route and the observed issues and revisions are documented. Do not equate an initial trial with validation.
5. **Supported for a stated use** requires appropriate evidence for that use, population and delivery method. Report scope and limitations. Publish remaining issues by feature and setting, including untested ages and languages.

### Next work on the four secondary lessons

Keep the existing 12 cards and 24 forms as supported observation. Use the following tasks to build a separate pool for confirmation. Preserve a word for a delayed check and a subject sentence for transfer. Seek two independent helper ratings before widening the meaning of a result.

| Priority | Authoring work | Acceptance case |
| --- | --- | --- |
| F120 · Latin roots | Separate port, spect, dict, tract and struct. For each, plan fresh reading and dictation examples, a related form to produce and an explanation of the root in context. | Reading a word with port cannot fill a gap in struct. Explain a familiar everyday meaning and a subject use separately. Keep the earlier F111.trans and transport examples in the exposure record. |
| F121 · Greek combining forms | Check tele, micro, hydro, bio and geo with familiar second parts. Introduce an unfamiliar second part only after the first attempt. Reserve a different compound in a new sentence. | A learner who reads both parts but needs a definition can retain the reading observation. Count a supplied meaning as help. Exclude the familiar microscope and telescope models from fresh checks. |
| F122 · Stress and ity | Build matched adjective and noun pairs. Counterbalance which member appears first. Record the beat on each member, the letters that change, the ending and the meaning separately. | Correct ity alone leaves the stress question open. Include a family with unchanged stress. Check regional stress with a second listener and keep disputed results open. |
| F123 · Academic word families | Link two forms from one subject family. Add independent dictation, another family with a fresh base and an unmarked passage in a different subject. | A fluent response on a taught term cannot establish transfer. Log technical vocabulary support, meaning and written changes. Exclude examples already used for F087 or F118 reviews from an independent decision. |

Collect educator decisions on batches 1–5, game interface traces and the first secondary pilot observations. Review the 85 Revise and 26 Extend rows in parallel. A decision remains open until its intended inference, comparable items and learner evidence are documented.
