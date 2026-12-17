# Echo Valley lesson and assessment audit

[Action roadmap](roadmap.md) · [Research and sequence comparison](evidence.md) · [Teaching source](course.json) · [Assessment source](checks.json)

**Review baseline** · 12 December 2026, revision `ab1a325`. This is a desk review of the authored English content, with a separate reproducible check of word reuse. It is not a learner study. Later changes to the shared game can affect which prompts appear in play.

**Follow-up on row 6.** The [longer-word fieldbook](focused-checks.md#syllables-and-longer-words) now has draft replacements for F088 and F091–F095 and an extension for F090. F089 retains its separate check for joining two closed parts. The original decisions below are the review record. The [roadmap](roadmap.md#revision-and-extension-register) tracks the remaining trials and revisions.

**Follow-up on row 7.** The [ending checks](focused-checks.md#word-endings-and-contractions) cover F097–F102, F104 and F108. The original F108 examples overlap with practice, so the new contraction sentences support contextual observation only. Mixed reading and spelling use different words. The [revision register](roadmap.md#revision-and-extension-register) keeps the original audit decisions and identifies the remaining work.

**Follow-up on row 8.** The [prefix and family checks](focused-checks.md#prefixes-and-word-families) address F110, F112, F113, F115, F116 and F119. The [audit script](../../scripts/echo_course_audit.py) now compares every original ID with the actual draft sections. Four IDs have two sources. The original Hold, Revise and Extend rows below remain unchanged so a reviewer can compare the draft with its original teaching question.

## Read the decisions

| Decision | Oral | Letters | Word lessons | Total | What it means |
| --- | ---: | ---: | ---: | ---: | --- |
| Hold | 1 | 3 | 48 | 52 | Withhold the specific inference described in the row. The task can still support practice and a helper’s observation. |
| Revise | 8 | 18 | 59 | 85 | Retain the focus. Change the language, comparison, sequence or task before relying on it broadly. |
| Extend | 3 | 5 | 18 | 26 | Keep the main example. Add a contrast, delayed check or transfer task. No validation is implied. |

These are editorial judgments. They count each target once under its most important concern. The groups differ in scope and the totals do not measure learner performance or a percentage of English covered. Hold does not mean 52 faulty lessons. It means a response could be interpreted too broadly. In particular, an error on one family member cannot automatically confirm difficulty with another.

Review method for every F row used the model, guided and independent words, sentence, and the A and B spelling and reading prompts. Each form has an initial and a conditional second item per direction. A summary of eight available prompts does not mean a learner receives eight turns. Follow the row through its group to the [phonics inventory](phonics-coverage.md). The contrast and reading sections address additional evidence and prior materials.

## What the structural checks miss

Run `python -B scripts/echo_course_audit.py` at the repository root. Its JSON report lists every matching word with a prompt ID, both order checks, selected spelling probes and input hashes. The original `scripts/echo_course.py` checks basic structure and avoids exact reuse in a narrower set of sources. Both results can be true.

| Source containing a core target somewhere | Form A | Form B | Distinct targets |
| --- | ---: | ---: | ---: |
| Guided words, independent words and lesson sentences | 34 | 13 | 47 |
| Model text including adult instructions | 60 | 29 | 89 |
| Chapter passages | 26 | 10 | 36 |
| Letter models and guided examples | 4 | 5 | 9 |
| Optional contrast targets | 13 | 9 | 22 |
| Letter check anchors | 20 | 11 | 31 |
| Game story sentences | 13 | 4 | 17 |
| Game practice and probe alternatives | 14 | 6 | 20 |
| Other dictation context words, excluding each item’s own target | 44 | 35 | 79 |
| **Union of these pools** | **151** | **93** | **244** |

The denominator is 500 distinct core words per form. A word can occur in several pools. The script ignores case, keeps internal hyphens and apostrophes, and matches whole spellings. It does not count shared roots, infer what the learner actually saw, or distinguish hearing a word in an adult phrase from reading its spelling. Common words and helper instructions can raise the count. No universal block on any of the 244 words is warranted.

**Order matters.** With lessons in file order, zero B items appear in earlier guided words, independent words or sentences. The suggested base sequence in the manual moves F040–049 before F033–039. Under that order, *price* in F049 precedes F033 B’s conditional reading item. This refines the earlier claim that B has no prior exposure. The simulation omits optional early exceptions, early inflections, helper text and chapter passages. Actual routes require a per-reader history.

**Worked failures.** F073 A contains *straw, dawn, lawn, paw*. B uses *autumn, sauce, author, haul*. A difference could be caused by the spelling alone. F109 assesses only singular possessives. Even perfect oral performance cannot distinguish plural from possessive punctuation. F124 and F125 contain no direct core recheck of their respective guided or independent practice words. The exclusion of repeated examples is valuable for transfer but prevents a direct test of the very exception word taught.

## Oral language and play

These are invitations, with observations recorded descriptively. Hiding or skipping a prompt should never generate a deficit. No activity is a requirement for moving on to print.

| ID | Activity | Decision | Finding and next check |
| --- | --- | --- | --- |
| O01 | Shared story | Extend | The story prompt checks one fact. Add a two-event retell using toys in either home language. Record comprehension and sequence separately from word reading. |
| O02 | Tracking print | Revise | A distinguishes print and where to start. B adds movement between words. Note print awareness, direction and return sweep separately. Use a real two-line page. |
| O03 | Spoken words | Extend | The two- and three-word taps are useful. Repeat with objects and a short function word. Verify that taps follow words and do not simply count syllables. |
| O04 | Syllables | Revise | A asks for a compound and three-syllable segmentation, B ends with two. Use matched beat counts and add noncompound blending. Keep accent differences visible. |
| O05 | Rhyme | Revise | A forced rhyme choice and producing a rhyme use different supports. Separate recognition from generation and supply familiar pictures. Never require either for access to print. |
| O06 | Onset and rime | Extend | Contrast onset and rime with syllable blending. Say sounds rather than letter names. Add an oral example with a longer onset after two single-consonant successes. |
| O07 | First sounds | Revise | Matching familiar objects and independently isolating the initial sound are different. Record the cue type. Add a no-choice example in the same position. |
| O08 | Last and middle sounds | Hold | Each second prompt switches from final to medial position. Give a second final task when checking the last sound and an independent pair for the medial vowel. Keep play descriptive. |
| O09 | Sound blending | Revise | A and B move directly from three sounds to clusters. Add two-sound prompts, then vary one sound at a time. Offer counters and connect known letters immediately afterward. |
| O10 | Sound segmentation | Revise | The second prompts jump to four or five sounds. Match sound counts and use familiar words. Note a missing cluster separately from sound counting. |
| O11 | Add and remove | Revise | Adding at the beginning and deleting at the beginning are separate. Add a second turn in the same operation before trying a different position. Keep optional. |
| O12 | Substitute | Revise | A moves from initial to final change and B from initial to vowel change. Offer a separate pair for each position and the same task with movable letters. |

## Letter and sound mappings

Every row requires a distinct way to show the sound, name the letter, recognize both cases and form or select the spelling. Presenting another case is useful for case transfer. It does not repeat the identical task.

| ID | Teaching anchors | Decision | Finding and next check |
| --- | --- | --- | --- |
| LM | moon / mug | Extend | Use continuous m as the first anchor, then s as a distractor. Confirm letter sound before the name. Link directly to am and mat. |
| LA | apple / ant | Revise | Ax and ash add spelling complexity if shown. Keep these prompts oral. Contrast short a with another known vowel and check both printed forms. |
| LS | sun / sock | Revise | All prompts use initial quiet s. Explicitly bound this result to that reading and retest the voiced alternative in F011. |
| LT | top / tent | Revise | Model a brief stop without an added vowel. Check sound production separately from recognizing t on a card and from final t in sat. |
| LI | insect / ink | Revise | Insect and ink begin with a vowel before a nasal sound. Use a stable alternate such as it for the short vowel, then compare the two cases in print. |
| LP | pan / pig | Extend | Tap rather than stretch the consonant. Use known a and i to compare pat and pit, then add final p. Check p versus b without a handwriting requirement. |
| LN | net / nose | Extend | Compare n and m with counters and printed forms. Check both sound positions in a familiar word and avoid an extra vowel after the consonant. |
| LF | fan / fish | Extend | Continue the airflow for f and contrast it with v. Carry the letter into a small word chain and separately review final ff in F012. |
| LO | octopus / ox | Revise | Octopus, ox and on may vary by dialect. Accept the local vowel, document the anchor and avoid deriving a second vowel error from articulation alone. |
| LD | dog / duck | Revise | Pair d with t by voice. Check b and d orientation through selecting letters and then forming them. Record the two outcomes separately. |
| LR | rat / red | Revise | Start with the initial consonant and allow the local realization. Check later spelling before a consonant in F078–086 independently. |
| LH | hat / hop | Revise | Use an initial h where the speaker produces it. Provide a print recognition route if speech production obscures it and separate h in a digraph. |
| LL | leg / leaf | Revise | Use one initial sound across both forms. Add a final position and distinguish a different final pronunciation from an omitted letter in spelling. |
| LB | bag / bus | Revise | Check sound selection with b versus p and printed b versus d. Give a starting point and direction for forming each case. Isolate motor difficulty. |
| LU | up / under | Revise | Umbrella may begin with a weak vowel. Supply a matched stressed example in both forms. Check short u separately from the name or glide. |
| LC | cat / cot | Hold | The sound at the start of cat can also be written k. Give the intended whole word and accept a plausible sound response. Check the spelling choice in F029. |
| LK | kite / key | Hold | Kite and key share their initial sound with the LC examples. Never infer k knowledge from a bare sound. Use a word-specific choice and a new contrasting pair. |
| LE | egg / end | Revise | Egg and end vary across dialects. Use a second familiar short-e anchor and distinguish vowel merger from letter confusion. |
| LG | goat / game | Revise | Bound all four checks to hard g. Add a separate later soft-g result, including a contrast to gift and get in F034. |
| LW | web / win | Revise | Check the initial glide in web and win. Treat w and wh as possible equivalents in spoken production. Verify the intended written word separately. |
| LJ | jam / jug | Revise | The same sound can be spelled g or dge. Introduce j in known initial examples, accept a plausible sound response and record spelling choices at F032/034. |
| LV | van / vest | Extend | Use familiar objects to contrast initial v with f. Do not treat final ve as covered until the separate F048 task. |
| LY | yes / yam | Revise | Use only the initial consonant during the letter check. Verify the glide in a known word without relying on the letter name. Link its vowel jobs separately. |
| LZ | zip / zoo | Revise | Allow local letter names. Test the sound directly. Compare z with voiced s later without conflating a homophonous spelling choice. |
| LQ | queen / quiz | Hold | The lesson shows qu but the reading card shows q alone. Add a separate pair-display task. Distinguish naming q, producing the two sounds in quick and writing qu. |
| LX | box / fox | Revise | The final two sounds in box map to a single letter. Check selection and segmentation separately. Avoid moving this result to exam or initial x. |

## Word lessons

Each row identifies one priority revision. Follow the [release criteria](roadmap.md#what-counts-as-finished) as well as the individual check.

### 01 · First words

| ID | Group and lesson | Decision | Finding and next check |
| --- | --- | --- | --- |
| F001 | C01 · First blends | Revise | The first seven letters support the model, but B asks for kit and ran. Both introduce unlisted k or r. Use two matched seven-letter sets before the rest of the alphabet, then retest the second set unseen. |
| F002 | V01 · Short a | Revise | Bad and rag work once b, d, r and g are available. Check jab and van against the actual letter history. Require short a in two different consonant frames. |
| F003 | V01 · Short i | Revise | Fix in B adds final x before F009. Replace it with a plain three-sound word or supply x and record the support. Contrast short i with a in the same frame. |
| F004 | V01 · Short o | Revise | The sentence includes fox before x. Separate vowel scoring from segmentation of x. Include accent guidance for cot and the vowel in log. |
| F005 | V01 · Short u | Extend | The eight checks stay on short u. Revisit after short o and e with a mixed word chain and a new line. Record whether the error changed the vowel or the final consonant. |
| F006 | V01 · Short e | Revise | Get introduces the hard-g exception and hens adds voiced final s. Supply both or simplify. Test e versus i in a context where the learner distinguishes them. |
| F007 | C01 · Mixed short vowels | Hold | A uses a, e, o and u. B uses o, i, u and a. Two errors on different vowels cannot justify one vowel lesson. Log by vowel, confirm it again and sample all five on both forms. |
| F008 | C02 · Qu | Revise | Quill and quiz are useful anchors. Quiet, queen and quite add later vowel decisions. Begin with one syllable and familiar vowels, then separate qu as two sounds from less common q spellings. |
| F009 | C02 · X | Hold | The model includes box, exam and xylophone. Core items emphasize final x. Split the three readings, retain D01–02 as contrasts and require a new spoken and written example for each productive pattern. |
| F010 | C02 · Consonant y | Revise | Yoke, yo-yo, yogurt and yonder add long vowels, hyphenation or extra syllables. Match first attempts on short familiar words. Score only the first consonant and revisit vowel y in F055/059/060. |

### 02 · Consonant teams

| ID | Group and lesson | Decision | Finding and next check |
| --- | --- | --- | --- |
| F011 | C03 · S as z | Revise | Busy and easy introduce vowel decisions and all eight prompts are longer words. Start with is and his in a sentence, contrast voiced and voiceless s, then revisit within a longer word. |
| F012 | C04 · Double f and l | Revise | Doll, skull and well can mask the doubling decision with a vowel change. Contrast ff and ll against single endings such as if and pal. Verify the exception separately. |
| F013 | C04 · Double s and z | Revise | A includes jazz and fizz. B has only one zz item, dizzy, with a second syllable. Balance final ss and zz by direction and include one true single-letter exception. |
| F014 | C05 · Quiet th | Revise | Moth is simpler than thousand or thickest. Balance position and cluster demand. Check quiet th at both edges before comparing with voiced th. |
| F015 | C05 · Voiced th | Revise | B concentrates on medial th in family words. A begins mostly with initial th. Use comparable positions and include D03 for final th. Record dialect variation separately. |
| F016 | C06 · Sh | Hold | The pilot maps initial sh here. Only shelf starts with sh in the core reading prompts, and no core dictation item does. Add unclustered initial and final examples in both directions on both forms before treating this as K04 evidence. |
| F017 | C06 · Ch | Revise | Such is an exception to an ending choice taught later. Score ch as a sound separately from final spelling. Balance initial and final positions with comparable vowel knowledge. |
| F018 | C07 · Wh | Revise | Whistle adds silent t and whirl adds a vowel with r. Isolate ordinary wh first. Use D04 for who-type words and preserve accent-specific w/wh judgments. |
| F019 | C07 · Ph | Revise | Phase and phrase add soft s, final e and a cluster. Supply known oral meanings and compare f, ff and ph in familiar families. Distinguish a plausible spelling from exact recall. |
| F020 | C08 · Ng endings | Revise | The four vowel environments appear across the forms but not consistently within each direction. Add two matching words per vowel selected. Keep singer versus finger in D05 separate. |
| F021 | C08 · Nk endings | Revise | Honk appears in practice but no core example has onk. Mix ank, ink, onk and unk after teaching each. Ask whether the final k or the preceding nasal sound was lost. |

### 03 · Clusters and final spellings

| ID | Group and lesson | Decision | Finding and next check |
| --- | --- | --- | --- |
| F022 | C09 · L blends | Extend | All checks retain two initial consonants. Extend to an unfamiliar fl or gl example in connected text and contrast a dropped l with a vowel error. |
| F023 | C09 · R blends | Extend | The core probes span several r blends. Add fr and separate naturally blended dr or tr speech from actual deletion. Confirm with a fresh written word. |
| F024 | C09 · S and tw blends | Hold | The title includes tw but the eight checks omit it. D06 provides extra tw examples with uneven syllable loads. Add repeated tw, sw and s-cluster evidence before making a subtype recommendation. |
| F025 | C09 · Three sounds | Revise | Spr, str, scr and spl receive coverage. Squ and thr need separate sound counts. Keep th together in three. Verify the learner can distinguish letter count from sound count. |
| F026 | C10 · Final pairs | Revise | Treat bold as an example of a later long-o exception. Compare the seven final pairs in the model by which sound is absent. Confirm one affected pair with a second familiar-vowel word. |
| F027 | C10 · More final pairs | Revise | The checks repeat st and nt but do not test pt. Add pt and sk probes and a spelling contrast for the lost last sound before attributing broad final-cluster difficulty. |
| F028 | C10 · Both edges | Extend | Two-edge words such as grasp and print provide real contrasts. Mark which edge changed. Recheck the affected edge in isolation and then in another two-edge word. |
| F029 | C11 · Initial c or k | Revise | Key and keen require later vowel spellings. Give the vowel if needed. Compare c and k before different following letters and add one exception after the usual choice is secure. |
| F030 | C11 · Final k or ck | Hold | All eight targets take ck. Success cannot establish the choice of k after a team or cluster. Mix both spellings on each form, then test longer ic and icking separately. |
| F031 | C12 · Final ch or tch | Hold | All eight targets take tch. Interleave ch after a consonant or team and exceptions after a short vowel. Include a new dictated contrast, then test it in a sentence. |
| F032 | C12 · Final ge or dge | Hold | All eight prompts take dge. Include ge after a long vowel or consonant on both forms. Recover the actual target sound before scoring the spelling choice. |

### 04 · Consonant alternatives

| ID | Group and lesson | Decision | Finding and next check |
| --- | --- | --- | --- |
| F033 | C13 · Soft c | Revise | The checks cover soft c, frequently before final e. Contrast hard c and soft c before i and y. Exclude incidental earlier exposure to price on the suggested teaching route. |
| F034 | C13 · Soft g and gu | Hold | All core prompts target soft g. The title also promises gu and the model includes hard g. Split those decisions, expand D11–12 and check a hard-g exception in context. |
| F035 | C14 · Silent starts | Revise | Both forms cover kn and wr. Gn is limited to D13 and an example. Add a matched gn check where vocabulary is known, otherwise label recall of a particular word. |
| F036 | C14 · Quiet consonants | Hold | A uses four silent b endings. B shifts to quiet l, t and s. Split mb, bt, lk, st and other families. Compare like spellings across visits and preserve family links separately. |
| F037 | C15 · Other ch sounds | Hold | All core ch examples take the k sound. The sh reading in chef and machine only has a contrast card. Require both sounds in each form plus a familiar ordinary ch anchor. |
| F038 | C15 · Gh choices | Hold | A includes gh pronounced like f or g. B uses quiet gh with changing vowel spellings. Separate the consonant decision from the vowel and balance all three readings. |
| F039 | C15 · Sounds in longer words | Hold | The model combines the sound in vision with the ending of nature. Core items emphasize the former. Route the latter to F119 and allow normal variation in version and leisure. |

### 05 · Long vowels and final e

| ID | Group and lesson | Decision | Finding and next check |
| --- | --- | --- | --- |
| F040 | V02 · Long vowels before two consonants | Revise | Items favor old, ind, ild, olt and ost. Add a counterexample for each taught tendency where available. Check wind in two meaningful sentences and distinguish recall from a general rule. |
| F041 | V02 · Vowel plus ll | Hold | Eight of eight core words contain all. Pull and stroll occur in practice only or as contrasts. Put all, oll and ull in matched tasks and distinguish roll/doll and full/dull. |
| F042 | V03 · Open syllables | Hold | A uses single syllables. B uses hero, solo, zero and menu. Separate open monosyllables from longer words. In menu, focus on the final vowel and avoid teaching a long first vowel. Keep syllable count stable on recheck. |
| F043 | V04 · A with final e | Extend | Cap/cape and tap/tape provide a clear change. Add a short-vowel foil among long-a probes and later a word with a different job for final e. Score the reason for the choice. |
| F044 | V04 · I with final e | Extend | The lesson models bit/bite. Keep the vowel stable while varying the consonant frame. Delay irregular give until the learner can apply i with final e in an unfamiliar word. |
| F045 | V04 · O with final e | Revise | Rode and sole have homophones. Retain the meaning cues and require the learner to read a new pair with and without final e before using the cue for spelling. |
| F046 | V05 · U with final e | Revise | A includes lowercase june. Capitalize the proper name or replace it. Balance the glide in mule and the vowel in rude, accept variation in tune and separate capitalization from phonics. |
| F047 | V05 · E with final e | Revise | Eve and theme differ from athlete and concrete in syllables and from scheme in consonant knowledge. Match syllable load and supply the complex onset where appropriate. |
| F048 | V06 · Final e after v and s | Hold | The lesson teaches final ve and se. No core word ends in se. Add separate s and z readings in context and do not infer either from successful final v words. |
| F049 | V06 · Keeping c and g soft | Revise | Soft c and g are sampled, but keeping e before a suffix is a separate decision. Pair noticeable with a drop-e example and route an affix error to F105. |

### 06 · Spelling long vowels

| ID | Group and lesson | Decision | Finding and next check |
| --- | --- | --- | --- |
| F050 | V07 · Ai inside words | Extend | Ai is isolated well. The old pilot uses unfamiliar strings for reading while these forms use real words. Keep evidence separate, then add a new ai versus ay dictation. |
| F051 | V07 · Ay at the end | Extend | The core uses final ay in words of different lengths. Check a base and its suffixed form, then distinguish a true spelling error from the special pronunciation in says. |
| F052 | V07 · Other long A spellings | Hold | A concentrates on eigh, B changes to ey and ei. Survey changes stress by use. Split rare alternatives by family, give sentence context and keep two errors on different spellings apart. |
| F053 | V08 · Ee | Revise | Knee and street add a silent initial and a three-sound onset. Match complexity before comparing forms. Check ee versus ea by dictating familiar words with context. |
| F054 | V08 · Ea for long E | Extend | The eight examples consistently target long e. Add a contrast with ee and a later check against F076 and F077. Never infer those other ea readings from this lesson. |
| F055 | V08 · Final y and ey | Hold | Every core item ends in y. The ey spelling in money and key needs its own evidence, including a final ey with a different sound. Do not count y as proof of ey. |
| F056 | V08 · Ie and ei for long E | Hold | A uses only ie. B dictates ei but still reads ie. Add ei reading trials and both spellings in both directions. Check frequent exceptions by word family. |
| F057 | V08 · Medial i | Revise | Check written i in piano, radiant and champion separately from glides and syllable count. Cereal contains no i. Keep the original reading prompt for listening comparison only. Use the Phase 4 written examples for this decision. |
| F058 | V09 · Igh | Extend | The igh targets are coherent. Compare a final igh with one before t and include an unfamiliar label. Check that the learner spells all three letters after the model is removed. |
| F059 | V09 · Ie and final y | Hold | A tests final y. B includes dies and fries where ie follows a suffix change. Add simple final ie before inflection, then link derivatives to F106. Use D22 for uy separately. |
| F060 | V09 · Y in a closed syllable | Revise | Rhythm, oxygen and syrup add pronunciation and vocabulary effects. Start with a simple closed y syllable. Supply meaning and check short i separately from recognition of the whole word. |
| F061 | V10 · Oa | Extend | The oa prompts retain the target. Contrast oa with ow in mixed dictation and check that unfamiliar onset complexity such as throat does not drive the recommendation. |
| F062 | V10 · Ow for long O | Extend | Elbow, shadow and window extend long o across syllables. Match length on both forms. Ask for a different reading in F072 and use a sentence to resolve row. |
| F063 | V10 · Other long O spellings | Hold | Hoe and foe have oe. Goes, heroes, potatoes and tomatoes contain endings. Separate vowel spelling from plural or verb es. Check open o and ou independently through F042 and D23. |
| F064 | V11 · Long U with a glide | Revise | Human, future and computer mix glide, stress and syllable count. Use matched contexts, note regional glide loss, and separate the choice of spelling from production of a glide. |
| F065 | V11 · Ue and ew | Revise | Both ue and ew occur, with possible glide differences in cue and dew. Match the following and preceding sounds and compare real spellings in meaningful dictation. |
| F066 | V11 · Oo in moon | Revise | Roof and room can vary. Build matched pairs with stable vowels such as moon and food and add a book-type foil. Allow the learner’s familiar accent. |
| F067 | V11 · Ui, ou and o | Hold | The family combines ui, ou and o. Shoe adds oe and youth adds a different consonant environment. Balance by spelling and require new evidence for each claimed spelling choice. |
| F068 | V12 · Oo in book | Revise | Soot varies by speaker. All core items contain oo. Use D26 for put/full and D27 for blood-type words, then add independent confirmations and compare both common oo sounds. |

### 07 · Vowels that change across words

| ID | Group and lesson | Decision | Finding and next check |
| --- | --- | --- | --- |
| F069 | V13 · Oi | Revise | The original dictation starts with loin. Use F069.inside for a simpler frame and treat the earlier loin sample as observational. Keep oi separate from the added e in voice and choice. Use a new mixed contrast with F070. |
| F070 | V13 · Oy | Revise | Ploy and soy require familiarity. Distinguish final oy from medial oy retained in a derived word. Ask for a position choice in coin versus toy before mixed dictation. |
| F071 | V14 · Ou for the vowel in out | Extend | The targets consistently use ou as in out. Add ow alternatives and a second reading of ou in a fresh word, each scored separately. Compare F072 and F067. |
| F072 | V14 · Ow for the vowel in cow | Extend | The words use ow as in cow. Keep monosyllable and longer-word work distinct. Contrast the sound with F062 and check the two meanings of bow in context. |
| F073 | V15 · Aw and au | Hold | All four A items have aw. All four B items have au. Rebuild both forms with one of each per direction plus an unused same-spelling follow-up. Do not interpret A to B change as growth. |
| F074 | V15 · A near w, qu and l | Hold | The prompts all start with w plus a. No qu or l context is tested here. Expand D29, link l to F041 and log vowel differences by accent. |
| F075 | V15 · Augh and ough | Hold | The model spans many ough readings but targets mainly bought-type and caught-type words. Add through, rough, though and other families individually. Replace advanced vocabulary when it obscures the target. |
| F076 | V16 · Short e in ea | Revise | The core probes short e in ea. D31 asks for read twice on each form. Make it a contextual meaning exercise only and use different words for independent transfer. |
| F077 | V16 · Long A in ea | Hold | All checks are related to break, steak or great, including inflections of the models. Score recall within these families. Reserve one entire family from teaching when testing generalization. |

### 08 · Vowels followed by r

| ID | Group and lesson | Decision | Finding and next check |
| --- | --- | --- | --- |
| F078 | V17 · Ar | Extend | Ar is stable across the core sample. Add a contrast with ordinary short a and a separate war case. Accept non-rhotic pronunciations and verify the written r. |
| F079 | V17 · Or and its relatives | Hold | Only or is represented in the main bank. D32 has a single sample of four alternatives. Separate ore, oar, oor and our by word family and limit spelling claims to observed choices. |
| F080 | V17 · War and wor | Hold | A uses wor and B uses war, including swarm and reward. Balance both contexts, use unrelated bases and separate the pronunciation from recall of the written spelling. |
| F081 | V18 · Er | Revise | Serve and perfect add final e or stress ambiguity. Use F081.perfect for the adjective and verb. Keep the isolated word observational. Compare stressed er and the weak ending independently. |
| F082 | V18 · Ir | Revise | Girth and twirl mix uncommon vocabulary and initial clusters. Check the vowel alone if needed. Include spelling decisions across er, ir and ur with known meanings. |
| F083 | V18 · Ur and ear | Hold | All eight targets have ur. Ear in learn requires distinct items beyond D33. Add the near and bear contrasts only after the intended reading is stable. |
| F084 | V19 · Air, are and ear | Revise | Air, are and ear appear unevenly. Use a word-specific key where they coincide in speech. Confirm the spelling with a new related word, then with a different family. |
| F085 | V19 · Ear, eer and ere | Hold | The core covers ear and eer, with no final ere. Add here-type words, distinguish here/hear by meaning and avoid treating a single homophone choice as a decoding error. |
| F086 | V19 · Ire and ure | Hold | A uses only ire. B uses only ure. Separate the two vowel families, accept syllable-count differences and compare matching spellings across forms. |
| F087 | V20 · Unstressed vowels | Hold | All eight probes begin with unstressed a. The lesson claims several written vowels in different positions. Add medial and final weak vowels and related stressed forms. Check stress and written vowel separately. |

### 09 · Reading by syllable

| ID | Group and lesson | Decision | Finding and next check |
| --- | --- | --- | --- |
| F088 | W01 · Compounds | Revise | Fishpond and teapot mix several syllable types. Use matched compound types, ask the learner to blend separately decoded parts and keep the closed-compound pilot result narrower than this unit. |
| F089 | W01 · Two closed parts | Hold | The model uses two closed written parts in rabbit and asks for a relaxed second vowel. Helmet and magnet may need stress adjustment even when no consonant is lost. Accept weak vowels and record missed junctions separately. |
| F090 | W01 · Try another division | Extend | The forms mix open and closed options. Ask for the first plausible division and a second attempt. Use a fresh unmarked word and record adjustment separately from first-try accuracy. |
| F091 | W01 · Final e inside longer words | Revise | Bedtime and escape differ in morphology and stress. Contrast inside with insect and grade final-e identification independently from a missing first syllable. Use a new noncompound. |
| F092 | W02 · Adjacent vowels apart | Revise | Fuel, poem, quiet and similar forms can vary in number of beats. Judge preservation of the written vowels, word recognition and flexible reblending without prescribing one accent. |
| F093 | W03 · Teams in long words | Revise | Most prompts are compounds. Add noncompound teams and a contrasting two-syllable word in which adjacent vowels are split. Ask for both an isolated and connected reading. |
| F094 | W03 · Vowels with r in long words | Revise | Purple combines a vowel with r and consonant–le. Score only the targeted syllable and redirect a final-part error to F095. Match final weak r across forms. |
| F095 | W04 · Consonant plus le | Revise | The final unit is well represented. Add an explicit contrast to final el and al. Check the preceding vowel in paired single versus doubled consonants before claiming transfer. |
| F096 | W04 · Final el and al | Hold | A ends in el and B in al. Rebalance the forms and add le alternatives. Separate the ability to pronounce the reduced syllable from the ability to remember its spelling. |

### 10 · Endings and spelling changes

| ID | Group and lesson | Decision | Finding and next check |
| --- | --- | --- | --- |
| F097 | W05 · S after an unvoiced sound | Revise | The eight words are plurals. Add comparable verbs and distinguish base-final spelling from the added sound. Pair with voiced and extra-syllable endings only after isolated practice. |
| F098 | W05 · S after a voiced sound | Revise | The core again uses plurals. Include verbs and distinguish z in a base from z heard in a suffix. Ask for the base and added letter before scoring a missed ending. |
| F099 | W05 · Extra syllable with es | Revise | Prompt words mainly add es. Include stems ending in e that add only s, such as races. Separate the extra syllable decision from the spelling of the base. |
| F100 | W05 · Ed sounding like t | Revise | All checks use the t reading of ed. Add a contrasting voiced ending and an unfamiliar base. Score final cluster loss separately from choosing the correct letters in dictation. |
| F101 | W05 · Ed sounding like d | Revise | Most prompts use d. Compare voiced consonants and vowels before ed. Test the original verb separately where a vowel team or silent consonant may be responsible. |
| F102 | W05 · Ed adding a syllable | Extend | The extra syllable after t and d is explicit. Mix the three readings on a later day. Compare the same written ending in an unfamiliar sentence and a new dictated verb. |
| F103 | W05 · Keep the base | Hold | Working and fishing are paired in A spelling while B combines standing and warmer. Separate ing, er, est and en. Do not combine difficulty across grammatical functions. |
| F104 | W06 · Double before a vowel | Revise | All checks double. Include eligible and ineligible bases, short versus long vowels and final x, w or y. Ask the learner to recover the base and justify keeping or doubling. |
| F105 | W06 · Drop or keep e | Hold | All eight checks end in ing and drop e. Keeping e before consonant suffixes and preserving a soft consonant need distinct probes. D40 alone cannot confirm those choices. |
| F106 | W06 · Consonant and y | Hold | All core examples change y before es or ed. Add vowel plus y, y retained before ing, and ie to y with independent examples. Separate plural choice from base recovery. |
| F107 | W06 · Doubling and stress | Hold | All checks repeat the final consonant. Compare final and nonfinal stress in both forms, including nondoubling. Compare US and other accepted spellings for travel before scoring. |
| F108 | W07 · Contractions | Revise | Expand a contraction, identify the absent letters and reconstruct it from context. Separate apostrophe placement and keyboard access from the sound of the word. |
| F109 | W07 · Possession or plural | Hold | All eight targets use singular possession. Spoken cats, cat’s and cats’ can be identical. Use a written ownership contrast including plurals. Do not score oral reading alone as proof of possession. |

### 11 · Word building

| ID | Group and lesson | Decision | Finding and next check |
| --- | --- | --- | --- |
| F110 | W08 · Re, un and mis | Revise | Re, un and mis occur unevenly. Require repeated difficulty on one prefix, distinguish miss from mis and contrast a real prefix with a lookalike. Confirm the whole base survives. |
| F111 | W08 · More prefixes | Hold | Five prefixes share eight items. A failure on prepay and disorder cannot confirm either prefix. Give each prefix a separate follow-up and add transparent versus less transparent examples. |
| F112 | W08 · Related prefixes | Revise | Expand D47 for il and ir. Match corresponding in and im examples. Verify the unchanged base and distinguish the negative prefix from incidental first letters. |
| F113 | W08 · Parts with r | Revise | A includes super while B has none. Match inter, over, under and super by direction and ask for meaning independently. A hard subject term should not force a vowel lesson. |
| F114 | W08 · Everyday suffixes | Hold | The five suffixes are unevenly distributed and ly and ment disappear on B. Separate each suffix and contrast single l in ful with a later doubled boundary. Require a new base. |
| F115 | W08 · Adjective endings | Revise | The repeated second syllable in able and ible can sound alike. Use base families and check able, ible, ous and ive separately. Include unfamiliar combinations instead of relying on recall. |
| F116 | W09 · Tion | Extend | Core words end in tion. Compare related verbs, distinguish a stem ending in t from a suffix boundary and add mixed sion transfer. Check pronunciation independently from word derivation. |
| F117 | W09 · Sion and ssion | Hold | Session and expansion involve different spellings. Others include voiced and quiet endings. Mark spelling, pronunciation and base change separately, then balance them across both forms. |
| F118 | W09 · Cian, cial and tial | Hold | Dictation on both forms is confined to cian while reading covers cial and tial. Reverse the directions with new examples. Match familiarity and explain job names before testing spelling. |
| F119 | W09 · Ture | Revise | Furniture and temperature invite normal reduction. Confirm ture apart from stress and syllable count. Compare a related form such as natural and add more than one word family. |

### 12 · Academic word families

| ID | Group and lesson | Decision | Finding and next check |
| --- | --- | --- | --- |
| F120 | W10 · Latin roots | Hold | Five Latin roots share eight words. A omits struct and dict, and B cannot cover all roots either. Probe each selected family in both directions, then derive a new form and check meaning separately. |
| F121 | W10 · Greek combining forms | Hold | Tele, micro, hydro, bio and geo plus second parts are sampled sparsely. Distinguish a known combining form, accurate decoding and inference of a new term. Expand beyond D51 before family-level placement. |
| F122 | W10 · Stress and ity | Hold | Recognizing ity in clarity or unity does not demonstrate a stress shift. Supply matched adjective–noun pairs and ask for both. Score stress, base spelling, suffix and meaning separately. |
| F123 | W10 · Longer academic words | Hold | Unrelated long nouns do not show a stress change within a family. Add paired forms, a new word from an untaught base, an unmarked disciplinary sentence and an independent spelling example. |
| F124 | W11 · Early common words | Hold | None of the model words is checked directly in the main forms. Teach and track the unusual part of each word. A mistake on come cannot justify a recommendation about what. |
| F125 | W11 · Other frequent exceptions | Hold | The same mismatch persists. D55 samples only a few taught exceptions. Keep an individual word record for people, enough, friend, could, would and should. Verify delayed retrieval without claiming a general rule. |

## Supplemental checks

The 55 contrast cards each offer one dictated and one read response per form. A card can clarify a possibility. It cannot by itself confirm a need twice in the same direction. Use a second equivalent prompt or leave the conclusion open. The words below identify the present cards.

| Cards | Observation and revision |
| --- | --- |
| D01–D04 | D01 concerns voiced x. D02 repeats xylophone across visits. D03 uses voiced final th with e. D04 samples h in wh words. Separate pronunciation, position and spelling. Reserve a fresh example for each or label word-specific recall. |
| D05–D07 | Singer/finger usefully separates ng from ng plus g. Check whether longer changes with comparative meaning. D06 and D07 sample tw and thr. Preserve the two-letter th and count sounds independently. |
| D08–D10 | Each contrasts an ending after a team or consonant with an earlier default. Present comparable short-vowel examples in the same visit. Include a true exception and record why the choice was plausible. |
| D11–D16 | D11 hard g, D12 gu, D13 gn, D14 family alternation and D15 alternative ch each need another unmodeled base. For D16 accept local readings of garage. Distinguish variation in the target sound from a new spelling. |
| D17–D19 | D17 spells oll but reads ull. D18 combines two values of s. D19 asks for preserving e. Reverse the directions and deconflict the words shared with D40 before using either for transfer. |
| D20–D23 | Accept grey/gray for the intended variety. D21 combines key and longer final ey words. D22 buyer and buying reveal the same base as buy. D23 includes dough, also in D30. Tag family and exposure. |
| D24–D27 | New and newt depend on glide production. Move/remove share a base. D26 contains both u and ull. D27 repeats flood and blood inside compounds. Distinguish changed contexts from unseen bases. |
| D28–D30 | D28 covers aw but needs a contrasting au task. D29 mixes qu with vowel and r effects. D30 has four different ough readings. Teach and verify each family before comparing. |
| D31 | All four responses are spelled read. F076.read now supplies two time-marked sentences per form. The original text is historical. Retire this card from independent spelling transfer and never infer decoding from the visible form alone. |
| D32–D36 | D32 has four spellings before r. D33 and D34 separate ear readings but bear repeats across forms. D35 involves ure variation. D36 probes four weak-vowel examples. Match stress, position and spelling decision on a second item. |
| D37–D40 | D37 changes from closed to open beginnings between forms. D38 switches from quiet s in writing to voiced s in reading. D39 soften can add silent t. D40 overlaps D19. Build corresponding read and spell items with a base supplied separately. |
| D41–D43 | D41 retains y for different reasons. D42 repeats tying. D43 includes offered and listening, where stress and silent letters may affect interpretation. Require the learner to build the base and explain what changed. |
| D44–D45 | Give number and ownership context for plural possessives. Cats’ in isolation cannot be identified from speech. Its and it’s sound alike. Ask which meaning fits a sentence, then dictate a new sentence containing the choice. |
| D46–D50 | D46 mixes repeated letters at joins. D47 puts il in spelling and ir in reading. D48 able/ible and D49 sion need a known base and matched alternatives. D50 spells cial and reads tial on both forms. Reverse that imbalance. |
| D51–D53 | D51 swaps hydro and geo by direction. D52 and D53 intentionally pair related words. Ask separately for each pronunciation, spelling and changed stress. Add an unrelated base before claiming transfer. |
| D54–D55 | Four different exception words per card cannot establish recall of one word twice. Keep an individual history, map expected and unexpected spellings, then revisit the same word later in new context. |

### Unfamiliar reading bank

Reviewed the 96 strings and helper anchors in all 24 sets. Treat these as candidate labels pending review. Some are dictionary words, including [tup](https://www.merriam-webster.com/dictionary/tup), [neb](https://www.merriam-webster.com/dictionary/neb), [frap](https://www.merriam-webster.com/dictionary/frap) and [noil](https://www.merriam-webster.com/dictionary/noil). A rare word may still be unfamiliar. It cannot be guaranteed to be invented. Replace or flag these before calling the task a nonword measure.

| Sets | Review action |
| --- | --- |
| F002–006 | Check all short-vowel rhymes against local speech and names. Review *dom*, *tup* and *neb* first. Keep the helper rhyme private. |
| F014, F016–017 | Accept plausible voicing of th without lexical information. Check that an invented onset or familiar name is not being scored as the intended digraph by sight. |
| F022–023, F027 | Verify every sound in the cluster. Replace *frap* and check the load of *vempt* versus *zesk*. Compare an easier matched cluster before recording a vowel difficulty. |
| F030–032 | Test the final written team as one spelling. A plausible reading does not show that the learner could choose ck, tch or dge in dictation. |
| F043–045 | Compare with a closed counterpart, allow a plausible alternative for ambiguous strings such as *vome* and reserve new stems for recheck. |
| F050, F053, F058, F061 | Review *baim/vaim*, repeated ight/igh endings and repeated oat/oam analogies. Avoid feedback between a label and a near twin. Vary position or onset while keeping the target pronounceable. |
| F069, F078, F089 | The fieldbook omits *noil* from the old F069 labels. Avoid comparing totals across these unequal lists. Accept local r. For F089 the anchors describe approximate parts. Do not force one stress, vowel reduction or syllable division. |

The other 101 word lessons lack this optional task. Add it selectively for predictable mappings, with alternative pronunciations and educator review. Use real contextualized words for ambiguous spellings, meaning-dependent choices and lexical exceptions.

## Supported reading audit

Each of the 125 lessons includes a sentence. A supported sentence may legitimately contain untaught spellings. For a claim of independent reading, classify every word relative to the learner’s previously taught code and explicitly taught exceptions. This table flags examples for review. A listed word can be entirely appropriate after instruction.

| Chapter and cumulative line | Passage audit | Cumulative line audit and acceptance case |
| --- | --- | --- |
| 01 · The map and first seven letters | *Is*, *the* and the ending of *taps* require a plan. The question presumes Sam found the map. Ask what was inside the tin. | The line uses Sam and Tim. Supply proper names and the final s unless taught. Verify reading with the actual seven-letter set. |
| 02 · The shed and F007 | Supply *she*, final s, ck and the cluster in *lands* where needed. | The F007 line relies on letters beyond the first seven. Check the entire alphabet subset and mark the article *a*. |
| 03 · The raft and F017 | Check *held*, *next* and *dock* independently. Do not infer complete cluster knowledge from the story. | The F017 line includes *chick* and *swam* and the article *the*. Keep these assisted until ck and blends have been introduced. |
| 04 · The sign and F032 | *Noticed*, *near*, *guide* and *water* mix later patterns. This chapter follows 05 in the suggested sequence. | The F032 line assumes final clusters, doubled l and ch after a consonant. Record which part the learner reads alone. |
| 05 · The ride and F049 | Mark *huge*, *stayed* and *dry* if soft g, ay, past tense or y have yet to be taught. | Recognition of the familiar name Kate does not prove a new vowel pattern. Check *check* and every final-e word without a model. |
| 06 · Track repair and F062 | Preview *crew*, *cracked*, *midday* and *new*. Check ai in two new frames. | The short line combines ee, ai and initial clusters. Check *snail* after teaching the cluster. |
| 07 · A choice of routes and F077 | *Boards*, *shore* and *storm* anticipate the next chapter. Mark these as helper turns. | *Brown*, *owl*, *mouse* and *down* make a useful mixed contrast. Require the reader to locate the differing spellings. |
| 08 · Field notebook and F087 | Identify help with *circles*, *whistle* and *turns*. Keep the direction question separate. | The short line includes *flew*. Verify the learner distinguishes the team from long o in *snow*. |
| 09 · Survey team and F096 | *Carried*, *noted* and *location* introduce later endings. Use *rabbit* or *basket* in a separate unmarked task. | Check compound boundaries, closed parts and final consonant–le independently in the cumulative line. |
| 10 · Storm cleanup and F109 | Identify the different pronunciations of *packed*, *checked*, *carried* and *stopped*. Ask for the bases. | Contrast *stopped*, *spotted* and *followed* with help recorded at word level. |
| 11 · Route planning and F119 | *Misread* requires tense context and *schedule* allows different pronunciations. Ask why the missed connection matters. | The suggested support list includes *inspection*. Check a second tion word independently if that word was supplied. |
| 12 · Water report and F123 | Split *conductivity* into manageable parts and clarify its meaning separately. The cause of a color change cannot be inferred from a photo. | Alternate reading, sentence dictation and a claim based on evidence. Provide a second document for transfer. |

The two columns audit the 12 chapter texts and the 12 shorter lines in [the course manual](course.md#cumulative-reading-and-spelling) in display order. They are different sets. The manual starts with a seven-letter line before the F007 line.

## Earlier material and game routes

Retain the original 30 pathways as activities. A mapping identifies a possible destination. It does not convert old marks into equivalent evidence.

| Pilot | Mapping and revision |
| --- | --- |
| P01–P04 | P01 and P04 correspond to O01 and O02. P02 and P03 correspond to O05 and O07. Keep retelling, print tracking, rhyme choice and first-sound matching separate. |
| K01–K04 | K01 samples different letters on repeat. Ask about the exact mapping in LA–LZ. K02 and K03 connect to F002/003 after letters are known. K04 and F016 differ in position. Preserve earlier exposure to sh words. |
| B01–B04 | B01 targets ck rather than every k spelling. B02 samples oa. B03 samples or. B04 addresses final consonant–le. Map to F030, F061, F079 and F095 respectively, keeping broader claims open. |
| U01–U03 | Tracks uses initial and final clusters. Wind uses final e and the geography sense of cape. Slow leak uses ai amid unrelated teams. Keep U01 connected to F022–024, U02 to F043, U03 to F050. Record inference separately. |
| U04–U06 | Tide mark contains ar but requires a tide inference. A dry field contrasts *patch* and *ditch*. Lookout uses *ridge*, *bridge* and *edge*. Link F078, F031 and F032. Add contrasting spellings outside the three texts. |
| U07–U10 | Bat survey uses compounds and two recordings of one event. Do not count understanding the event as blending. A puzzling reading contrasts re and un. Moving shoreline has *mapping* and *drifting*. Silent sensor uses telemetry inside a transmission problem. Link F088/089, F103/110, F104 and F121 separately. |
| M01–M04 | M01 weak al needs F096 plus stress work, not simply initial a in F087. Confirm mis in M02 rather than any prefix, plural changes in M03 rather than any y spelling, and struct specifically for M04. Keep the bus-route evidence question separate. |
| H01–H04 | H01 hydro, H02 tion, H03 ity and H04 inter correspond to parts of F121, F116, F122 and F113. Preserve selected word-family evidence and ask for transfer into a new report. The water-sampling argument is a separate comprehension task. |

| Game material | Decision |
| --- | --- |
| Five short-vowel starters | Map short-a, short-i, short-o, short-u and short-e individually to F002–006. Check letters and blending first. Three practiced targets in a set cannot supply an unseen exit test. |
| Three digraph starters | Keep sh and ch in F016/017 as initial practice. Limit th to F014 until the voiced contrast has its own route. |
| Initial blends and silent e | Distinguish F022, F023 and F024 from three-sound clusters. The mixed final-e set exercises a, i and o. Add the other vowels and mixed exceptions separately. |
| Six team sets | Map ai, ay, oa, ow, ee, ea to F050, F051, F061, F062, F053 and F054. Preserve the particular reading of ow and ea. Require an independent example for the alternative. |
| Three longer-word sets | Closed compounds support F088. A final-e set can support F091. The prefix and ing set partially supports F103/110. None establishes noncompound F089 by itself. Tag the 32 game decoding labels separately from the 96 fieldbook labels. |
| Sam’s cap, Splash and Stuck sled | Annotate *sits*, *pats*, *bumps*, *slips*, *stuck* and *grabs* for inflection and cluster load. Allow helper reading without awarding independent credit. |
| Cake at the lake and Kite at the lake | Distinguish a with final e from the mixed vowel patterns. The kite story adds *high*, *reach*, *too*, *down* and *ties*. Check these before independent use. |
| Rain at the bay, Goat in the snow and Seeds by the stream | Identify ai/ay, oa/ow and ee/ea separately. Track *stood*, *took*, *bird*, *hopped* and other extra spellings. Ensure seeing story words is tracked before a later check. |

The game rows examine the [baseline lesson bank](../../game/data/echo_valley_lessons.json), [longer words](../../game/data/echo_valley_syllables.json) and [stories](../../game/data/echo_valley_stories.json). They describe instructional content. See the game guide for current interface availability.
