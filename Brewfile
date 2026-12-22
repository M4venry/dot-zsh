# Required for the scripts in this repo.
brew "ffmpeg" # vid-combine, vid-compress, vid-eq-audio, vid-extract-*, vid-pic, vid-trim
brew "aria2"  # download()

# Core CLI tools — useful to both the shell scripts and coding agents.
brew "flock"     # process locking for concurrent event-driven scripts
brew "ripgrep"   # fast repository-wide search
brew "fd"        # fast, agent-friendly file discovery
brew "jq"        # JSON inspection and scripting
brew "yq"        # YAML/XML/CSV inspection and scripting
brew "fzf"       # interactive file/history selection
brew "bat"       # readable source and diff previews
brew "watch"     # lightweight polling while monitoring commands
brew "direnv"    # per-project environment loading
brew "gh"        # GitHub issues, pull requests, and Actions from the CLI
brew "git-lfs"   # large-file support for repositories that require it
brew "git-delta" # readable side-by-side Git diffs
brew "lazygit"   # interactive Git status, history, and staging
brew "shellcheck" # static analysis for the repo's Bash scripts
brew "shfmt"      # consistent shell formatting
brew "tmux"       # persistent terminals for long-running agents and tests
brew "just"       # command runner for Justfile-based projects (Rust/Node workspaces)
brew "actionlint" # static analysis for GitHub Actions workflows

# Native build toolchain — needed by Rust/Tauri workspaces that compile C/C++ deps.
brew "cmake" # https://cmake.org
brew "ninja" # https://ninja-build.org
brew "sccache" # shared Rust compile cache; .zsh_env exports RUSTC_WRAPPER when present (workspaces force CARGO_INCREMENTAL=0)
brew "nasm"    # assembler some Rust crates' build scripts need

# Windows cross-builds from macOS (NSIS installers via cargo-xwin). cargo-xwin itself is a cargo
# tool (`cargo install --locked cargo-xwin`), not a formula. Build scripts put `brew --prefix llvm`
# on PATH themselves; Homebrew keeps it off PATH so Apple's clang stays the default compiler.
brew "llvm"     # clang-cl, llvm-rc, llvm-ar, llvm-ranlib
brew "lld"      # lld-link
brew "makensis" # NSIS installer compiler

# Local AI, OCR, and deployment tooling used by the Rust/Laravel workspaces.
brew "llama.cpp" # local model provider (llama-server / llama-cli)
brew "ocrmypdf"  # OCR'd PDF fixtures and comparisons
brew "tesseract" # OCR engine (also an ocrmypdf dependency)
brew "flyctl"    # Fly.io deploys

# mise (https://github.com/jdx/mise) is NOT installed via this Brewfile — .zsh_env
# hardcodes ~/.local/bin/mise, which is where the standalone installer puts it
# (`curl https://mise.jdx.dev/install.sh | sh`), not where Homebrew would.

# rustup (https://rustup.rs) is NOT installed via this Brewfile either. Rust itself is
# normally a mise tool now (`rust = "<version>"` in a project's .mise.toml), but mise's
# rust backend resolves through an existing rustup install, and rustup stays the
# documented fallback when mise is unavailable. Install with
# `curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh`; it owns
# ~/.cargo + ~/.rustup and adds `. "$HOME/.cargo/env"` to ~/.zshenv.

# Window manager / bar / hotkeys — configs live under configs/, symlinked from ~/.config (see README).
tap "asmvik/formulae" # yabai/skhd maintainership moved here from koekeishiya
brew "yabai"           # https://github.com/asmvik/yabai
brew "skhd"            # https://github.com/asmvik/skhd
tap "FelixKratz/formulae"
brew "sketchybar"      # https://github.com/FelixKratz/SketchyBar
cask "font-hack-nerd-font" # sketchybar icons
cask "sf-symbols"          # sketchybar icons
cask "karabiner-elements" # https://github.com/pqrs-org/Karabiner-Elements
cask "hammerspoon" # https://www.hammerspoon.org — sketchybar requirement

