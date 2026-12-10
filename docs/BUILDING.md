# Building Helix 0.11.1_echo

## Linux

The Linux runtime is assembled from NASM x86-64 source and linked with the system C runtime. The GTK3 runner is a native host for the same engine.

Install NASM, GCC, Make, GTK3 development files, and the GUI test utilities (`xvfb`, `xdotool`). On Debian/Ubuntu-family systems, the build dependencies are available from the distribution repositories. Then run:

```bash
make linux
make test
make gui-test
```

`make test` runs language, overflow, parser, inline-test, file, module, bridge, assertion, dialog-fallback, and mocked llama.cpp tests. It does not download or execute a real GGUF model. `make gui-test` exercises the native app shell, button events, Enter input, and a GTK Yes/No dialog under Xvfb. Python tests use a mock executable; the Telegram example needs an installed Python 3 interpreter and an environment token.

`make appimage` builds `dist/Helix-0.11.1_echo-x86_64.AppImage`. It uses the previous Helix AppImage as a GTK dependency template and downloads the official `appimagetool` release into the user's cache when no local `appimagetool` is available. To select another compatible template or packager, set `HELIX_APPIMAGE_BASE` or `APPIMAGETOOL`.

## Windows x64

Install NASM, MinGW-w64 x86-64, and NSIS 3. Then run:

```bash
make windows
make installer
```

The installer output is `dist/Helix-Setup-0.11.1_echo-x64.exe`. It requests administrator approval through Windows UAC and installs the runtime, native runner, English documentation, examples, Python bot sample and `.hlx` file association into Program Files. The Windows build is cross-compiled in this environment; the graphical program and installer still need a real Windows smoke test.

## External GGUF runtime

Helix does not bundle llama.cpp or model weights. A local `llama-cli`/`llama-cli.exe` or unified `llama`/`llama.exe` installation must be available on `PATH` for the `llm` command. See [GGUF Models in Helix](GGUF.md) for the API and official upstream references.

## AppImage references

The Linux package is assembled from an AppDir by the official [AppImage appimagetool](https://github.com/AppImage/appimagetool). The AppImage project documents that the runtime launches the AppDir entry point and mounts its embedded filesystem image.
