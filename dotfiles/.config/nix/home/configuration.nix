{
  pkgs,
  pkgs-unstable,
  username,
  homeDirectory,
  ...
}:
let
  stateVersion = "25.05";
  inherit (pkgs) lib;
in
{
  home = {
    inherit username homeDirectory stateVersion;

    packages =
      let
        inherit (pkgs.stdenv.hostPlatform) isLinux;
        isNixOS = isLinux && builtins.pathExists "/etc/nixos/";
      in
      [
        # General
        ## Text editors
        pkgs-unstable.neovim
        ## Tooling
        pkgs.curl
        pkgs.wget
        pkgs.coreutils
        pkgs.less
        pkgs.ps
        pkgs.gnumake
        pkgs.gcc
        pkgs.gnupg
        pkgs.stow
        pkgs.gnugrep
        pkgs.gnupg
        pkgs.gnused
        pkgs.gnutar
        pkgs.bzip2
        pkgs.gzip
        pkgs.xz
        pkgs.zip
        pkgs.unzip
        pkgs.procps
        pkgs.killall
        pkgs.diffutils
        pkgs.findutils
        pkgs.util-linux
        pkgs.tzdata
        pkgs.hostname
        pkgs.man
        pkgs.mosh
        pkgs.nix-search-cli
        pkgs.nmap
        pkgs.sops
        pkgs.age
        ### AI
        pkgs-unstable.pi-coding-agent
        # VCS
        ## Git
        pkgs.git
        ### Tooling
        pkgs.lazygit
        pkgs.delta
        pkgs.git-absorb
        pkgs.git-who
        pkgs.gitleaks
        pkgs.worktrunk
        #### GitHub
        pkgs.gh # GitHub CLI tool
        pkgs.zizmor # GitHub Actions security auditing tool
        # TUI
        pkgs-unstable.tuios
        pkgs.starship
        pkgs.btop
        pkgs.htop
        pkgs.lf
        pkgs.eza
        pkgs.bat
        pkgs.procs
        pkgs.jq
        pkgs.yq
        # Search
        pkgs.fd
        pkgs.fzf
        pkgs.ripgrep
        # LLMs
        pkgs-unstable.llama-cpp
        # Shells
        ## Fish
        pkgs-unstable.fish
        pkgs-unstable.fish-lsp
        ## Bash
        pkgs.bash
        ## ZSH
        pkgs.zsh
        ## Misc
        ### Formatters
        pkgs.beautysh
        pkgs.shfmt
        pkgs.shellharden
        # TypeScript/JavaScript
        ## Runtimes
        pkgs-unstable.nodejs_24
        pkgs-unstable.deno
        ## Package managers
        pkgs.pnpm
        pkgs.yarn-berry # `yarn` >=4.5
        ## Linters
        pkgs.eslint
        pkgs-unstable.prettier
        pkgs-unstable.prettierd
        pkgs.stylelint
        pkgs-unstable.biome
        # Python
        pkgs.python315
        ## LSPs
        pkgs.mypy
        pkgs.pyright
        ## Linters
        pkgs.pylint
        pkgs.black
        pkgs.isort
        pkgs.ruff
        pkgs.ty
        ## Package managers
        pkgs.poetry
        pkgs-unstable.uv # Alt
        # Golang
        ## Tools
        pkgs-unstable.air # Live reloader
        pkgs.go-task # Makefile alt
        pkgs-unstable.govulncheck
        ## LSP
        pkgs-unstable.gopls
        ## Formatters/Linters
        pkgs-unstable.golangci-lint
        pkgs-unstable.gofumpt
        pkgs-unstable.goimports-reviser
        pkgs-unstable.golines
        # Rust
        pkgs-unstable.rustup
        pkgs-unstable.cargo-insta # Snapshot testing
        pkgs-unstable.cargo-nextest # Rust testing CLI
        pkgs-unstable.pkg-config
        pkgs-unstable.openssl
        # Zig
        pkgs.zig
        pkgs.zls
        # Lua
        pkgs.luajit
        ## Package manager
        pkgs.luarocks
        ## Linters
        pkgs.luajitPackages.luacheck
        pkgs-unstable.stylua
        pkgs-unstable.selene
        ## LSP
        pkgs-unstable.lua-language-server
        # Nix
        pkgs.nixfmt
        pkgs.statix
        pkgs.deadnix
        pkgs.nil
        pkgs.nixd
        # WASM
        pkgs-unstable.wasmtime
        ## LSP
        pkgs.sourcekit-lsp
        # Markdown
        pkgs.marksman
        # K8s
        pkgs-unstable.kubectx
        pkgs-unstable.k9s
        # Containers
        ## Utils
        ### Linter
        pkgs.hadolint
        # DBs
        ## TUIs
        pkgs.lazysql
        ## SQL
        ### Formatters
        pkgs.sqlfluff
        # Fonts
        pkgs.nerd-fonts.fira-mono
        pkgs.nerd-fonts.hack
        # Cloud
        ## AWS
        pkgs.awscli2
        pkgs.awslogs
        pkgs.ssm-session-manager-plugin
        ## GCP
        pkgs-unstable.google-cloud-sdk
        ## Digital Ocean
        pkgs-unstable.doctl
        ## Setup
        pkgs-unstable.opentofu
        ### Utils
        pkgs-unstable.terraform-ls # Terraform LSP
        # TOML
        pkgs.tombi # Formatter / Linter / Language Server
        # Misc
        pkgs.gopass
        pkgs.android-tools # ADB
        pkgs.exiftool # Edit file metadata
      ]
      ++ lib.optionals isLinux [
        pkgs-unstable.go
        pkgs.inotify-tools
        pkgs.openssh
        # Audio
        pkgs.pulseaudio
        pkgs.pipewire
        # CLI utils
        ## Clipboard
        pkgs.xclip
        ## Screen brightness control
        pkgs.brightnessctl
        ## Battery data
        pkgs.acpi
      ]
      ++ lib.optionals isNixOS [
        # Containers
        ## Docker
        pkgs-unstable.docker
        pkgs-unstable.docker-compose
        # GUIs
        ## Browsers
        pkgs.zen # Firefox alternative
        ## Terminal
        pkgs.kitty
        ## Clipboard manager
        pkgs.copyq
        ## Image viewer
        pkgs.feh
        ## Image editor
        pkgs.inkscape
        ## DB viewer
        pkgs-unstable.dbeaver-bin
        ## Office
        pkgs.libreoffice
      ];

    sessionVariables = {
      # Allows linkers to find nix packages
      NIX_LD_LIBRARY_PATH =
        let
          inherit (pkgs) stdenv zlib;
        in
        lib.makeLibraryPath [
          stdenv.cc.cc
          zlib
        ];
    };
  };

  nix = {
    gc = {
      automatic = true;
      options = "--delete-older-than 7d";
    };
  };

  programs = {
    home-manager.enable = true;
    fish =
      let
        inherit (pkgs-unstable) fish fishPlugins;
      in
      {
        enable = true;
        package = fish;
        generateCompletions = false;

        plugins = [
          {
            name = "fzf-fish";
            inherit (fishPlugins.fzf-fish) src;
          }
          {
            name = "autopair";
            inherit (fishPlugins.autopair) src;
          }
        ];
      };
    claude-code = {
      enable = true;
      package = pkgs-unstable.claude-code;
    };
  };

  fonts.fontconfig.enable = true;
  news = {
    display = "silent";
    entries = lib.mkForce [ ];
  };
}
