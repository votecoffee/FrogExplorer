# Echo Valley pronunciation analysis

In Echo Valley, open **Speech Laboratory** and choose **Record and analyze**. Say the displayed word, then choose **Stop and analyze**. You can also select **Record**, listen back, and choose **Analyze** separately. A silent, clipped, or too-short retake keeps your last usable take and its feedback. Constant input offset and isolated clicks are screened out before analysis. Longer takes with steady background sound at both ends need a sound that stands out from it. If the word gets lost in the background, the game suggests moving closer to the microphone and keeps the previous take. The recorder checks the captured audio itself, so a missed update on the input meter can still leave you with a usable take. The panel shows the example pronunciation, the sounds the recognizer heard, and a practice cue. A question mark means the recognizer could not identify a sound clearly. That result can help you listen back, and a clear result from another model can offer whole-word practice. Echo Valley uses complete, clear model outputs for sound-specific cues and comparisons between takes. When the comparison points to a single difference on a sound covered by the lesson, the cue tells you which part of the example to listen to again. Select **Compare both** to run Pasketti Phonetic and OpenPronounce on the same take and view both results. Hear the example and play your take back to compare them. A recognizer can mishear sounds or report a different pronunciation, so the result is for self-review. Use **Practice this sound** to practice the same word. A lab example without a guided sound activity opens a whole-word practice turn. From Sound Practice, **Record this word** opens the lab on that word. Back and **Practice this sound** return to the same exercise with the listening cue and takes available. Look for **Last speech feedback**, **Play my last take**, and **Record another take**. **Clear recordings** or advancing to the next word discards both takes and the cue. The suggestions leave lesson scores, placement and review dates unchanged.

**Compare both** shows the compact OpenPronounce result as soon as it is ready, then adds the Pasketti result. If OpenPronounce returns a clear result, you can follow its whole-word practice cue right away. **Return to Decode Trail**, **Return to Word Dictation**, or **Practice this sound** uses that result and stops the remaining work. Choose **Use OpenPronounce result** to keep the result and stay in the lab. You can still play both takes, and **Compare both** stays selected for a later analysis. **Cancel analysis** stops the remaining work and keeps the take available for playback or another attempt. An early OpenPronounce result stays visible if you cancel or the second recognizer times out. A clear estimate keeps its whole-word practice cue when you return to the exercise. If you analyze with Pasketti alone and it times out loading or running the model, or reports a model setup error, **Try OpenPronounce** analyzes the same take with the compact model when it is installed. **Analyze both with OpenPronounce** does the same for a two-take analysis. A comparison with only one usable result offers whole-word practice. If you already have feedback for the same take and recognizer, an incomplete or canceled retry shows that previous feedback and restores its practice button below the status message.

When OpenPronounce flags an unclear sound or hears something different from the example, **Check with Pasketti** sends the same recording to Pasketti Phonetic if it is installed. The lab shows both estimates and keeps the current recognizer selected for the next analysis. If Pasketti supplies a usable result, you can use the report to choose what to practice. Retaking the same word can reuse both loaded recognizers. The first OpenPronounce analysis loads only its own model, and the first Pasketti check loads the larger model when needed.

Use **Check mic** before recording to check the selected input. Pause briefly before and after saying the word, then choose **Stop check**. The check takes up to five seconds. It reports clipping, a quiet signal, a brief sound, or a word that gets lost in steady background noise using the same audio checks as recording. The short sample is discarded after the check. Your takes and speech feedback stay available.

After recording, use **Hear both** to hear the example and then your take. The button shows which is playing. Press it again to stop and keep the take ready for replay. You can use paired playback with microphone recording alone or while the local recognizers work.

Record the same word twice to enable **Hear both takes**. It plays the earlier recording followed by the latest, with a label for each. The lab keeps the latest two usable takes in memory. A silent or too-short attempt leaves them available. **Analyze** processes the latest usable take. Changing words or microphones clears both takes. Decode Trail syllable review and Word Dictation can carry the takes back to the same word.

