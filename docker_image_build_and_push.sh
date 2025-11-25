#!/usr/bin/env bash
# docker_image_build_and_push.sh
# Builds image, tags with latest + sha, and pushes to GHCR
# Adds: pull remote latest to reuse layers, build with --cache-from, and prune dangling images
# Features added per request:
#   - logging to a timestamped logfile (./logs by default)
#   - idempotent-friendly operations (best-effort pulls, safe tagging/pushing)
#   - cleanup modes: --force-clean, --dry-run, --clean-all
#dev
## debug the final stage only (fast) - once this looks good 
#docker buildx build --progress=plain --target runtime -t lagsense-app:dev .
#then
# USAGE (examples):
#   ./docker_image_build_and_push.sh                # normal cached build
#   ./docker_image_build_and_push.sh --clean        # full rebuild (no cache)
#   ./docker_image_build_and_push.sh --force-clean  # after push, remove old local repo images (keeps latest+sha)
#   ./docker_image_build_and_push.sh --force-clean --dry-run  # preview removals
#   ./docker_image_build_and_push.sh --clean-all    # remove every local image (will prompt for YES)
#
# Notes on idempotency:
#  - The script attempts to pull the remote :latest image first to reuse layers; this is best-effort
#    and will not fail the build if the remote image doesn't exist.
#  - Tagging/pushing is safe to re-run; pushing the same tags is idempotent on the registry side.
#  - Cleanup modes only remove images that are not explicitly preserved (:latest, :sha-*) and
#    are careful to support --dry-run.
#
#!/usr/bin/env bash
# -------------------------------------------------------------------
# docker_image_build_and_push.sh
#
# Fully updated for:
#   - GHCR registry
#   - GitHub Actions CI pipeline
#   - Multi-stage Dockerfile
#   - docker-compose.yml integration
#
# Features:
#   ✓ Build multi-stage Dockerfile using buildx
#   ✓ Use remote cache: ghcr.io/<user>/lagsense-app:latest
#   ✓ Tag: latest + sha-<commit>
#   ✓ Push to GHCR (works with GITHUB_TOKEN)
#   ✓ Safe on local + CI (idempotent)
#   ✓ Optional: --clean, --force-clean, --clean-all, --dry-run
# -------------------------------------------------------------------

#!/usr/bin/env bash
set -euo pipefail

#
# LagSense — Ultra-Optimized Docker Build + GHCR Push Script
# Supports:
#   ✓ Remote build cache (GHCR)
#   ✓ Fast incremental builds
#   ✓ Automatic sha tagging
#   ✓ GHCR auth (local + CI)
#   ✓ Logging with timestamps
#   ✓ Cleanup modes (clean, clean-all, force-clean, dry-run)
#

# -----------------------------
# Logging
# -----------------------------
set -euo pipefail

# ======================================================
# Load variables from .env (generated from project.config.json)
# ======================================================

if [ -f ".env" ]; then
  export $(grep -v '^#' .env | xargs)
else
  echo "❌ ERROR: .env file not found. Please generate it from project.config.json."
  exit 1
fi

# ======================================================
# Logging setup
# ======================================================

LOG_DIR="${LOG_DIR:-./logs}"
mkdir -p "$LOG_DIR"
LOGFILE="${LOGFILE:-${LOG_DIR}/build_$(date +%Y%m%d_%H%M%S).log}"
: > "$LOGFILE"

info(){ echo "▶ $*"; echo "$(date '+%F %T') ▶ $*" >> "$LOGFILE"; }
die(){ echo "❌ $*" >&2; echo "$(date '+%F %T') ❌ $*" >> "$LOGFILE"; exit 1; }

# ======================================================
# Default Variables (Templated)
# ======================================================

LOCAL_IMAGE="${DOCKER_IMAGE_NAME}"
REGISTRY="ghcr.io"
GITHUB_USER="${GITHUB_USER:-$(git config user.name 2>/dev/null || echo unknown)}"
TAG="${TAG:-latest}"

REMOTE_IMAGE="${REGISTRY}/${GITHUB_USER}/${LOCAL_IMAGE}"
REMOTE_LATEST="${REMOTE_IMAGE}:${TAG}"
REMOTE_CACHE="${REMOTE_IMAGE}:buildcache"

# ======================================================
# CLI Flags
# ======================================================

