# Echo Valley pronunciation analysis

In Echo Valley, open **Speech Laboratory**, choose a word, record it, then select **Analyze**. The panel shows one U.S. English reference pronunciation and the sounds heard by the local Pasketti Phonetic model in the International Phonetic Alphabet (IPA). Hear the example and play your take back to compare them. The model can mishear sounds or recognize a different pronunciation, so the result is for self-review. Lesson scores and progress are based on the existing exercises.

Analysis runs on the CPU after setup. Each take is passed to the model process through a local pipe. FrogExplorer keeps the take and result in memory and clears them when you switch words or leave the Speech Lab.

## Optional model setup

Use a separate Python environment. Set up the model on a computer with internet access, then point FrogExplorer at the resulting Python executable and model folder. The Windows reference setup uses Python 3.13.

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

The model weights are 1.26 GB and are available separately under the upstream model terms. The packaged game has the recording, reference and playback workflows. Install the optional analyzer alongside the source setup to use **Analyze**. A physical microphone and the Raspberry Pi should be evaluated with representative speech before using any recognition output to assess learning. [Pasketti model card](https://huggingface.co/drivendata/pasketti-phonetic) · [Model files](https://huggingface.co/drivendata/pasketti-phonetic/tree/675dfe392a2af7050f1374eeab4458cb1f003b3e)
