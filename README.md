
<div align="center">بسم الله الرحمن الرحيم</div>

<div align="left">

# Dot-Zsh

An extremely opinionated set of Zsh scripts, app configs, and their setup that I rely on for general computing and web development on [macOS](https://www.apple.com/macos) with [Homebrew](https://brew.sh).

The repo is split into:

1. Environment setup (`.zsh_env`)
2. Inlined aliases (`.zsh_aliases`)
3. Functioned commands (`.zsh_functions`)
4. Full script files (`.zsh_scripts` -> `scripts/`)
5. Linked app configs (`configs/`)
6. Install manifests: the [`Brewfile`](Brewfile) for Homebrew, and [`configs/mise/config.toml`](configs/mise/config.toml) for mise's global runtimes (see [What Goes Where](#what-goes-where))


![My desktop: SketchyBar, yabai spaces and wallpaper](docs/desktop.jpg)

## Setup

1. Install the Xcode Command Line Tools and [Homebrew](https://brew.sh) (its installer adds `brew shellenv` to `~/.zprofile`):
   ```bash
   xcode-select --install
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```
2. Keep this repo at a stable path (example):
   ```bash
   git clone https://github.com/M4venry/dot-zsh ~/Code/dot-zsh
   ```
3. Install the Homebrew side (see [What Goes Where](#what-goes-where)):
   ```bash
   brew bundle --file ~/Code/dot-zsh/Brewfile
   ```
4. Install the standalone tools, which update themselves and are deliberately not in the Brewfile:
   ```bash
   curl https://mise.jdx.dev/install.sh | sh                          # mise -> ~/.local/bin/mise
   curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh     # rustup -> ~/.cargo, ~/.rustup
   ```
5. Source all command layers in your `~/.zshrc`:
   ```bash
   DOTZSH="$HOME/Code/dot-zsh"
   [ -f "$DOTZSH/.zsh_env" ] && source "$DOTZSH/.zsh_env"
   [ -f "$DOTZSH/.zsh_aliases" ] && source "$DOTZSH/.zsh_aliases"
   [ -f "$DOTZSH/.zsh_functions" ] && source "$DOTZSH/.zsh_functions"
   [ -f "$DOTZSH/.zsh_scripts" ] && source "$DOTZSH/.zsh_scripts"
   unset DOTZSH
   ```

   > [!CAUTION]
   > Watch out for the spacing needed for GitHub README when you copy!

6. Ensure script files are executable:
   ```bash
   chmod +x ~/Code/dot-zsh/scripts/*.sh
   ```
7. Symlink the app configs you want (see [Linked App Configs](#linked-app-configs-configs)), then install mise's global tools. Example (`mise`):
   ```bash
   # Back up an existing config first; skip the mv on a fresh machine.
   mv ~/.config/mise ~/.config/mise.before-dot-zsh
   ln -s "$HOME/Code/dot-zsh/configs/mise" ~/.config/mise
   mise install
   ```
8. If you commit to your copy, turn on the secret scan (see [Keeping Secrets Out](#keeping-secrets-out)):
   ```bash
   cd ~/Code/dot-zsh && mise install && git config core.hooksPath .githooks
   ```
9. Reload shell:
   ```bash
   source ~/.zshrc
   ```

### Shell Files Outside the Repo

A few home files stay out of the repo, because installers own them:

| File | Holds | Written by |
|---|---|---|
| `~/.zshrc` | The loader from step 5, nothing else | you |
| `~/.zprofile` | `eval "$(/opt/homebrew/bin/brew shellenv zsh)"`, plus OrbStack's `init.zsh` (which puts its completions on `fpath` before `compinit` runs) | Homebrew and OrbStack installers |
| `~/.zshenv` (and `~/.profile`, `~/.tcshrc`) | `. "$HOME/.cargo/env"`. It has to cover non-interactive shells too, so it can't live in `.zsh_env` | rustup installer |


## What Goes Where

The rule: **Homebrew** for what the whole Mac shares, **mise** for language runtimes and anything a project pins, and **standalone installers** for tools that update themselves.

| Where | What belongs there | Examples here |
|---|---|---|
| [`Brewfile`](Brewfile) | GUI apps (casks), fonts, everyday CLIs nobody pins per project, native libraries that builds link against, the window-manager stack | `ffmpeg`, `ripgrep`, `gh`, `llvm`, the PHP build libraries, `yabai`, OBS |
| mise global ([`configs/mise/config.toml`](configs/mise/config.toml)) | Language runtimes, and tools that must match one (the LSP servers via the `npm:` backend) | `node` 24, `php` 8.4, `python`, `pnpm`, `uv`, `intelephense` |
| mise per project (`.mise.toml` in each repo) | The exact versions a project builds with; inside the project they win over the globals and over Homebrew | `rust`, `java`, `just`, `actionlint`, `gitleaks`, `cargo:` tools |
| Standalone installers | Self-updating tools that own their own directories | `mise`, `rustup` |
| Language package managers | Global CLIs from one ecosystem | `uv tool` (`specify-cli`), `composer global` (Laravel installer) |

- A tool in both the Brewfile and a project's `.mise.toml` (`just`, `actionlint`) is fine: the Homebrew copy serves everywhere else, and the pinned one wins inside the project.
- Don't install runtimes through Homebrew (`node`, `php`, `python`). Homebrew's own `python3` is only there as a dependency of formulae like `ocrmypdf`; mise's comes first on `PATH`.
- Prefer a project's `.mise.toml` (`"cargo:<crate>" = "<version>"`) over `cargo install` for anything a project pins. mise then installs it on a new machine and keeps it on that version.
- [`update`](#system-1) keeps every layer current, and [`wholecleanup`](#system-1) prunes mise versions nothing uses anymore.

### Dependencies

- [`mise`](https://github.com/jdx/mise): runtime manager for `node`/`php`/`pnpm`/`python`/etc. Install via `curl https://mise.jdx.dev/install.sh | sh`, not Homebrew: Homebrew puts it somewhere other than the `~/.local/bin/mise` that `.zsh_env` activates.
- [`rustup`](https://rustup.rs): Rust toolchain manager. Install via `curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh`, not Homebrew. Rust itself is normally pinned per project as a mise tool (`rust = "<version>"` in the repo's `.mise.toml`), but mise's rust backend resolves through an existing rustup install, and rustup is still the fallback when mise isn't available. It owns `~/.cargo` + `~/.rustup` and appends `. "$HOME/.cargo/env"` to `~/.zshenv`.
- PHP: [verzly/mise-php](https://github.com/verzly/mise-php) compiles it from source, so [PIE](https://github.com/php/pie) can add `redis` and `imagick` (`configs/mise/config.toml`). The build links Homebrew libraries, all listed in the Brewfile so `brew bundle cleanup` never pulls one out from under PHP. When Homebrew moves to a new `icu4c@NN`, rebuild with `mise install --force php` and bump the `icu4c@NN` line in the Brewfile. Composer ships with it.
- Global Composer packages: `composer global require laravel/installer laravel/cloud-cli cyclonedx/cyclonedx-php-composer`. mise puts `~/.composer/vendor/bin` on `PATH` (`_.path` in `configs/mise/config.toml`).
- [`specify-cli`](https://github.com/github/spec-kit): Spec Kit's CLI, used by the Rust/Laravel workspaces' `.specify/` trees. A `uv` tool, not a project dependency: `uv tool install specify-cli`, which is the install Spec Kit's README documents. `update` upgrades it.
- [`sccache`](https://github.com/mozilla/sccache): shared Rust compile cache. `.zsh_env` exports `RUSTC_WRAPPER=sccache` only when the binary exists, so cargo never breaks without it; the Rust workspaces force `CARGO_INCREMENTAL=0`, which is exactly the case sccache helps.
- Language servers for TypeScript, PHP, and Rust development: `typescript-language-server`, `typescript`, and `intelephense` are mise global tools (`npm:` backend in `configs/mise/config.toml`), not Homebrew; `rust-analyzer` comes with rustup.
- [`just`](https://just.systems): command runner for the `Justfile` recipes Rust/Node workspaces use (`just build`, `just test`, `just lint`). In the Brewfile, and pinned by the projects' `.mise.toml`. Don't `cargo install` it, or you end up with a third copy in `~/.cargo/bin`.
- [`cmake`](https://cmake.org) + [`ninja`](https://ninja-build.org): native build toolchain for Rust/Tauri workspaces that compile C/C++ dependencies.
- [`actionlint`](https://github.com/rhysd/actionlint): static analysis for GitHub Actions workflows.
- [`nasm`](https://www.nasm.us): assembler some Rust crates' build scripts need.
- Windows cross-builds (NSIS installers from macOS): [`llvm`](https://llvm.org) (`clang-cl`, `llvm-rc`, `llvm-ar`), [`lld`](https://lld.llvm.org) (`lld-link`), and [`makensis`](https://nsis.sourceforge.io), driven by [`cargo-xwin`](https://github.com/rust-cross/cargo-xwin), a cargo tool rather than a formula (`cargo install --locked --version 0.23.1 cargo-xwin`, the version the workspace's build docs pin). Homebrew keeps `llvm` off `PATH` so Apple's clang stays the default; build scripts prepend `brew --prefix llvm` themselves.
- [`llama.cpp`](https://github.com/ggml-org/llama.cpp): local model provider (`llama-server`, `llama-cli`).
- [`omlx`](https://github.com/jundot/omlx): LLM inference server for Apple Silicon.
- [`rtk`](https://github.com/rtk-ai/rtk): condenses command output for coding agents.
- [`ocrmypdf`](https://ocrmypdf.readthedocs.io) + [`tesseract`](https://github.com/tesseract-ocr/tesseract): OCR tooling for PDF fixtures and comparisons.
- [`flyctl`](https://fly.io/docs/flyctl/): Fly.io deploys.
- [`ffmpeg`](https://ffmpeg.org): powers the `vid-*` scripts.
- `aria2`: powers `download`.
- [Satsuma](https://github.com/justindurazzo/satsuma)'s converters: `ffmpeg`, `imagemagick`, `pandoc`, `poppler`, `ghostscript`, `librsvg`, `sevenzip`, and LibreOffice (only for Office files).
- Everyday CLI tooling for the shell and coding agents: `ripgrep`, `fd`, `jq`, `yq`, `fzf`, `bat`, `git-delta`, `lazygit`, `gh`, `shellcheck`, `shfmt`, `tmux`, `direnv`, `watch`, `flock`, `git-lfs`.
- `python3` + `openpyxl`: for `unicode-csv` (auto-installs `openpyxl`).
- [`OrbStack`](https://orbstack.dev/): Docker engine and Compose runtime for the Harnesser and sightmark Docker setups.
- [`imagemagick`](https://imagemagick.org): native library used when the mise PHP source build installs `imagick/imagick` through PIE.
- Window manager stack (install docs): [Karabiner-Elements](https://github.com/pqrs-org/Karabiner-Elements), [yabai](https://github.com/asmvik/yabai/wiki/Installing-yabai-(latest-release)), [skhd](https://github.com/asmvik/skhd), [SketchyBar](https://github.com/FelixKratz/SketchyBar), [Hammerspoon](https://www.hammerspoon.org) (SketchyBar requirement). Fonts/icons: Hack Nerd Font, SF Symbols.

> [!NOTE]
> `scripts/*.sh` keep `#!/usr/bin/env bash` shebangs and run fine on macOS's stock bash 3.2 — they're separate processes, unaffected by your login shell.


## 0) Environment Setup (`.zsh_env`)

Sourced first — activates tool managers, sets env vars the other layers may need.

- `mise activate zsh`, which also puts `~/.composer/vendor/bin` on `PATH` for global Composer tools (`_.path` in `configs/mise/config.toml`).
- `~/.local/bin` prepended to `PATH`, where standalone installers put tools such as `mise`.
- `RUSTC_WRAPPER=sccache`, only when `sccache` is installed.
- `HOMEBREW_NO_UPGRADE_AUTO_UPDATES_CASKS=1`, so `brew upgrade` leaves self-updating apps to update themselves.
- `compinit` (loads completions, including OrbStack's, added to `fpath` by `~/.zprofile`).


## 1) Inlined Aliases (`.zsh_aliases`)

Direct aliases, no function wrapper.

### System

- `logout`: logs out via `osascript`.
- `reboot`: confirms, then `sudo reboot`.

### Git

- `oops`: pull current branch with rebase from `origin/<current-branch>`.
- `chest`: stash including untracked files (`git stash push -u`).
- `grit`: merge `origin/dev` using `-X theirs` strategy option.
- `maiv`: hard reset to `origin/main` then force-push with lease.
- `nometa`: disable executable-bit tracking (`core.fileMode false`).

</div>

> [!WARNING]
> `maiv` is destructive (`git reset --hard` + force push). Use only to intentionally discard local divergence.

<div align="left">

## 2) Functioned Commands (`.zsh_functions`)

Real shell functions for argument-aware or multi-step behavior.

### System

- `own [path]`: recursive `chown` to your user and primary group (`staff` on macOS), defaulting to the current directory.
- `shutdown [args...]`: confirms, then `sudo shutdown "$@"`.
- `update`: Homebrew update/upgrade/cleanup (formulae and casks; self-updating apps are left to themselves), then `mise self-update` and `mise upgrade` of the global tools within their config pins, then `uv tool upgrade --all`, then `softwareupdate --list`.
- `wholecleanup`: empties Trash, cleans Homebrew/npm/pnpm caches, removes mise tool versions that no global or tracked project config uses (`mise prune`), clears Helium browser cache, deletes leftover installers in `~/Downloads`. Prints disk usage before/after.

### Git

- `girm <path...>`: `git rm -r --cached` for tracked file/dir untracking.
- `oopsie [branch]`: rebases the current branch onto its `origin` copy, then onto `origin/<branch>` when one is given (`oopsie main`), then force-pushes with lease.

</div>

> [!TIP]
> Use `oops` when your push is rejected because the remote branch moved. Use `oopsie main` when your branch is stale against `main` and needs a clean rebase before a PR — it rewrites history, so avoid it on shared branches.

<div align="left">

### Tools

- `download <url...>`: `aria2c` with aggressive segmented download flags.


## 3) Full Script Files (`.zsh_scripts` -> `scripts/*.sh`)

Aliases to standalone scripts, resolved relative to `.zsh_scripts`, so the checkout can live anywhere.

### Arabic

- `aranum`: convert Western digits <-> Arabic-Indic digits.
  - Example: `aranum 1234` -> `١٢٣٤`
- `arastrip`: removes harakat/combining marks and normalizes `ٱ` to `ا`.
  - Example: `arastrip "أَيُّ سَمَاءٍ تُظِلُّنِي، أَوْ أَيُّ أَرْضٍ تُقِلُّنِي، إِنْ أَنَا قُلْتُ فِي كِتابِ اللَّهِ مَا لَا أَعْلَمُ؟"` -> `أي سماء تظلني، أو أي أرض تقلني، إن أنا قلت في كتاب الله ما لا أعلم؟`

### Media (FFmpeg)

- `vid-combine <file1..|list.txt> <output.mp4>`: concatenates clips with timestamp normalization.
- `vid-compress [-1080|-720] [-lq] <input> [output]`: H.265 compression with optional downscale and lower quality mode.
- `vid-eq-audio <input> [output]`: denoise/EQ/loudness-normalized audio track.
- `vid-extract-audio <input> [start] [end] [output.mp3]`: extracts audio (supports flexible timestamps).
- `vid-extract-video <input> [start] [end] [output.mp4]`: extracts video segment with re-encode.
- `vid-pic <file|dir> [output_dir]`: robust thumbnail generator with fallback strategies.
- `vid-trim <input> [start] [end] [output]`: trims with inclusive end handling and safe output flags.

### Utilities

- `unicode-csv <folder|file.csv>`: CSV -> XLSX converter (auto-detects encoding/delimiter, RTL sheet formatting).
- `anyurl <url>`: strips protocol, `www.`, and trailing slash.


## Linked App Configs (`configs/`)

Real config files for a few apps live under `configs/`; their actual system paths are replaced with symlinks pointing back here, so this repo stays the single source of truth. Apps whose config directory only holds harmless local cruft (backups, caches) get the **whole folder** symlinked, with that cruft gitignored. Apps whose directory holds live credentials or session data get only specific non-secret files linked, so that data never enters the repo at all.

| App | Install | Symlinked as |
|---|---|---|
| [Karabiner-Elements](https://github.com/pqrs-org/Karabiner-Elements) | in Brewfile | `~/.config/karabiner` -> `configs/karabiner` |
| [yabai](https://github.com/asmvik/yabai) | in Brewfile | `~/.config/yabai` -> `configs/yabai` |
| [skhd](https://github.com/asmvik/skhd) | in Brewfile | `~/.skhdrc` -> `configs/skhd/skhdrc` |
| [SketchyBar](https://github.com/FelixKratz/SketchyBar) | in Brewfile | `~/.config/sketchybar` -> `configs/sketchybar` |
| [mise](https://github.com/jdx/mise) | `curl https://mise.jdx.dev/install.sh \| sh` (not in Brewfile) | `~/.config/mise` -> `configs/mise` |
| [Git](https://git-scm.com) | ships with Xcode Command Line Tools | `~/.gitconfig` -> `configs/git/gitconfig`, `~/.config/git/ignore` -> `configs/git/ignore` |
| [Hammerspoon](https://www.hammerspoon.org) | in Brewfile | `~/.hammerspoon/init.lua`, `sketchybar-scroll.lua`, `terminal-image-paste.lua`, `palmier-scroll-zoom.lua` and `palmier-unlink.lua` only |
| [Macshot](https://github.com/sw33tLie/macshot) | in Brewfile | `~/Library/LaunchAgents/local.macshot.plist` -> `configs/macshot/local.macshot.plist` (reopens it if it closes) |
| [OBS](https://obsproject.com/) | in Brewfile | `~/Library/Application Support/obs-studio` -> `configs/obs` (only scenes, profiles, and `user.ini` are tracked) |
| [Agent skills](https://github.com/vercel-labs/skills) | `npx skills` | `~/.agents/.skill-lock.json` -> `configs/agents/skill-lock.json` |
| [Claude Code](https://claude.com/claude-code) | `curl -fsSL https://claude.ai/install.sh \| bash` (not in Brewfile) | only the files listed below are linked; `configs/claude/sync.sh` links the shared skills |

Claude Code is the only agent harness this setup installs and configures. Only files that can never hold a credential are shared, and they are listed by name (`.gitignore` ignores everything else in `configs/claude/` and `configs/orca/`):

- `configs/claude/`: `keybindings.json`, `CLAUDE.md`, `RTK.md`, `statusline-command.sh` and `themes/orca.json`, each symlinked back into `~/.claude`; `sync.sh` links the shared skills from `~/.agents/skills`.
- `configs/orca/keybindings.json` -> `~/.orca/keybindings.json` (Orca re-reads it only after Settings -> Shortcuts -> Reload from disk).

Never shared, even as `${NAME}` references: `~/.claude/settings.json` (Orca writes hook tokens into it), `~/.claude.json` (accounts, MCP servers and their tokens), MCP definitions of any kind, and `~/.zsh_secrets`. Also installed, not tracked: [rtk](https://github.com/rtk-ai/rtk) via `rtk init -g --auto-patch`.

These aren't symlinks, because macOS's preferences system replaces linked plists:

- **AltTab**: `configs/alt-tab/sync.sh export` saves its settings to `configs/alt-tab/settings.plist`; `sync.sh import` applies them (quits and relaunches AltTab).
- **Macshot**: `configs/macshot/settings.sh` applies its shortcuts and capture preferences (quits and reopens it).
- **Hush**: `configs/hush/settings.sh` sets the apps it must never quit (quits and reopens it).
- **macOS system settings**: `configs/macos/defaults.sh` applies the Dock, Spaces, Stage Manager, menu bar, trackpad, and Finder settings the window-manager setup expects. It also lists the manual steps (SIP, permissions).

To adopt a new machine: install the app, back up its existing file/dir, then symlink the matching `configs/<app>/` path into place. Do not move an existing config over the copy tracked in this repo.

`terminal-image-paste.lua` lets <kbd>Cmd</kbd>+<kbd>V</kbd> (and so <kbd>Fn</kbd>+<kbd>V</kbd>) paste a clipboard image into CLIs such as Claude Code: in Terminal, iTerm2 and kitty it sends <kbd>Ctrl</kbd>+<kbd>V</kbd> when the clipboard holds an image and no text.

`palmier-scroll-zoom.lua` makes <kbd>Cmd</kbd>+scroll zoom the Palmier Pro timeline.

`palmier-unlink.lua` makes the <kbd>`</kbd> key always unlink the selected clips in Palmier Pro (Karabiner turns that key into <kbd>F17</kbd> there). <kbd>§</kbd> maximizes the panel instead.

The window-manager setup uses a locally patched SketchyBar for selective
click-through and native workspace highlighting. See
[window-management setup, verification, and rollback](configs/WINDOW-MANAGEMENT.md).

### Keeping Secrets Out

Because the configs are symlinked, apps write straight into this repo, so a credential can end up in a tracked file without anyone typing it. Three guards:

- **Only pick files, never credential folders.** These stay local and are never linked: `~/.config/gh/hosts.yml`, `~/.config/raycast/config.json`, `~/.composer/auth.json`, `~/.docker/config.json`, `~/.fly/`, `~/.ssh/`, Claude Code's `~/.claude.json` (OAuth account, MCP tokens), MCP server definitions, `~/.claude/.credentials.json`, `~/.claude/settings.local.json`, `~/.claude/projects/` and `~/.claude/history.jsonl` (transcripts), `~/.zsh_secrets`, and OBS's `plugin_config/` (the obs-websocket password) and `service.json` (stream keys).
- **`.gitignore` safety nets** for credential-shaped names (`auth.json`, `*token*`, `*secret*`, `*credential*`, `hosts.yml`, `.env*`, `.claude.json`, `.mcp.json`, `settings.local.json`, `.zsh_secrets`, `*.pem`, `*.key`, `*.p8`, `*.p12`, SSH keys), plus the `*.bak` copies that apps leave next to a linked file.
- **A [gitleaks](https://github.com/gitleaks/gitleaks) pre-commit hook** (`.githooks/pre-commit`, gitleaks pinned in the repo's `mise.toml`, rules in `.gitleaks.toml`) that scans every staged change and blocks the commit if the scanner is unavailable. On top of gitleaks' defaults it rejects a literal `apiKey`, a `Bearer` token in a header, a literal secret in an MCP `env`/`headers` block, and `user:password@` inside a URL. Use `${NAME}` references and keep the value in `~/.zsh_secrets`. Turn it on once per clone with `git config core.hooksPath .githooks`.

## macOS App Stack

The rest of my opinionated macOS setup. Everything is in the Brewfile except Orca, Hush, Claude Code, Caesium, Scrawl, Satsuma, and DiskTree, which have no Homebrew cask (the Brewfile lists where to get them). Apps I uninstalled only to free disk space are parked in [ARCHIVE.md](ARCHIVE.md).

### Essentials

- [Karabiner-Elements](https://github.com/pqrs-org/Karabiner-Elements)
- [yabai](https://github.com/asmvik/yabai)
- [SketchyBar](https://github.com/FelixKratz/SketchyBar)
- [Hammerspoon](https://www.hammerspoon.org)
- [Raycast](https://raycast.com/)
- [AltTab](https://alt-tab.app/)
- [DiskTree](https://github.com/tobi/disktree)
- [Hush](https://github.com/jspw/Hush)
- [Caffeine](https://intelliscapesolutions.com/apps/caffeine)
- [Macshot](https://github.com/sw33tLie/macshot)
- [Tailscale](https://tailscale.com/)
- [Proton VPN](https://protonvpn.com/)
- [Sloth](https://sveinbjorn.org/sloth)
- [Helium](https://helium.computer/)
- [FFmpeg](https://ffmpeg.org)
- [Claude Code](https://claude.com/claude-code)
- [Orca](https://github.com/stablyai/orca)
- [Onlook](https://onlook.com/)
- [Palmier Pro](https://www.palmier.io/): video editor built for AI

<kbd>Option</kbd>+<kbd>1</kbd> to <kbd>4</kbd> open Helium, Orca, Onlook and Palmier Pro, matching the four SketchyBar launcher buttons.

### Productivity

- [Telegram](https://telegram.org)
- [Proton Drive](https://proton.me/drive)
- [OBS](https://obsproject.com/)
- [Audacity](https://www.audacityteam.org/)
- [Scrawl](https://scrawl.kitlangton.com)
- [HandBrake](https://handbrake.fr/)
- [MacPacker](https://macpacker.app/)
- [IINA](https://iina.io/)
- [Satsuma](https://github.com/justindurazzo/satsuma): right-click file converter, by Justin Durazzo, a macOS port of [Mandarina](https://github.com/JorgeFTS/Mandarina) by JorgeFTS
- [PhotoCraft](https://getartcraft.com/apps/photocraft)
- [Caesium Image Compressor](https://saerasoft.com/caesium)
- [RustDesk](https://rustdesk.com/)

### Raycast Extensions

- Adhan Time
- Hijri Converter
- Change Case
- Google Translate
- Lorem Ipsum
- Ruler
- Color Picker
- Image Modification
- QR Code Scanner
- Brew
- Kill Process

### Development

- [mise](https://github.com/jdx/mise)
- [OrbStack](https://orbstack.dev/)
- [TablePlus](https://tableplus.com/)
- [Safari](https://developer.apple.com/safari/)
- [Firefox](https://www.mozilla.org/firefox/)

</div>

<br>
<div align="center">والحمد لله رب العالمين</div>
