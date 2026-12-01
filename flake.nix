{
  # A Nix development shell for the harness: the tools run.sh and the scripts
  # reach for, at versions that do not drift from the ones CI uses.
  #
  # What it gives you is the *host* side of a run — the Go that builds the cpm
  # CLI, the driver and the sink, plus the handful of commands the scripts
  # call. The relays themselves are containers, so nothing here pins a Java,
  # Node, Python, .NET, Ruby, PHP or Rust toolchain: those come from the
  # Dockerfiles, which is the point of measuring them that way.
  #
  # The container runtime is deliberately NOT in this shell, because Nix
  # cannot provide the part that matters. A daemon is a system service, and on
  # macOS there isn't one at all without a VM. Putting a second `docker` on
  # PATH would also hide the compose plugin that Docker Desktop, OrbStack and
  # colima install under ~/.docker/cli-plugins, so `docker compose` — which
  # run.sh uses on every variant — would stop working inside the shell and
  # work outside it. The shell checks for Docker instead, and says what is
  # missing.
  #
  #   nix develop            # the shell
  #   nix develop -c ./run.sh otel-go
  #   nix flake check        # the toolchain pins agree, scripts parse, go test
  #
  # direnv users: `direnv allow` picks it up through .envrc. Without flakes,
  # shell.nix gives the same shell.
  description = "context-propagation-matrix — host toolchain for running the harness";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Lets shell.nix offer the same shell to a Nix without flakes enabled.
    flake-compat = {
      url = "github:edolstra/flake-compat";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # go.mod says `go 1.26.0`; go_1_26 is what satisfies it. The two are
      # checked against each other in `nix flake check`, so this cannot drift
      # past a Dependabot bump of the go directive without someone noticing.
      goFor = pkgs: pkgs.go_1_26;

      toolsFor = pkgs: [
        (goFor pkgs)
        pkgs.gh # scripts/fetch-latest.sh, create-release.sh, publish-versions.sh
        pkgs.jq # the release and version scripts read GitHub's JSON with it
        pkgs.git
        # bash 5, so a script is read the way CI reads it rather than the way
        # macOS's bash 3.2 would. The scripts are written to run under both.
        pkgs.bashInteractive
      ];
      # Nothing here needs make or protoc: the only `go:generate` in the tree
      # runs orchestrion through `go run`, and gen/cpmatrix is committed.
    in
    {
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = toolsFor pkgs;

          # GOPATH and GOCACHE are left where the host has them. Both are safe
          # to share with another Go: the module cache is content-addressed,
          # and the build cache is keyed by compiler version. Pointing them
          # into the checkout would only make every shell re-download the
          # module graph.
          shellHook = ''
            echo "context-propagation-matrix: $(go version | cut -d' ' -f3)"

            if ! command -v docker >/dev/null 2>&1; then
              echo
              echo "  docker is not on PATH. The relays are containers, so a run needs one:"
              echo "    macOS   Docker Desktop, OrbStack or colima"
              echo "    Linux   your distribution's docker, or podman with the docker shim"
              echo "  Everything that does not measure — go test, cpm validate, the"
              echo "  script checks, ./run.sh fetch — works without it."
            elif ! docker compose version >/dev/null 2>&1; then
              echo
              echo "  docker is on PATH but 'docker compose' is not. run.sh needs compose v2."
            fi
          '';
        };
      });

      # What CI can check about the shell without Docker and without network.
      # go test is not here: the sandbox has no network, so running it would
      # mean vendoring the module graph and chasing a vendorHash on every
      # dependency bump. The `go` job already runs it.
      checks = forAllSystems (pkgs:
        let go = goFor pkgs; in
        {
          # The pin above must keep satisfying go.mod. Dependabot raises the
          # `go` directive when a dependency needs it (see
          # scripts/check-toolchains.sh); this is the same guard, for the
          # version Nix hands out. go.version is known at evaluation time, so
          # this compares two strings and never builds a Go.
          go-version-satisfies-go-mod = pkgs.runCommand "go-version-satisfies-go-mod" { } ''
            want=$(awk '$1=="go"{print $2}' ${./go.mod})
            have=${go.version}
            printf 'go.mod wants %s; nix gives %s\n' "$want" "$have"
            [ "$(printf '%s\n%s\n' "$want" "$have" | sort -V | tail -1)" = "$have" ] || {
              echo "the flake's Go is older than go.mod requires — raise goFor in flake.nix" >&2
              exit 1
            }
            touch $out
          '';

          # verify.yml's "shell scripts parse" step, so a syntax error shows up
          # in `nix flake check` too.
          scripts-parse = pkgs.runCommand "scripts-parse"
            { nativeBuildInputs = [ pkgs.bash ]; } ''
            cd ${./.}
            for f in run.sh scripts/*.sh; do bash -n "$f" || exit 1; done
            touch $out
          '';
        });

      formatter = forAllSystems (pkgs: pkgs.nixpkgs-fmt);
    };
}
