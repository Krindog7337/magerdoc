#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

INPUT=""
OUTPUT=""
REF_DOC="$SCRIPT_DIR/reference.docx"
REF_EXPLICIT=0
LUA_FILTER="$SCRIPT_DIR/src/filter.lua"
REF_SCRIPT="$SCRIPT_DIR/src/reference_format.py"
POST_SCRIPT="$SCRIPT_DIR/src/postprocess.py"
UPDATE_REF=0
FORMAT="default"
FORMAT_EXPLICIT=0

usage() {
  cat <<EOF
Usage: $(basename "$0") [OPTIONS] [INPUT.md] [OUTPUT.docx]

Convert a Markdown file to a formatted Word (.docx) document.

Options:
  -i, --input FILE         Input Markdown file (default: examples/demo.md)
  -o, --output FILE        Output .docx file (default: output/<input_name>.docx)
  -r, --reference FILE     Reference .docx template (default: reference.docx)
  -f, --filter FILE        Pandoc Lua filter (default: src/filter.lua)
      --format MODE        Format mode: default | bab (default: default)
      --update-reference   Also overwrite the reference .docx with patched styles
      --demo               Build examples/demo.md and examples/demo_bab.md
      --setup              Check dependencies and download CSL styles into src/csl/
  -h, --help               Show this help message and exit

Examples:
  $(basename "$0") --setup
  $(basename "$0") --demo
  $(basename "$0") laporan.md
  $(basename "$0") -i laporan.md -o output/laporan_final.docx
EOF
}

die() {
  echo "Error: $*" >&2
  exit 1
}

run_setup() {
  echo "[1/2] Checking dependencies..."
  local need_pandoc=0 need_python=0 need_curl=0

  check_deps() {
    need_pandoc=0
    need_python=0
    need_curl=0
    if command -v pandoc >/dev/null 2>&1; then
      local pver pmajor
      pver="$(pandoc --version | awk 'NR==1 {print $2}')"
      pmajor="${pver%%.*}"
      if [[ -n "$pmajor" && "$pmajor" =~ ^[0-9]+$ && "$pmajor" -ge 3 ]]; then
        echo "  OK: pandoc $pver"
      else
        echo "  FAIL: pandoc >= 3.0 required (found: ${pver:-unknown})" >&2
        need_pandoc=1
      fi
    else
      echo "  MISSING: pandoc (>= 3.0)" >&2
      need_pandoc=1
    fi

    local py=""
    for c in python3 python; do
      if command -v "$c" >/dev/null 2>&1 && "$c" -c "import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)" >/dev/null 2>&1; then
        py="$c"
        break
      fi
    done
    if [[ -n "$py" ]]; then
      echo "  OK: $py ($("$py" -c 'import sys; print(".".join(map(str, sys.version_info[:3])))'))"
    else
      echo "  MISSING: python3" >&2
      need_python=1
    fi

    if command -v curl >/dev/null 2>&1; then
      echo "  OK: curl"
    else
      echo "  MISSING: curl" >&2
      need_curl=1
    fi
  }

  check_deps

  if [[ "$need_pandoc" -ne 0 || "$need_python" -ne 0 || "$need_curl" -ne 0 ]]; then
    local pkgs=()
    if [[ "$need_pandoc" -ne 0 ]]; then
      if command -v pacman >/dev/null 2>&1; then
        if command -v yay >/dev/null 2>&1 || command -v paru >/dev/null 2>&1; then
          pkgs+=(pandoc-bin)
        else
          pkgs+=(pandoc-cli)
        fi
      else
        pkgs+=(pandoc)
      fi
    fi
    if [[ "$need_python" -ne 0 ]]; then
      if command -v pacman >/dev/null 2>&1 || command -v brew >/dev/null 2>&1; then
        pkgs+=(python)
      else
        pkgs+=(python3)
      fi
    fi
    [[ "$need_curl" -ne 0 ]] && pkgs+=(curl)

    local install_cmd=""
    if command -v apt >/dev/null 2>&1; then
      install_cmd="sudo apt update && sudo apt install -y ${pkgs[*]}"
    elif command -v pacman >/dev/null 2>&1; then
      if command -v yay >/dev/null 2>&1; then
        install_cmd="yay -S --noconfirm ${pkgs[*]}"
      elif command -v paru >/dev/null 2>&1; then
        install_cmd="paru -S --noconfirm ${pkgs[*]}"
      else
        install_cmd="sudo pacman -Sy --noconfirm ${pkgs[*]}"
      fi
    elif command -v dnf >/dev/null 2>&1; then
      install_cmd="sudo dnf install -y ${pkgs[*]}"
    elif command -v brew >/dev/null 2>&1; then
      install_cmd="brew install ${pkgs[*]}"
    fi

    if [[ -n "$install_cmd" ]]; then
      echo ""
      read -r -p "Install missing dependencies (${pkgs[*]}) now? [y/N] " ans
      if [[ "$ans" =~ ^[Yy]$ ]]; then
        eval "$install_cmd"
        hash -r
        echo "Reloaded PATH cache; re-checking dependencies..."
        check_deps
      else
        die "Aborted. Run manually: $install_cmd"
      fi
    else
      die "Unsupported package manager. Install Pandoc >= 3.0, Python 3, and curl manually."
    fi

    if [[ "$need_pandoc" -ne 0 || "$need_python" -ne 0 || "$need_curl" -ne 0 ]]; then
      die "Dependencies are still missing or Pandoc is < 3.0."
    fi
  fi

  echo "[2/2] Checking CSL styles in src/csl/..."
  local csl_dir="$SCRIPT_DIR/src/csl"
  mkdir -p -- "$csl_dir"
  local base_url="https://raw.githubusercontent.com/citation-style-language/styles/master"
  local pairs=(
    "apa.csl:apa.csl"
    "mla.csl:modern-language-association.csl"
    "chicago-note.csl:chicago-notes-bibliography.csl"
    "chicago-author-date.csl:chicago-author-date.csl"
    "harvard.csl:harvard-cite-them-right.csl"
    "ieee.csl:ieee.csl"
  )
  for pair in "${pairs[@]}"; do
    local dst="${pair%%:*}"
    local src="${pair#*:}"
    if [[ -f "$csl_dir/$dst" ]]; then
      echo "  OK: $dst (already present)"
    else
      command -v curl >/dev/null 2>&1 || die "curl is required to download $dst"
      echo "  Downloading $dst..."
      curl -fsSL "$base_url/$src" -o "$csl_dir/$dst"
    fi
  done
  echo "Setup complete!"
}

