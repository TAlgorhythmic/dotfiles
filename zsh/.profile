# ~/.profile: executed by the command interpreter for login shells.
# This file is not read by bash(1), if ~/.bash_profile or ~/.bash_login
# exists.
# see /usr/share/doc/bash/examples/startup-files for examples.
# the files are located in the bash-doc package.
#
# .zprofile is a symlink to this file, so zsh reads it too. It has to stay
# POSIX sh: no [[ ]], no arrays. Anything zsh-specific belongs in ~/.zshrc.

# the default umask is set in /etc/profile; for setting the umask
# for ssh logins, install and configure the libpam-umask package.
#umask 022

# if running bash
if [ -n "$BASH_VERSION" ]; then
    # include .bashrc if it exists
    if [ -f "$HOME/.bashrc" ]; then
	. "$HOME/.bashrc"
    fi
fi

export ANDROID_HOME="$HOME/Android/Sdk"
export ZSH="$HOME/.oh-my-zsh"

# Prepend a directory to PATH, but only once: a login shell that re-reads this
# file (su -l, a nested login) would otherwise stack duplicate entries.
prepend_path() {
    [ -d "$1" ] || return 0
    case ":$PATH:" in
        *":$1:"*) ;;
        *) PATH="$1:$PATH" ;;
    esac
}

if [ -f "$HOME/.env" ]; then
	source "$HOME/.env"
fi

source "$HOME/.config/secrets.env"

prepend_path "$HOME/bin"
prepend_path "$HOME/.local/bin"
prepend_path "$HOME/.android/bin"
prepend_path "$HOME/flutter/bin"
prepend_path "$HOME/.cargo/bin"
prepend_path "$ANDROID_HOME/cmdline-tools/latest/bin"
prepend_path "$ANDROID_HOME/platform-tools"
prepend_path "$ANDROID_HOME/build-tools/36.0.0"

export PATH

export CHROME_EXECUTABLE=helium-browser
export BROWSER=helium-browser

unset -f prepend_path

export EDITOR=nvim
export VISUAL=nvim

# Start the compositor on the first VT, replacing this shell. Guarded on the
# binary existing: a failed `exec` takes the login shell down with it, which
# on tty1 means no way back in.
if [ -z "$DISPLAY" ] && [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = /dev/tty1 ]; then
    if command -v start-hyprland >/dev/null 2>&1; then
        exec start-hyprland
    fi
fi

