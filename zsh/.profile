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
export BROWSER=zen-browser

# GPU SPECIFIC
amd='' intel='' nvidia=''
for f in /sys/class/drm/card*/device/vendor; do
    [ -r "$f" ] || continue
    read -r id < "$f"
    case $id in
        0x1002) amd=1 ;;
        0x8086) intel=1 ;;
        0x10de) nvidia=1 ;;
    esac
done

# A session exposes exactly one VA-API driver, so on a hybrid machine the iGPU
# wins: it decodes video at a fraction of the dGPU's power draw.
if [ -n "$intel" ]; then
    export LIBVA_DRIVER_NAME=iHD
elif [ -n "$amd" ]; then
    export LIBVA_DRIVER_NAME=radeonsi
elif [ -n "$nvidia" ]; then
    export LIBVA_DRIVER_NAME=nvidia
    export NVD_BACKEND=direct
fi

if [ -n "$amd" ] || [ -n "$intel" ]; then
    export VDPAU_DRIVER=va_gl
fi

# Only correct when NVIDIA is the *only* GPU: on a hybrid laptop these force
# every GL client onto the dGPU instead of letting it idle.
if [ -n "$nvidia" ] && [ -z "$amd" ] && [ -z "$intel" ]; then
    export __GLX_VENDOR_LIBRARY_NAME=nvidia
    export GBM_BACKEND=nvidia-drm
fi

# The old WLR_NO_HARDWARE_CURSORS was dropped with wlroots itself; aquamarine
# replaced it with cursor:use_cpu_buffer, already defaulting to auto (2).

unset f id amd intel nvidia

# Swaw's "I don't find adding a setenv command useful therefore it's not useful to anyone" argument fix
export XDG_PICTURES_DIR="$HOME/Pictures"
export HYPRSHOT_DIR="$XDG_PICTURES_DIR/Screenshots"
export XCURSOR_SIZE=24
export HYPRCURSOR_SIZE=24
export CLUTTER_BACKEND=wayland
export XDG_SESSION_TYPE=wayland
export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
export MOZ_ENABLE_WAYLAND=1
export QT_QPA_PLATFORM=wayland
export QT_QPA_PLATFORMTHEME=qt5ct:qt6ct
export GDK_BACKEND=wayland
export GTK_IM_MODULE=simple

unset -f prepend_path

export EDITOR=nvim
export VISUAL=nvim
