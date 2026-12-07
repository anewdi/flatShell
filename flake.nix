{
  outputs =
    {
      self,
      nixpkgs,
      ags,
      astal,
      gtksave,
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      commonPkgs = with astal.packages.${system}; [
        hyprland
        brightness
        io
        battery
        network
        wireplumber
        bluetooth
        powerprofiles
        notifd
        mpris
        astal4
        pkgs.libadwaita
        pkgs.dejavu_fonts
      ];
    in
    {
      packages.${system}.default = pkgs.stdenv.mkDerivation {
        version = "2.0.0";
        pname = "flatShell";
        meta.mainProgram = "flatShell";
        src = ./.;

        nativeBuildInputs = with pkgs; [
          wrapGAppsHook4
          gobject-introspection
          ags.packages.${system}.default
        ];

        buildInputs = [
          pkgs.gjs
          pkgs.glib
        ]
        ++ commonPkgs;

        installPhase = ''
          mkdir -p $out/bin
          ags bundle -g 4 app.tsx $out/bin/flatShell 
        '';

        preFixup = ''
          gappsWrapperArgs+=(
            --prefix PATH : ${
              pkgs.lib.makeBinPath (
                with pkgs;
                [
                  gtksave.packages.${system}.default
                  jq
                  wf-recorder
                  playerctl
                  gnome-control-center
                ]
              )
            }
          )
        '';
      };

      nixosModules = {
        flatShell = { lib, config, ... }: {
          options.services.flatShell.enable = lib.mkEnableOption "";
          config = lib.mkIf config.services.flatShell.enable {
            systemd.user.services.flatShell = {
              Unit.Description = "flatShell desktop shell";
              Service = {
                ExecStart = "${lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.default}";
                Restart = "on-failure";
              };
              Install.WantedBy = [ "graphical-session.target" ];
            };
          };
        };
        default = self.nixosModules.flatShell;
      };

      devShells.${system} = {
        default = pkgs.mkShell {
          buildInputs = [
            (ags.packages.${system}.default.override {
              extraPackages = commonPkgs;
            })
            pkgs.prettierd
            pkgs.typescript-language-server
          ];
        };
      };
    };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";

    ags = {
      url = "github:Aylur/ags";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.astal.follows = "astal";
    };
    astal = {
      url = "github:Aylur/astal";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    gtksave = {
      url = "github:anewdi/gtksave";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
