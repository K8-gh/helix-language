# Helix 0.11.1_echo — Beginner's Guide

Helix source files end in `.hlx`. Write Helix statements directly; the runtime is an x86-64 assembly interpreter, not Python. The first line of every program selects where it runs.

## 1. Create and run a program

Create `hello.hlx`:

```helix
helix console
pulse "Hello, world!"
pulse 6 * 7
```

The first line is required. `pulse` prints text or an integer expression. Use the Linux runtime or the Windows Helix runner to open the file. The runtime also supports:

```bash
helix --help
helix --version
```

Choose one header:

- `helix console` — standard Helix runner.
- `helix console helix` — same runner, named explicitly.
- `helix console windows` — the real Windows system console; Windows only.
- `helix console linux` — the system Linux terminal; Linux only.
- `helix app` — a separate native graphical application window.

A mode unavailable on the current operating system reports an error. The Windows and Linux hosts run the same language features but use different native UI toolkits.

## 2. Cells, arithmetic and output

A `cell` stores a signed 64-bit integer. Create it with `:=`, then assign a new value with `=` or `:=`:

```helix
helix console
cell width := 8
cell height := 5
cell area := width * height
pulse "Area:"
pulse area
area = area + 2
pulse area
```

The arithmetic operators are `+`, `-`, `*`, `/` and `%`. Comparisons include `==`, `!=`, `<`, `<=`, `>` and `>=`. Division uses integer arithmetic. Division by zero is an error.

## 3. Decisions and loops

Close each `if` or `while` block with `end`. `else` is optional. The language accepts `true` and `false`; zero is false and any nonzero integer is true.

```helix
helix console
cell number := 7
if number % 2 == 0
    pulse "even"
else
    pulse "odd"
end

cell count := 1
while count <= 3
    pulse count
    count := count + 1
end

cell sum := 0
for n := 1; n <= 5; n := n + 1
    sum := sum + n
end
assert sum == 15
```

The `for` header contains an initializer, a condition, and an update assignment separated by semicolons. The initializer runs once; the update runs after each completed body, before the next condition check. `break` exits the nearest `while` or `for`; `continue` starts its next iteration (including the `for` update).

An `assert` checks that an expression is true. The program continues on success. On failure it prints an error and exits with status 1:

```helix
helix console
cell answer := 6 * 7
assert answer == 42
```

Named test blocks keep checks next to the program logic:

```helix
cell score := 93
test score_bounds
assert score >= 0
assert score <= 100
endtest
```

Run `helix --test program.hlx` to run the whole program and activate its test blocks. A normal run skips their contents. Each successful test block restores the variable table to the state it had when the block began. A failed assertion exits with status 1. Blocks must be top-level, cannot be nested, and cannot use `spawn`, `append`, `read`, `remove`, `sense`, dialogs, `llm`, or language bridges while testing. This does not undo external effects produced by ordinary program code before a test block.

## 4. Input

`sense` reads a numeric value into a cell. In the GUI runner, type the number and press Enter. In a native app, the value comes from its input field unless a button event is waiting.

```helix
helix console
pulse "Enter an integer:"
sense value
pulse value * value
```

## 5. Files and projects

`spawn dir` creates a directory. `spawn file` creates a new file but will not overwrite one that already exists. `append file` adds text, `read file` displays a text file, and `remove file` deletes it. Paths may be relative to the current working directory.

Numeric cells can be placed inside `{braces}` in file-operation arguments:

```helix
helix console
cell run_id := 3
spawn dir "logs_{run_id}" .
spawn file "run_{run_id}.txt" "logs_{run_id}" "Started\n"
append file "logs_{run_id}/run_{run_id}.txt" "Completed\n"
read file "logs_{run_id}/run_{run_id}.txt"
```

For a larger script split across files, run another `.hlx` file with `bridge helix`:

```helix
# main.hlx
helix console
bridge helix "modules/report.hlx"
pulse "Returned from the child script"
```

`modules/report.hlx` needs its own header, for example `helix console`. It executes in a separate process. Cells are not shared with the calling script. In the GUI runner, relative module paths start from the directory containing the selected main file; from a command-line process they start from its working directory.

## 6. Graphical apps and dialogs

Start with a header and declare native controls before ordinary statements:

```helix
helix app
app title "Counter"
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

Clicking a button supplies its numeric ID to the next `sense`. Up to six buttons are supported. `app input` explicitly preserves the numeric input field beside declared buttons. This is a small native-control API, not a full GUI framework.

Use a dialog for an informational message or a Yes/No question:

```helix
helix app
cell accepted := 0
dialog "Saved" "The file is ready."
dialog accepted "Continue?" "Do you want to continue?"
if accepted == 1
    pulse "Yes"
else
    pulse "No"
end
```

The first form has an OK button. The result form stores `1` for Yes or `0` for No. On Windows the host uses the system MessageBox API; on Linux it uses GTK. Without a graphical app host, the command displays a non-blocking warning and stores `0`.

## 7. Bridges to installed tools

Helix can open or execute external files through the system tools:

```helix
helix console
bridge html "web/index.html"
bridge css "web/style.css"
bridge js "scripts/task.js"
bridge python "scripts/bot.py"
bridge c "native/hello.c"
bridge cpp "native/hello.cpp"
```

HTML and CSS open in the program associated with that file type. JavaScript needs Node.js. Python needs `python3` on Linux or `python.exe` on Windows. C and C++ need installed `cc`/`gcc` and `c++`/`g++`. Helix does not download these programs. The runtime passes the source path directly as a process argument; Python does not execute `.hlx` or replace the NASM runtime. A bridge runs code with your normal account permissions, so use only trusted files.

The repository includes `examples/telegram_echo_bot.hlx` and `examples/telegram_echo_bot.py`. The Python script uses the standard library. Set `HELIX_TELEGRAM_TOKEN` in your environment before launching it. Do not put a bot token in a committed source file.

## 8. Local GGUF models

The `llm` command runs an existing local GGUF model through llama.cpp:

```helix
helix console
llm "models/instruct.Q4_K_M.gguf" "Summarize this sentence: Helix is an experimental language." 128
```

Install llama.cpp separately and ensure `llama-cli` or `llama` is available on `PATH`. The final number sets the maximum generated tokens; it defaults to 128 and must be from 1 to 8192. Helix does not download model files, bundle llama.cpp, set GPU offload, or return the generated text to a cell. A missing model/tool or invalid token limit ends the program with an error. Read [GGUF Models in Helix](docs/GGUF.md) for details.

## 9. Hardware and built-ins

Numeric built-ins cover common math, time, random values and system queries. For example:

```helix
helix console
pulse cpu_count()
pulse memory_total_mb()
pulse memory_available_mb()
pulse gpu_count()
pulse time_ms()
pulse random(1, 100)
```

`gpu_count()` only enumerates adapters. It does not expose GPU compute or VRAM management. Resource limits apply only when explicitly requested; otherwise the operating system manages the process.

## 10. Learn by running the examples

The `examples/` directory includes a first program, a numeric input window, a button counter, file operations, a GGUF invocation template and a Python bot. The GGUF example needs a model and llama.cpp before it can run. The project is still experimental and does not yet provide user-defined functions, arrays, string cells, floating-point values, `for` loops, exceptions, or a full import system.
