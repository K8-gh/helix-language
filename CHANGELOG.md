HELIX — CHANGELOG
=================

0.11.1_echo — Helix console and `.hlx` associations
----------------------------------------------------

Added / Improved
~~~~~~~~~~~~~~~~

- Linux AppImage installation registers `text/x-helix` for `*.hlx`, creates a launcher that passes a selected source file as one argument, and restores the previous handler on uninstall when Helix is still the active default. MIME package data uses the namespaced `k8-gh-helix.xml` filename.
- Linux install/reinstall preserves the most recent non-Helix handler, and uninstall removes only Helix's own default entry, including a fallback when `xdg-mime` is unavailable. Unrelated MIME package files and handlers are left intact.
- The Windows installer registers a unique Helix ProgID and Open With option, refreshes the saved prior `.hlx` handler if the user changed it before reinstall, and restores it only if Helix is still the current association at uninstall.
- Added native `for NAME := initial; condition; NAME := update`, plus nearest-loop `break` and `continue`. `continue` on a `for` loop returns through its update clause; all constructs use the existing NASM runtime and block stack.
- Fixed ordinary cell reassignment to accept both documented operators, `=` and `:=`; for-loop update expressions are deferred until the update actually runs.
- The integrated consoles show explicit input echoes and run/stop/finish/error status. The Linux console keeps up to 100 recent inputs (consecutive duplicates suppressed); the Windows console keeps 16. Both support Up/Down history, Enter to send input, Ctrl+O to browse, Ctrl+Enter to run/send, Ctrl+L to clear output, and Ctrl+C to stop.
- Updated runtime, UI, installer, and packaging metadata to patch version `0.11.1_echo`.

Verification
~~~~~~~~~~~~

- `make test CC=x86_64-linux-gnu-gcc` — runtime, `for`/`break`/`continue` flow and error cases, reassignment, bridges, GGUF/llama.cpp test doubles, and Linux MIME lifecycle/reinstall/collision/fallback checks: passed.
- `make gui-test CC=gcc` — Xvfb checks for app windows, Enter input, Up-arrow history, buttons, and native dialogs: passed.
- `make windows WIN_CC=x86_64-w64-mingw32-gcc` and `make installer` — Win64 NASM runner and NSIS installer cross-builds: passed. Native Windows execution was not available here.
- The x86-64 AppImage was rebuilt using the GTK x86-64 libraries and the 0.11.0 AppImage template. Extraction, bundled binary architectures, and `--help` dispatch passed under QEMU; the packaged GUI automation did not complete under ARM64/QEMU, so native x86-64 and target-distro GUI runs remain pending.


0.11.0 — Python bridge, inline tests, and numeric safety
--------------------------------------------------------

Added
~~~~~

- `bridge python "script.py"` launches the installed system Python interpreter with the source path as a separate argument. Linux uses `python3`; Windows uses `python.exe`. Helix does not bundle Python, download packages, translate `.hlx`, or invoke a shell for this bridge.
- `examples/telegram_echo_bot.hlx` and `examples/telegram_echo_bot.py` demonstrate a standard-library polling bot. The bot token is read from `HELIX_TELEGRAM_TOKEN`, not committed to source.
- Top-level `test name ... endtest` blocks and `helix --test program.hlx` run inline assertions with the program. Ordinary runs skip test blocks. Each successful block restores the variable table it saw at entry; test mode rejects file, GUI, input, LLM, and bridge statements inside tests.
- The test-block design implements a bounded contract-and-test layer alongside program logic. It does not rewrite running code, mutate instructions, automatically optimize code, or reverse external effects.

Fixed / Improved
~~~~~~~~~~~~~~~~

- `average(a, b)` handles mixed-sign truncation correctly and avoids overflow when calculating midpoints of large signed integers.
- Decimal literals and `sense` input now reject values outside signed 64-bit range while accepting `-9223372036854775808`.
- Unary minus now applies to identifiers and parenthesized expressions, not only numeric literals.
- Expression statements and conditions reject unconsumed trailing tokens instead of silently accepting malformed lines.

Verification
~~~~~~~~~~~~