Select Pasketti Phonetic or OpenPronounce and choose **Analyze both takes** to use that recognizer on both recordings. If **Compare both** is selected, use **Analyze both with OpenPronounce**. The same recognizer listens to both recordings, and **Analyze** still compares the two models on the latest take. The worker loads the recognizer once and sends the earlier result as soon as it is ready. The completed comparison describes in plain language what the model heard across the takes. If the earlier take is unclear and the latest is usable, the lab can offer whole-word practice based on the latest take. Feedback already saved for that take stays available after an incomplete comparison. Use **Hear both takes** beside the result to listen back, or follow the practice cue from the latest take. You can also listen while analysis runs. If you cancel partway through, any result already shown and both recordings stay available.

Analysis runs on the CPU after setup. When installed, the compact OpenPronounce model starts as the default for a quick result. Pasketti Phonetic and Compare both are still available. The panel shows when the analyzer is preparing audio, loading a model, or listening. A cold model load has up to three minutes. Decoding has a separate two-minute limit. The Speech Laboratory keeps your selected recognizer loaded for another take, including when you return to review the same word in Decode Trail or Word Dictation. Going back to that word cancels any analysis still in progress. A loaded recognizer is released when you change recognizers, clear your takes, leave the word's exercise, close the Echo Valley panel, or go a minute without analyzing. The time beside a result includes any model load for that take. Before decoding, the worker favors the clearest input channel, removes microphone offset and leaves extra audio on both sides of the word to preserve quieter sounds such as final consonants. It converts captures to 16 kHz with a low-pass filter using NumPy. Playback keeps the full original recording. The game passes audio to the recognizer through a local pipe. By default, FrogExplorer keeps takes in memory during the current word's practice. Sound Practice, Decode Trail, and Word Dictation keep usable feedback for a retained take until you record another take, change the microphone or recognizer, clear the recordings, or leave the word.

## Save recordings locally

Open **Game menu → More actions → Speech recordings → On** to save accepted takes for the active player slot. This is off by default and saved separately for each slot. The archive saves only accepted takes. Turning the setting off stops new saves. Previously saved files stay in place and can be managed in the program’s **Recordings** folder.

A launched copy saves next to its launcher. A standalone executable saves next to itself. Each accepted take creates a folder under `Recordings/slot-N/` containing `audio.wav` and `context.json`. The JSON includes the time in UTC, player slot, activity, lesson, prompt, expected sounds, capture format and selected recognizer. An `analysis-*.json` file records each completed model request for that take, including available estimates or errors. The game stores these files locally. An unwritable program folder leaves listening and analysis available in the game and shows a save error.

### Use recordings to evaluate or personalize speech recognition

With recording storage on, open **Speech Laboratory → Voice Baseline**. Start **Set A** for the first visit, then use **Set B** in a separate visit. Each set has 12 different words, including vowel contrasts, blends and two-syllable words. Say each word in your usual voice. Replay or retake a sample before continuing, or skip a word. Samples are saved as they are accepted, so an early exit keeps the takes you already captured.

For a single guided batch, choose **Sentence enrollment**. It displays and reads 32 short sentences. Recording starts after the prompt finishes and a brief pause. Wait for **Recording. Repeat the sentence.**, then speak. Choose **Stop recording** when finished or let the recording stop after 15 seconds. You can replay your take, retake it, or select **Next sample**. Each new sentence plays automatically. **Stop prompt** cancels narration and **Skip sentence** moves on. The system English voice is used when available, with synthesized Piper audio as a fallback. **Sentence check** provides eight different prompts to measure recognition separately from the enrollment samples.

Baseline files use the same `Recordings/slot-N/` folders. Their context also records the set and visit, the prompt number, and whether the example played before the take. Retakes keep the same prompt number and get their own WAVs. This gives a separate set of samples for comparing recognizers without changing lesson progress.

