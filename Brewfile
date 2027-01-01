# omacosy — everything the setup needs, installable via `brew bundle`

# The window manager: install.sh --wm <name> (--aerospace | --omniwm) sets
# HOMEBREW_OMACOSY_WM (default: aerospace). Reads wm/<name>/manifest.sh so
# adding a new WM never requires editing the Brewfile. Other WMs install on
# first use via: omacosy-wm-switch <name>
wm = ENV.fetch("HOMEBREW_OMACOSY_WM", "aerospace")
manifest = File.join(__dir__, "wm", wm, "manifest.sh")
if File.exist?(manifest)
  text = File.read(manifest)
  tap_name = text[/^WM_BREW_TAP="([^"]*)"/, 1].to_s
  cask_name = text[/^WM_BREW_CASK="([^"]*)"/, 1].to_s
  tap tap_name unless tap_name.empty?
  cask cask_name unless cask_name.empty?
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
