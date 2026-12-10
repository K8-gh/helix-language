# Helix 0.11.1_echo — Syntax Rules for AI Code Generation

This file is the normative code-generation reference for the current Helix release. Generate real Helix `.hlx` source only. Do not replace Helix with Python, C, C++, C#, Java, pseudocode, or another language. The interpreter is an x86-64 NASM program. `bridge python` launches a separate installed Python interpreter for a `.py` file; it does not translate or execute `.hlx` as Python.

Helix is experimental. Keep generated programs small, use only syntax documented below, and state when a request requires an unsupported feature instead of silently translating the program to another language.

## Source file and host mode

Write UTF-8 text without a byte-order mark. Use the `.hlx` extension. The first line must be one supported host directive:

```text
helix console
helix console helix
helix console windows
helix console linux
helix app
```

`helix console` and `helix console helix` select the standard Helix runner. The Windows and Linux system-console modes only work on their matching operating system. `helix app` requires the graphical Helix host for native widgets and dialogs. Windows and Linux hosts use native toolkits but execute the same language runtime.

## Supported statements

The language supports:

```helix
cell count := 0
count = count + 1
pulse "text"
pulse count
sense count
assert count >= 0
test count_contract
assert count >= 0
endtest
```

Cells hold signed 64-bit integers. Use `:=` to declare and initialize one; use `=` or `:=` for later assignment. `pulse` writes a quoted string or integer expression. `sense` reads one numeric value into a cell. String-valued cells and general string concatenation are not supported.

Arithmetic operators are `+`, `-`, `*`, `/`, `%`. Comparisons are `==`, `!=`, `<`, `<=`, `>`, `>=`. Numeric built-ins use function-call syntax, for example `abs(-7)`, `min(4, 9)`, `is_prime(13)`, `cpu_count()`, `memory_total_mb()`, `memory_available_mb()`, `gpu_count()`, `time_ms()`, `sleep_ms(10)`, and `random(1, 100)`. Use the arity shown by each built-in and pass integer arguments.

## Conditions, blocks and assertions

Use `if`, optional `else`, and `end`; use `while` or `for` with `end` for loops. `break` exits the nearest loop, and `continue` advances the nearest loop (`for` still runs its update clause). Nest blocks normally. Truthy conditions accept `true`, `false`, or numeric expressions: zero is false and nonzero is true.

```helix
cell value := 5
if value > 3
    pulse "large"
else
    pulse "small"
end

cell n := 0
while n < 3
    n := n + 1
end

cell sum := 0
for i := 1; i <= 3; i := i + 1
    sum := sum + i
end

assert n == 3
assert sum == 6
```

A `for` header is `for INITIALIZER; CONDITION; UPDATE_ASSIGNMENT`, for example `for i := 1; i <= 3; i := i + 1`. The initializer runs once; on each repeat, Helix applies the update assignment and then evaluates the condition. A false condition skips the body. A failed `assert` prints an error and exits with status 1. Every opened `if`, `while`, and `for` must be closed with `end`. Do not generate exceptions, user-defined functions, or class syntax.

`test name` and `endtest` delimit a top-level test block. Normal execution skips its contents. `helix --test program.hlx` runs the program with test blocks enabled. Each successful block restores the variable table it saw at entry. Assertions remain fatal on failure. Test blocks cannot be nested and cannot use `spawn`, `append`, `read`, `remove`, `sense`, dialogs, `llm`, app declarations, or external bridges. They are not a sandbox and do not roll back ordinary program side effects.

Comments begin with `#` at the start of a line. Avoid inline comments.

## Files and substitutions

Supported file statements are:

```helix
spawn dir "logs" .
spawn file "run.txt" "logs" "started\n"
append file "logs/run.txt" "finished\n"
read file "logs/run.txt"
remove file "logs/run.txt"
```

`spawn file` refuses to overwrite an existing file. `append file` appends; `read file` outputs text; `remove file` deletes the specified file. Use quotes for paths or content containing spaces. These operations are not sandboxed and use the current user's permissions.

A numeric cell can be substituted as `{cell_name}` inside file-command arguments. The same placeholder expansion is available in dialog titles and messages. Do not use `{}` for general interpolation or assume arbitrary variables can be concatenated into output strings.

## Native application mode

The GUI host recognizes app metadata before ordinary code:

```helix
helix app
app title "Counter"
app size 700 480
app button 1 "Add"
app input
```

`app title` takes a quoted title. `app size` takes width and height within the host's supported range. Up to six buttons with unique integer IDs from 1 to 9999 are supported. A click supplies its ID to the next `sense` statement. `app input` explicitly retains a numeric input field next to buttons. Without buttons, `sense` uses the window's numeric input. There is no canvas, layout manager, arbitrary widget system, or free-form mouse-event API.

Example:

```helix
helix app
app title "Counter"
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

## Dialogs

Dialogs require the graphical app host:

```helix
dialog "Notice" "Saved successfully."
cell accepted := 0
dialog accepted "Confirm" "Continue?"
```

The first form shows an OK dialog. The result-cell form shows a Yes/No dialog and stores `1` for Yes or `0` for No. If no app host is present, the runtime prints a warning, does not block, and stores `0`. Do not promise arbitrary button labels, dialog types, or asynchronous dialogs.

## Inter-file and external bridges

`bridge helix "relative/path.hlx"` launches the other Helix source as a child process. The child needs its own valid header and does not share the caller's cells. Relative paths use the current working directory; the GUI runner sets it to the main file's directory.

Other supported bridges are:

```helix
bridge html "page.html"
bridge css "style.css"
bridge js "script.js"
bridge python "bot.py"
bridge c "program.c"
bridge cpp "program.cpp"
```

HTML and CSS open using the operating system's file association. JavaScript uses installed Node.js. Python uses installed `python3` on Linux or `python.exe` on Windows. C and C++ use installed system compilers and run a temporary executable. These tools are not bundled, downloaded, or sandboxed. Helix passes the source path as a process argument without a shell. Never generate code that assumes they exist unless the user has confirmed the toolchain.

## Local GGUF inference

The runtime can call an installed llama.cpp CLI:

```helix
llm "models/instruct.Q4_K_M.gguf" "Explain this program." 128
```

The `.gguf` file must already exist. Helix tries `llama-cli` first, then the unified `llama cli` command; Windows accepts their `.exe` forms. The prompt is a single quoted argument. The optional integer token limit defaults to 128 and must be in the range 1..8192. A missing model, missing executable, invalid limit, or generation failure exits with an error. Generated text streams to process output; it is not stored in a Helix cell. The model and llama.cpp control their own CPU/GPU placement and memory use.

Do not generate a Python `llama-cpp-python` integration. Do not invent model download syntax, chat roles, system prompts, arrays, callbacks, or GPU controls. Read `docs/GGUF.md` for the documented backend boundary.

## Required accuracy

Before returning generated code, check the following:

1. The file starts with one exact supported header and closes every block.
2. Every cell contains an integer; no unsupported string variables, arrays, user-defined functions, classes, or floating-point types are invented.
3. `sense` targets a declared cell, and app button IDs are unique and handled explicitly.
4. File paths are quoted when needed; destructive operations are clearly identified to the user.
5. Every `bridge`/`llm` call states its external tool or local-file requirement. Python is a separate process, not a Helix backend.
6. GUI dialogs/widgets are described as host-dependent, not as console features.
7. The result remains valid `.hlx` syntax and does not contain Python/C-like syntax such as `print(...)`, braces for blocks, semicolons, or `def`.
