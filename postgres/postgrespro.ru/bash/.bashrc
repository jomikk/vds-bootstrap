# .bashrc

# echo 'PATH:'; echo $PATH | sed 's/:/\n/g'

# Source global definitions
if [ -f /etc/bashrc ]; then
    . /etc/bashrc
fi

# User specific environment
if ! [[ "$PATH" =~ "$HOME/.local/bin:$HOME/bin:" ]]; then
    PATH="$HOME/.local/bin:$HOME/bin:$PATH"
fi
export PATH

# Uncomment the following line if you don't like systemctl's auto-paging feature:
# export SYSTEMD_PAGER=

# User specific aliases and functions
if [ -d ~/.bashrc.d ]; then
    for rc in ~/.bashrc.d/*; do
        if [ -f "$rc" ]; then
            . "$rc"
        fi
    done
fi
unset rc

# Prompt
# ---------------------------------------------------------------------------------------------------------------------
export PS1='\[\e]0;\u@\h: \w\a\]\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\W\[\033[00m\]\$ '

# Functions
# ---------------------------------------------------------------------------------------------------------------------

# Usage: to_mid
#
# Scrolls the terminal buffer down by half the window height and moves the
# cursor to the vertical center of the screen without clearing scrollback history.
to_mid() {
  local half=$(( LINES / 2 ))
  # Scroll the buffer down by half the terminal height
  printf '\n%.0s' $(seq 1 "${half}")
  # Move the cursor to the vertical middle of the screen
  printf '\033[%d;1H' "${half}"
}
alias tm='to_mid'

# Export
# ---------------------------------------------------------------------------------------------------------------------
# CL=Development/JetBrains/CLion/clion-2025.2/bin
# PY=Development/JetBrains/PyCharm/pycharm-community-2025.2.0.1/bin
CL=jetbrains/clion/clion-2025.2/bin
PY=jetbrains/pycharm/community-2025.2.0.1/bin

# export PATH=$HOME:$PATH
# export PATH=$HOME/Development/JetBrains/PyCharm/pycharm-community-2025.2.0.1/bin:$PATH
# export PATH=$HOME/Development/JetBrains/CLion/clion-2025.2/bin/:$PATH

if ! [[ "$PATH" =~ "$HOME/$CL:$HOME/$PY:$HOME" ]]; then
    PATH="$HOME/$CL:$HOME/$PY:$HOME:$PATH"
fi
export PATH

export notes=$HOME/repo/github.com/jomikk/notes-by
export ppg=${notes}/postgres/postgrespro.ru

# Alias
# ---------------------------------------------------------------------------------------------------------------------
alias c='clear'

alias cl='nohup clion.sh &'
alias py='nohup pycharm.sh &'

# notes-by to git it is - add and commit all, push
alias ntg='cd && cd repo/github.com/jomikk/notes-by && git add -A && git commit -am  "add notes by onboarding qa" &&  git push'

alias pn='cd && cd repo/git.postgrespro.ru/devops/public-tools/pronode/bin && ./pronode --version'
alias pu='cd && cd repo/git.postgrespro.ru/devops/public-tools/proup/bin && ./proup --version'


alias notes="cd ${PPG_NOTES}"

export ORACLE_HOME=/usr/lib/oracle/19.29/client64
export PATH=$ORACLE_HOME/bin:$PATH
export TNS_ADMIN=$ORACLE_HOME/lib/network/admin

source .bashrc_postgres
export GOROOT=/usr/local/go
export PATH=$PATH:$GOROOT/bin


