#!/usr/bin/env bash
# Run one or more variants end to end, then aggregate results.
#
#   ./run.sh otel-java datadog-node      # explicit variants
#   ./run.sh all                         # everything in variants.yaml
#   ./run.sh public                      # everything that needs no secret
#   ./run.sh tool:datadog                # every variant of one tool
#   ./run.sh language:python             # every variant of one language
#   NEW_RELIC_LICENSE_KEY=... ./run.sh newrelic-java
#   ./run.sh fetch [-raw] [tag]          # results/latest (+ results/raw) from the latest release
#
# Variants come from variants.yaml (the registry); docker-compose.yml must
# define relay-<id> with profile <id> for each (checked by `cpm validate`).
# Requires Docker + docker compose. The registry-driven CLI (cmd/cpm) runs
# from an image this script builds, so Go is only needed to call cpm
# directly, as the `go run` line below does.
#
# Outputs (results/raw, results/latest, results/MATRIX.md) are gitignored:
# the published copy of every run is a GitHub Release. To work from the
# latest published raw evidence instead of measuring:
#   ./run.sh fetch -raw && go run ./cmd/cpm aggregate
set -uo pipefail
cd "$(dirname "$0")"

if [[ "${1:-}" == "fetch" ]]; then
  shift
  exec scripts/fetch-latest.sh "$@"
fi

# Load .env (gitignored) so the secret check below sees the license key;
# docker compose reads the same file for ${NEW_RELIC_LICENSE_KEY}.
if [[ -f .env ]]; then
  set -a; source .env; set +a
fi

# cpm runs from its own image (cmd/cpm/Dockerfile) rather than with `go run`,
# so that the host needs Docker and nothing else. The image is named as
# compose names the others, <project>-cpm, and built here: after .env, which
# may set COMPOSE_PROJECT_NAME, and once, before the first call (`fetch`
# above never gets this far). With nothing changed the build is all cache.
cpm_image="${COMPOSE_PROJECT_NAME:-cpmatrix}-cpm"
if ! docker image inspect "$cpm_image" >/dev/null 2>&1; then
  echo "==> building $cpm_image (the cpm CLI; the first build pulls the Go image)" >&2
fi
if ! docker build -q -t "$cpm_image" -f cmd/cpm/Dockerfile . >/dev/null; then
  echo "could not build $cpm_image (the cpm CLI); for the full output: docker build -f cmd/cpm/Dockerfile ." >&2
  exit 1
fi
# The repository is mounted at the image's working directory, and cpm runs as
# the invoking user so that what it writes under results/ is not root's on
# Linux. Not under rootless Docker: there the container's root already is the
# invoking user, and any other uid is one that cannot write to the mount.
# No TTY: stdout is cpm's alone, and the calls below capture it.
# GITHUB_SHA is passed on because `cpm aggregate` records it when it is set.
cpm_user=(--user "$(id -u):$(id -g)")
if [[ "$(docker info --format '{{.SecurityOptions}}' 2>/dev/null)" == *rootless* ]]; then
  cpm_user=()
fi
cpm() {
  docker run --rm ${cpm_user[@]+"${cpm_user[@]}"} -e GITHUB_SHA -v "$PWD:/work" "$cpm_image" "$@"
}

if [[ $# -eq 0 ]]; then
  echo "usage: $0 <variant>...|all|public|tool:<tool>|language:<lang>" >&2
  echo "       $0 fetch [-raw] [tag]" >&2
  echo "variants:" >&2
  cpm list | sed 's/^/  /' >&2
  exit 2
fi

# Bind-mount targets for the driver (raw results) and sink (observation log).
mkdir -p results/raw results/data

# Read once and matched from a variable: `cpm list | grep -q` under pipefail
# fails whenever grep exits on an early match while the list is still being
# written, and a registered variant is then reported as unknown.
known=$(cpm list) || exit 1

variants=()
for arg in "$@"; do
  case "$arg" in
    all)         variants+=($(cpm list)) ;;
    public)      variants+=($(cpm list -no-secret)) ;;
    tool:*)      variants+=($(cpm list -tool "${arg#tool:}")) ;;
    language:*)  variants+=($(cpm list -language "${arg#language:}")) ;;
    *)
      if ! grep -qxF -- "$arg" <<<"$known"; then
        echo "unknown variant: $arg (see: $0 with no args)" >&2
        exit 2
      fi
      variants+=("$arg") ;;
  esac
done

# Variants whose tool needs a secret (currently New Relic): skipped when the
# secret is absent, and primed before measuring because their agents only
# emit propagation headers after an async backend handshake.
secret_variants=" $(cpm list -secret | tr '\n' ' ') "
needs_secret() { [[ "$secret_variants" == *" $1 "* ]]; }

echo "==> validating registry against docker-compose.yml"
cpm validate >/dev/null || exit 1

echo "==> starting infra (kafka, rabbitmq, sink)"
docker compose up -d --build kafka rabbitmq sink || exit 1
docker compose build driver || exit 1

failures=()
for v in "${variants[@]}"; do
  if needs_secret "$v" && [[ -z "${NEW_RELIC_LICENSE_KEY:-}" ]]; then
    echo "==> SKIP $v (NEW_RELIC_LICENSE_KEY not set)"
    continue
  fi
  echo "==> running variant $v"
  # Pre-create topics: some Kafka clients (e.g. kafkajs) crash at startup if
  # the subscribed topic does not exist yet.
  docker compose exec -T kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 \
    --create --if-not-exists --topic "relay-in-$v" --partitions 1 --replication-factor 1 >/dev/null 2>&1
  docker compose exec -T kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 \
    --create --if-not-exists --topic sink-in --partitions 1 --replication-factor 1 >/dev/null 2>&1
  if ! docker compose up -d --build "relay-$v"; then
    echo "==> BUILD/START FAILED: $v"
    failures+=("$v")
    continue
  fi
  if needs_secret "$v"; then
    echo "==> priming $v (agent connects lazily; first pass discarded)"
    sleep 5
    docker compose run --rm driver -variant "$v" >/dev/null 2>&1 || true
    sleep "${NEWRELIC_SETTLE_SECONDS:-10}"
  fi
  if ! docker compose run --rm driver -variant "$v"; then
    echo "==> DRIVER FAILED: $v"
    failures+=("$v")
  fi
  docker compose stop -t 2 "relay-$v" >/dev/null 2>&1
  docker compose rm -f "relay-$v" >/dev/null 2>&1
done

echo
echo "==> aggregating results/raw -> results/latest (results.json, MATRIX.md)"
cpm aggregate -kind local -matrix-md results/MATRIX.md || failures+=("aggregate")

if [[ ${#failures[@]} -gt 0 ]]; then
  echo "failed: ${failures[*]}"
  exit 1
fi
echo "all requested variants completed; see results/latest/"
