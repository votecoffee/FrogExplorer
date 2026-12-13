# Echo Valley word families

Open **Learning Center → Word Study Course → Word families · read and build**. Choose **Game patterns** for the 16 familiar patterns, or choose a chapter for more choices. Pick one group, or mix words from across the deck. A mixed round shows at most five words.

## Try three visits

- **Beginning reader.** Choose Short a, then *-at*. Start with a helper if a blend in *slat* or *spat* is new. Read one word, cover it and rebuild it from the shuffled letters. Use **Look again** freely. Stop after one word if that is enough. For a smaller starting vocabulary choose First words → First blends and short words. A preschooler can point or move a letter alongside an adult. Keep independent spelling optional.
- **Growing reader.** Choose Long a with ai. Try *-ain* on one visit and *-ail* on the next. Mix the whole pattern later. Write a sentence with two familiar words, then change the beginning of one. To contrast spellings, switch to Long a with ay. A correct rebuild immediately after seeing a word is supported practice.
- **Older reader.** In Academic word families choose Academic word building and the Observe family. Compare *observe*, *observer* and *observation*. Ask which part carries meaning, what changed in the spelling, and which syllable carries stress. Write a short field report using a different family member. Return to an unfamiliar base such as *adapt* on a later visit.

The 366 groups include spelling patterns, common endings, 48 named base families and word-building tasks. They serve different purposes. A rhyme like *-ack* and a family such as *collect*, *collecting* and *collection* ask different questions. Some longer words require additional spellings. Model unfamiliar meanings and use the learner’s ordinary pronunciation. Letter tiles represent print. They do not count phonemes or dictate how a learner should divide a word.

## What is available

The practice bank contains **3,198 distinct spellings** in 112 decks. There are 4,091 placements because the same word can be useful for several patterns. Each full deck has 25–283 distinct words. Individual groups can be as small as three. The 16 game patterns below supply 799 placements in the new activity. The original listening, placement, spelling bee, speech, sound-box and recorded word activities retain their own data.

The [grade review](grade-standards.md) adds 103 distinct spellings and 16 groups. In **Common words** try past forms and special plurals in a sentence that makes time or number clear. In **Latin roots**, the hearing, conflict and movement groups offer clues to meaning. Check the modern meaning separately. In **Academic word building** compare a verb with its noun or adjective in the Analyze, Advocate and Conceive families. Ask for a new sentence after the print is hidden. The assessment reserve still applies to individual relatives.

| Pattern | Words | Pattern | Words |
| --- | ---: | --- | ---: |
| Short a | 67 | Initial blends | 50 |
| Short i | 62 | Final e | 76 |
| Short o | 45 | Long a with ai | 45 |
| Short u | 47 | Long a with ay | 36 |
| Short e | 46 | Long o with oa | 44 |
| Sh | 58 | Long o with ow | 35 |
| Ch as in chip | 42 | Long e with ee | 50 |
| Quiet th | 49 | Long e with ea | 47 |

Each player gets a new random choice among words still unseen in the selected pool. After all have appeared, the oldest word comes back first. The order is shared across groups and decks for that player. Choosing another group can deliberately revisit an earlier word. A three-word group ends after three words. Browsing, undoing a letter and looking again leave the order alone. Leaving a round keeps credit for words shown and leaves the unshown words available. There is no result, reward, placement change or mastery claim.

The printable browser companion uses the same words and rotation within one page. Use **New learner** between readers. Closing or refreshing starts over. The word list is a private preparation aid. Open it to print cards after practice. Browsing that list does not change the rotation. The game keeps its own player history independently of the browser.

## Keep the checks usable

The bank links to 124 word lessons in all 12 chapters. F077 remains in **Reserve an ea family**. Its three families have to stay available for controlled comparisons. The release check excludes those stems even inside longer words. It also checks exact words from core, letter, unfamiliar word, contrast, focused, transfer, first-step, later extension, placement, sound and spelling samples and the separate Word Study Check. The current exclusion set has 3,105 strings.

These safeguards apply to practice targets. They cannot establish a reader’s history outside the game, protect every relative of every word, or make a comparison with an earlier example independent. For instance, seeing a compound with a familiar base may help a reader on that base later. Check actual exposure, including other activities and print, before using any form as fresh evidence. The new words still need educator and learner review for meaning, region and difficulty.

## For game and curriculum development

- The [bank](../../game/data/echo_course/word_families.json) is the single source. Each deck has a stable ID, a title, lesson IDs and named groups. Keep a spelling unique within a deck. The first 16 IDs correspond to the original game patterns. Use the lesson list for chapter navigation.
- The [Godot selector](../../game/scripts/activities/echo_valley_word_families.gd) supplies `pool_for(id, group)` and `draw_word(id, group)`. Group -1 selects the full deck. Consume a word only when it will be shown. Keep the saved `course_v1.family_recent` sequence in oldest-first order. Unknown, duplicate and removed spellings are discarded on load. Old saves begin with an empty order.
- The [view](../../game/scripts/activities/echo_valley_word_family_view.gd) uses one tile per letter or apostrophe. Repeated letters have independent buttons. Covering and rebuilding a word is a visual memory activity. Audio-dependent games need their own contrasts, sound alignments, meaning cues and recordings before they can use a word. Preserve existing question and reward counts.
- For each later assessment release, rerun the [word audit](../../scripts/echo_word_families.py). If a prompt now overlaps practice, select a different assessment word or retire the practice word and consider its exposure in earlier releases. A renamed version of a previously shown prompt is still familiar.

Run these from the repository root. Use a separate output location for generated copies.

```powershell
python -B -X utf8 scripts/echo_word_families.py
python -B -X utf8 scripts/echo_word_families.py --html "$env:TEMP\Echo-Valley-Word-Families.html" --report "$env:TEMP\Echo-Valley-Word-Inventory.json"
python -B -X utf8 -m unittest discover -s tests -p test_echo_word_families.py
```

Run [the Godot checks](../../tests/echo_word_families.gd) in an imported game copy with an isolated test profile. Set `ECHO_VALLEY_TEST_SAVE` to a new disposable file. Pass `--headless --path game --script` followed by the absolute test path and `-- --no-ros --test-session`. The suite checks every pool, a menu switch, undo, retry, player separation and disk reload. Test touch, controller reach, text scaling and classroom use separately on the intended devices.

[Curriculum roadmap](roadmap.md) · [Fieldbook](course.md) · [Game guide](game-guide.md)