- `bash -n` passed for the smoke, bridge, LLM, and AppImage build scripts.
- Smoke, bridge (external tools mocked), and GGUF/llama.cpp integration suites passed against the Linux x86-64 runtime under QEMU user-mode on the ARM64 sandbox.
- The Linux GTK Xvfb GUI smoke passed under QEMU, including app-window input, button actions, and a native Yes/No dialog.
- Linux x86-64 runtime and GTK terminal cross-builds completed. The AppImage was built and extracted to verify its runtime, documentation, and Python bot examples.
- Windows x64 runtime and GUI cross-builds completed, and NSIS generated the installer. The Windows installer and GUI were not executed on Windows.


0.10.0 — GGUF inference, assertions, and English release
---------------------------------------------------------

Added
~~~~~

- `llm "model.gguf" "prompt" [max_tokens]` runs a local GGUF model through an installed
  llama.cpp command-line runtime. Helix tries `llama-cli` first and then `llama cli`.
  The model and runtime are not downloaded or bundled; the prompt is passed as an argument,
  and output streams to the Helix process.
- The optional token limit defaults to 128 and accepts 1 through 8192. Missing models,
  unavailable CLI tools, invalid limits, and inference failures now terminate with status 1.
- `assert condition` continues when the expression is true and prints an error before
  terminating with status 1 when it is false.
- `helix --version` and `helix --help` provide standard runtime metadata and usage text.
- English documentation and UI strings for the current release. The repository keeps one
  AI-specific document: `AI_INSTRUCTIONS.md`.
- New examples for a first program, a native button counter, filesystem operations, and
  a llama.cpp invocation.
- `docs/GGUF.md` records the integration boundary and official llama.cpp/Hugging Face sources;
  `docs/BUILDING.md` describes Linux and Windows builds.
- Linux AppImage and Windows NSIS release build definitions.

Fixed / Improved
~~~~~~~~~~~~~~~~

- Routed `assert` through the top-level statement dispatcher. A regression initially caught
  that the handler existed but could not be reached; the test now verifies success and failure.
- Replaced the stale core smoke script with self-contained language, file, module, dialog,
  bridge, and mocked GGUF tests.
- Kept the same language runtime and app features across Linux and Windows, while aligning
  the Linux runner title, default window size, labels and app-only shell behavior.
- Preserved GTK process-group termination so stopping a Helix app also stops a child
  llama.cpp inference process.

Verification
~~~~~~~~~~~~

- `make test` — language and file regressions, `bridge helix`, dialog fallback, assertions,
  existing HTML/CSS/JavaScript/C/C++ bridge tests, and llama.cpp test doubles: passed.
- `make gui-test` — Xvfb checks for Linux app windows, Enter input, button events, and the
  native Yes/No dialog result cell: passed.
- `make windows` — Win64 NASM engine and Win32 GUI runner cross-build: passed.
- `make installer` — English NSIS x64 setup built with UAC elevation and Program Files target: passed.
- `make appimage` — x86-64 AppImage built; its bundled GTK runner passed the GUI smoke suite
  after extraction under QEMU/Xvfb.
- Real GGUF inference was not run because a local llama.cpp build and model weights are not
  part of the test environment. Native Windows GUI behavior and target-distro AppImage runs
  still need practical testing on Windows, CachyOS, and Debian.


0.9.1 — GUI apps, button actions, and bridges
--------------------------------------------

Added
~~~~~

- Declarative app UI for `helix app`:
  - `app title "Title"` — window title;
  - `app size 700 500` — window size (within the allowed range);
  - `app button 1 "Add"` — graphical button with a numeric ID;
  - `app input` — explicitly retain a numeric input field alongside buttons.
- Clicking an app button passes its ID to the next `sense`. Helix code handles the ID with ordinary
  `if/else/end`; buttons work in the Win32 runner and Linux GTK app window.
- `examples/button_app.hlx` — a counter app with “Add” and “Reset” buttons.
- A dedicated `bridge` command for five integrations with system tools:
  - `bridge html "page.html"` — open HTML in the system app/browser;
  - `bridge css "style.css"` — open CSS in the system app assigned to that file type;
  - `bridge js "script.js"` — run JavaScript using installed Node.js;
  - `bridge c "program.c"` — compile with installed `cc`/GCC and run;
  - `bridge cpp "program.cpp"` — compile with installed `c++`/G++ and run.
- HTML can include CSS and JavaScript using standard `<link>` and `<script>` elements;
  `bridge html` opens the page using the system association. CSS is not an executable program by itself.
