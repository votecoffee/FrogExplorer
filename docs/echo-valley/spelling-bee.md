# Echo Valley Spelling Bee

Open the pavilion south of the plaza or select **Spelling Bee** in the outpost. Select **Choose a level or skill** and scroll past the three recorded sets. For eight words on a single difficulty, select a level and a skill. **Mix all eight skills** draws one word per skill within that level. A reader can enter at any level.

## Choose a starting point

The skill library contains **1,673 distinct spellings**. All 104 skills have at least 16 words, a sentence for each word and a teaching note. The age bands are suggestions for practice. Use a learner’s actual spelling samples to choose the starting point. For preschoolers, say the word, tap its sounds and help choose the letters. Stop after a word or two if useful.

| Level | Suggested use | Words | Examples of what to practice |
| --- | --- | ---: | --- |
| First words | PreK–K with a helper | 128 | Short vowels, small common words, sounds at both ends |
| Consonant teams | K–2 | 128 | Two sounds of th, sh, ch, wh, ng and nk, final doubles, qu, x and y |
| Blends and spelling choices | 1–3 | 131 | Missing consonants, k or ck, ch or tch, ge or dge, soft c and g |
| Long vowels and final e | 1–3 | 128 | Vowel plus consonant plus e, long vowels before clusters, open syllables, ai and ay, ee and ea |
| Vowel teams and glides | 2–4 | 128 | Long o, i and u, two sounds of oo, oi and oy, ou and ow, aw and au |
| Vowels with r and changing sounds | 2–5 | 130 | Ar and or, war and wor, er, ir, ur, air and ear, ire and ure, unusual ea and ough |
| Tricky and silent letters | 2–6 | 128 | Kn, wr, silent letters, ph and ch, gh, ie and ei, y, irregular words |
| Spelling by syllable | 3–6 | 131 | Compounds, syllable boundaries, neighboring vowels, consonant plus le, el and al, unstressed vowels |
| Endings and spelling changes | 2–5 | 129 | Three pronunciations each of plural and past endings, doubling, dropping e |
| Easily confused words | 3–8 | 128 | Changing y, stress, contractions, possession, homophones, commonly confused pairs |
| Prefixes and suffixes | 4–8 | 128 | Prefix boundaries, negative prefixes, adjective endings, tion, sion and ssion |
| Greek and Latin word parts | 5–10 | 128 | Roots and combining forms, technical vocabulary, stress shifts with ity |
| Advanced spelling and editing | 7–12+ | 128 | Cian, cial, tial, ture, missed syllables, double letters, research, math, science and editing |

### Use a miss to plan the next round

- A reader who spells *bridge* with just **ge** can try **Blends and spelling choices → Final ge or dge**. Say the short vowel. Compare *bridge* and *badge* with *orange*. Revisit the pattern in a new sentence.
- A reader who writes *jumped* with a final **t** can compare **Ed sounds like t**, **Ed sounds like d** and **Ed adds a syllable**. Read *jumped*, *loved* and *wanted*. Identify the unchanged base before spelling each past form.
- For *teacher’s* and *teachers’*, ask how many people own the desks. For *their* and *they’re*, try replacing the missing word with *they are*. The sentence provides essential evidence even when the spoken forms sound identical.
- For *transferred*, compare the stress in *transfer* as a verb and *offer*. Follow **Stress and doubling** with **Stress changes with ity** to compare spelling and pronunciation in related academic words.
- For *stationary* and *stationery*, use **Advanced spelling and editing → Proofreading across subjects**. Ask which sentence concerns motion and which concerns writing supplies. Have the learner write a new sentence for each.

## How a round works

1. The new levels show a sentence with a blank from the start. Use **F6 / Y** for the word and **Use in a sentence** for context. The device may read the full sentence if an English voice is available. No new recordings are included. For an unfamiliar voice or a different local pronunciation, a helper can say the intended word.
2. Type the word and press **Enter** or press **X** to use the on-screen alphabet. Uppercase and curly apostrophes are accepted. The skill library supports apostrophes, including the final apostrophe in *teachers’*. Targets use the listed US spellings. The game checks a single written form. Discuss other legitimate regional spellings separately.
3. **Show shuffled letters** allows silent practice. It gives the letters without putting them in answer order. If anyone uses it, the round still receives feedback and the saved best stays unchanged. A sentence alone can allow several plausible answers, so supply the word or use this hint before judging the spelling.
4. Review misses and skips at the end. Each missed skill has a note. In mixed results choose **Practice** for a missed skill. **New round** retains the current skill or mix. Leaving the prompt pauses the round in memory. Starting another round replaces it.

**Start round** on the main menu keeps the original shortcut. It starts with Vowel patterns and moves to Longer words after a perfect vowel score. Warm-up, Vowel patterns and Longer words each have twelve targets with bundled word audio. Twenty targets that overlapped the assessment reserve have been replaced using existing recordings. The original three score IDs are retained, so older bests may reflect earlier words. Twenty-four of these 36 recorded spellings also occur in the library, for **1,685 distinct spellings** across the whole bee.

## Run a bee away from the game

Build the offline caller’s sheet with the command below. Open the generated HTML in a browser. Keep the answers facing the caller. Say the word, read the full sentence and repeat the word. Ask the learner to spell it aloud or on paper. Expand the note after the attempt. **Show full list** and **Print this sheet** can produce a whole skill or level. **Next eight words** advances the caller’s own rotation. The caller and game draw independently. Reloading or choosing **New learner** starts the caller’s history over.

## Development and review

- The [skill library](../../game/data/echo_course/spelling_bee.json) links skills to 124 word lessons. F077 and its three comparison families remain reserved. The [validator](../../scripts/echo_spelling_bee.py) checks library targets and recorded targets against the shared reserve, including the separate Word Study Check. The sentences may contain other assessment words as ordinary context. Prior exposure, including older versions and related forms, still matters. Recheck new assessment forms before release.
- The [bank](../../game/scripts/activities/echo_valley_bee_bank.gd) draws unseen words first and then the oldest shown. Focused and mixed draws share that order. The [pavilion](../../game/scripts/activities/echo_valley_spelling_bee.gd) records a library word when it appears. Choosing a menu consumes no words. The [journal](../../game/scripts/activities/echo_valley_progress.gd) stores the order in `spelling_bee_recent` and personal bests by stable ID in `spelling_bee_best`. The three recorded sets keep their own quick shuffle. Printed prompts and results use the existing exposure tracking. Scores never award mastery, placement or fireflies.
- Check each new sentence for natural usage and ambiguity. Use exactly one `{word}` blank. Give a topic eight skills and a skill at least sixteen distinct targets. Keep IDs independent of display names. Run the [headless tests](../../tests/echo_spelling_bee.gd) with an isolated profile and unused `ECHO_VALLEY_TEST_SAVE`, using `--headless --path game --script` followed by the absolute script path and `-- --no-ros --test-session`.
- Educator review of difficulty, dialects, alternative answers and sentence contexts is still needed. Check actual voice output, controller reach and readability on the intended devices. The spelling bee is practice. Use independent assessment forms for placement.

```powershell
python -B -X utf8 scripts/echo_spelling_bee.py --html "$env:TEMP\Echo-Valley-Spelling-Bee.html"
python -B -X utf8 -m unittest discover -s tests -p test_echo_spelling_bee.py
```

[Word families](word-families.md) · [Game guide](game-guide.md) · [Roadmap](roadmap.md)
