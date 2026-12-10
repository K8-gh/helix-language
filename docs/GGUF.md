# GGUF Models in Helix

Helix 0.11.1_echo can run local GGUF models with the `llm` statement. Helix itself remains an x86-64 NASM runtime. Model loading and token generation are handled by the llama.cpp command-line runtime; this GGUF integration does not call Python, bundle llama.cpp, download models, or include model weights. Python is available separately through the optional `bridge python` process launcher.

Install llama.cpp separately and make either `llama-cli` or `llama` available on `PATH`. Helix tries the legacy `llama-cli` command first, then the unified `llama cli` command. The model file must already exist locally and be readable. The runtime passes arguments directly to the process, not through a shell.

```helix
helix console
llm "models/tiny-instruct.Q4_K_M.gguf" "Explain what a Helix cell is." 128
```

The final argument is the maximum number of generated tokens. It is optional and defaults to 128. The supported range is 1 through 8192. Generated text and llama.cpp diagnostics are streamed to the current Helix output. Model memory use, CPU/GPU offload, supported architectures, and speed depend on llama.cpp, the model, and the computer; Helix does not impose a GPU or VRAM limit on inference.

The Windows engine also accepts `llama-cli.exe` or the unified `llama.exe` command when it is available on `PATH`. On Windows, Helix writes the prompt to a temporary UTF-8 file for safe argument transport and removes it after the command returns.

For a small first test, choose a quantized GGUF model that fits available memory. Helix does not assess whether an arbitrary model will fit before loading it. Do not use untrusted model files or third-party llama.cpp executables.

## References

The llama.cpp project describes itself as a local and cloud inference engine and documents its CLI. Its CLI options include `-m` for a model path, `-p` for a prompt, `-n` for the prediction limit, `--simple-io`, and `--no-display-prompt` [1] [2]. Hugging Face documents GGUF inference through llama.cpp and its installation options [3].

[1]: https://github.com/ggml-org/llama.cpp "llama.cpp official repository"
[2]: https://github.com/ggml-org/llama.cpp/blob/master/tools/cli/README.md "llama.cpp CLI parameters"
[3]: https://huggingface.co/docs/hub/en/gguf-llamacpp "GGUF usage with llama.cpp"