- External commands run without downloading tools or shell interpolation. Linux uses
  `xdg-open`, `node`, `cc`, and `c++`; Windows uses system file opening, `node.exe`, `gcc.exe`,
  and `g++.exe`. Compiler output is created in a temporary directory and deleted after running.
  Helix displays a message if a required tool is not installed or cannot be found through `PATH`.
- Standalone truthy/falsy expressions are supported in `if` and `while` conditions: `if true`,
  `if false`, `while running`. Zero is false; any nonzero number is true.
- Windows Setup 0.9.1 requests standard UAC confirmation and installs to Program Files.
  The installer does not bypass UAC or elevate silently.

Fixed
~~~~~

- The Linux GTK runner closes pipe descriptors after a program exits; repeated runs no longer
  leave those descriptors open.
- The Win32 runner displays the final output fragment even if the program ended its last line
  without an LF.
- The Win32 UTF-8 output parser limits an unfinished line to 64 KiB and reports a truncated
  fragment instead of writing beyond the static buffer.
- The regression suite now checks truthy/falsy conditions, all five bridge commands, and real
  GTK app buttons, including delivery of the event ID to `sense`.

Verified in This Build Environment
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

- `make test` — language regression tests and end-to-end bridges (HTML/CSS/JS via test doubles,
  C/C++ using the available compilers): passed.
- `make gui-test` — GTK/Xvfb tests: Enter input to `sense`, app title/size, native button click,
  and creation of a marker file by Helix code: passed.
- The Linux NASM engine was built and run; the Windows x64 engine and GUI were cross-compiled and linked.
- The Windows GUI was not run on a real Windows computer in this environment. AppImage/Setup on
  CachyOS and Debian also require practical testing on target computers.

Limitations
~~~~~~~~~~~

- Integrations do not provide a browser, Node.js, GCC, or G++; the corresponding tool must be
  installed by the user. HTML/CSS open through the system association, while JS runs in Node.js,
  not a browser console API.
- `bridge c` and `bridge cpp` synchronously compile and run a source file. This is not an IDE,
  debugger, or secure sandbox: run only trusted code.
- `app button` passes an integer ID through `sense`; arbitrary event types, canvas, user-defined
  functions, table widgets, and layouts are not yet implemented.
- Helix remains an early experimental version, not a replacement for mature languages and IDEs.


0.9.2 — Helix modules, system dialogs, and a separate app shell
--------------------------------------------------------------

Added
~~~~~

- `bridge helix "index.hlx"` runs another `.hlx` source file as a child process using the same NASM runtime. For the GUI runner, the working directory is set to the directory containing `main.hlx`, so relative module paths work within the project; the nested script must have its own valid Helix header.
- Native Dialog API:
  - `dialog "Title" "Message"` — information window with an OK button;
  - `cell result := 0` and `dialog result "Title" "Question"` — Yes/No window that writes 1 for Yes and 0 for No;
  - `{cell}` placeholders are expanded in the title and message.
- The Windows app uses `MessageBoxW` with UTF-8-to-UTF-16 conversion; the Linux GTK app uses `GtkMessageDialog`. The dialog is synchronous: the program waits for a response.
- Linux `helix app` now has a separate shell without a terminal output pane. `pulse` output remains an internal runtime stream and is not shown as a console in the app window; app UI commands and the `sense` field occupy a standalone surface.
- Win32 app mode hides the terminal output pane; the app's native controls remain.
- Regression tests were expanded to cover module launching, dialog fallback, the clean app shell, buttons, and input.

Fixed / Limitations
~~~~~~~~~~~~~~~~~~~

- The Linux runner passes dialog requests through a separate framed protocol so arbitrary UTF-8 characters/tabs in the text do not corrupt the message.
- In standalone console mode without an app host, `dialog` displays a clear message, does not block, and writes 0 to the specified cell.
- `bridge helix` and `dialog` do not download external components.
- The Windows source and NASM engine build successfully; end-to-end Windows GUI automation was not performed in this environment.


Testing and Release
~~~~~~~~~~~~~~~~~~

- Linux core regression and external bridge tests passed, as did Xvfb/xdotool checks for the app window, Enter input, native buttons, and the native Yes/No dialog with verification of the result-cell branch.
- NASM x86-64 Linux and Win64 engines were built; Win32 GUI/app smoke tests were not run in a real Windows session.
- The native dialog was verified end to end on Linux in Xvfb; the Win32 engine was built, but a real Windows MessageBox interaction test was not run in this environment.
