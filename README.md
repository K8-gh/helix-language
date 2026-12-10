# Helix 0.11.1_echo

<p align="center"><img src="assets/helix-logo.png" alt="Helix logo" width="260"></p>

Helix is an experimental programming language for `.hlx` files. Its interpreter/runtime is written in x86-64 NASM assembly. It does not translate Helix programs into Python, C, or C++. Python is an optional external bridge, not a Helix backend. The Windows front end uses native Win32 APIs. The Linux front end uses a GTK3 host for the same language runtime.

Patch 0.11.1_echo improves the integrated Helix console and `.hlx` file opening on Windows and Linux. It builds on the Python bridge, isolated inline tests, signed-integer checks, strict syntax validation, local GGUF inference through llama.cpp, inter-file scripts, native dialogs, declarative app windows, system-tool bridges, hardware queries, and file operations. Helix is still an early-stage project, not a replacement for a mature language toolchain.

The 0.11.1_echo source changes are being prepared here; the latest published downloadable artifacts remain version 0.11.0 until this patch is released.

## Quick start

```helix
helix console
pulse "Hello from Helix."
cell answer := 6 * 7
assert answer == 42
pulse answer
```

Save the code as `hello.hlx` and run it with the Linux engine or the Windows Helix runner. `--help` and `--version` print runtime information.

## Run modes

The first line selects the host mode:

```text
helix console             # the standard Helix runner
helix console helix       # explicit standard Helix runner
helix console windows     # the Windows system console
helix console linux       # the Linux system terminal
helix app                 # a separate native application window
```

The Windows and Linux runners provide the same core language behavior and app features. They use platform-native controls, so small visual differences between Win32 and GTK are expected. The Linux runner is a native GTK application; `helix app` opens a clean app surface rather than a terminal output pane. In the integrated console, Enter sends program input, Up/Down recalls recent input, Ctrl+O opens a file, Ctrl+Enter runs, Ctrl+L clears output, and Ctrl+C stops the running program. This is a Helix program console, not an OS shell or PTY terminal.

## Language features

Helix currently supports signed 64-bit integer `cell`s, arithmetic and comparisons, `pulse` output, numeric `sense` input, `if/else/end`, `while/end`, `for/end`, nearest-loop `break`/`continue`, truthy/falsy conditions, `assert`, top-level test blocks, file operations, time/random/math utilities, and CPU/memory/GPU adapter queries. Resource limits are opt-in; without a limit, the operating system remains in control. GPU enumeration does not provide GPU compute or VRAM control.

```helix
helix console
cell total := 0
cell i := 1
while i <= 5
    total := total + i
    i := i + 1
end
assert total == 15
cell sum := 0
for n := 1; n <= 5; n := n + 1
    sum := sum + n
end
assert sum == 15
pulse "Sum:"
pulse total
```

Comments begin with `#` on their own line. Blocks close with `end`. File commands support numeric `{cell}` substitution. `spawn file` does not overwrite an existing file; `append file` appends text; `read file` reads text; and `remove file` removes a file. These operations use the current user's permissions and are not sandboxed.

## Inline tests and contracts

Place named test blocks beside the logic they check:

```helix
cell score := 93
test score_bounds
assert score >= 0
assert score <= 100
endtest
```

Normal execution skips test blocks. Run `helix --test program.hlx` to execute the program and its test blocks. Each block snapshots the Helix variable table and restores it after success, so test assignments do not leak into later logic. A failed `assert` exits with status 1. Test blocks must be top-level and cannot be nested. Test mode rejects the `spawn`, `append`, `read`, and `remove` commands, plus `sense`, GUI actions, `llm`, and external bridges inside test blocks. This is a small contract-and-test mechanism; it does not mutate code, optimize running instructions, roll back external effects, or sandbox the rest of the program.

## Modules and system dialogs

Use `bridge helix` to run another `.hlx` file with the same Helix runtime:

```helix
helix console
bridge helix "modules/index.hlx"
pulse "Back in main.hlx"
```

The child script runs as a separate process. It must have a valid Helix header and does not share the caller's cells. Relative paths are resolved from the process working directory; in the GUI runner this is set to the selected script's directory.

Native dialogs are available when a program runs under the graphical `helix app` host:

```helix
helix app
cell accepted := 0
dialog "Notice" "This is an information dialog."
dialog accepted "Confirm" "Continue?"
if accepted == 1
    pulse "Yes"
else
    pulse "No"
end
```

The two-argument form displays an OK dialog. The result-cell form displays Yes/No and stores `1` for Yes or `0` for No. Windows uses `MessageBoxW`; Linux uses GTK. In a console-only run, Helix prints a clear message and stores `0` instead of blocking.

## Native app windows

Declare a title, dimensions, buttons and event handling in the source file:

