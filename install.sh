#!/bin/bash
set -e

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"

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

echo ""
echo "Done! Restart GlazeWM/Zebar/AeroSpace to pick up changes."
