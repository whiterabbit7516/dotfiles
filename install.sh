#!/bin/bash
##########################################
# variables
##########################################
SCRIPTPATH=$(realpath "${BASH_SOURCE[0]}")
SCRIPTROOT="$(dirname $SCRIPTPATH)"
##########################################
# powershell
##########################################
mkdir -p ~/.config/powershell
ln -fsv $SCRIPTROOT/powershell/env.ps1 ~/.config/powershell/env.ps1
ln -fsv $SCRIPTROOT/powershell/fzf.ps1 ~/.config/powershell/fzf.ps1
ln -fsv $SCRIPTROOT/powershell/profile.ps1 ~/.config/powershell/profile.ps1
ln -fsv $SCRIPTROOT/powershell/prompt.ps1 ~/.config/powershell/prompt.ps1
ln -fsv $SCRIPTROOT/powershell/psreadline.ps1 ~/.config/powershell/psreadline.ps1
ln -fsv $SCRIPTROOT/powershell/shared.ps1 ~/.config/powershell/shared.ps1
ln -fsv $SCRIPTROOT/powershell/tmux.ps1 ~/.config/powershell/tmux.ps1
ln -fsv $SCRIPTROOT/powershell/vscode.ps1 ~/.config/powershell/vscode.ps1
##########################################
# vim
##########################################
ln -fsv $SCRIPTROOT/vim/.vimrc ~/.vimrc
##########################################
# tmux
##########################################
ln -fsv $SCRIPTROOT/tmux/.tmux.conf ~/.tmux.conf
##########################################
# vscode
##########################################
mkdir -p ~/.config/Code/User
cp -n $SCRIPTROOT/vscode/settings.json ~/.config/Code/User/settings.json
cp -n $SCRIPTROOT/vscode/keybindings.json ~/.config/Code/User/keybindings.json
##########################################
# bash
##########################################
# ln -fsv $SCRIPTROOT/bash/bashrc ~/.bashrc
# ln -fsv $SCRIPTROOTWD/bash/bash_profile ~/.bash_profile
##########################################
# claude
##########################################
mkdir -p ~/.claude
cp -n $SCRIPTROOT/claude/settings.json ~/.claude/settings.json
cp -n $SCRIPTROOT/claude/claude.json ~/.claude.json
