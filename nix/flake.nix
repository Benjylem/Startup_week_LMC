{
  description = "Startup Week LMC static showcase site";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      localRoot = builtins.getEnv "PWD";
      impure = localRoot != "";
      root = if impure then localRoot else self.sourceInfo.outPath;

      siteFiles = [
        "package.json"
        "pnpm-lock.yaml"
        "astro.config.mjs"
        "tsconfig.json"
        "src"
        "public"
      ];

      siteFilter =
        path: _type:
        let
          relative = nixpkgs.lib.removePrefix "${root}/" path;
        in
        builtins.elem (builtins.head (nixpkgs.lib.splitString "/" relative)) siteFiles;

      siteSource =
        if impure then
          builtins.path {
            path = root;
            name = "source";
            filter = siteFilter;
          }
        else if builtins.pathExists "${root}/package.json" then
          nixpkgs.lib.cleanSourceWith {
            src = root;
            name = "source";
            filter = siteFilter;
          }
        else
          throw "site sources not found: run from the repository root with --impure, e.g. `nix build ./nix --impure`";

      mkSite =
        pkgs:
        {
          pnameSuffix ? "",
          buildScript ? "build",
          installPhase,
        }:
        let
          pnpm = pkgs.pnpm_10;
          nodejs = pkgs.nodejs_24;
        in
        pkgs.stdenv.mkDerivation (finalAttrs: {
          pname = "startup-week-lmc${pnameSuffix}";
          version = "0.0.1";

          src = siteSource;

          nativeBuildInputs = [
            nodejs
            pnpm
            pkgs.pnpmConfigHook
            pkgs.pnpmBuildHook
          ];

          pnpmDeps = pkgs.fetchPnpmDeps {
            inherit (finalAttrs) pname version src;
            inherit pnpm;
            fetcherVersion = 5;
            hash = "sha256-zRewxSEd6R9dt7N828ERmdYZRc0lquemKcVEzy48W5w=";
          };

          pnpmBuildScript = buildScript;
          ASTRO_TELEMETRY_DISABLED = "1";
          BASE_PATH = "/";

          inherit installPhase;
        });
    in
    {
      packages = forAllSystems (pkgs: {
        default = mkSite pkgs {
          installPhase = ''
            runHook preInstall
            cp -r dist $out
            runHook postInstall
          '';
        };
      });

      checks = forAllSystems (pkgs: {
        build = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
        typecheck = mkSite pkgs {
          pnameSuffix = "-typecheck";
          buildScript = "check";
          installPhase = ''
            touch $out
          '';
        };
        formatting = pkgs.runCommand "check-formatting" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
          nixfmt --check ${./flake.nix}
          touch $out
        '';
      });

      apps = forAllSystems (pkgs: {
        default = {
          type = "app";
          program = "${pkgs.writeShellScript "serve" ''
            exec ${pkgs.lib.getExe pkgs.static-web-server} \
              --root ${self.packages.${pkgs.stdenv.hostPlatform.system}.default} \
              --port "''${PORT:-8080}"
          ''}";
        };

        update-hash = {
          type = "app";
          program = pkgs.lib.getExe (
            pkgs.writeShellApplication {
              name = "update-hash";
              runtimeInputs = [
                pkgs.coreutils
                pkgs.gnugrep
                pkgs.gnused
              ];
              text = builtins.readFile ./update-hash.sh;
            }
          );
        };
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [
            pkgs.nodejs_24
            pkgs.pnpm_10
            pkgs.nixfmt
          ];
          ASTRO_TELEMETRY_DISABLED = "1";
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
