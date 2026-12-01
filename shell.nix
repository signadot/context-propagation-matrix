# The flake's dev shell, for a Nix without flakes enabled:
#
#   nix-shell
#
# It reads flake.lock, so both paths pin the same nixpkgs and there is one
# place to update. With flakes: nix develop.
(import
  (
    let lock = builtins.fromJSON (builtins.readFile ./flake.lock); in
    fetchTarball {
      url =
        lock.nodes.flake-compat.locked.url
          or "https://github.com/edolstra/flake-compat/archive/${lock.nodes.flake-compat.locked.rev}.tar.gz";
      sha256 = lock.nodes.flake-compat.locked.narHash;
    }
  )
  { src = ./.; }
).shellNix
