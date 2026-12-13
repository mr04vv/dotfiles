{ config, pkgs, ... }:

{
  # peco (used by cdghq): on the Desert theme, magenta is light beige and cyan
  # is pink, so the defaults (white text on magenta, cyan matches) are
  # unreadable. Use black text on the selected line and red for matches.
  xdg.configFile."peco/config.json".text = builtins.toJSON {
    Style = {
      Selected = [ "underline" "on_magenta" "black" ];
      Matched = [ "red" ];
    };
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    # Emacs keybindings (Ctrl+A, Ctrl+E etc.) - EDITOR=nvim だと vi モードになるため明示的に指定
    defaultKeymap = "emacs";

    # History substring search (similar to Zim)
    historySubstringSearch.enable = true;

    # Completion settings (based on Zim's completion module)
    completionInit = ''
      # Add zsh-completions and per-user profile completions to fpath
      fpath=(${pkgs.zsh-completions}/share/zsh/site-functions /etc/profiles/per-user/$USER/share/zsh/site-functions $fpath)

      # Load and initialize the completion system
      autoload -Uz compinit
      compinit -C -d "$HOME/.cache/zsh/zcompdump"

      # Compile the completion dumpfile for faster loading
      if [[ ! "$HOME/.cache/zsh/zcompdump.zwc" -nt "$HOME/.cache/zsh/zcompdump" ]]; then
        zcompile "$HOME/.cache/zsh/zcompdump"
      fi

      # ============================================================================
      # Zsh options
      # ============================================================================

      # Move cursor to end of word if a full completion is inserted
      setopt ALWAYS_TO_END

      # Case-insensitive globbing
      setopt NO_CASE_GLOB

      # Don't beep on ambiguous completions
      setopt NO_LIST_BEEP

      # ============================================================================
      # Completion module options
      # ============================================================================

      # Enable caching
      zstyle ':completion::complete:*' use-cache on
      zstyle ':completion:*' cache-path "$HOME/.cache/zsh/zcompcache"

      # Case-insensitive completion with smart matching
      zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' '+r:|?=**'

      # Menu selection for completion
      zstyle ':completion:*:*:*:*:*' menu select

      # Group matches and describe
      zstyle ':completion:*:matches' group yes
      zstyle ':completion:*:options' description yes
      zstyle ':completion:*:options' auto-description '%d'
      zstyle ':completion:*:corrections' format '%F{green}-- %d (errors: %e) --%f'
      zstyle ':completion:*:descriptions' format '%F{yellow}-- %d --%f'
      zstyle ':completion:*:messages' format '%F{purple}-- %d --%f'
      zstyle ':completion:*:warnings' format '%F{red}-- no matches found --%f'
      zstyle ':completion:*' format '%F{yellow}-- %d --%f'
      zstyle ':completion:*' group-name ""
      zstyle ':completion:*' verbose yes

      # Color completion (with fallback)
      if (( ''${+LS_COLORS} )); then
        zstyle ':completion:*:default' list-colors ''${(s.:.)LS_COLORS}
      else
        zstyle ':completion:*:default' list-colors 'di=1;34:ln=35:so=32:pi=33:ex=31:bd=1;36:cd=1;33:su=30;41:sg=30;46:tw=30;42:ow=30;43'
      fi

      # Ignore useless commands and functions
      zstyle ':completion:*:functions' ignored-patterns '(_*|pre(cmd|exec)|prompt_*)'

      # Array completion element sorting
      zstyle ':completion:*:*:-subscript-:*' tag-order 'indexes' 'parameters'

      # Directories
      zstyle ':completion:*:*:cd:*:directory-stack' menu yes select
      zstyle ':completion:*' squeeze-slashes true

      # History
      zstyle ':completion:*:history-words' stop yes
      zstyle ':completion:*:history-words' remove-all-dups yes
      zstyle ':completion:*:history-words' list false
      zstyle ':completion:*:history-words' menu yes

      # Don't complete uninteresting users
      zstyle ':completion:*:*:*:users' ignored-patterns \
        '_*' adm amanda apache avahi beaglidx bin cacti canna clamav daemon dbus \
        distcache dovecot fax ftp games gdm gkrellmd gopher hacluster haldaemon \
        halt hsqldb ident junkbust ldap lp mail mailman mailnull mldonkey mysql \
        nagios named netdump news nfsnobody nobody nscd ntp nut nx openvpn \
        operator pcap postfix postgres privoxy pulse pvm quagga radvd rpc rpcuser \
        rpm shutdown squid sshd sync uucp vcsa xfs

      # ... unless we really want to
      zstyle ':completion:*' single-ignored show

      # Ignore multiple entries
      zstyle ':completion:*:(rm|kill|diff):*' ignore-line other
      zstyle ':completion:*:rm:*' file-patterns '*:all-files'

      # Man pages
      zstyle ':completion:*:manuals' separate-sections true
      zstyle ':completion:*:manuals.(^1*)' insert-sections true
    '';

    # Source Nix daemon profile for PATH (needed on non-NixOS systems)
    envExtra = ''
      if [ -e '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh' ]; then
        . '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh'
      fi
    '';

    # Environment variables
    sessionVariables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
      NNN_PLUG = "p:preview-tui";
      GOPATH = "$HOME/go";
      PROTO_HOME = "$HOME/.proto";
      # Share Terraform providers across working directories (used to come
      # from wevox-infrastructure's mise [env], which needs `mise activate`)
      TF_PLUGIN_CACHE_DIR = "$HOME/.terraform.d/plugin-cache";
    };

    # Shell aliases (from existing config)
    shellAliases = {
      nnn = "nnn -e -aP p";
      cdghq = "cd $(ghq root)/$(ghq list | peco)";
      lg = "lazygit";
      codei = "code-insiders";
    };

    # History settings (custom path for compatibility)
    history = {
      size = 50000;
      save = 50000;
      path = "${config.home.homeDirectory}/.config/zsh/.zsh_history";
      ignoreDups = true;
      share = true;
      extended = true;
    };

    # Pure prompt + existing config
    initContent = ''
      # ============================================================================
      # Hostname completion (simplified from Zim)
      # ============================================================================
      # Extract hosts from SSH config and known_hosts
      if [[ -f ~/.ssh/config ]]; then
        _ssh_hosts=($(grep -i '^Host ' ~/.ssh/config 2>/dev/null | awk '{print $2}' | grep -v '[*?]'))
        zstyle ':completion:*:hosts' hosts $_ssh_hosts
      fi

      # ============================================================================
      # PATH Configuration
      # ============================================================================
      export PATH="$HOME/.local/bin:$PATH"
      export PATH="$PROTO_HOME/shims:$PROTO_HOME/bin:$PATH"

      export PATH="$GOPATH/bin:$PATH"
      . "$HOME/.cargo/env" 2>/dev/null

      # ============================================================================
      # Pure Prompt Configuration
      # ============================================================================
      fpath+=("${pkgs.pure-prompt}/share/zsh/site-functions")
      PURE_PROMPT_SYMBOL='🐈'

      zstyle ':prompt:pure:user' color white
      autoload -U promptinit; promptinit
      prompt pure
      zstyle :prompt:pure:user show yes

      # Set paw emoji as username
      prompt_pure_state[username]='🐾'

      # ============================================================================
      # Amazon Q
      # ============================================================================
      if [[ -f "$HOME/Library/Application Support/amazon-q/shell/zshrc.pre.zsh" ]]; then
        builtin source "$HOME/Library/Application Support/amazon-q/shell/zshrc.pre.zsh"
      fi

      # ============================================================================
      # Claude CLI wrapper (disable dangerous options)
      # ============================================================================
      claude() {
        for arg in "$@"; do
          if [[ "$arg" = "--dangerously-skip-permissions" ]]; then
            echo "エラー: '--dangerously-skip-permissions' オプションは無効化されています。" >&2
            return 1
          fi
        done
        command claude --permission-mode auto "$@"
      }

      # ============================================================================
      # Custom Functions
      # ============================================================================

      # ghq + fzf integration with preview
      function cdg() {
        local repo=$(ghq list --full-path | fzf --reverse --preview "ls -F --color=always {}")
        if [ -n "$repo" ]; then
          cd "$repo"
        fi
      }

      # ghq cd with peco (alternative)
      function cdghq() {
        cd "$(ghq root)/$(ghq list | peco)"
      }

      # herdr のペイン内で起動したときはワークスペース名を watcher に合わせる。
      # zellij では layout がタブ名を付けるが、herdr にはレイアウト定義が無い
      # ので起動側で寄せる (herdr 外では何もしないで素通し)。
      function gh-review-watcher() {
        if [ "''${HERDR_ENV:-}" = "1" ] && [ -n "''${HERDR_WORKSPACE_ID:-}" ]; then
          herdr workspace rename "$HERDR_WORKSPACE_ID" gh-review-watcher >/dev/null 2>&1
        fi
        command gh-review-watcher "$@"
      }

      # ============================================================================
      # Zoxide (smarter cd)
      # ============================================================================
      eval "$(${pkgs.zoxide}/bin/zoxide init --cmd cd zsh)"

      # ============================================================================
      # WezTerm / OSC 7 (current working directory reporting)
      # ============================================================================
      # WezTerm は OSC 7 で通知された CWD を新規タブ・分割の初期ディレクトリに使う。
      # WezTerm は Windows 側アプリのため、WSL のパス (/home/...) ではなく
      # Windows から見える UNC パス (\\wsl.localhost\...) を file:// URI で送る必要がある。
      ${pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
        if [[ -n "$WEZTERM_PANE" ]] && command -v wslpath >/dev/null 2>&1; then
          __wezterm_osc7() {
            local win_path
            win_path=$(wslpath -w "$PWD" 2>/dev/null) || return
            # バックスラッシュをスラッシュに変換し、各パスセグメントを URL エンコードする
            win_path=''${win_path//\\//}
            local encoded=""
            local i ch
            for (( i = 1; i <= ''${#win_path}; i++ )); do
              ch=''${win_path[$i]}
              case "$ch" in
                ([a-zA-Z0-9/._~-]) encoded+="$ch" ;;
                (*) encoded+=$(printf '%%%02X' "'$ch") ;;
              esac
            done
            printf '\033]7;file://%s\033\\' "$encoded"
          }
          # ディレクトリ変更時と初回起動時に送信する
          autoload -Uz add-zsh-hook
          add-zsh-hook chpwd __wezterm_osc7
          __wezterm_osc7
        fi
      ''}

      # ============================================================================
      # Source local configuration
      # ============================================================================
      if [ -f "$HOME/.zshrc.local" ]; then
        source "$HOME/.zshrc.local"
      fi
    '';
  };

  # starship is disabled in favor of pure prompt
  programs.starship.enable = false;

  # Additional packages for zsh
  home.packages = with pkgs; [
    pure-prompt       # Pure prompt
    zoxide            # Smarter cd
    zsh-completions   # Additional completion definitions
  ];

  # Local zsh configuration that gets sourced
  home.file.".zshrc.local" = {
    force = true;
    text = ''
      # Add ~/.local/bin to PATH
      export PATH="$HOME/.local/bin:$PATH"
    '';
  };

  # Create zsh cache directory
  home.file.".cache/zsh/.keep" = {
    text = "";
  };

  # Terraform does not create TF_PLUGIN_CACHE_DIR itself
  home.file.".terraform.d/plugin-cache/.keep" = {
    text = "";
  };
}
