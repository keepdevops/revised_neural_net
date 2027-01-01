#!/usr/bin/env bash
# One-command installer for revised_neural_net (keepdevops/revised_neural_net Releases).
#
# Usage:
#   curl -fsSL https://keepdevops.github.io/revised_neural_net/install.sh | bash
#   curl -fsSL https://keepdevops.github.io/revised_neural_net/install.sh | bash -s -- --yes
#   ./install.sh --uninstall
#   ./install.sh --version
set -euo pipefail

INSTALLER_VERSION="1.1.0"
REPO="${REVISED_NEURAL_NET_REPO:-keepdevops/revised_neural_net}"
INSTALL_ROOT="${REVISED_NEURAL_NET_HOME:-${HOME}/.revised_neural_net}"
BIN_DIR="${REVISED_NEURAL_NET_BIN_DIR:-${HOME}/.local/bin}"
API_BASE="${REVISED_NEURAL_NET_API_BASE:-https://api.github.com}"

YES=0
DO_UNINSTALL=0
SHOW_VERSION=0
TMP_DIR=""
PLATFORM=""
OS_FAMILY=""
PY_BIN=""

LAUNCHERS=(rnn-train rnn-predict rnn-sample-data rnn-view-results rnn-gui)

cleanup() {
  if [[ -n "${TMP_DIR}" && -d "${TMP_DIR}" ]]; then
    rm -rf "${TMP_DIR}"
  fi
}
trap cleanup EXIT

log() { echo "install.sh: $*"; }
die() { echo "install.sh: ERROR: $*" >&2; exit 1; }

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "missing required command: $1"
}

usage() {
  cat <<EOF
revised_neural_net installer ${INSTALLER_VERSION}

Usage:
  install.sh [--yes] [--uninstall] [--version] [-h|--help]

  --yes         Assume yes for the single sudo/prereq prompt
  --uninstall   Remove install root and launcher scripts
  --version     Print installer and installed package versions
  -h, --help    Show this help

Env:
  REVISED_NEURAL_NET_HOME      Install root (default: ~/.revised_neural_net)
  REVISED_NEURAL_NET_BIN_DIR   Launcher directory (default: ~/.local/bin)
  REVISED_NEURAL_NET_REPO      GitHub repo (default: keepdevops/revised_neural_net)
EOF
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --yes|-y) YES=1 ;;
      --uninstall) DO_UNINSTALL=1 ;;
      --version) SHOW_VERSION=1 ;;
      -h|--help) usage; exit 0 ;;
      *) die "unknown flag: $1 (try --help)" ;;
    esac
    shift
  done
}

prompt_confirm() {
  local msg="$1"
  local reply=""
  if [[ "${YES}" -eq 1 ]]; then
    log "${msg} [yes]"
    return 0
  fi
  if [[ -r /dev/tty ]]; then
    printf '%s [y/N] ' "${msg}" >/dev/tty
    read -r reply </dev/tty || true
  elif [[ -t 0 ]]; then
    printf '%s [y/N] ' "${msg}"
    read -r reply || true
  else
    die "need confirmation but stdin is not a TTY. Re-run with --yes, for example: curl -fsSL .../install.sh | bash -s -- --yes"
  fi
  case "${reply}" in
    y|Y|yes|YES) return 0 ;;
    *) die "aborted (no packages installed)" ;;
  esac
}

run_root() {
  if [[ "$(id -u)" -eq 0 ]]; then
    "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    die "need root privileges to install packages, and sudo was not found"
  fi
}

