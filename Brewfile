# omacosy — everything the setup needs, installable via `brew bundle`

# The window manager: install.sh --omniwm | --defi | --aerospace sets
# HOMEBREW_OMACOSY_WM, and AeroSpace is the default. The others install
# on first use: omacosy-wm-switch omniwm | defi | aerospace
wm = ENV.fetch("HOMEBREW_OMACOSY_WM", "aerospace")
if wm == "omniwm"
  cask "omniwm"
elsif wm == "defi"
  tap "qeude/tap"
  cask "qeude/tap/defi"
else
  tap "nikitabobko/tap"
  cask "aerospace"
end

# Window management + bar + borders
cask "karabiner-elements"  # Caps Lock -> Super
cask "ghostty"             # default terminal + floating TUI host (btop)
cask "raycast"             # Super+Space launcher (the binding assumes it)

# CLI stack
brew "fzf"
brew "eza"
brew "zoxide"
brew "ripgrep"
brew "bat"
brew "lazygit"
brew "btop"
brew "starship"
brew "jq"

cask "font-jetbrains-mono-nerd-font"
