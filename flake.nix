{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = {
    nixpkgs,
    rust-overlay,
    flake-utils,
    ...
  }:
    flake-utils.lib.eachDefaultSystem (
      system: let
        overlays = [(import rust-overlay)];
        pkgs = import nixpkgs {
          inherit system overlays;
        };
        cargoToml = pkgs.lib.importTOML ./Cargo.toml;
      in
        with pkgs; {
          packages.default = pkgs.rustPlatform.buildRustPackage {
            pname = cargoToml.package.name;
            version = cargoToml.package.version;
            src = ./.;
            cargoLock.lockFile = ./Cargo.lock;

            nativeBuildInputs = [pkgs.pkg-config];
            buildInputs = [pkgs.aws-lc];

            SQLX_OFFLINE = "true";
            RUSTFLAGS = "--cfg tokio_unstable";
            doCheck = false;
          };

          devShells.default = mkShell {
            buildInputs = [
              cargo-watch
              websocat
              sqlx-cli

              rust-analyzer
              postgres-language-server
              tokio-console

              (rust-bin.stable.latest.default.override {
                extensions = ["rust-src"];
              })

              (writeShellScriptBin "ci" ''
                set -euo pipefail
                cargo sqlx migrate run
                cargo sqlx prepare
                cargo fmt --all -- --check --color always
                cargo clippy --all-features --workspace -- -D warnings
                cargo test

                nix build
              '')
            ];
            DATABASE_URL = "postgres://postgres:postgres@localhost:5432/habits_axum";
            CORS_ORIGINS = "http://habits.localhost:3000";
            RUST_LOG = "info";
            JWT_SECRET = "very secret";
            TELEGRAM_BOT_TOKEN = "";
            TELEGRAM_BOT_USERNAME = "";
            RUSTFLAGS = "--cfg tokio_unstable";
          };
        }
    );
}
