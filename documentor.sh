#!/usr/bin/env bash
#
# documentor.sh
# Concatenates spec files across all feature folders under specs/
# and writes merged output to the project root.
#
# Output mapping:
#   specs/*/research.md       → research-final.md
#   specs/*/spec.md           → specs-final.md
#   specs/*/data-model.md     → data-models-final.md
#   specs/*/contracts/**/*    → contracts-final.md
#

set -euo pipefail

SPECS_DIR="$(cd "$(dirname "$0")/specs" && pwd)"
ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"

# ─────────────────────────────────────────────
# Helper: concatenate matching files into output
# ─────────────────────────────────────────────
concat_files() {
    local output_file="$1"
    shift
    local files=("$@")

    if [[ ${#files[@]} -eq 0 ]]; then
        echo "  [skip] no files found for $(basename "$output_file")"
        return
    fi

    > "$output_file"

    for file in "${files[@]}"; do
        local feature_dir
        feature_dir="$(basename "$(dirname "$file")")"

        echo "## Feature: ${feature_dir}" >> "$output_file"
        echo "" >> "$output_file"
        cat "$file" >> "$output_file"
        echo "" >> "$output_file"
        echo "---" >> "$output_file"
        echo "" >> "$output_file"
    done

    echo "  [done] $(basename "$output_file") — ${#files[@]} file(s) merged"
}

# ─────────────────────────────────────────────
# Helper: concatenate all files inside contracts/
# directories, sorted by feature folder
# ─────────────────────────────────────────────
concat_contracts() {
    local output_file="$1"
    local contract_dirs=()

    while IFS= read -r -d '' dir; do
        contract_dirs+=("$dir")
    done < <(find "$SPECS_DIR" -mindepth 2 -maxdepth 2 -type d -name "contracts" -print0 | sort -z)

    if [[ ${#contract_dirs[@]} -eq 0 ]]; then
        echo "  [skip] no contracts directories found"
        return
    fi

    > "$output_file"
    local total=0

    for dir in "${contract_dirs[@]}"; do
        local feature_dir
        feature_dir="$(basename "$(dirname "$dir")")"
        local contract_files=()

        while IFS= read -r -d '' f; do
            contract_files+=("$f")
        done < <(find "$dir" -type f -print0 | sort -z)

        for file in "${contract_files[@]}"; do
            local filename
            filename="$(basename "$file")"
            echo "## Feature: ${feature_dir} / ${filename}" >> "$output_file"
            echo "" >> "$output_file"
            cat "$file" >> "$output_file"
            echo "" >> "$output_file"
            echo "---" >> "$output_file"
            echo "" >> "$output_file"
            (( total++ )) || true
        done
    done

    echo "  [done] $(basename "$output_file") — ${total} file(s) merged"
}

# ─────────────────────────────────────────────
# Gather files for each pattern (sorted)
# ─────────────────────────────────────────────
research_files=()
while IFS= read -r f; do research_files+=("$f"); done < <(find "$SPECS_DIR" -mindepth 2 -maxdepth 2 -name "research.md" | sort)

spec_files=()
while IFS= read -r f; do spec_files+=("$f"); done < <(find "$SPECS_DIR" -mindepth 2 -maxdepth 2 -name "spec.md" | sort)

datamodel_files=()
while IFS= read -r f; do datamodel_files+=("$f"); done < <(find "$SPECS_DIR" -mindepth 2 -maxdepth 2 -name "data-model.md" | sort)

echo ""
echo "documentor — merging spec files"
echo "================================"

concat_files  "$ROOT_DIR/research-final.md"    "${research_files[@]+"${research_files[@]}"}"
concat_files  "$ROOT_DIR/specs-final.md"       "${spec_files[@]+"${spec_files[@]}"}"
concat_files  "$ROOT_DIR/data-models-final.md" "${datamodel_files[@]+"${datamodel_files[@]}"}"
concat_contracts "$ROOT_DIR/contracts-final.md"

echo ""
echo "Output files written to: $ROOT_DIR"
echo ""