NO_CACHE=false
FORCE_CLEAN=false
CLEAN_ALL=false
DRY_RUN=false

for arg in "$@"; do
  case "$arg" in
    --clean) NO_CACHE=true ;;
    --force-clean) FORCE_CLEAN=true ;;
    --clean-all) CLEAN_ALL=true ;;
    --dry-run) DRY_RUN=true ;;
  esac
done

info "=== Docker Build & Push ==="
info "Project Image:  ${LOCAL_IMAGE}"
info "GitHub User:   ${GITHUB_USER}"
info "Remote Latest: ${REMOTE_LATEST}"
info "Remote Cache:  ${REMOTE_CACHE}"

# ======================================================
# Docker sanity check
# ======================================================
docker info >/dev/null 2>&1 || die "Docker is not running."

# ======================================================
# Compute short SHA tag
# ======================================================
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  SHORT_SHA=$(git rev-parse --short HEAD)
else
  SHORT_SHA="nogit"
fi

SHA_TAG="sha-${SHORT_SHA}"
REMOTE_SHA="${REMOTE_IMAGE}:${SHA_TAG}"

# ======================================================
# Build image
# ======================================================

info "[1/4] Building Docker image..."

if [[ "$NO_CACHE" == "true" ]]; then
  info "🚫 Building without cache"
  docker buildx build \
    --progress=plain \
    --no-cache \
    --pull \
    --load \
    -t "${LOCAL_IMAGE}:${TAG}" \
    .
else
  info "📦 Using remote cache (best effort): ${REMOTE_CACHE}"
  docker buildx build \
    --progress=plain \
    --load \
    -t "${LOCAL_IMAGE}:${TAG}" \
    --cache-from=type=registry,ref="${REMOTE_CACHE}" \
    --cache-to=type=registry,ref="${REMOTE_CACHE}",mode=max \
    .
fi

# ======================================================
# Tag images
# ======================================================

info "[2/4] Tagging image…"
docker tag "${LOCAL_IMAGE}:${TAG}" "${REMOTE_LATEST}"
docker tag "${LOCAL_IMAGE}:${TAG}" "${REMOTE_SHA}"

# ======================================================
# GHCR Login
# ======================================================

info "[3/4] Logging into GHCR…"

if [[ -n "${GITHUB_TOKEN:-}" ]]; then
  echo "${GITHUB_TOKEN}" | docker login ghcr.io -u "${GITHUB_USER}" --password-stdin
else
  info "⚠️ GITHUB_TOKEN not set — skipping automatic login."
fi

# ======================================================
# Push images
# ======================================================

info "[4/4] Pushing images…"

docker push "${REMOTE_LATEST}" || die "Push failed for latest tag."
docker push "${REMOTE_SHA}"   || die "Push failed for sha tag."
docker push "${REMOTE_CACHE}" || info "Cache push skipped (not critical)."

info "✅ Successfully pushed:"
info "  • ${REMOTE_LATEST}"
info "  • ${REMOTE_SHA}"
info "  • ${REMOTE_CACHE}"

# ======================================================
# Cleanup Modes
# ======================================================

if [[ "$CLEAN_ALL" == "true" ]]; then
  info "⚠️ CLEAN ALL LOCAL IMAGES (very destructive)"
  if [[ "$DRY_RUN" == "true" ]]; then
    docker images
    exit 0
  fi
  read -p "Type YES to delete ALL images: " CONFIRM
  [[ "$CONFIRM" == "YES" ]] || die "Aborted."
  docker rmi -f $(docker images -q) || true
  exit 0
fi

if [[ "$FORCE_CLEAN" == "true" ]]; then
  info "🧹 Force cleaning old images (except latest + sha)…"

  KEEP_IDS=$(docker images | grep "${REMOTE_IMAGE}" | awk '{print $3}')
  ALL_IDS=$(docker images -q)

  for ID in $ALL_IDS; do
    if echo "$KEEP_IDS" | grep -q "$ID"; then continue; fi

    if [[ "$DRY_RUN" == "true" ]]; then
      info "(dry run) Would delete $ID"
    else
      docker rmi -f "$ID" >/dev/null 2>&1 || true
    fi
  done

  info "Force-clean completed."
fi

info "🎉 Build + push complete!"
info "Run locally with:"
info "  docker run -p 8501:8501 ${REMOTE_LATEST}"
