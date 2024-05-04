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

  outputs = {
    self,
    crane,
    fenix,
    flake-utils,
    nixpkgs,
  }:
    flake-utils.lib.eachDefaultSystem (system: let
      overlays = [fenix.overlays.default];
      pkgs = import nixpkgs {inherit overlays system;};

      toolchain = pkgs.fenix.fromToolchainFile {
        file = ./rust-toolchain.toml;
        sha256 = "sha256-6lRcCTSUmWOh0GheLMTZkY7JC273pWLp2s98Bb2REJQ=";
      };
      rust = (crane.mkLib pkgs).overrideToolchain toolchain;
    in rec {
      packages = {
        default = packages.proost;

        proost = let
          src = ./.;
          pname = "proost";
          version = "0.3.0";

          cargoArtifacts = rust.buildDepsOnly {
            inherit pname src version;
          };
        in
          rust.buildPackage {
            inherit cargoArtifacts pname src version;

            meta = with pkgs.lib; {
              description = "A simple proof assistant written in Rust";
              homepage = "https://gitlab.crans.org/loutr/proost";
              license = licenses.gpl3;
            };
          };
      };

      devShells.default = pkgs.mkShell {
        inputsFrom = with packages; [proost];
        packages = with pkgs; [cargo-deny cargo-llvm-cov];
      };

      formatter = pkgs.alejandra;
    });
}
