{
  config,
  lib,
  pkgs,
  ...
}:
{
  home.packages = [
    pkgs.git-extras
  ];

  programs.git = {
    enable = true;
    signing.key = "~/.ssh/id_ed25519.pub";
    signing.format = "ssh";
    signing.signByDefault = true;

    lfs.enable = true;

    attributes = [
      "*.pdf diff=pdf"
    ];

    ignores = [
      "*~"
      "*.swp"
      "/.direnv/"
      ".gdb_history"
      "result"
      "result-*"
      "compile_commands.json"
    ];

    settings = {
      user.name = lib.mkDefault config.home.username;
      github.user = "LeixB";

      alias = {
        lg = "log --color --graph  --abbrev-commit --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset'";
        l = "log --color --graph --abbrev-commit --pretty=format:'%C(magenta)%h%C(reset) %C(bold blue)<%an>%Creset %Cgreen(%ar)%Creset %C(yellow)%D%Creset%n%s%n'";
        wd = "diff --word-diff";
        wdiff = "diff --word-diff";
        blamec = "blame -w -C -C -C";
      };

      core = {
        compression = 9;
        whitespace = "error";
        preloadindex = true;
      };

      url = {
        "git@github.com:".insteadOf = "gh:";
        "git@github.com:leixb/".insteadOf = "leixb:";
        "git@git.sr.ht:~".insteadOf = "sh:";
        "git@gitlab-internal.bsc.es:".insteadOf = "bsc:";
        "git@bscpm04.bsc.es:".insteadOf = "pm:";
        "git@tent:".insteadOf = "jungle:";
      };

      status = {
        branch = true;
        showStash = true;
      };

      diff = {
        renames = "copies";
        interHunkContext = 10;
        pdf.command = lib.getExe pkgs.diffpdf;
      };

      init = {
        defaultBranch = "master";
      };
      pull = {
        rebase = true;
      };
      gpg = {
        format = "ssh";
      };
      rerere = {
        enabled = true;
      }; # reuse recorded resolution of conflicted merges
      column = {
        ui = "auto";
      };
      branch = {
        sort = "-committerdate";
      };
      fetch = {
        writeCommitGraph = true;
      };
      core = {
        fsmonitor = true;
      };
      commit.verbose = true;
    };
  };

  programs.git-cliff.enable = true;

  programs.jujutsu = {
    enable = true;
    settings = {
      user = {
        email = lib.mkDefault ("abone9999" + "@" + "gmail.com");
        name = "Aleix Boné";
      };

      revsets = {
        bookmark-advance-to = "closest_pushable(@)";
        git-sign-on-push = "~signed() & mine()";
      };

      revset-aliases = {
        "closest_bookmark(to)" = "heads(::to & bookmarks())";
        "closest_pushable(to)" = "heads(::to & ~description(exact:'') & (~empty() | merges()))";
        "closest_merge(to)" = "heads(::to & merges())";
      };

      aliases = {
        tug = [
          "bookmark"
          "advance"
        ];
        stack = [
          "rebase"
          "-A"
          "trunk()"
          "-B"
          "closest_merge(@)"
          "-r"
        ];
        stage = [
          "stack"
          "closest_merge(@)+:: ~ empty()"
        ];
        # Rebase mega-merge that are mutable onto trunk
        restack = [
          "rebase"
          "--onto"
          "trunk()"
          "--source"
          "roots(trunk()..) & mutable()"
          "--simplify-parents"
        ];

        l = [ "log" ];
        s = [ "status" ];
        fetch = [
          "git"
          "fetch"
        ];
        push = [
          "git"
          "push"
        ];
        remote = [
          "git"
          "remote"
        ];
        "show-" = [
          "show"
          "-r"
          "@-"
        ];
        "desc-" = [
          "describe"
          "-r"
          "@-"
        ];
        "diff-" = [
          "diff"
          "-r"
          "@-"
        ];
        sdesc = [
          # describe without diff
          "desc"
          "--config"
          "templates.draft_commit_description='builtin_draft_commit_description'"
        ];
      };

      # Prevent pushing work in progress or anything explicitly labeled "private"
      git.private-commits = "description(glob-i:'wip*') | description(glob-i:'private:*')";

      ui = {
        default-command = "log";
        diff-editor = ":builtin";
        pager = "delta";
        diff-formatter = ":git"; # needed for delta
      };

      merge-tools.hunk = {
        program = "nvim";
        edit-args = [
          "-c"
          "DiffEditor $left $right $output"
        ];
      };

      merge-tools.meld.program = lib.getExe pkgs.meld;
      merge-tools.meld-3.program = lib.getExe pkgs.meld;

      signing = {
        behavior = "drop";
        backend = "ssh";
        key = "~/.ssh/id_ed25519.pub";
      };

      templates = {
        draft_commit_description = "builtin_draft_commit_description_with_diff";
      };

      fix.tools = {
        clang-format = {
          command =
            let
              # Wrapper around clang-format that comments pragmas so they get
              # indented properly
              clang-format-pragmas = pkgs.writeShellScriptBin "clang-format-pragmas" ''
                sed 's=#pragma=// CLANG_FORMAT &=' | \
                  "${lib.getBin pkgs.clang-tools}/bin/clang-format" "$@" | \
                  sed 's=// CLANG_FORMAT =='
              '';
            in
            [
              "${clang-format-pragmas}/bin/clang-format-pragmas"
              "--assume-filename=$path"
            ];
          patterns = [
            "glob:'**/*.cc'"
            "glob:'**/*.cpp'"
            "glob:'**/*.c'"
            "glob:'**/*.h'"
            "glob:'**/*.hpp'"
          ];
          line-range-args = [ "--lines=$first:$last" ];
          run-tool-if-zero-line-ranges = false;
        };

        black = {
          command = [
            (lib.getExe pkgs.black)
            "-"
            "--stdin-filename=$path"
          ];
          patterns = [ "glob:'**/*.py'" ];
          line-range-args = [ "--line-ranges $first-$last" ];
          run-tool-if-zero-line-ranges = false;
        };

        nixfmt = {
          command = [
            (lib.getExe pkgs.nixfmt-tree)
            "--quiet"
            "--stdin"
            "$path"
            "--tree-root"
            "$root"
          ];
          patterns = [ "glob:'**/*.nix'" ];
        };

        stylua = {
          command = [
            (lib.getExe pkgs.stylua)
            "--stdin-filepath=$path"
          ];
          patterns = [ "glob:'**/*.lua'" ];
        };

        meson = {
          command = [
            "meson"
            "format"
            "--source-file-path=$path"
            "-"
          ];
          patterns = [ "glob:'**/meson.*'" ];
        };
      };
    };
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      line-numbers = true;
    };
  };

}