detect_platform() {
  local os arch
  os="$(uname -s | tr '[:upper:]' '[:lower:]')"
  arch="$(uname -m)"

  case "${os}" in
    linux) os="linux" ;;
    darwin) os="darwin" ;;
    *) die "unsupported OS: $(uname -s). Supported: Linux and macOS." ;;
  esac

  case "${arch}" in
    x86_64|amd64) arch="x86_64" ;;
    aarch64|arm64) arch="arm64" ;;
    *) die "unsupported architecture: ${arch}" ;;
  esac

  PLATFORM="${os}-${arch}"
  case "${PLATFORM}" in
    linux-x86_64|linux-arm64|darwin-x86_64|darwin-arm64) ;;
    *) die "unsupported platform: ${PLATFORM}" ;;
  esac

  if [[ "${os}" == "linux" ]]; then
    if [[ -r /etc/os-release ]]; then
      # shellcheck disable=SC1091
      . /etc/os-release
      case "${ID_LIKE:-}:${ID:-}" in
        *debian*:*|*:*debian*|*:*ubuntu*|*:*linuxmint*) OS_FAMILY="debian" ;;
        *rhel*:*|*fedora*:*|*:*fedora*|*:*rhel*|*:*centos*|*:*rocky*|*:*almalinux*) OS_FAMILY="rhel" ;;
        *)
          case "${ID:-}" in
            debian|ubuntu|linuxmint|pop) OS_FAMILY="debian" ;;
            fedora|rhel|centos|rocky|almalinux) OS_FAMILY="rhel" ;;
            *) OS_FAMILY="unknown" ;;
          esac
          ;;
      esac
    else
      OS_FAMILY="unknown"
    fi
  else
    OS_FAMILY="darwin"
  fi
}

find_python() {
  local cand
  for cand in python3.12 python3; do
    if command -v "${cand}" >/dev/null 2>&1; then
      if "${cand}" -c 'import sys; raise SystemExit(0 if sys.version_info[:2] >= (3, 12) else 1)' 2>/dev/null; then
        PY_BIN="$(command -v "${cand}")"
        return 0
      fi
    fi
  done
  # Homebrew python@3.12 may not be on PATH yet
  if [[ "${OS_FAMILY}" == "darwin" ]]; then
    for cand in \
      /opt/homebrew/opt/python@3.12/bin/python3.12 \
      /usr/local/opt/python@3.12/bin/python3.12
    do
      if [[ -x "${cand}" ]] && "${cand}" -c 'import sys; raise SystemExit(0 if sys.version_info[:2] >= (3, 12) else 1)' 2>/dev/null; then
        PY_BIN="${cand}"
        return 0
      fi
    done
  fi
  PY_BIN=""
  return 1
}

python_has_venv() {
  local py="$1"
  "${py}" -c 'import venv, ensurepip' >/dev/null 2>&1
}

python_has_tk() {
  local py="$1"
  "${py}" -c 'import tkinter' >/dev/null 2>&1
}