In **Voice Baseline → Review saved samples**, choose one visit and replay each take. Choose **Matches prompt** only if you hear the displayed sounds. For a different pronunciation, enter the sounds actually spoken in IPA and choose **Save heard sounds**. Use **Exclude take** for uncertain audio. The review lives in its own `review.json` beside the WAV. The original prompt and any model estimates stay available in their original files.

**Export benchmark** writes a manifest beside the visit's take folders under `Recordings/slot-N/`. It uses one take per prompt, picking the earliest reviewed and playable take. Later retakes and excluded or unreviewed samples stay available for future review. Each visit exports separately. Pass the exported path to the offline benchmark from the source checkout.

```powershell
python scripts/benchmark_echo_valley_speech.py --manifest "path/to/benchmark.json" --output ".local/voice-baseline-results.json" --timeout 180
```

### Train a player's voice

In **Voice Baseline**, open **Train my voice**. Training needs at least 16 reviewed enrollment sentences and six reviewed sentences from a separate **Sentence check** visit. The menu shows the newest eligible visit of each kind. Take a moment to listen before choosing **Matches prompt**. If the learner said something different, enter the actual sounds as space-separated IPA or exclude the take.

Choose **Review training samples** to review the two displayed visits in one pass. Play the current take with **L / Y** or **Play take**. **Matches prompt** and **Save heard sounds** save the review and move to the next prompt. **Exclude take** moves to the next available retake. **Review later** leaves the current prompt available for another pass. You can exit and return to continue. For a specific visit, open **Review saved samples** and choose **Review remaining takes**.

**Start training** runs a small local calibration on the enrollment samples using the configured OpenPronounce installation. The check visit is held out of training. The new calibration is saved only when it reduces phone-sequence errors on the check against both the shared model and any previous calibration, without substantially worsening an individual check sentence. A canceled or unsuccessful run keeps the existing calibration. The result describes these check recordings only.

FrogExplorer saves the calibration under the active player's `Recordings/slot-N` folder. **Use the shared voice** turns off the calibration for that player, and **Use my trained voice** restores it. OpenPronounce estimates identify when the trained voice was used. Pasketti, spelling scores, and placement continue to use their existing behavior.

## Longer words in Decode Trail

The five sets under **Longer-word strategies** offer **Record this word** for all 20 practice words. It opens the Speech Lab on that exact word. Listen to your take, hear the whole-word example, or open **Show syllables** before trying again. The optional local models compare the take with the sounds authored for that word. A clear difference in one syllable can offer **Review … in Decode Trail**, which opens that part on the same word. This includes some takes where the recognizer hears one consonant fewer or more inside the word. If it is unclear which syllable to practice, the lab offers whole-word replay. **Return to Decode Trail** keeps you on the same word with your take available. The word shows **Last speech feedback** when there is a usable practice cue. Choose **Play my last take** to hear your recording or **Record another take** to return to the lab with its full report and any highlighted syllable. **Hear both takes** compares the two most recent recordings. **Clear recordings**, moving to the next word or leaving Decode Trail discards the takes and report. Hearing the example counts once as a reference comparison. Recording and analysis leave reading scores, rewards, and placement alone.

## Listening pairs

Choose **Try a listening pair** in the Speech Laboratory to compare examples for the lesson's target sound. Then choose **Hear a mystery word** and pick what you heard. A missed choice lets you hear the same word again with **L / Y** or the playback button. This works with the system voice or bundled reference audio, and it keeps your current recording and feedback available. The practice uses the authored sound for the displayed word and contributes no scores.

## Model voice and narration

