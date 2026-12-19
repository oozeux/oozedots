# flake.nix — OozeShell
{
  description = "OozeShell: shell de escritorio hecho con Quickshell y Qt6";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  inputs.oozewalls = {
    url = "github:oozeux/oozewalls";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  inputs.oozeaudio = {
    url = "github:oozeux/oozeaudio";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      oozewalls,
      oozeaudio,
    }:
    let
      # Sistemas
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # Paquetes
      mkPackages =
        pkgs:
        let
          inherit (pkgs) lib;

          # Núcleo nativo
          native = pkgs.stdenv.mkDerivation {
            pname = "oozeshell-native";
            version = self.shortRev or "dev";
            src = ./OozeShell.zip;
            sourceRoot = "OozeShell/native/AnimationController";
            nativeBuildInputs = with pkgs; [
              unzip
              cmake
              ninja
              pkg-config
            ];
            buildInputs = with pkgs.qt6; [
              qtbase
              qtdeclarative
            ];
            postPatch = "rm -rf build";
            dontWrapQtApps = true;
            cmakeFlags = [ "-DCMAKE_BUILD_WITH_INSTALL_RPATH=ON" ];
            installPhase = ''
              runHook preInstall
              mkdir -p $out/lib/qt-6/qml/OozeShell
              cp -r qml/OozeShell/Native $out/lib/qt-6/qml/OozeShell/
              runHook postInstall
            '';
          };

          # Dependencias en ejecución
          python = pkgs.python3.withPackages (ps: [ ps.matplotlib ]);

          runtimeDeps = [
            python
          ]
          ++ (with pkgs; [
            bash
            coreutils
            findutils
            gnugrep
            gnused
            gawk
            procps
            util-linux
            jq
            curl
            socat
            openssl
            git
            pipewire
            wireplumber
            pulseaudio
            playerctl
            cava
            qpwgraph
            brightnessctl
            upower
            networkmanager
            pciutils
            matugen
            imagemagick
            mpv
            mpvpaper
            ffmpeg
            grim
            slurp
            wf-recorder
            wl-clipboard
            cliphist
            wtype
            libnotify
            libcanberra-gtk3
            xdg-utils
            xdg-user-dirs
            fontconfig
            fd
            tmux
            rofi
            aria2
            libsecret
            nix-search-cli
          ])
          ++ [ (pkgs.awww or pkgs.swww) ];

          # Shell
          oozeshell = lib.makeOverridable (
            { quickshell }:
            pkgs.stdenv.mkDerivation {
              pname = "oozeshell";
              version = self.shortRev or "dev";
              src = ./OozeShell.zip;
              sourceRoot = "OozeShell";
              nativeBuildInputs = [
                pkgs.unzip
                pkgs.makeWrapper
              ];
              buildInputs = [
                pkgs.bash
                python
              ];
              dontBuild = true;
              dontPatchShebangs = true;
              installPhase = ''
                runHook preInstall
                defaults=$out/share/oozeshell-defaults
                mkdir -p $out/share/oozeshell $out/bin $defaults/home $defaults/bin
                cp -r . $out/share/oozeshell/
                rm -rf $out/share/oozeshell/native/AnimationController/build
                cp -r ${./.config} $defaults/config
                chmod -R u+w $defaults
                rm -rf $defaults/config/quickshell
                ln -sfn ../matugen/generated/foot-colors.ini $defaults/config/foot/foot-colors.ini
                cp ${./.zshrc} $defaults/home/.zshrc
                cp ${./random-fastfetch} $defaults/bin/random-fastfetch
                cp ${./nix-rofi} $defaults/bin/nix-rofi
                install -m755 ${./oozeshell-setup.sh} $out/share/oozeshell-setup.sh
                find $out/share -type d -name __pycache__ -prune -exec rm -rf {} +
                find $out/share -type f \( -name '*.sh' -o -name '*.py' -o -name oozeshell \) -exec chmod +x {} +
                chmod +x $defaults/bin/*

                makeWrapper $out/share/oozeshell/Tools/oozeshell $out/bin/oozeshell \
                  --run 'export OOZESHELL_DIR="''${OOZESHELL_DIR:-''${OOZE_HOME:-$HOME/OozeShell}/shell}"' \
                  --prefix PATH : ${lib.makeBinPath [ quickshell ]} \
                  --suffix PATH : ${lib.makeBinPath runtimeDeps}

                for cmd in oozeshell-setup oozeshell-start; do
                  makeWrapper $out/share/oozeshell-setup.sh $out/bin/$cmd \
                    --set OOZE_SRC_SHELL $out/share/oozeshell \
                    --set OOZE_SRC_DEFAULTS $defaults \
                    --set-default OOZE_PREFIX ${native}/lib/qt-6/qml \
                    --prefix PATH : ${lib.makeBinPath [ quickshell ]} \
                    --suffix PATH : ${lib.makeBinPath runtimeDeps}
                done
                wrapProgram $out/bin/oozeshell-start --add-flags --start
                runHook postInstall
              '';
              passthru = {
                inherit native quickshell runtimeDeps;
              };
              meta = {
                mainProgram = "oozeshell-start";
                platforms = lib.platforms.linux;
              };
            }
          ) { inherit (pkgs) quickshell; };
        in
        {
          inherit oozeshell native;
          default = oozeshell;
        };
    in
    {
      packages = forAllSystems mkPackages;

      # Módulo de NixOS
      nixosModules.default =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          cfg = config.programs.oozeshell;
        in
        {
          options.programs.oozeshell = {
            enable = lib.mkEnableOption "OozeShell";
            oozewalls.enable = lib.mkEnableOption "OozeWalls desde su flake";
            oozeaudio.enable = lib.mkEnableOption "OozeAudio desde su flake";
            package = lib.mkOption {
              type = lib.types.package;
              default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
            };
          };

          config = lib.mkIf cfg.enable {
            environment.systemPackages = [
              cfg.package
              cfg.package.quickshell
            ]
            ++ cfg.package.runtimeDeps
            ++ (with pkgs; [
              hyprpaper
              hypridle
              hyprlock
              hyprshot
              hyprsunset
              hyprsysteminfo
              hyprpolkitagent
              kitty
              foot
              starship
              fastfetch
              waybar
            ])
            ++ lib.optional (pkgs ? hyprshutdown) pkgs.hyprshutdown
            ++ lib.optional cfg.oozewalls.enable oozewalls.packages.${pkgs.stdenv.hostPlatform.system}.default
            ++ lib.optional cfg.oozeaudio.enable oozeaudio.packages.${pkgs.stdenv.hostPlatform.system}.default;

            programs.hyprland.enable = lib.mkDefault true;
            programs.zsh.enable = lib.mkDefault true;

            environment.sessionVariables.QML_IMPORT_PATH = [ "${cfg.package.native}/lib/qt-6/qml" ];
            environment.sessionVariables.OOZE_PREFIX = "${cfg.package.native}/lib/qt-6/qml";

            fonts.packages = with pkgs; [
              nerd-fonts.jetbrains-mono
              nerd-fonts.symbols-only
              noto-fonts-color-emoji
            ];

            services.pipewire.enable = lib.mkDefault true;
            services.pipewire.pulse.enable = lib.mkDefault true;
            services.upower.enable = lib.mkDefault true;
            services.power-profiles-daemon.enable = lib.mkDefault true;
            networking.networkmanager.enable = lib.mkDefault true;
            hardware.bluetooth.enable = lib.mkDefault true;
          };
        };
    };
}