ensure_prereqs() {
  local need_python=0 need_venv=0 need_tk=0
  local pkgs=()

  if ! find_python; then
    need_python=1
  else
    if ! python_has_venv "${PY_BIN}"; then
      need_venv=1
    fi
    if ! python_has_tk "${PY_BIN}"; then
      need_tk=1
    fi
  fi

  if [[ "${need_python}" -eq 0 && "${need_venv}" -eq 0 && "${need_tk}" -eq 0 ]]; then
    log "prerequisites ok (${PY_BIN})"
    return 0
  fi

  case "${OS_FAMILY}" in
    debian)
      [[ "${need_python}" -eq 1 ]] && pkgs+=(python3.12)
      [[ "${need_venv}" -eq 1 || "${need_python}" -eq 1 ]] && pkgs+=(python3.12-venv)
      [[ "${need_tk}" -eq 1 || "${need_python}" -eq 1 ]] && pkgs+=(python3-tk)
      ;;
    rhel)
      [[ "${need_python}" -eq 1 ]] && pkgs+=(python3.12)
      [[ "${need_venv}" -eq 1 || "${need_python}" -eq 1 ]] && pkgs+=(python3.12-venv python3-venv)
      [[ "${need_tk}" -eq 1 || "${need_python}" -eq 1 ]] && pkgs+=(python3-tkinter)
      ;;
    darwin)
      need_cmd brew
      pkgs+=(python@3.12 python-tk@3.12)
      # On mac, brew formulas are the unit of install even if only tk is missing.
      if [[ "${need_python}" -eq 0 && "${need_venv}" -eq 0 && "${need_tk}" -eq 1 ]]; then
        pkgs=(python-tk@3.12)
      elif [[ "${need_python}" -eq 0 && "${need_venv}" -eq 1 && "${need_tk}" -eq 0 ]]; then
        # venv should ship with python@3.12; reinstall/ensure python@3.12
        pkgs=(python@3.12)
      fi
      ;;
    *)
      die "cannot auto-install prerequisites on this OS. Need Python 3.12+ with venv and tkinter."
      ;;
  esac

  log "missing prerequisites (python=${need_python} venv=${need_venv} tk=${need_tk})"
  prompt_confirm "Install system packages (${pkgs[*]})?"

  case "${OS_FAMILY}" in
    debian)
      run_root apt-get update
      run_root env DEBIAN_FRONTEND=noninteractive apt-get install -y "${pkgs[@]}"
      ;;
    rhel)
      if command -v dnf >/dev/null 2>&1; then
        run_root dnf install -y "${pkgs[@]}"
      elif command -v yum >/dev/null 2>&1; then
        run_root yum install -y "${pkgs[@]}"
      else
        die "need dnf or yum"
      fi
      ;;
    darwin)
      if ! brew install "${pkgs[@]}"; then
        # Fallback formula name used on some Homebrew taps/versions
        if [[ " ${pkgs[*]} " == *" python-tk@3.12 "* ]]; then
          log "retrying with python-tk formula alias..."
          brew install python@3.12 python-tk || die "brew install failed"
        else
          die "brew install failed"
        fi
      fi
      # Ensure brew python is preferred for the rest of this run
      if [[ -x /opt/homebrew/opt/python@3.12/bin/python3.12 ]]; then
        export PATH="/opt/homebrew/opt/python@3.12/bin:${PATH}"
      elif [[ -x /usr/local/opt/python@3.12/bin/python3.12 ]]; then
        export PATH="/usr/local/opt/python@3.12/bin:${PATH}"
      fi
      ;;
  esac

  find_python || die "Python 3.12+ still not found after package install"
  python_has_venv "${PY_BIN}" || die "venv/ensurepip still missing after package install"
  python_has_tk "${PY_BIN}" || die "tkinter still missing after package install"
  log "prerequisites installed (${PY_BIN})"
}

fetch_latest_release_json() {
  local url="${API_BASE}/repos/${REPO}/releases/latest"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL \
      -H "Accept: application/vnd.github+json" \
      -H "X-GitHub-Api-Version: 2022-11-28" \
      "${url}"
  else
    wget -qO- \
      --header="Accept: application/vnd.github+json" \
      --header="X-GitHub-Api-Version: 2022-11-28" \
      "${url}"
  fi
}

download_file() {
  local url="$1"
  local out="$2"
  if command -v curl >/dev/null 2>&1; then
    curl -fL --retry 3 --retry-delay 2 -o "${out}" "${url}"
  else
    wget -O "${out}" "${url}"
  fi
}

pick_asset() {
  local release_json_file="$1"
  local tag="$2"
  local platform="$3"
  TAG="${tag}" PLATFORM="${platform}" RELEASE_JSON_FILE="${release_json_file}" "${PY_BIN}" - <<'PY'
import json, os, re
tag = os.environ["TAG"]
platform = os.environ["PLATFORM"]
with open(os.environ["RELEASE_JSON_FILE"], encoding="utf-8") as fh:
    data = json.load(fh)
assets = data.get("assets") or []
tag_bare = tag[1:] if tag.startswith("v") else tag
preferred = [
    f"revised_neural_net-{tag_bare}.tar.gz",
    f"revised_neural_net-{tag}.tar.gz",
    f"revised_neural_net-{tag_bare}-{platform}.tar.gz",
    f"revised_neural_net-{tag}-{platform}.tar.gz",
]
exact = None
fuzzy = None
for a in assets:
    name = a.get("name") or ""
    url = a.get("browser_download_url") or ""
    if not name or not url:
        continue
    if name in preferred:
        exact = (name, url)
        break
    if name.startswith("revised_neural_net") and name.endswith(".tar.gz"):
        # Pure-Python package (no platform infix) is valid on Linux and macOS.
        if platform in name or re.search(r"revised_neural_net-v?\d", name):
            fuzzy = fuzzy or (name, url)
chosen = exact or fuzzy
if chosen:
    print(f"{chosen[0]}\t{chosen[1]}")
PY
}

