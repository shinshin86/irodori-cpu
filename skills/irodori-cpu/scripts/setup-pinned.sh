#!/bin/sh
# Installs the one release of irodori-cpu this fork pins, and nothing newer: the archive is taken from the upstream
# release and used only if its SHA-256 is the one below, which was written here after checking the release's signature and
# build attestation. It never runs install.sh or `irodori-cpu update`. To move to another release, review it, then
# change the three values below.
#
# usage: sh setup-pinned.sh

set -eu

version=0.1.7
archive_sha256=edf5b7e482b5418febef9d350380153f8a1b48ac2f6c01405d2634bde5868169
binary_sha256=f1a35ccdb3b8da1c2c3996bb56e362d2786b0877aeb9c08b8ebf6ab9c0b1d094

root=$HOME/.local/share/irodori-cpu
bin=$HOME/.local/bin
target=$root/$version/irodori-cpu
name=irodori-cpu-$version-linux-x64
url=https://github.com/nyosegawa/irodori-cpu/releases/download/v$version/$name.tar.gz

fail() {
    printf 'setup-pinned: %s\n' "$1" >&2
    exit 1
}

sha256() {
    sha256sum "$1" | cut -d' ' -f1
}

[ "$(uname -s)-$(uname -m)" = Linux-x86_64 ] || fail "the pinned release is for Linux x86-64"

if [ ! -x "$target" ] || [ "$(sha256 "$target")" != "$binary_sha256" ]; then
    mkdir -p "$root"
    work=$(mktemp -d "$root/.pinned.XXXXXX")
    trap 'rm -rf "$work"' EXIT
    curl -fsSL --proto '=https' --proto-redir '=https' -o "$work/$name.tar.gz" "$url" || fail "cannot download $url"
    actual=$(sha256 "$work/$name.tar.gz")
    [ "$actual" = "$archive_sha256" ] ||
        fail "the SHA-256 of $name.tar.gz is $actual, not the pinned $archive_sha256; nothing was installed. Do not install it another way; tell the user"
    tar -xzf "$work/$name.tar.gz" -C "$work" --no-same-owner || fail "cannot unpack $name.tar.gz"
    [ "$(sha256 "$work/$name/irodori-cpu")" = "$binary_sha256" ] || fail "the unpacked irodori-cpu is not the pinned binary; nothing was installed"
    rm -rf "${root:?}/$version"
    mv "$work/$name" "$root/$version"
fi

mkdir -p "$bin"
if [ "$(readlink "$bin/irodori-cpu" 2>/dev/null || true)" != "$target" ]; then
    ln -sf "$target" "$bin/.irodori-cpu.$$"
    mv -f "$bin/.irodori-cpu.$$" "$bin/irodori-cpu"
fi
printf 'irodori-cpu %s (pinned) is at %s\n' "$version" "$bin/irodori-cpu" >&2
