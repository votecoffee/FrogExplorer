# Echo Valley assessment and curriculum roadmap

**Start with the [current phonics roadmap](roadmap.md).** The [lesson audit](lesson-audit.md) identifies 52 conclusions that need narrower evidence, 85 tasks to revise and 26 to extend. The [evidence review](evidence.md) compares research and published sequences. This earlier plan preserves pilot decisions and examples. Use the [game guide](game-guide.md) for integration status.

| Start here | Use it for |
| --- | --- |
| [Fieldbook](course.md) | 12 play activities, 26 letters, 125 word lessons, private checks and suggested routes |
| [Game implementation guide](game-guide.md) | Import, session logic, per-player saves, activity mapping and acceptance tests |
| [Phonics coverage by sound and spelling](phonics-coverage.md) | Lesson IDs for each of the 46 groups and references to all 120 Open Source Phonics lessons |
| [Remaining curriculum work](#remaining-curriculum-work) | Coverage audit, five starting-check fixes, 22 areas of instruction and a completion checklist |
| [Start across ages](pathways.md) | Six entry points, preschool play, four additional sets of word checks and lessons, and examples for choosing a route |
| [Word study check](assessment.md) | Two adult-led U forms, fresh follow-up items, marking examples and routing rules |
| [Word study curriculum](curriculum.md) | Ten U units, separate reading and spelling routes, ten field notes, transfer words and sample plans |
| [First playable milestone](#first-playable-milestone) | The smallest end-to-end test of the placement idea in the existing game |

## Remaining curriculum work

**Content status · version 1 authored.** All 46 groups have authored material. Each target has two forms, with gaps in variant coverage and comparability documented in the [audit](lesson-audit.md). The [course](course.json) and [assessment](checks.json) are usable in the offline helper. Complete the [game integration](game-guide.md), educator review, item calibration, playtesting and delayed transfer trials before claiming validated outcomes. The tables below record the earlier pilot and its design requirements. Use the fieldbook for current prompts.

Review the [consonant sequence](phonics-coverage.md#consonants-and-first-words), [vowel alternatives](phonics-coverage.md#vowels-and-their-alternatives) and [longer-word patterns](phonics-coverage.md#from-single-syllables-to-unfamiliar-longer-words). The [authoring order](phonics-coverage.md#recommended-authoring-order) guides the next depth review. The [build order](#build-order) covers the separate work of putting those lessons into the game.

| What exists in this review | What it establishes |
| --- | --- |
| [Paper pathways](pathways.md) and [word study forms](assessment.md) at `fe9d12f` | Four play invitations and 26 print units. The two forms contain 208 distinct letter or word targets. Each print unit has just one initial item and one conditional follow-up per direction on each form. This supports an initial suggestion. It cannot establish mastery of a whole pattern family. |
| [Game lessons](../../game/data/echo_valley_lessons.json), [invented words](../../game/data/echo_valley_decode.json), [longer words](../../game/data/echo_valley_syllables.json) and [stories](../../game/data/echo_valley_stories.json) | 16 lessons with 48 practice targets, 32 invented words, 20 longer words in three sets and eight stories. Some overlap the paper units. Do not add the counts together or infer coverage from a word occurring in a story. |
| [Ten word study units](curriculum.md) | Models, field notes, transfer words and sample plans for selected patterns. The other age settings have shorter examples. No complete sequence of cumulative texts, delayed checks or learner trials has been documented. |

**What counts as comprehensive here?** For each common English spelling pattern or word-building skill in scope, a learner needs a way to enter or skip it, explicit teaching, guided and independent practice, use in text, and a later check with unfamiliar examples. Track reading and spelling separately. Keep oral play descriptive. Record uncommon spellings and exceptions that will be taught as individual words. Have educators review the inventory for omissions before declaring coverage complete.

Use [Open Source Phonics](https://www.opensourcephonics.org/120-lessons/) and the [UFLI sequence](https://ufli.education.ufl.edu/wp-content/uploads/2022/06/UFLI-Scope2.pdf#page=1) to cross-check the pattern inventory. Use the [IES foundational skills guide](https://ies.ed.gov/ncee/wwc/PracticeGuide/21) to check the connections between sound, print, writing and connected reading. The order and completion criteria below are project proposals.

### First fixes for the starting check

These findings concern the legacy forms. Version 1 supplies individual letter cards, checks for each feature, reserved core words and separate practice items. Full cross-activity exposure tracking and review with learners remain game and pilot tasks.

Do these before relying on automatic recommendations. The existing forms can still be used for supervised trials if helpers note possible prior exposure.

1. **Reserve fresh items.** Eleven distinct paper targets already occur as game lesson examples, practice words or listening and spelling check targets. They are K02 *ham*, K03 *lip, sit*, K04 *shed, shell, shin, ship, shop, shot, shut* and B02 *soap*. That includes seven of eight K04 targets across both forms. The count excludes story text and answer choices. A match flags possible exposure. It cannot tell us what a particular learner saw.
2. **Protect the next attempt.** Replace or reserve alternatives for those targets and the U01 transfer word *spin*, which appears in a game spelling check. Compare all forms, follow-ups and transfer banks against models, choices, story words, dictation and other tasks. Track prior presentation per player across modes. Substitute an equivalent unused item or mark the trial as rehearsal. If none remain, leave transfer unverified.
3. **Confirm the same skill.** K01 currently changes letters between first and follow-up items. Difficulty writing *m* and then *f* leaves both mappings uncertain. Supply the new prompts needed to check each mapping again as directed by the helper notes. Record oral blending, letter name, letter sound and letter formation separately. For word tasks confirm the same feature in the same direction using different words.
4. **Find a useful entry without testing everything.** For each setting write an easier check, a harder check, when to stop and when to resume. If a longer word breaks down, try the parts separately. If the parts are secure, work on blending or stress. If a particular vowel spelling breaks down twice, offer just that lesson. After an independent sample, offer a harder task and leave unseen skills unobserved. Preserve the reader’s setting and manual choices.
5. **Balance forms and review decisions.** Match A and B for spelling position, length, familiarity, other required skills and plausible pronunciations. Include familiar words and pronounceable invented reading items where the spelling is predictable. Use real words in disambiguating sentences for dictation. Give helpers scoring examples for a target error, a different error, a cue, a self-correction, an accepted variant and a skip. Trial mixed, sparse and conflicting evidence before choosing defaults.

### Instruction review checklist

The 22 original requirements below informed the [fieldbook](course.md) and [phonics inventory](phonics-coverage.md). The [new roadmap](roadmap.md) distinguishes initial examples from complete instruction. Use this list to review depth and transfer with educators. The middle column records the earlier starting point. The rows never set mandatory levels for a learner.

#### Sound play and the alphabet

Build short, repeatable interactions with a helper. Use familiar objects, gestures and shared books. Follow the [IES preschool guide](https://ies.ed.gov/ncee/wwc/PracticeGuide/30) when reviewing play and language activities.

| Work | Starting point | Add and check |
| --- | --- | --- |
| 01 · Shared language and print | P01 and P04 | Extend from one detail to retelling, new vocabulary, word boundaries, where reading starts, tracking a line and matching spoken words to print. Offer pointing, acting and early marks. |
| 02 · Larger sound units | P02 rhyme | Move from recognizing to producing rhymes. Count spoken words, blend and split syllables, then join a beginning sound to the rest of a syllable. Repeat with new familiar words. |
| 03 · Individual sounds | P03 and K oral warm-up | Isolate first, last and middle sounds. Blend and segment two to five sounds, then add, remove and substitute sounds. Link counters to letters as soon as useful. Never require rhyme success to start print. |
| 04 · Alphabet and sound mapping | K01 samples eight letters | Sequence all 26 letters in both cases. Teach names, common sounds, formation and recognition in different fonts. Specify the roles of *c, k, q* with *u*, *x* and *y*. Check both directions without requiring handwriting. |
| 05 · First word chains | K02–K03 and five short-vowel game sets | Introduce a small useful set of consonants, then all short vowels in vowel–consonant and consonant–vowel–consonant words. Change one sound at a time, mix previously learned vowels, blend to read and segment to spell. Include unfamiliar regular words. |

#### Single syllables and spelling choices

Begin with the letter patterns needed for each set. Introduce common words and sentences alongside the earliest decodable words. Revisit alternatives as soon as there is something useful to contrast.

| Work | Starting point | Add and check |
| --- | --- | --- |
| 06 · Consonant pairs | K04 and game *sh, ch, th* | Cover initial and final positions where common, both sounds of *th* in *thin* and *this*, *wh, ph, ng* and the sound sequence in *nk*. Contrast one sound written with two letters with a cluster of sounds. |
| 07 · Clusters | U01 and initial blends | Add initial *l, r, s* blends, final *-nd, -st, -mp, -lt*, three-consonant clusters and words with clusters at both ends. Check for inserted vowels and omitted sounds in reading and spelling. |
| 08 · Short-vowel endings | B01, U05 and U06 | Contrast *c/k/ck, ch/tch, ge/dge*. Teach final *ff, ll, ss, zz* and common exceptions such as *much* and *bus*. Mix words where another consonant intervenes. |
| 09 · Consonant alternatives | Isolated examples | Teach hard and soft *c/g*, *s* pronounced as in *rose*, *kn, wr, mb, gn* and alternatives for *ch* in *chip, chorus, chef*. Include exceptions such as *give* and the role of *gu* in *guide*. Compare related words. |
| 10 · Final e | U02 and mixed game set | Contrast short vowels with *a_e, i_e, o_e, u_e* and less frequent *e_e*. Include *cube* and *flute*. Show how e allows a final *v* in *give, have* and can also mark soft *c* or *g* in *race, huge*. |
| 11 · Long vowels | B02, U03 and six game teams | Complete and mix *ai/ay, ee/ea, oa/ow*. Add *igh/ie/y, oe, ue/ew*, final *y* in *happy*, and common *ei, ey, eigh* spellings. Compare *pie/chief* and the less predictable long vowels in *-ild, -ind, -old, -olt, -ost*. Contrast *most/cost*. Check which spellings depend on memory for a particular word. |
| 12 · Other vowel teams | Extension ideas | Teach *oi/oy, ou/ow, au/aw*, both *oo* sounds, *ui* in *fruit*, *ou* in *soup* and *-aught/-ought*. Include vowel changes near *l* and *w* in *ball, roll, full, wash*. Compare *snow/cow, leaf/bread/steak* and *book/moon*. Use context to confirm a plausible reading. |
| 13 · Vowels with r | B03 and U04 | Complete *ar, or, er, ir, ur*, then *air/are, ear/eer, ore/oar* and variants in *work, warm, learn*. Document local mergers and pronunciation differences. Check spelling choices separately. |
| 14 · Frequent words | Words encountered in passages | Maintain a cumulative list by first use. Map regular portions to known sounds, explicitly teach unexpected parts in words such as *said, one, was*, then read and write them in new sentences. Compare homophones such as *to, too, two* in dictation. Reclassify temporarily unfamiliar spellings as instruction progresses. |

#### Longer words and older readers

Start older readers with useful words from their chosen subject. Check only the component skills needed to resolve a difficulty. The [IES grades 4–9 guide](https://ies.ed.gov/ncee/wwc/PracticeGuide/29) informs the work on long words, fluency and challenging texts. Use the [adolescent literacy guide](https://ies.ed.gov/ncee/wwc/PracticeGuide/8) for vocabulary and discussion through high school.

| Work | Starting point | Add and check |
| --- | --- | --- |
| 15 · Syllable types | U07, B04 and game compounds | Teach closed, open, vowel–consonant–e, vowel team, r-controlled and consonant–le syllables. Contrast *rabbit, robot, invite, rainbow, market, table*. Teach *y* in *gym* and adjacent vowels in separate syllables in *poem*. Mix types inside new noncompound words. |
| 16 · Flexible word division | Two-part game sets | Find known affixes and vowel spellings, try plausible divisions between consonants or around one consonant, keep digraphs together, blend, then adjust. Compare *robin* and *pilot*. Extend from two syllables to three, four and more in reading and dictation. |
| 17 · Stress and weak vowels | M01 final *-al* | Practice stress and schwa in initial, middle and final positions. Use related forms such as *define/definition* to recover spelling. Distinguish ordinary vowel reduction from omitting a syllable. |
| 18 · Inflections | U08, U09 and M03 | Teach plural and verb *-s/-es* in *cats, dogs, wishes*, past *-ed* in *jumped, played, landed*, then *-ing, -er, -est*. Separate the spoken ending, its spelling and its grammatical job. Introduce simple endings alongside short words. Compare plurals, possessives and contractions in sentences. |
| 19 · Changes at a suffix | Doubling and *-ies* | Compare keeping the base, dropping final e, doubling and changing y. Include vowel + y, *-ing* after y, and stress in *beginning/opening*. Contrast exceptions in real word families and dictate unseen combinations. |
| 20 · Prefixes and suffixes | U08, M02 and H02–H04 | Add *un-, dis-, pre-, non-, sub-, trans-, in-/im-* and *-ful, -less, -ly, -ness, -ment, -able/-ible, -ous, -ive*. Compare *-tion, -sion, -cian, -ture, -cial, -tial* and *-ity*. Distinguish true parts from lookalikes. Build, read, explain and spell derivatives. |
| 21 · Classical word parts | U10 *tele*, M04 *struct* and H01 *hydro* | Build families around *port, spect, dict, tract, bio, geo, graph, scope* and *meter*. Teach combining vowels, stacked affixes and pronunciation changes such as *photograph/photography*. Verify meaning in context. Cross-check [UFLI affix resources](https://ufli.education.ufl.edu/foundations/toolbox/119-128/). |
| 22 · Subject transfer | Bus report and water sampling examples | Develop parallel science, history, technical, workplace and narrative selections. Have readers decode a new term, spell a related form, use it in a sentence and explain a claim. Record each outcome independently. Offer the same topics with simpler word-level practice in private. |

### Materials and evidence needed for each area

Use this checklist for existing units as well as new ones. Start with a small complete set for U03 and U07 so the first trial can reveal what needs changing before writing hundreds of items.

- [ ] **Map prerequisites and review.** Create one row per teachable feature with stable ID, examples and exceptions, earlier skills, alternate entry, first teaching, planned review, matching checks and available game or paper activity. Identify what can run in parallel. List coverage decisions explicitly, including excluded rare patterns and the reason.
- [ ] **Write the teaching sequence.** Supply a brief review, an explicit model, a guided turn, a contrasting example, independent practice, likely mistakes, an alternate explanation, and a short exit task. Provide a short session and a split-session option. For preschool, use shared play, an invitation to repeat and a descriptive observation.
- [ ] **Build separate word banks.** Reserve items for instruction, independent work, initial checks, conditional follow-ups, alternate forms and delayed transfer. Expand the U transfer design to the other print routes. Include alternate items for repeat visits and a path when suitable words run out. Check invented items for plausible readings, unintended real words and age fit.
- [ ] **Teach writing alongside reading.** Provide word building, word and sentence dictation and brief original writing. Include a helper script, acceptable spellings, corrections for missing sounds, spelling alternatives and affix changes, and a way to respond with tiles, pencil or keyboard. Keep handwriting and device difficulties separate.
- [ ] **Build cumulative reading sets.** For each teaching step write phrases, sentences and a short passage, then a later unfamiliar passage mixing earlier skills. Tag each word as decodable at that point, previously introduced, or explicitly supplied. Audit the eight game stories and ten field notes against the resulting map. Label richer helper-supported texts separately. See [Reading Universe on decodable texts](https://readinguniverse.org/article/explore-teaching-topics/word-recognition/phonics/how-to-use-decodable-texts).
- [ ] **Add fluency and meaning tasks.** Model phrasing, practice purposeful rereading, then check accuracy, expression and understanding in a different passage. Include vocabulary, retelling, inference and evidence prompts as appropriate. Track support separately. Do not use speed, memorized readings or comprehension alone to assign phonics lessons.
- [ ] **Specify how plans change.** After practice, try unfamiliar examples on a later visit and again in mixed review. Record independent application, cue use, successful correction and unresolved difficulty separately for reading and spelling. Offer a different explanation for repeated difficulty, a narrow prerequisite check for a consistent error, and a later spot check after independent transfer. Pilot the timing and decision rules before setting thresholds.
- [ ] **Review age fit and access.** Provide shared, early-reader and older-reader presentations, including older learners revisiting first sounds. Review dialect and multilingual variants with educators. Test pointing, helper entry, non-typing responses, breaks and a private way to resume. Document what each alternative can show.
- [ ] **Check content and rights.** Record authorship, source and permitted use for each adopted resource. Check IDs, missing prerequisites, dependency cycles, target spellings, key consistency, accidental answer reveals, repeated items, text coverage and dead-end recommendations. Require an educator to review pronunciation, language, sequencing and plausible alternatives.
- [ ] **Trial and revise.** Include each entry setting, advanced readers, older beginners and readers with uneven reading and spelling. Compare helpers’ judgments, A/B difficulty, burden, reasons for stopping and whether the suggested lesson helps on a later unseen task. Record revisions and retest failures. Until then describe results as informal practice guidance.

**Example of closing a gap.** A teen reads *snow* but struggles with *cow*. Check another unseen word with the second pronunciation of *ow*. If the pattern repeats, contrast the two readings in a short weather report, practice with different words, then check an unseen sentence later. Keep spelling open until dictated evidence is available. If the teen reads both pronunciations independently but misunderstands the report, offer a vocabulary or meaning task.

**Completion record.** Track each feature as planned, written, educator-reviewed or tried with learners. Alongside that status keep links to the lesson, check, fresh transfer task, text and review findings. Record game availability separately as paper only, playable or verified in a saved plan. Count a feature as covered after review, a documented trial and resolution of any issues that block instruction or reliable feedback. Report omissions and open issues by area before describing the curriculum as comprehensive. A working menu, 30 implemented units or a high total word count cannot establish that on its own.

## What the learner should experience

1. In **Learning Center**, choose **Find my starting point**, **Choose my own focus**, or continue a saved plan. Explain that a helper can listen and dictate. The current listening, sound-counting and spelling checks remain available.
2. Choose story play, first words, patterns, word study, word families or technical reading. Offer one or two P observations, an oral warm-up and selected K tasks, up to four B, M or H pairs, or six core U pairs with four optional pairs. For print tasks, dictate before showing reading words. Offer breaks and focused follow-ups. Keep the private key out of the learner view.
3. A helper records observations. A learner working alone can browse, use existing independent activities or defer the adult-led parts. Never turn a self-rating, multiple choice, reference playback or automatic speech result into unaided oral-reading evidence.
4. Show **Try next**, **Worth checking again** and **Not sampled**. For P, describe what the child did and offer a play invitation without a mark or grade. For print tasks, show Read and Spell separately. Keep oral language, phonological awareness, letter knowledge, word meaning and text comprehension separate. No grade, percentile or skill lock.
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

The Learning Center's **Word Study Check** implements the limited U03 (AI) and U07 (two closed parts) pilot with existing practice. Spell on paper first, then read aloud. The helper reveals private dictation items and records the observations. Two observations of the same target needing help can suggest practice. A hint, skip or unrelated difficulty does not count as confirmation. No new recordings, microphone, network connection or external account is required.

- U03 reading → Decode Trail, `decode / long-a-ai`. U03 spelling → Word Dictation, `dictation / long-a-ai`.
- U07 reading → Decode Trail, `syllables / decode-closed`. U07 spelling → the paper exercise until a corresponding in-game dictation set exists. Never substitute an unrelated one-syllable dictation.
- A reader with U03 spelling H/H, U03 reading I and U07 reading H/H should see two proposed units. Accepting only U07 adds only the longer-word route. Restart, verify the plan and family choices, then return directly to the chosen set.
- The pilot marks a form as seen when it is opened and keeps unfinished responses in the active player's draft. Resume uses the same form and prompt. Starting a seen form again is rehearsal and preserves earlier observations. Completed suggestions require an explicit selection before they appear in Word Study Focus.
- Before presenting the whole short check in-game, make every resulting direction actionable in the game or explicitly label it as a helper-led paper activity.

## Build order

| Phase | Deliverable and dependencies | Ready when |
| --- | --- | --- |
| 0 · Review the paper check | Apply the [starting-check fixes](#first-fixes-for-the-starting-check) and try each setting with willing learners and helpers. Include a pre-reader and a teen revisiting a foundational skill. Ask educators to check invented words, acceptable variants, teaching order and decision rules. | Log confusing items, time, accessibility, learner comfort and consistency of judgments by setting. Revise ambiguous prompts before relying on them. |
| 1 · Define the content | Give each route, observation, form, item, feature and teaching unit a stable ID. Write a content validator and synthetic examples. | Resolve 30 unit IDs. P supports play observations without forms. K, B, U, M and H each have A and B with follow-ups. Every route has a real destination or explicit paper fallback. |
| 2 · Test the first route | Implement U03 and U07 end to end. Use a separate check state and the existing practice screens. | Confirm the example above, a manual-only plan, skipped responses, a cancelled retake, offline restart and two independent player saves. No learner score or reward changes during the check. |
| 3 · Test the age range | Add P02 and P04 shared play, K02 short vowels, B02 teams, M03 plurals and H02 technical nouns with the source comparison. | Each starting point has a playable activity. No child needs typing to join. A teen can select K02 while keeping a report and a private practice screen. |
| 4 · Complete the pilot units | Finish the batches below. Add meaning and passage prompts as distinct observations. Include examples, feedback, correction and fresh practice. | Cover four P invitations and both directions in all 26 print units, including K01 letter tasks. Verify that choosing a new setting preserves goals and that a comprehension error cannot lower a decoding result. |
| 5 · Revisit and evaluate | Add a second visit, transfer review and targeted Form B recheck. Compare by feature and direction. Try with intended users before setting defaults. | Separate rehearsal, help and transfer. Users can explain a recommendation, override it and continue their saved plan. Evaluate the review rule against observed performance before wider release. |
| 6 · Expand beyond the pilot | Use the [review checklist](#instruction-review-checklist) to bring the written course into the game across all 22 areas. Begin the prerequisite map in phase 1 and use the pilot feedback to revise each batch. | Each agreed feature has a lesson, practice, appropriate observations and a later application. Identify gaps in the map after each batch. |
| 7 · Review the sequence | Apply the [materials and evidence checklist](#materials-and-evidence-needed-for-each-area) across batches. Test movement between age settings and the transfer of skills to unfamiliar texts. | Publish a coverage record with trial findings, outstanding issues and classroom or game availability. Resolve gaps in required instruction before claiming comprehensive coverage. |

### Curriculum batches

| Batch | Current building blocks | New work |
| --- | --- | --- |
| P01–P04 · Shared play | A helper and familiar objects or a printed book | Add a helper-led view with a repeatable oral invitation, optional pointing, a descriptive note and a stop action. Never require text entry or produce a pass score. |
| K01–K04 · First words | Starter short vowels, SH, Sound Boxes and Word Forge | Add sound-to-letter and letter-to-sound observations, untimed oral blending and a shared reading view. Distinguish identifying a letter from spelling a word. |
| B01–B04 · Patterns | OA practice, digraphs and silent-E examples | Add final ck, OR and consonant-le, a rope-and-boat passage and independent spelling checks. |
| A · U01–U03 and U07 | `initial-blends`, `silent-e`, `long-a-ai`, `long-a-ay`, `long-o-oa`, `long-o-ow`, `long-e-ee`, `long-e-ea`, `decode-closed`, `decode-closed-silent-e` | Add targeted contrasts, spelling of longer words and field notes. A silent-E set includes several vowels, so label it as broader practice for U02. |
| B · U08–U10 | `decode-prefix-ing` already models longer words with parts. It mixes re- and un-. | Add exact prefix practice, spelling of full derived words, suffix changes and Greek/Latin word families. Ask separately what the base and affixes mean. |
| C · U04–U06 | The lesson and sound-group structures can be reused. No exact starter target exists for these three units. | Add r-controlled patterns and final tch/dge contrasts. Review sound-to-letter mappings, regional pronunciations and spelling exceptions. |
| M01–M04 · Word families | Decode Trail chunks and U08 affixes | Add weak vowels, mis-, plural changes, struct and a two-route bus comparison. Record explanation independently of pronunciation. |
| H01–H04 · Technical reading | Story Trail evidence and existing word-part display | Add derived forms and multisyllabic words in lab and job contexts. Let readers compare sources and revise a claim. Keep a neutral appearance when practicing K or B skills. |

Batch order favors useful existing routes. Family requests or frequent paper observations can move an unmet unit earlier. The batch sequence never determines a learner’s placement.

## Data and integration decisions

The design builds on Word Study Focus in `b090a3a` and [local player slots](../../game/scripts/player_saves.gd) in `86a4307`. The fields below describe the proposed design. Reuse the journal opened for the active slot and keep the original Player 1 file in place.

| Area | Design contract |
| --- | --- |
| Item | Namespace by route, e.g. `v1.U.A.03.spell.first` for U row 3 or `v1.P.02.rhyme.first` for play. Store unit separately. Include form when applicable, stage, direction, feature, learner prompt, private key, allowed variants and follow-up ID. Version changed evidence. |
| Learner setting | Save the selected presentation independently of selected skill IDs. Allow temporary changes and an easy return. Age and grade are optional guide labels, never required profile data. Keep play observations outside the scored checks. |
| Observation | Save item ID, code I/H/O/S, feature affected, support and input mode. Keep raw spelling optional and local. Do not collect a diagnosis, a professional report or a voice recording. Never infer a target error from plain string inequality alone. |
| Attempt | Hold draft and completed states separately in the active player’s journal. Save a partial attempt explicitly. Preserve previous observations for untouched directions and distinguish old evidence by date. Cancelling, skipping all or switching players must not replace a completed plan. |
| Plan | Recompute recommendations from the most recent usable evidence for each direction. Keep the originating attempt and reasons. Never combine unrelated H marks across versions, attempts or skills. Show mixed or incomplete evidence separately. Preserve family choices even if a subsequent check is independent. |
| Practice | Track first try, cue, retry, transfer word and visit separately. Do not award mastery for using a reference, replaying a known word or completing a round. If an item has already been shown, label it rehearsal or substitute a vetted fresh item. |
| Privacy and compatibility | Reuse the active player’s save path. Never create a second player registry. Validate unknown IDs and versions. Older journals without the new section continue to open. Keep observation details out of existing exports unless the family explicitly chooses to include them. |

**Routing priority.** Keep all family choices. For P, offer one related play invitation based on what the child enjoyed or needed help with. For word checks, offer the first two selected units in family order, then fill open places with repeated needs in both directions, then single-direction needs in unit order. Merge two directions into one unit card and preserve their separate tasks. A family can reorder or defer a unit. The learner’s checkpoint and due reviews retain their existing paths.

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
| Preschooler points to a story detail and leaves during rhyme play | Record the detail descriptively. Offer play later without failure, typing or a grade. |
| Child blends orally and needs help with printed sh | Offer K04 print work, keep oral blending evidence distinct. |
| K04 word previously presented to Player 1 and unseen by Player 2 | Use an unused equivalent for Player 1 or label rehearsal. Keep Player 2’s history independent. |
| K01 difficulty with two different letters | Suggest checking each mapping individually. Do not assign a specific letter from that pair. |
| Reader can decode both syllables alone but loses one when blending | Offer practice joining parts, then retry on another word. Preserve independent evidence for both parts. |
| Older reader selects a foundational activity | Keep the chosen older setting, preserve advanced work and offer a return to the same text. |
| Same row number on B and H forms or two different player slots | Never merge responses across routes or players. |
| Accurate reading with weak evidence in a report | Offer vocabulary or source discussion without assigning phonics support from that answer. |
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