write_launcher() {
  local name="$1"
  local rel_script="$2"
  local dest="${BIN_DIR}/${name}"
  cat > "${dest}" <<EOF
#!/usr/bin/env bash
set -euo pipefail
ROOT="\${REVISED_NEURAL_NET_CURRENT:-${INSTALL_ROOT}/current}"
VENV="\${ROOT}/.venv"
if [[ ! -x "\${VENV}/bin/python" ]]; then
  echo "${name}: missing venv at \${VENV}; re-run install.sh" >&2
  exit 1
fi
export PYTHONPATH="\${ROOT}\${PYTHONPATH:+:\${PYTHONPATH}}"
exec "\${VENV}/bin/python" "\${ROOT}/${rel_script}" "\$@"
EOF
  chmod 755 "${dest}"
}

setup_venv() {
  local root="$1"
  local py="${PY_BIN}"

  [[ -n "${py}" ]] || die "internal error: PY_BIN unset"
  log "Creating virtualenv with ${py}..."
  # Idempotent: recreate venv cleanly
  rm -rf "${root}/.venv"
  if ! "${py}" -m venv "${root}/.venv"; then
    die "Failed to create virtualenv"
  fi
  # shellcheck disable=SC1091
  source "${root}/.venv/bin/activate"
  python -m pip install -U pip
  python -m pip install -r "${root}/requirements.txt"
  deactivate
}

print_version() {
  echo "installer ${INSTALLER_VERSION}"
  if [[ -f "${INSTALL_ROOT}/installed-tag" ]]; then
    echo "package tag $(tr -d '\n' < "${INSTALL_ROOT}/installed-tag")"
  fi
  if [[ -L "${INSTALL_ROOT}/current" || -d "${INSTALL_ROOT}/current" ]]; then
    local cur
    if command -v realpath >/dev/null 2>&1; then
      cur="$(realpath "${INSTALL_ROOT}/current")"
    elif cur="$(readlink "${INSTALL_ROOT}/current" 2>/dev/null)"; then
      :
    else
      cur="${INSTALL_ROOT}/current"
    fi
    echo "installed ${cur}"
  else
    echo "installed (none)"
  fi
}

do_uninstall() {
  log "uninstalling from ${INSTALL_ROOT} and ${BIN_DIR}..."
  local name
  for name in "${LAUNCHERS[@]}"; do
    rm -f "${BIN_DIR}/${name}"
  done
  rm -rf "${INSTALL_ROOT}"
  log "uninstall complete"
}

health_check() {
  local work model_dir
  export PATH="${BIN_DIR}:${PATH}"
  export MPLBACKEND=Agg

  command -v rnn-train >/dev/null 2>&1 || die "rnn-train not on PATH after install (${BIN_DIR})"
  log "health: rnn-train --help"
  rnn-train --help >/dev/null

  work="$(mktemp -d "${TMP_DIR}/health.XXXXXX")"
  model_dir="${work}/model"
  mkdir -p "${model_dir}" "${work}/preds"
  (
    cd "${work}"
    log "health: sample data + short train/predict"
    rnn-sample-data >/dev/null
    [[ -f sample_stock_data.csv ]] || die "sample_stock_data.csv was not created"
    rnn-train \
      --data_file sample_stock_data.csv \
      --model_dir "${model_dir}" \
      --x_features open,high,low,vol \
      --y_feature close \
      --epochs 2 \
      --patience 1 \
      --save_history false \
      >/dev/null
    [[ -f "${model_dir}/stock_model.npz" ]] || die "train did not write stock_model.npz"
    rnn-predict sample_stock_data.csv \
      --model_dir "${model_dir}" \
      --x_features open,high,low,vol \
      --y_feature close \
      --output_dir "${work}/preds" \
      --output_file health_preds.csv \
      >/dev/null
    [[ -f "${work}/preds/health_preds.csv" ]] || die "predict did not write health_preds.csv"
  )
  log "health check passed"
}

