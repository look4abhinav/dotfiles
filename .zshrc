# =============================================================================
# 1. INSTANT PROMPT & ENVIRONMENT
# =============================================================================
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Keep user tool paths ahead of system paths without adding duplicates on reload.
typeset -U path PATH fpath FPATH
path=("$HOME/.local/bin" $path)
if [[ -d "$HOME/.opencode/bin" ]]; then
  path=("$HOME/.opencode/bin" $path)
fi
export PATH
export EDITOR='nvim'
export VISUAL='nvim'
(( $+commands[nvim] )) && export SUDO_EDITOR="${commands[nvim]}"

# Skip Nvim's startup terminal queries (background/cursor DSR) which time out
# over SSH or multiplexers and produce the "Terminal did not respond to DSR" warning.
export NVIM_NOTTYFAST=1

# Catppuccin Mocha styling and fast fd/bat/eza integration for fzf.
export FZF_DEFAULT_OPTS="--height=50% --layout=reverse --border=rounded --info=inline-right --color=bg+:#313244,spinner:#f5e0dc,hl:#f38ba8,fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc,marker:#f5e0dc,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8,selected-bg:#45475a,border:#6c7086,label:#cdd6f4"
if (( $+commands[fd] )); then
  export FZF_DEFAULT_COMMAND='fd --type f --strip-cwd-prefix --hidden --follow --exclude .git'
  export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
  export FZF_ALT_C_COMMAND='fd --type d --strip-cwd-prefix --hidden --follow --exclude .git'
fi
if (( $+commands[bat] )); then
  export FZF_CTRL_T_OPTS="--preview 'bat -n --color=always --line-range=:500 {}'"
fi
if (( $+commands[eza] )); then
  export FZF_ALT_C_OPTS="--preview 'eza -1 --tree --level=2 --color=always --icons=auto {}'"
fi

export CARAPACE_BRIDGES='zsh,fish,bash'

# =============================================================================
# 2. ZINIT PACKAGE MANAGER
# =============================================================================
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

# A partial clone must not make every subsequent interactive shell fail.
if [[ ! -r "$ZINIT_HOME/zinit.zsh" ]]; then
  if [[ -d "$ZINIT_HOME/.git" ]]; then
    git -C "$ZINIT_HOME" pull --ff-only --quiet >/dev/null 2>&1 || true
  elif [[ -e "$ZINIT_HOME" ]]; then
    mv "$ZINIT_HOME" "${ZINIT_HOME}.incomplete.$$" >/dev/null 2>&1 || true
  fi
  if [[ ! -e "$ZINIT_HOME" ]]; then
    mkdir -p "$(dirname "$ZINIT_HOME")"
    git clone --quiet https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME" >/dev/null 2>&1 || true
  fi
fi

