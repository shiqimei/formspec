#!/usr/bin/env bash
set -euo pipefail

bin=$(cd -- "$(dirname -- "$0")" && pwd)
core="$bin/formspec_core"
if [[ ${1:-} == --check-* ]]; then exit 2; fi
if [[ ${1:-} != check ]]; then exec "$core" "$@"; fi
shift
if [[ ${1:-} == --help ]]; then exec "$core" --help; fi
root=${bin%/*}
if [[ ! -f $root/checks/antt-project.json ]]; then root=$PWD; fi
work=$(mktemp -d "$root/.validation.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
"$core" --check-plan "$work" "$@"

check_project() {
    local cache=$1 target=$2
    ANTT_CACHE_DIR="$cache" antt check "$target" || return 1
    antt-core --kernel both --allow-native-ext nat,char,string "$cache" ||
        { echo 'AnTT Core validation failed.'; return 1; }
}

(
    source "$root/checks/bind.sh"
    cd "$work"
    cp "$root/checks/antt-project.json" .
    mkdir build
    inputs=()
    while [[ -f input${#inputs[@]}.spec ]]; do inputs+=("input${#inputs[@]}.spec"); done
    jobs=()
    while read -r index kind scenario assumption; do
        args=("${inputs[@]}")
        mode=--emit-contract
        case "$kind" in
            generated) args+=("claim$index.spec");;
            case)
                mode=--emit-antt
                args+=(--case "$scenario")
                if [[ $assumption != - ]]; then args+=(--assume "$assumption"); fi;;
            contract) ;;
            *) exit 2;;
        esac
        if "$core" --preservation Checks "$mode" "build/Goal$index.antt" "${args[@]}" > "$index.log" 2>&1; then
            bind_input build Checks "Goal$index" "$mode" "${args[@]}"
            if [[ $kind == generated ]]; then
                bind_obligation build Checks "Goal$index" "$scenario" "$assumption"
            fi
            jobs+=("$index")
        fi
    done < manifest
    if ((${#jobs[@]})); then
        if check_project "$work/cache" build > group.log 2>&1; then
            for index in "${jobs[@]}"; do printf 'proved\n' > "$index.result"; done
        else
            mv build combined
            for index in "${jobs[@]}"; do
                mkdir build
                grep -E "^pub mod Goal${index}[A-Za-z]*$" combined/Lib.antt > build/Lib.antt
                while read -r _ _ module; do cp "combined/$module.antt" build/; done < build/Lib.antt
                if check_project "$work/cache$index" build > "$index.log" 2>&1; then
                    printf 'proved\n' > "$index.result"
                fi
                mv build "checked$index"
            done
        fi
    fi
)
"$core" --check-report "$work" "$@"