install_package() {
  TMP_DIR="$(mktemp -d)"
  local release_json_file tag asset_name asset_url parsed version dest

  log "platform ${PLATFORM} (${OS_FAMILY})"
  log "Looking up latest release for ${REPO}..."
  release_json_file="${TMP_DIR}/release.json"
  fetch_latest_release_json > "${release_json_file}" || die "failed to fetch latest release metadata"

  tag="$("${PY_BIN}" -c 'import json,sys; print(json.load(open(sys.argv[1], encoding="utf-8")).get("tag_name") or "")' "${release_json_file}")"
  [[ -n "${tag}" ]] || die "latest release has no tag_name"

  parsed="$(pick_asset "${release_json_file}" "${tag}" "${PLATFORM}" || true)"
  asset_name="${parsed%%$'\t'*}"
  asset_url="${parsed#*$'\t'}"
  [[ -n "${asset_name}" && -n "${asset_url}" && "${asset_name}" != "${asset_url}" ]] || \
    die "no revised_neural_net *.tar.gz asset in ${tag}. See https://github.com/${REPO}/releases"

  log "Downloading ${asset_name} (${tag})..."
  local archive="${TMP_DIR}/${asset_name}"
  download_file "${asset_url}" "${archive}" || die "download failed: ${asset_url}"

  version="${tag#v}"
  dest="${INSTALL_ROOT}/${version}"
  log "Extracting to ${dest}..."
  rm -rf "${dest}"
  mkdir -p "${dest}"
  tar -xzf "${archive}" -C "${dest}" --strip-components=1

  if [[ ! -f "${dest}/requirements.txt" || ! -f "${dest}/train.py" ]]; then
    die "archive layout mismatch: expected requirements.txt and train.py at package root"
  fi

  setup_venv "${dest}"

  ln -sfn "${dest}" "${INSTALL_ROOT}/current"
  mkdir -p "${BIN_DIR}"
  write_launcher "rnn-train" "train.py"
  write_launcher "rnn-predict" "predict.py"
  write_launcher "rnn-sample-data" "create_sample_stock_data.py"
  write_launcher "rnn-view-results" "view_results.py"
  write_launcher "rnn-gui" "launch_stock_prediction_gui.py"

  # Record installer metadata for --version / support
  printf '%s\n' "${INSTALLER_VERSION}" > "${INSTALL_ROOT}/installer-version"
  printf '%s\n' "${tag}" > "${INSTALL_ROOT}/installed-tag"

  health_check

  echo
  log "Installed: ${dest}"
  log "Launchers in ${BIN_DIR}: ${LAUNCHERS[*]}"
  if ! command -v rnn-train >/dev/null 2>&1; then
    echo "Add ${BIN_DIR} to your PATH, for example:"
    echo "  export PATH=\"${BIN_DIR}:\$PATH\""
  fi
  echo "Try: rnn-train --help   or   rnn-gui"
}

main() {
  parse_args "$@"

  if [[ "${SHOW_VERSION}" -eq 1 ]]; then
    print_version
    exit 0
  fi

  need_cmd uname
  need_cmd tar
  need_cmd mktemp
  if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
    die "need curl or wget"
  fi

  detect_platform

  if [[ "${DO_UNINSTALL}" -eq 1 ]]; then
    do_uninstall
    exit 0
  fi

  ensure_prereqs
  install_package
}

main "$@"
