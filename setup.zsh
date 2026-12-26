#!/usr/bin/env zsh
echo $ZSH_VERSION

DOTFILES_REMOTE='https://github.com/johnlim/dotfiles.git'
DOTFILES_LOCAL=~/git/dotfiles
BREWFILE="$DOTFILES_LOCAL/.Brewfile"

# Install Homebrew. Its installer also sets up the Xcode command line tools,
# which provide the git used to clone the dotfiles below.
if ! command -v brew >/dev/null; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  echo >> ~/.zprofile
  echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
  eval "$(/opt/homebrew/bin/brew shellenv)"
else
  echo "Homebrew already installed. Updating..."
  brew update
fi

# Get the dotfiles first, because they contain the Brewfile
NEW_CLONE=false
if [ ! -d "$DOTFILES_LOCAL" ]; then
  git clone "$DOTFILES_REMOTE" "$DOTFILES_LOCAL" || exit 1
  NEW_CLONE=true
else
  git -C "$DOTFILES_LOCAL" pull --ff-only || echo "Warning: could not update dotfiles, using the local copy." >&2
fi

if [ ! -f "$BREWFILE" ]; then
  echo "No Brewfile found at $BREWFILE" >&2
  exit 1
fi

# Install everything listed in the Brewfile
brew bundle --file="$BREWFILE" || echo "Warning: some Brewfile entries failed, see above." >&2

# Set up dotfiles (vim plugins and symlinks), first time only
if $NEW_CLONE; then
  chmod +x "$DOTFILES_LOCAL/setup.zsh"
  "$DOTFILES_LOCAL/setup.zsh"
fi

# Configure git
git config --global pull.rebase true

# Configure nvm. The Brewfile installs it, but doesn't set up the shell.
export NVM_DIR="$HOME/.nvm"
mkdir -p "$NVM_DIR"
if ! grep -qs 'export NVM_DIR' ~/.zprofile; then
  cat >> ~/.zprofile <<'PROFILE'

export NVM_DIR="$HOME/.nvm"
[ -s "/opt/homebrew/opt/nvm/nvm.sh" ] && \. "/opt/homebrew/opt/nvm/nvm.sh" # This loads nvm
[ -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ] && \. "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" # This loads nvm bash_completion
PROFILE
fi

# Load nvm into this script's shell, then install the latest Node
NVM_SH="$(brew --prefix)/opt/nvm/nvm.sh"
if [ -s "$NVM_SH" ]; then
  \. "$NVM_SH"
  nvm install node
else
  echo "Warning: nvm not found, skipping Node install." >&2
fi

# Increase key repeat rate (takes effect after logging out and back in)
defaults write -g InitialKeyRepeat -int 15 # normal minimum is 15 (225 ms)
defaults write -g KeyRepeat -int 1 # normal minimum is 2 (30 ms)
