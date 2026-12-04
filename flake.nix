# SPDX-License-Identifier: AGPL-3.0-only
{
  description = "46Anarchy Minecraft launcher";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
          version = (builtins.fromTOML (builtins.readFile ./Cargo.toml)).package.version;
          launcher = pkgs.rustPlatform.buildRustPackage {
            pname = "46anarchy-launcher";
            inherit version;
            src = ./.;
            cargoLock.lockFile = ./Cargo.lock;

            cargoBuildFlags = [
              "--package" "launcher"
              "--features" "launcher-ui/tauri-backend"
            ];

            nativeBuildInputs = [
              pkgs.pkg-config
              pkgs.wrapGAppsHook3
            ];
            buildInputs = with pkgs; [
              cairo
              dbus
              gdk-pixbuf
              glib
              gsettings-desktop-schemas
              gtk3
              libsoup_3
              webkitgtk_4_1
            ];

            postInstall = ''
              ln -s launcher "$out/bin/46anarchy"
            '';

            meta = {
              description = "Native Minecraft launcher for 46Anarchy";
              homepage = "https://github.com/46Anarchy/46Launcher";
              license = pkgs.lib.licenses.agpl3Only;
              mainProgram = "46anarchy";
              platforms = systems;
            };
          };
        in
        {
          default = launcher;
          inherit launcher;
        });

      apps = forAllSystems (system: {
        default = {
          type = "app";
          program = "${self.packages.${system}.default}/bin/46anarchy";
        };
      });

      devShells = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              cargo
              cargo-tauri
              clippy
              pkg-config
              rustc
              rustfmt
            ];
            buildInputs = with pkgs; [
              cairo
              dbus
              gdk-pixbuf
              glib
              gsettings-desktop-schemas
              gtk3
              libsoup_3
              webkitgtk_4_1
            ];
          };
        });
    };
}
