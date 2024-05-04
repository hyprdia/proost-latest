{
  inputs = {
    flake-utils.url = "github:numtide/flake-utils";
    nixpkgs.url = "nixpkgs/nixos-23.11";

    crane = {
      url = "github:ipetkov/crane";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    fenix = {
      url = "github:nix-community/fenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, crane, fenix, flake-utils, nixpkgs, }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        overlays = [ fenix.overlays.default ];
        pkgs = import nixpkgs { inherit overlays system; };

        toolchain = pkgs.fenix.fromToolchainFile {
          file = ./rust-toolchain.toml;
          sha256 = "sha256-6lRcCTSUmWOh0GheLMTZkY7JC273pWLp2s98Bb2REJQ=";
        };

        rust = (crane.mkLib pkgs).overrideToolchain toolchain;

        proost = {
          args = {
            src = ./.;
            pname = "proost";
            version = "0.3.0";
          };

          cargoArtifacts = rust.buildDepsOnly proost.args;

          coverage = extraArgs:
            rust.cargoLlvmCov (proost.args // {
              cargoArtifacts = proost.cargoArtifacts;
              cargoLlvmCovExtraArgs = extraArgs
                + " --ignore-filename-regex nix/store";

              env = { CARGO_PROFILE = ""; };
            });
        };
      in rec {
        packages = {
          default = packages.proost;

          proost = rust.buildPackage (proost.args // {
            cargoArtifacts = proost.cargoArtifacts;
            meta = with pkgs.lib; {
              description = "A simple proof assistant written in Rust";
              homepage = "https://gitlab.crans.org/loutr/proost";
              license = licenses.gpl3;
            };
          });
        };

        checks = {
          proost = packages.proost;

          clippy = rust.cargoClippy (proost.args // {
            cargoArtifacts = proost.cargoArtifacts;
            cargoClippyExtraArgs = "--all-targets --all-features --no-deps";
          });

          deny = rust.cargoDeny (proost.args // {
            cargoDenyChecks = "all";
          });

          fmt = rust.cargoFmt proost.args;
        } // pkgs.lib.optionalAttrs (pkgs.stdenv.isLinux) {
          coverage-cobertura = proost.coverage "--cobertura --output-path $out";
          coverage-html = proost.coverage "--html --output-dir $out";
          coverage-json = proost.coverage "--json --output-path $out";
        };

        devShells.default = rust.devShell { checks = self.checks.${system}; };

        formatter = pkgs.nixfmt;
      });
}