# =============================================================================
# 3. THEME & PLUGINS
# =============================================================================
if [[ -r "$ZINIT_HOME/zinit.zsh" ]]; then
  if [[ ! -s "$ZINIT_HOME/zinit.zsh.zwc" || "$ZINIT_HOME/zinit.zsh" -nt "$ZINIT_HOME/zinit.zsh.zwc" ]]; then
    zcompile "$ZINIT_HOME/zinit.zsh" >/dev/null 2>&1 || true
  fi
  source "$ZINIT_HOME/zinit.zsh"

  zinit ice depth=1; zinit light romkatv/powerlevel10k

  zinit wait lucid for \
      OMZL::git.zsh \
      OMZP::git \
      OMZP::sudo

  # Run compinit once per shell startup, using -C while the dump is under 24h old.
  # Load Carapace and re-bind zoxide's cd completer here so compdef always exists.
  _zinit_compinit() {
    local dump="${ZDOTDIR:-$HOME}/.zcompdump"
    local -a recent=("$dump"(Nmh-24))
    if (( ${#recent} )); then
      ZINIT[COMPINIT_OPTS]=-C
    else
      unset 'ZINIT[COMPINIT_OPTS]'
    fi
    zicompinit
    if [[ ! -s "$dump.zwc" || "$dump" -nt "$dump.zwc" ]]; then
      zcompile "$dump" >/dev/null 2>&1 || true
    fi
    zicdreplay
    (( ! $+commands[carapace] )) || [[ ! -r "${EVAL_CACHE_DIR:-}/carapace.zsh" ]] || source "$EVAL_CACHE_DIR/carapace.zsh"
    (( ! $+functions[__zoxide_z_complete] )) || compdef __zoxide_z_complete cd
  }

  zinit wait lucid for \
      blockf \
          zsh-users/zsh-completions \
      atinit"_zinit_compinit" \
          Aloxaf/fzf-tab \
          olets/zsh-abbr \
      atload"!_zsh_autosuggest_start" \
          zsh-users/zsh-autosuggestions \
          zdharma-continuum/fast-syntax-highlighting

  [[ ! -r ~/.p10k.zsh ]] || source ~/.p10k.zsh
else
  print -u2 "Zinit is unavailable at $ZINIT_HOME; continuing without shell plugins."
  PROMPT='%F{magenta}❯%f '
  RPROMPT=''
fi

autoload -Uz zmv

# =============================================================================
# 4. HISTORY
# =============================================================================
HISTSIZE=100000
SAVEHIST=100000
HISTFILE=~/.zsh_history
setopt share_history
setopt extended_history
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_ignore_dups
setopt hist_find_no_dups
setopt hist_reduce_blanks
setopt hist_verify
setopt interactive_comments

# =============================================================================
# 5. KEYBINDINGS
# =============================================================================
bindkey -e
bindkey '^p' history-beginning-search-backward
bindkey '^n' history-beginning-search-forward
bindkey '^[w' kill-region
bindkey ' ' magic-space
bindkey -s '^Ga' 'git add .'
bindkey -s '^Gc' 'git commit -m ""\C-b'
bindkey -s '^Gp' 'git push origin'

# =============================================================================
# 6. HOOKS & FUNCTIONS
# =============================================================================
chpwd() {
  emulate -L zsh
  [[ ${AUTO_VENV:-0} == 1 ]] || return 0
  if [[ -n "$VIRTUAL_ENV" ]]; then
    local env_root="${VIRTUAL_ENV:h}"
    if [[ "$PWD" != "$env_root" && "$PWD" != "$env_root"/* ]]; then
      deactivate
    fi
  fi

  local venv_name=".venv"
  if [[ -d "$venv_name" ]]; then
    local absolute_venv_path="$PWD/$venv_name"
    if [[ "$VIRTUAL_ENV" == "$absolute_venv_path" ]]; then
      return
    fi
    source "$venv_name/bin/activate"
  fi
}

up() {
  emulate -L zsh
  if (( $+commands[paru] )); then
    paru -Syu --noconfirm
  else
    sudo pacman -Syu --noconfirm
  fi

  (( $+commands[uv] )) || return 0
  UV_NO_MODIFY_PATH=1 uv self update
  uv tool upgrade --all
}

# Route `sudo nvim <files>` through sudoedit so Neovim runs with your config,
# theme, plugins, and tools as your user instead of root.
if (( $+commands[nvim] )); then
  sudo() {
    if [[ "${1:-}" == (nvim|nv) && $# -gt 1 ]]; then
      local arg use_sudoedit=1
      for arg in "${@:2}"; do
        if [[ "$arg" == (-*|+*) ]]; then
          use_sudoedit=0
          break
        fi
      done
      if (( use_sudoedit )); then
        SUDO_EDITOR="${commands[nvim]}" command sudoedit -- "${@:2}"
        return
      fi
    fi
    command sudo "$@"
  }
fi

if (( $+commands[yazi] )); then
  y() {
    setopt localtraps
    local tmp cwd
    tmp="$(mktemp -t 'yazi-cwd.XXXXXX')" || return 1
    trap 'command rm -f -- "$tmp"' EXIT INT TERM
    command yazi "$@" --cwd-file="$tmp"
    IFS= read -r -d '' cwd < "$tmp" || true
    [[ -n "$cwd" && "$cwd" != "$PWD" && -d "$cwd" ]] && builtin cd -- "$cwd"
  }
fi

# =============================================================================
# 7. COMPLETION STYLING
# =============================================================================
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
# Keep nested path completions from collapsing to 0/N matches under Carapace.
zstyle ':fzf-tab:*' query-string prefix first
zstyle ':fzf-tab:*' switch-group '<' '>'
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --tree --level=2 --color=always --icons=auto "$realpath"'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'eza -1 --tree --level=2 --color=always --icons=auto "$realpath"'
zstyle ':fzf-tab:complete:(nv|nvim|bat|cat|ls):*' fzf-preview '[[ -d "$realpath" ]] && eza -1 --tree --level=2 --color=always --icons=auto "$realpath" || bat -n --color=always --line-range=:200 "$realpath"'

# =============================================================================
# 8. ALIASES
# =============================================================================
alias nv='nvim'
alias c='clear'
alias ls='eza -alh --group-directories-first --icons=auto'
alias lt='eza --tree --level=2 --icons=auto'
alias lg='lazygit'
alias showpath='print -l -- ${(s/:/)PATH}'
alias zrc='nv ~/.zshrc && exec zsh'
alias dps='docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
alias pyc='fd -H -I "^(__pycache__|\.ruff_cache|\.pytest_cache|\.mypy_cache|\.ipynb_checkpoints|\.eggs|\.tox)$|\.(egg-info|egg|pyc|pyo)$" -X rm -rf'

if (( $+commands[uv] )); then
  alias uv='noglob uv'
  alias uva='uv add'
  alias uvexp='uv export --format requirements-txt --no-hashes --output-file requirements.txt --quiet'
  alias uvi='uv init'
  alias uvinw='uv init --no-workspace'
  alias uvl='uv lock'
  alias uvlr='uv lock --refresh'
  alias uvlu='uv lock --upgrade'
  alias uvp='uv pip'
  alias uvpi='uv python install'
  alias uvpl='uv python list'
  alias uvpu='uv python uninstall'
  alias uvpy='uv python'
  alias uvpp='uv python pin'
  alias uvr='uv run'
  alias uvrm='uv remove'
  alias uvs='uv sync'
  alias uvsr='uv sync --refresh'
  alias uvsu='uv sync --upgrade'
  alias uvtr='uv tree'
  alias uvup='uv self update'
  alias uvv='uv venv'
fi

# =============================================================================
# 9. CACHED SHELL INTEGRATIONS & LAZY COMPLETIONS
# =============================================================================
EVAL_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/zsh_evals"
COMPLETION_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/zsh_completions"
mkdir -p "$EVAL_CACHE_DIR" "$COMPLETION_CACHE_DIR"
fpath=("$COMPLETION_CACHE_DIR" $fpath)

_refresh_cache_file() {
  local cache="$1"
  local binary="$2"
  shift 2

  if [[ ! -s "$cache" || "$binary" -nt "$cache" ]]; then
    local temporary
    temporary="$(mktemp "$cache.XXXXXX")" || return 1
    if "$binary" "$@" > "$temporary" 2>/dev/null && [[ -s "$temporary" ]]; then
      mv -f -- "$temporary" "$cache" || rm -f -- "$temporary"
    else
      rm -f -- "$temporary"
    fi
  fi
}

_cached_shell_integration() {
  local name="$1"
  local tool="$2"
  shift 2

  (( $+commands[$tool] )) || return 0
  local cache="$EVAL_CACHE_DIR/$name.zsh"
  _refresh_cache_file "$cache" "${commands[$tool]}" "$@" || return 0
  [[ ! -r "$cache" ]] || source "$cache"
}

_cached_zsh_completion() {
  local name="$1"
  local tool="$2"
  shift 2

  (( $+commands[$tool] )) || return 0
  _refresh_cache_file "$COMPLETION_CACHE_DIR/_$name" "${commands[$tool]}" "$@" || return 0
}

_cached_shell_integration fzf fzf --zsh
_cached_shell_integration zoxide zoxide init --cmd cd zsh
# Source atuin after fzf so atuin keeps Ctrl-R while Ctrl-P/Up remain local prefix search.
_cached_shell_integration atuin atuin init zsh --disable-up-arrow

if (( $+commands[carapace] )); then
  _refresh_cache_file "$EVAL_CACHE_DIR/carapace.zsh" "${commands[carapace]}" _carapace zsh || true
else
  _cached_zsh_completion uv uv generate-shell-completion zsh
  _cached_zsh_completion gh gh completion --shell zsh
  _cached_zsh_completion mise mise completion zsh
  _cached_zsh_completion atuin atuin gen-completions --shell zsh
fi
_cached_zsh_completion herdr herdr completion zsh
_cached_zsh_completion uvx uvx --generate-shell-completion zsh

# Prepend mise shims with zero startup hook cost; opt into live hooks locally if needed.
if (( $+commands[mise] )); then
  path=("${XDG_DATA_HOME:-$HOME/.local/share}/mise/shims" $path)
fi

unfunction _refresh_cache_file _cached_shell_integration _cached_zsh_completion
