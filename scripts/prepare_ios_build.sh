#!/bin/bash
set -euo pipefail

# File Provider can restore FinderInfo on frameworks inside Documents/iCloud,
# making codesign fail even after xattr cleanup. Keep generated builds local.
if [[ "$(uname -s)" != Darwin ]]; then
  echo "This setup is only needed on macOS." >&2
  exit 1
fi

project_dir="$(cd "$(dirname "$0")/.." && pwd -P)"
project_id="$(printf '%s' "$project_dir" | shasum -a 256 | cut -c 1-16)"
cache_dir="$HOME/Library/Caches/gizilens-flutter/$project_id"
build_dir="$cache_dir/build"
mkdir -p "$cache_dir"

if [[ -L "$project_dir/build" ]]; then
  if [[ "$(readlink "$project_dir/build")" != "$build_dir" ]]; then
    echo "build already points elsewhere; leaving it unchanged." >&2
    exit 1
  fi
elif [[ -e "$project_dir/build" ]]; then
  if [[ -e "$build_dir" ]]; then
    backup_dir="$(mktemp -d "$cache_dir/previous-build.XXXXXX")"
    mv "$project_dir/build" "$backup_dir/build"
    echo "Previous build preserved at $backup_dir/build"
  else
    mv "$project_dir/build" "$build_dir"
  fi
fi

mkdir -p "$build_dir"
/usr/bin/xattr -dr com.apple.FinderInfo "$build_dir"
/usr/bin/xattr -dr com.apple.ResourceFork "$build_dir"
if [[ ! -L "$project_dir/build" ]]; then
  ln -s "$build_dir" "$project_dir/build"
fi
echo "Build output: $build_dir"
echo "Ready. Run flutter run from $project_dir"