cask "orbstack" # Docker engine and Compose runtime (Harnesser, sightmark)
brew "imagemagick" # Native library required by mise PHP's imagick/imagick PIE extension

# PHP source build — the mise PHP plugin (verzly/mise-php, configs/mise/config.toml) compiles PHP
# from source so PIE can add redis/imagick, linking against these Homebrew libraries (the plugin's
# own macOS list, plus what `otool -L` shows the installed build actually links). Listed here so
# `brew bundle cleanup` never removes them out from under PHP: a removed one breaks the extension
# that links it (libsodium -> sodium, icu4c -> intl, gmp -> gmp, oniguruma -> mbstring, ...).
brew "autoconf"
brew "bison"
brew "re2c"
brew "pkgconf"
brew "openssl@3"
brew "icu4c@78" # the ICU the current PHP build links; bump after `mise install --force php` picks a newer one
brew "oniguruma"
brew "readline"
brew "sqlite"
brew "gettext"
brew "krb5"
brew "gmp"
brew "libsodium"
brew "libiconv"
brew "libzip"
brew "libpq"
brew "libxml2"
brew "zlib"
brew "bzip2"
brew "curl"
brew "gd"
brew "freetype"
brew "jpeg"
brew "libpng"
brew "webp"
brew "libedit"

# Raycast extensions that need a CLI behind them (see README #raycast-extensions).
brew "mole" # Raycast "Mole" extension

# Satsuma's converters (https://github.com/justindurazzo/satsuma, Finder right-click file converter).
# It also uses ffmpeg and imagemagick, listed above. LibreOffice is only for Office files.
brew "pandoc"      # documents
brew "poppler"     # PDF
brew "ghostscript" # PDF
brew "librsvg"     # SVG
brew "sevenzip"    # RAR and 7z archives
cask "libreoffice" # Word, Excel, PowerPoint

# Local AI and agent tooling from third-party taps.
tap "jundot/omlx", "https://github.com/jundot/omlx"
brew "jundot/omlx/omlx" # LLM inference server for Apple Silicon
tap "rtk-ai/tap"
brew "rtk-ai/tap/rtk-oss" # command output filter for coding agents (then: rtk init -g --auto-patch)

# Apps (see README #macos-app-stack). Settings for the starred ones live under configs/.
cask "alt-tab"        # * window switcher; configs/alt-tab
cask "raycast"        # launcher
cask "caffeine"       # keep-awake toggle
cask "macshot"        # screenshots
cask "sloth"          # open files/ports per process
cask "helium-browser" # main browser
cask "firefox"
cask "tailscale-app"  # standalone (non-App Store) Tailscale
cask "telegram-desktop"
cask "proton-drive"
cask "localsend"
cask "rustdesk"
cask "obs"            # * screen recording; configs/obs
cask "audacity"       # audio editing
cask "macpacker"      # archive manager
cask "handbrake-app"
cask "vlc"
cask "pdfsam-basic"   # split/merge/rotate PDFs
cask "photocraft"     # image editor
cask "tableplus"      # database GUI
cask "onlook"         # visual editor for React apps
cask "palmier-pro"    # video editor built for AI; Option+4 and the fourth SketchyBar button
# No Homebrew casks (the `orca` and `hush` casks are different apps). Install from upstream:
#   Orca      https://github.com/stablyai/orca/releases
#   Hush      https://github.com/jspw/Hush/releases
#   Claude Code  https://claude.com/claude-code (agent harness; `curl -fsSL https://claude.ai/install.sh | bash`)
#   Caesium   https://saerasoft.com/caesium (image compressor)
#   ClipRelay https://cliprelay.org (Android <-> Mac clipboard over Bluetooth)
#   Scrawl    https://scrawl.kitlangton.com (screen recordings for AI agents)
#   Satsuma   https://github.com/justindurazzo/satsuma/releases (open the DMG, run `bash "Install Satsuma.command"`)