```helix
helix app
app title "Helix Counter"
app size 700 480
app button 1 "Add"
app button 2 "Reset"
cell count := 0
cell event := 0
while true
    sense event
    if event == 1
        count := count + 1
    else
        if event == 2
            count := 0
        end
    end
    pulse count
end
```

Clicking a button sends its numeric ID to the next `sense`. The first app API is intentionally small: up to six buttons, one numeric input field, a title and a fixed-size window. It does not yet include arbitrary layouts, custom drawing, or general-purpose GUI widgets.

## Bridges to other languages

```helix
helix console
bridge html "web/index.html"
bridge css "web/style.css"
bridge js "scripts/task.js"
bridge python "scripts/bot.py"
bridge c "native/hello.c"
bridge cpp "native/hello.cpp"
```

HTML and CSS open through the operating system's file association. JavaScript runs with Node.js. Python runs the script with installed `python3` on Linux or `python.exe` on Windows. C and C++ use installed `cc`/`gcc` and `c++`/`g++` compilers, then run a temporary executable. These tools are not bundled or downloaded. Helix passes each source path as a separate process argument without shell interpolation. A bridge is not an in-process language implementation or a security sandbox; run only trusted files.

The repository includes a Telegram polling-bot example that uses Python's standard library. Set `HELIX_TELEGRAM_TOKEN` in the environment, then run `examples/telegram_echo_bot.hlx` from the repository root. The token is not stored in the `.hlx` source. Python and any optional third-party packages remain the user's system dependencies.

## Local GGUF models

The `llm` statement delegates inference to llama.cpp; Helix does not bundle the inference engine or model weights and does not download either one. Install `llama.cpp`, make `llama-cli` or `llama` available on `PATH`, and point Helix at an existing local GGUF file:

```helix
helix console
llm "models/instruct.Q4_K_M.gguf" "Explain how Helix cells work." 128
```

The optional final argument is the maximum generated-token count. It defaults to 128 and accepts values from 1 to 8192. Missing models, missing llama.cpp commands, and invalid limits produce an error and a non-zero exit status. Model compatibility, memory use, CPU/GPU offload and generation speed depend on the installed llama.cpp build and the selected model. See [GGUF Models in Helix](docs/GGUF.md).

## Examples and documentation

- [`examples/hello.hlx`](examples/hello.hlx) — output, arithmetic and `assert`.
- [`examples/desktop_app.hlx`](examples/desktop_app.hlx) — numeric input in a separate window.
- [`examples/counter_app.hlx`](examples/counter_app.hlx) — native buttons and event IDs.
- [`examples/filesystem.hlx`](examples/filesystem.hlx) — files and cell substitutions.
- [`examples/gguf_prompt.hlx`](examples/gguf_prompt.hlx) — llama.cpp / GGUF invocation.
- [`examples/telegram_echo_bot.hlx`](examples/telegram_echo_bot.hlx) and its [Python script](examples/telegram_echo_bot.py) — a system-Python Telegram bot example.
- [Beginner's Guide](GUIDE.md).
- [Helix Syntax for AI Code Generation](AI_INSTRUCTIONS.md) — the only AI-specific document in the repository.
- [Changelog](CHANGELOG.md).
- [Build Instructions](docs/BUILDING.md).

## Downloads and builds

Download Helix 0.11.0 from the [versioned release page](https://github.com/K8-gh/helix-code/releases/tag/v0.11.0). The Windows installer, Linux AppImage, source archive, and checksums are attached there. Older versions have separate pages in [all releases](https://github.com/K8-gh/helix-code/releases).

- [Linux x86-64 AppImage](https://github.com/K8-gh/helix-code/releases/latest/download/Helix-0.11.0-x86_64.AppImage)
- [Windows x64 installer](https://github.com/K8-gh/helix-code/releases/latest/download/Helix-Setup-0.11.0-x64.exe)
- [Source archive](https://github.com/K8-gh/helix-code/releases/latest/download/Helix-0.11.0-Source.zip)
- [SHA256 checksums](https://github.com/K8-gh/helix-code/releases/latest/download/SHA256SUMS)

The Linux AppImage is portable. To add a launcher for the current user without `sudo`:

```bash
chmod +x Helix-0.11.0-x86_64.AppImage
./Helix-0.11.0-x86_64.AppImage --install
```

Build dependencies and commands are documented in [docs/BUILDING.md](docs/BUILDING.md). Core regressions use `make test`; Xvfb GUI regressions use `make gui-test`.

## Current limitations

Helix does not yet have user-defined functions, arrays/collections, string-valued cells, floating-point arithmetic, or a general module/import system. Python code remains a separate process; there is no embedded Python API or automatic language conversion. `bridge helix` runs a child script rather than importing its state. The `llm` command streams text from a separate llama.cpp process instead of returning generated text into a Helix cell. The runtime is x86-64; ARM builds are not provided. Linux and Windows release builds are cross-compiled, but GTK interactions have only been automated in a Linux Xvfb environment, and real Windows UI/installer checks remain necessary.
