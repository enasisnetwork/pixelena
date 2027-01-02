#!/bin/sh
set -eu

here=$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)
mater="$here/../materena"

promote() {
    mkdir -p "$here/$(dirname "$1")"
    cp "$mater/$1" "$here/$1"
}

# Enasis Network
promote 'enasis/logos/enasis.svg'
promote 'enasis/icons/enasis.svg'
promote 'enasis/profiles/enasis.png'
