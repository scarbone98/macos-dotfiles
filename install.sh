#!/bin/bash
set -e

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"

##### Install dependencies #####
echo "Installing dependencies..."

# Install Homebrew if missing
if ! command -v brew &>/dev/null; then
  echo "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# Taps
brew tap FelixKratz/formulae 2>/dev/null
brew tap kvndrsslr/homebrew-formulae 2>/dev/null
brew tap nikitabobko/tap 2>/dev/null

# Formulae
brew install sketchybar jq 2>/dev/null || true

# Casks
brew install --cask nikitabobko/tap/aerospace 2>/dev/null || true
brew install --cask font-hack-nerd-font 2>/dev/null || true
brew install --cask font-sketchybar-app-font 2>/dev/null || true
brew install --cask font-sf-pro 2>/dev/null || true

# JankyBorders
brew install FelixKratz/formulae/borders 2>/dev/null || true

echo "Dependencies installed."
echo ""

##### Symlink configs #####
link() {
  local src="$DOTFILES_DIR/$1"
  local dest="$HOME/$1"

  mkdir -p "$(dirname "$dest")"

  if [ -L "$dest" ]; then
    rm "$dest"
  elif [ -e "$dest" ]; then
    echo "Backing up existing $dest -> ${dest}.bak"
    mv "$dest" "${dest}.bak"
  fi

  ln -s "$src" "$dest"
  echo "Linked $dest -> $src"
}

# GlazeWM
link ".glzr/glazewm/config.yaml"

# Zebar
link ".glzr/zebar/settings.json"

# AeroSpace
link ".aerospace.toml"

# SketchyBar
link ".config/sketchybar/sketchybarrc"
link ".config/sketchybar/plugins/aerospace.sh"
link ".config/sketchybar/plugins/space_windows.sh"
link ".config/sketchybar/plugins/icon_map_fn.sh"
link ".config/sketchybar/plugins/front_app.sh"
link ".config/sketchybar/plugins/clock.sh"
link ".config/sketchybar/plugins/battery.sh"
link ".config/sketchybar/plugins/volume.sh"
link ".config/sketchybar/plugins/wifi.sh"
link ".config/sketchybar/plugins/memswap.sh"
link ".config/sketchybar/plugins/cpu.sh"
link ".config/sketchybar/plugins/disk.sh"

# Build native SketchyBar workspace notifier helper
if command -v clang &>/dev/null; then
  clang -O2 -o "$DOTFILES_DIR/.config/sketchybar/plugins/ws_notify" "$DOTFILES_DIR/.config/sketchybar/plugins/ws_notify.c"
  link ".config/sketchybar/plugins/ws_notify"
fi

echo ""
echo "Applying macOS windowing speedups..."
defaults write NSGlobalDomain NSAutomaticWindowAnimationsEnabled -bool false
defaults write NSGlobalDomain NSWindowResizeTime -float 0.001
defaults write com.apple.dock expose-animation-duration -float 0.1
defaults write com.apple.dock mru-spaces -bool false
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15

echo ""
echo "Starting services..."
brew services start sketchybar 2>/dev/null || true

echo ""
echo "Done! Next steps:"
echo "  1. Open AeroSpace (it starts at login automatically)"
echo "  2. Grant Accessibility permissions when prompted"
echo "  3. Hide macOS menu bar: System Settings > Control Center > Automatically hide and show the menu bar > Always"