Echo Valley speaks authored words and passages through Godot's system text-to-speech engine. It prefers a U.S. English voice when available. Windows supplies local voices. On Linux, install and configure your distribution's speech system with an English voice to enable live playback. The game uses bundled Piper-generated audio when there is no English system voice, and for the authored sounds of made-up words. [Godot text-to-speech setup](https://docs.godotengine.org/en/4.7/tutorials/audio/text_to_speech.html)

Choose **Voice · Standard** at the top of the Echo Valley panel to switch to **Voice · Slower**. The next spoken word or sentence uses the slower pace, including outdoor activities. Select it again to return to the standard pace. Each player slot remembers its choice. Bundled audio plays at its recorded pace.

## Say the word after spelling it

The five **Longer-word spelling** sets and four **Subject word families** sets in Word Dictation offer **Record this word** after you solve the prompt or choose **Show spelling**. Hear the word on its own or choose **Hear sentence** to hear it in the original context. **Show spelling parts** adds the written parts, the lesson explanation and the completed sentence. Record yourself and compare the whole word, then choose **Return to Word Dictation** to see the same spelling result. If you analyzed the recording, the spelling result shows a short speech cue. Use **Play my last take** on that screen, or **Record another take** to reopen the lab with the full analysis and earlier recording ready. **Clear recordings** discards both takes. Continuing to another word or leaving the spelling exercise also clears them. The comparison is for practice. The US English references were checked against the [CMU Pronouncing Dictionary](https://github.com/cmusphinx/cmudict) and entries such as [microfiber](https://dictionary.cambridge.org/us/dictionary/english/microfiber?topic=textiles-made-from-man-made-fibres).

## Optional model setup

Use a separate Python environment. Set up the model on a computer with internet access, then point FrogExplorer at the resulting Python executable and model folder. The Windows reference setup uses Python 3.13. On Windows, the Pasketti worker reads the checkpoint sequentially while loading the model. Allow about 1.2 GB of additional temporary memory while the weights are read.

```powershell
py -3.13 -m venv .local/speech-python
$SpeechPython = (Resolve-Path .local/speech-python/Scripts/python.exe).Path
& $SpeechPython -m pip install torch==2.8.0 --index-url https://download.pytorch.org/whl/cpu
& $SpeechPython -m pip install transformers==4.57.3 scipy==1.16.3
& .local/speech-python/Scripts/hf.exe download drivendata/pasketti-phonetic README.md config.json vocab.json tokenizer_config.json added_tokens.json special_tokens_map.json preprocessor_config.json model.safetensors --revision 675dfe392a2af7050f1374eeab4458cb1f003b3e --local-dir .local/speech-model
$env:FROG_SPEECH_PYTHON = $SpeechPython
$env:FROG_SPEECH_MODEL = (Resolve-Path .local/speech-model).Path
.\Start-FrogExplorer.cmd
```

Run these commands from a copy of FrogExplorer, or use absolute paths for the runtime and model. For a persistent source-launcher setup, set `speech_python` and `speech_model` to their absolute paths in `.local/settings.json`. On Linux use your CPU PyTorch build and the virtual environment's `bin/python` and `bin/hf`. The same two environment variables work with `scripts/run_linux.sh`. Build the source workspace before running from its ROS install overlay.

### Compact OpenPronounce recognizer

OpenPronounce's quantized phone recognizer takes about 123 MB for the weights. FrogExplorer loads its phone logits directly with ONNX Runtime. Install it alongside Pasketti for comparison, or use the compact recognizer on its own. A compact-only environment needs `numpy` and `onnxruntime`. Install `huggingface-hub[cli]` there if you also need the download command. [OpenPronounce model card and terms](https://huggingface.co/OpenPronounce/wav2vec2-base-phones-en)

```powershell
& $SpeechPython -m pip install onnxruntime==1.23.2
& .local/speech-python/Scripts/hf.exe download OpenPronounce/wav2vec2-base-phones-en README.md vocab.json onnx/model_int8.onnx --revision 2e12ec2f203c8bf6019647add921482fa593da21 --local-dir .local/openpronounce-model
$env:FROG_SPEECH_OPENPRONOUNCE_MODEL = (Resolve-Path .local/openpronounce-model).Path
```

Use the `speech_openpronounce_model` key in `.local/settings.json` to remember its absolute path. The same environment variable works on Linux. Set `FROG_SPEECH_PYTHON` to the environment containing the chosen recognizers.

## Offline benchmark

From the source checkout, run the benchmark with the same local settings or environment variables used by the launcher. The default suite uses twelve bundled clips covering minimal pairs, blends, pseudowords, and two- and three-syllable words. Each bundled clip is marked as recorded or synthesized in the report. Use an existing local directory for the output.

```text
python scripts/benchmark_echo_valley_speech.py --output .local/speech-controls.json
```

Use `--backend openpronounce` or `--backend pasketti` to test one model. Each clip and recognizer runs in a fresh worker. The JSON reports the decoded sounds, exact matches against the supplied reference, and separate counts for silence, invalid audio, timeouts, and worker errors. The summary gives median wall time including process startup, maximum peak resident memory, and results by group. A timeout has a wall time in its clip row. Group latency and memory summaries use completed recognizer responses. `--timeout` sets the limit in seconds per clip and model. The command writes results and exits with status 1 if a clip is invalid or a worker fails or times out.

To evaluate your own microphone recordings, save a local JSON manifest like this and pass it with `--manifest samples.json`. Use 16-bit mono or stereo PCM WAVs up to 8.5 seconds long. Relative WAV paths are resolved from the manifest folder. Sample IDs must be unique. Multiple expected IPA strings let you record accepted pronunciation variants for a clip.

```json
[
  {
    "id": "speaker01-cat",
    "group": "minimal-pairs",
    "wav": "recordings/speaker01-cat.wav",
    "expected": "k æ t"
  },
  {
    "id": "speaker01-unpacking",
    "group": "multisyllable",
    "wav": "recordings/speaker01-unpacking.wav",
    "expected": ["ʌ n p æ k ɪ ŋ", "ə n p æ k ɪ ŋ"]
  }
]
```

The report includes your sample IDs, group labels, and expected and decoded sounds. Use anonymous IDs for participant recordings. The report excludes WAV and model paths, plus the audio itself. Keep recordings and benchmark reports local. Choose a new output filename for each run.

## Earlier Windows comparison

Both recognizers received the same waveform in each of 20 paired trials. The set contained 12 synthesized lesson words, six extra synthesized controls covering a blend, longer words and pseudowords, and two public recordings. An exact match compares the phone symbols after removing spaces, stress marks, length marks and tie bars. The two recognizers matched both public recordings of [cat](https://commons.wikimedia.org/wiki/File:En-us-cat.ogg) and [ship](https://commons.wikimedia.org/wiki/File:En-us-ship.ogg) by Dvortygirl.

| Recognizer | Exact matches | Median local recognizer time | Model weights |
| --- | ---: | ---: | ---: |
| Pasketti Phonetic | 10 of 20 | 5.85 s | 1.26 GB |
| OpenPronounce compact | 6 of 20 | 0.39 s | 123 MB |

Times include loading each recognizer from disk in a fresh worker and omit shared audio preparation. The median uses successful outputs. OpenPronounce returned no phones on one clip. These controls cover one recorded speaker and synthesized speech with intended reference sounds. They show differences between the two tools on this Windows machine. Live learner recordings and Raspberry Pi measurements are separate acceptance steps.

### Runtime limits

Pasketti's model weighs 1.26 GB. Both models are available separately under their upstream terms. The packaged game has the recording, reference and playback workflows. Install the optional analyzer alongside the source setup to use **Analyze**. A physical microphone and the Raspberry Pi should be evaluated with representative speech before using any recognition output to assess learning. [Pasketti model card](https://huggingface.co/drivendata/pasketti-phonetic) · [Model files](https://huggingface.co/drivendata/pasketti-phonetic/tree/675dfe392a2af7050f1374eeab4458cb1f003b3e)
