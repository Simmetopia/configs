# configs

Personal Linux Wayland dotfiles managed with GNU `stow`.

This repository also serves as a **setup profile for coding and configuration agents**: when asked to configure a new tool (for example `superfile`, `yazi`, `bat`, etc.), read [Agent Setup & Preferences Profile](#agent-setup--preferences-profile) and [Rules for Agents](#rules-for-agents) first.

---

## Overview & Repo Layout

Everything under [`configs/`](configs/) mirrors `$HOME` and is symlinked via GNU `stow configs` (so `configs/.config/<tool>` → `~/.config/<tool>`).

### Core Stack

| Tool | Path | Notes |
| --- | --- | --- |
| **Hyprland** | [`configs/.config/hypr/`](configs/.config/hypr/) | Hyprland 0.55+ native Lua config (`hyprland.lua` + `monitors.lua`, `keybinds.lua`, `startup.lua`, `windowrules.lua`, `urgent.lua`, `presentation.lua`, `wallpapers.lua`), plus `hyprlock.conf` and `hypridle.conf`. |
| **Neovim** | [`configs/.config/nvim/`](configs/.config/nvim/) | Neovim 0.12+ using native `vim.pack` (`init.lua`, `lua/globals.lua`, `lua/keybinds.lua`, `plugin/*.lua`, `snippets/`), `oil.nvim`, `fzf-lua`, `blink.cmp`, `mini.nvim`, and custom Pi AI integration (`lua/ai/`). |
| **Foot** | [`configs/.config/foot/`](configs/.config/foot/) | Primary Wayland terminal, daemonized via `foot --server` and launched with `footclient`. |
| **Kitty** | [`configs/.config/kitty/`](configs/.config/kitty/) | Secondary terminal aligned to Catppuccin Mocha + FiraCode Nerd Font. |
| **Fish** | [`configs/.config/fish/`](configs/.config/fish/) | Primary shell (`config.fish`, `aliases.fish`, `functions/`). |
| **Starship** | *(out-of-the-box)* | Initialized in `fish/config.fish` (`starship init fish \| source`) with built-in defaults (no `starship.toml`). |

### Companions & Extras

| Tool / Dir | Path | Notes |
| --- | --- | --- |
| **Zellij** | [`configs/.config/zellij/`](configs/.config/zellij/) | Terminal multiplexer in `default_mode "locked"`, Catppuccin Mocha theme. |
| **Waybar** | [`configs/.config/waybar/`](configs/.config/waybar/) | Top bar (`config.jsonc`, `style.css`, `scripts/`). |
| **Mako** | [`configs/.config/mako/`](configs/.config/mako/) | Minimal Wayland notification daemon. |
| **Mise** | [`configs/.config/mise/`](configs/.config/mise/) | Runtime/tool version manager (`node`, `pnpm`, `rust`, `elixir`, `erlang`, `zoxide`, `usage`). |
| **Lazygit** | [`configs/.config/lazygit/`](configs/.config/lazygit/) | Git TUI (uses defaults; launched via `<leader>lg` in Neovim). |
| **TLP Profiles** | [`configs/.config/tlp-profiles/`](configs/.config/tlp-profiles/) | Power profiles (`battery`, `quiet`, `normal`, `perf`, `full`). |
| **Doom Emacs** | [`configs/.config/doom/`](configs/.config/doom/) | Org / org-roam setup + capture templates. |
| **Docker** | [`docker/`](docker/) | Local Compose stacks (`postgresql`, `mysql`, `mssql`, `livebook`, `some-local-ai`). |

External Wayland helpers invoked by Hyprland (using system/default configs): `fuzzel`, `awww-daemon`, `grim` + `slurp` + `satty`, `bemoji`, and `1password`.

---

## Agent Setup & Preferences Profile

Follow this profile whenever configuring a new tool or updating an existing one.

### 1. Visuals & Aesthetic

- **Canonical theme:** **Catppuccin Mocha** (dark).
- **Light/dark switching:** If a tool supports dual light/dark palettes natively, pair **Catppuccin Mocha** (dark) with **Catppuccin Latte** or **Kanagawa Lotus** (light, as in `foot.ini`).
- **Opaque backgrounds:** Do **not** enable terminal/editor background transparency or window blur.
- **Canonical font:** **FiraCode Nerd Font** (`11pt` in Foot), with **Nerd Font icons enabled** where supported.
- **UI density:** Compact, sharp, and low-chrome — minimal borders and tight padding (`pad=4x4` in Foot; `gaps_in=5`, `gaps_out=5`, `border_size=1`, `rounding=4` in Hyprland; `hide_window_decorations yes`, `window_margin_width 0` in Kitty). Avoid splash screens, decorative banners, and bloated status bars.

### 2. Keybindings & Navigation

- **Vim-first everywhere:**
  - Directional movement: `h`/`j`/`k`/`l` (plus `gg`/`G` for top/bottom when applicable).
  - Search: `/`.
  - Quit TUI: `q`.
  - Leader key: `<Space>` where a leader concept exists.
- **Reserved global shortcuts — NEVER bind, shadow, or intercept:**
  - `Super + *` → Hyprland WM (`Super+1..6` and `T`/`Y`/`W` workspaces; `Super+Alt+hjkl` focus; `Super+Shift+hjkl` move; `Super+Return` Foot+Zellij; `Super+D` Fuzzel; `Super+H` / `Super+/` keybinds cheatsheet; `Super+Q` close; `Super+M` / `Super+Shift+M` maximize/fullscreen).
  - `Ctrl + Space` → Keyboard layout toggle (`us,dk` via `hyprctl switchxkblayout all next`).
  - `Ctrl + g` → Zellij lock/unlock toggle (Zellij starts in `locked` mode so inner TUIs receive keys directly).
  - Single `Esc` → Belongs to the active TUI/application (for example, Neovim `FTerm` uses `<Esc><Esc>` to exit terminal mode).
- **Discoverability:** Keep keybind descriptions/cheatsheets intact and updated when adding bindings (e.g. Hyprland `[Category] Action` descriptions shown by `Super+H`, and `mini.clue` groups in Neovim).

### 3. Configuration Philosophy

- **Minimal diff over sane defaults:** Override only what matters (theme, vim keys, Nerd Font icons, compact/low-chrome layout, `$EDITOR=nvim`). Leave good built-in defaults alone (like Starship and Lazygit).
- **Native & modern over heavy wrappers:** Prefer built-in mechanisms over third-party frameworks (Neovim 0.12 `vim.pack`, Hyprland 0.55+ Lua, `foot --server`).
- **Modular by concern:** When a tool supports modular config files, split cleanly by concern (like `hypr/*.lua` and `nvim/plugin/*.lua`) rather than building one giant file.
- **Keyboard-first tiling flow:** Hyprland → Foot/Zellij → Fish → Neovim. Optimize for keyboard speed and avoid mouse-centric workflows.

### 4. Environment & CLI Ecosystem

- **Defaults:** `EDITOR=nvim`, `VISUAL=nvim`, Fish shell, `SSH_AUTH_SOCK=~/.1password/agent.sock`.
- **CLI tools:** `mise`, `zoxide`, `fzf`, `ripgrep`, `eza`/`exa`, `yazi` (with Fish `y` cd-on-exit wrapper), `lazygit`, `kubectl` (`k`, `kl`, `kexec`, `kep`, `kens` aliases), `op` (1Password CLI).
- **Primary languages & stacks:** Elixir/Erlang, TypeScript/Node (`pnpm`), Rust, C#/.NET (Roslyn), OCaml, SQL.

### Example: Configuring a New TUI (e.g. `superfile`)

1. Put its config under `configs/.config/superfile/`.
2. Set theme to **Catppuccin Mocha**, font/icons to **Nerd Font** (`FiraCode Nerd Font` if font-configurable), and keep the layout compact/low-chrome without transparency.
3. Configure Vim navigation (`hjkl`, `gg`/`G`, `/`, `q`), open files in `$EDITOR` (`nvim`), and ensure `Ctrl+Space`, `Ctrl+g`, `Super+*`, and single `Esc` are never overridden.
4. Keep overrides minimal — only change what differs from your preferences above.
5. Link via `stow configs` from the repo root.

---

## Rules for Agents

1. **Always place new XDG configs under `configs/.config/<tool>/`** and symlink via GNU `stow`. Never write standalone untracked config files directly into `~/.config/` or replace existing `stow` symlinks with plain files.
2. **Never commit secrets, tokens, or machine-local state.** Use 1Password CLI (`op://...`) references or environment variables, keep machine/work-specific overrides and personal wallpapers local (e.g. `configs/.config/nvim/lua/ai_local.lua`, `configs/.config/hypr/wallpapers/`), and respect `.gitignore` (e.g. `gh/`, `aider/`, `claude` local settings, `node_modules/`, `*.bak`).
3. **Preserve existing work in progress** unless explicitly asked to clean or reset it.
4. **Verify every change** before finishing:
   - Run `stow -n -v configs` (and `stow configs` when adding new top-level tool directories) to ensure conflict-free symlinks.
   - Run tool-appropriate checks (e.g. `fish -n` for Fish edits, config validation for updated tools, `git status` for stray files).

---

## Usage / Bootstrap

From the repository root (`~/configs`):

```sh
# Preview symlinks without modifying ~/.config
stow -n -v configs

# Apply symlinks into ~
stow configs
```