if [[ $# -eq 0 ]]; then
  usage
  exit 0
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    -i|--input)
      [[ $# -ge 2 && -n "$2" ]] || die "Missing value for $1"
      INPUT="$2"
      shift 2
      ;;
    -o|--output)
      [[ $# -ge 2 && -n "$2" ]] || die "Missing value for $1"
      OUTPUT="$2"
      shift 2
      ;;
    -r|--reference)
      [[ $# -ge 2 && -n "$2" ]] || die "Missing value for $1"
      REF_DOC="$2"
      REF_EXPLICIT=1
      shift 2
      ;;
    -f|--filter)
      [[ $# -ge 2 && -n "$2" ]] || die "Missing value for $1"
      LUA_FILTER="$2"
      shift 2
      ;;
    --format)
      [[ $# -ge 2 && -n "$2" ]] || die "Missing value for $1"
      FORMAT="$2"
      FORMAT_EXPLICIT=1
      shift 2
      ;;
    --update-reference)
      UPDATE_REF=1
      shift
      ;;
    --demo)
      "$0" -i "$SCRIPT_DIR/examples/demo.md" -o "$SCRIPT_DIR/output/demo.docx"
      "$0" -i "$SCRIPT_DIR/examples/demo_bab.md" -o "$SCRIPT_DIR/output/demo_bab.docx"
      exit 0
      ;;
    --setup|--config)
      run_setup
      exit 0
      ;;
    -*)
      die "Unknown option: $1 (run with --help for usage)"
      ;;
    *)
      if [[ -z "$INPUT" ]]; then
        INPUT="$1"
      elif [[ -z "$OUTPUT" ]]; then
        OUTPUT="$1"
      else
        die "Unexpected positional argument: $1"
      fi
      shift
      ;;
  esac
done

# ------------------------------------------------------------------
# Dependency checks
# ------------------------------------------------------------------
if ! command -v pandoc >/dev/null 2>&1; then
  die "pandoc is not installed or not in PATH. Install Pandoc >= 3.0 (https://pandoc.org/installing.html)."
fi

PANDOC_VER="$(pandoc --version | awk 'NR==1 {print $2}')"
PANDOC_MAJOR="${PANDOC_VER%%.*}"
if [[ -z "$PANDOC_MAJOR" || ! "$PANDOC_MAJOR" =~ ^[0-9]+$ || "$PANDOC_MAJOR" -lt 3 ]]; then
  die "Pandoc >= 3.0 is required (found: ${PANDOC_VER:-unknown})."
fi

PYTHON_BIN=""
for candidate in python3 python; do
  if command -v "$candidate" >/dev/null 2>&1; then
    if "$candidate" -c "import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)" >/dev/null 2>&1; then
      PYTHON_BIN="$candidate"
      break
    fi
  fi
done

if [[ -z "$PYTHON_BIN" ]]; then
  die "Python 3 is required but was not found in PATH."
fi

if ! "$PYTHON_BIN" -c "import re, sys, zipfile, shutil, os" >/dev/null 2>&1; then
  die "Python 3 is missing required standard library modules (re, sys, zipfile, shutil, os)."
fi

# ------------------------------------------------------------------
# Resolve defaults & validate input files
# ------------------------------------------------------------------
if [[ -z "$INPUT" ]]; then
  INPUT="$SCRIPT_DIR/examples/demo.md"
fi

[[ -f "$INPUT" ]] || die "Input file not found: $INPUT"
if [[ "$REF_EXPLICIT" -eq 1 ]]; then
  [[ -f "$REF_DOC" ]] || die "Reference file not found: $REF_DOC"
fi
[[ -f "$LUA_FILTER" ]] || die "Lua filter not found: $LUA_FILTER"
[[ -f "$REF_SCRIPT" ]] || die "Reference patch script not found: $REF_SCRIPT"
[[ -f "$POST_SCRIPT" ]] || die "Postprocess script not found: $POST_SCRIPT"

if [[ -z "$OUTPUT" ]]; then
  INPUT_BASE="$(basename -- "$INPUT")"
  INPUT_STEM="${INPUT_BASE%.*}"
  OUTPUT="$SCRIPT_DIR/output/${INPUT_STEM}.docx"
fi

mkdir -p -- "$(dirname -- "$OUTPUT")"

# ------------------------------------------------------------------
# Run pipeline
# ------------------------------------------------------------------
TMP_REF="$(mktemp "${TMPDIR:-/tmp}/md_to_penda_ref_XXXXXX.docx")"
trap 'rm -f -- "$TMP_REF"' EXIT

echo "[1/3] Patching reference styles..."
if [[ "$FORMAT_EXPLICIT" -eq 0 ]]; then
  DETECTED_FMT="$("$PYTHON_BIN" -c '
import re, sys
txt = open(sys.argv[1], encoding="utf8", errors="ignore").read(4096)
m = re.match(r"^---\r?\n(.*?)\r?\n---", txt, re.S)
if m:
    fm = re.search(r"^\s*format\s*:\s*[\"\x27]?([A-Za-z0-9_-]+)[\"\x27]?\s*(?:#.*)?$", m.group(1), re.M)
    if fm: print(fm.group(1).lower())
' "$INPUT")"
  if [[ -n "$DETECTED_FMT" ]]; then
    FORMAT="$DETECTED_FMT"
  fi
fi
REF_ARGS=()
if [[ "$FORMAT" == "bab" ]]; then
  REF_ARGS+=(--bab)
fi
"$PYTHON_BIN" "$REF_SCRIPT" "${REF_ARGS[@]}" "$REF_DOC" "$TMP_REF"
if [[ "$UPDATE_REF" -eq 1 ]]; then
  cp -- "$TMP_REF" "$REF_DOC"
fi

HIGHLIGHT_FLAG="--no-highlight"
if pandoc --help | grep -q -- '--syntax-highlighting'; then
  HIGHLIGHT_FLAG="--syntax-highlighting=none"
fi

INPUT_DIR="$(cd -- "$(dirname -- "$INPUT")" && pwd)"
RESOURCE_PATH="$INPUT_DIR:$SCRIPT_DIR:$SCRIPT_DIR/assets:$SCRIPT_DIR/examples"

echo "[2/3] Converting Markdown to DOCX..."
PANDOC_ARGS=(
  "$INPUT"
  --reference-doc="$TMP_REF"
  --lua-filter="$LUA_FILTER"
  --citeproc
  --resource-path="$RESOURCE_PATH"
  "$HIGHLIGHT_FLAG"
  -o "$OUTPUT"
)
if [[ "$FORMAT_EXPLICIT" -eq 1 ]]; then
  PANDOC_ARGS+=(-M "format=$FORMAT")
fi
pandoc "${PANDOC_ARGS[@]}"

echo "[3/3] Post-processing list indentation..."
"$PYTHON_BIN" "$POST_SCRIPT" "$OUTPUT"

echo "Done: $OUTPUT"
