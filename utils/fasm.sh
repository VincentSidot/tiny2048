#!/usr/bin/env bash

set -euo pipefail

if command -v fasm >/dev/null 2>&1; then
    exec fasm "$@"
fi

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
host_root="$root_dir"
container_root="/work"
image_name="tiny2048-fasm:local"
dockerfile_dir="$root_dir/docker"
args=()

for arg in "$@"; do
    case "$arg" in
        "$host_root"/*)
            args+=("${container_root}/${arg#"$host_root"/}")
            ;;
        *)
            args+=("$arg")
            ;;
    esac
done

if ! docker image inspect "$image_name" >/dev/null 2>&1; then
    docker build -t "$image_name" "$dockerfile_dir"
fi

set -x
docker run --rm -v "${host_root}:${container_root}" -w "$container_root" "$image_name" "${args[@]}"
