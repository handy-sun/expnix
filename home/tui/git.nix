{
  lib,
  config,
  pkgs,
  myvars,
  ...
}:
let
  xdgGitConfDir = config.xdg.configHome + "/git";
  homeGitConfig = config.home.homeDirectory + "/.gitconfig";
  lazygitConfigToml = lib.escapeShellArg (config.xdg.configHome + "/lazygit/config.toml");
  backupFileExt = "$(date \"+%m%d-%H%M%S\").bak";
  nvimPath = lib.getExe pkgs.neovim;

  lazygitNewDirBash = ''
    function lg() {
      local newdir="''${XDG_RUNTIME_DIR:-/tmp}/lazygit-newdir"
      LAZYGIT_NEW_DIR_FILE="$newdir" command lazygit "$@"
      if [ -f "$newdir" ]; then
        cd "$(cat "$newdir")"
        rm -f "$newdir"
      fi
    }
    ## Shells started before this wrapper kept the old path exported, and every
    ## plain `lazygit` in them (or in a child shell) wrote it back out.
    unset LAZYGIT_NEW_DIR_FILE
  '';
  lazygitNewDirFish = ''
    function lg
      set -lx LAZYGIT_NEW_DIR_FILE (set -q XDG_RUNTIME_DIR; and echo $XDG_RUNTIME_DIR; or echo /tmp)/lazygit-newdir
      command lazygit $argv
      if test -f $LAZYGIT_NEW_DIR_FILE
        cd (cat $LAZYGIT_NEW_DIR_FILE)
        rm -f $LAZYGIT_NEW_DIR_FILE
      end
    end
  '';
in
{
  ## `~/.gitconfig` should not exist!
  ## use `test -L`: maybe old settings `xdg.configFile."git"` cause some conflict error.
  home.activation.backUpExistingGitConfLink = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    test -f ${homeGitConfig} && mv ${homeGitConfig}{,_${backupFileExt}}
    test -L ${xdgGitConfDir} && mv ${xdgGitConfDir}{,_${backupFileExt}}
  '';

  home.activation.removeEmptyLazygitToml = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    if [ -f ${lazygitConfigToml} ] && [ ! -L ${lazygitConfigToml} ] && [ ! -s ${lazygitConfigToml} ]; then
      rm -f ${lazygitConfigToml}
    fi
  '';

  programs.git = {
    enable = true;
    ignores = [
      "__pycache__"
      ".DS_Store"
    ];

    includes = [
      {
        ## use different email & name for work:
        path = xdgGitConfDir + "/second.gitconfig";
        condition = "gitdir:~/work/";
      }
    ];

    settings = {
      user.name = "sooncheer";
      user.email = myvars.email;

      core.autocrlf = false;
      core.safecrlf = true;
      core.editor = nvimPath;
      core.quotepath = false;

      push.autoSetupRemote = true;
      pull.rebase = true;
      rebase.autostash = true;
      init.defaultBranch = "main";
      fetch.prune = true;
      pager.tag = false;

      diff.colorMoved = "default";
      diff.tool = "nvimdiff";
      difftool.prompt = false;
      difftool.stack = true;

      # merge.conflictstyle = "diff3";
      merge.tool = "nvimd-3w";
      mergetool.prompt = true;
      mergetool.keepBackup = false;
      mergetool."nvimd-3w".cmd = "nvim -d \"$LOCAL\" \"$MERGED\" \"$REMOTE\" -c \"wincmd =\"";

      url = {
        "https://github.com/" = {
          insteadOf = [
            "gh:"
            "ghro:"
          ];
        };
        "https://codeberg.org/" = {
          insteadOf = [
            "bg:"
            "bgro:"
          ];
        };
        # "ssh://git@github.com/" = {
        #   insteadOf = "ghp:";
        #   pushInsteadOf = "gh:";
        # };
        "ssh://git@github.com/" = {
          pushInsteadOf = "https://github.com/";
        };
        "ssh://git@codeberg.org/" = {
          insteadOf = "bgp:";
          pushInsteadOf = "bg:";
        };
        "___PUSH_DISABLED___" = {
          pushInsteadOf = [
            "ghro:"
            "bgro:"
          ];
        };
      };
    };
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      navigate = true;
      side-by-side = false;
      # diff-so-fancy = true;
      line-numbers = true;
      true-color = "always";
      minus-style = "syntax #3a1f24";
      minus-emph-style = "syntax #5a2a32";
      plus-style = "syntax #1f3a28";
      plus-emph-style = "syntax #2a5a38";
      decorations = {
        commit-decoration-style = "bold yellow box ul";
        file-decoration-style = "none";
        file-style = "bold yellow ul";
      };
      features = "decorations";
      whitespace-error-style = "22 reverse";
    };
  };

  programs.lazygit = {
    enable = true;
    settings = {
      os.editPreset = "nvim";
      git.autoFetch = false;
    };
  };

  programs.bash.initExtra = lib.mkAfter lazygitNewDirBash;
  programs.zsh.initContent = lib.mkAfter lazygitNewDirBash;
  programs.fish.functions.lg = lib.mkForce lazygitNewDirFish;
}
