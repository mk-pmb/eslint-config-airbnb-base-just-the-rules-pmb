#!/bin/bash
# -*- coding: utf-8, tab-width: 2 -*-


function import_airbnb_files () {
  export LANG{,UAGE}=en_US.UTF-8  # make error messages search engine-friendly
  set -o errexit -o pipefail
  trap 'echo T: "Failed at $BASH_SOURCE line $LINENO: $BASH_COMMAND" >&2' ERR
  local REPO_DIR="$(readlink -m -- "$BASH_SOURCE"/../..)"
  cd -- "$REPO_DIR" || return $?

  local CKSUM_ALGO='sha512'
  local COPY_FILES='ls -1 -- *.md index.js rules/*.js'
  import_one_upstream_pkg 'eslint-config-airbnb-base' \
    '15.0.0' '
    c5a5f7cf865921c14bbe1da850dbdc5f9a04a1f5dd6bb822626ba9955c683a0e
    40ec45c932b532a91811fa684384f2bc2d9e0fb6d14e06f0980db5f7b14a148a
    ' DEST_BASE='3rd-party/airbnb-base'

  cd -- '3rd-party'

  local SED='s~ require\(.semver.\)~ false~'
  SED+=';s~ semver\.satisfies\(eslintPkg\.version, \x27>= 6\x27\)~true~'
  sed -re "$SED" -i -- airbnb-base/rules/*.js

  git status --short -uall -- .
}


function import_one_upstream_pkg () {
  local PKG_NAME="$1"; shift
  local PKG_VER="$1"; shift
  local TARBALL_CKSUM="$1"; shift

  local PKG_AT="${PKG_NAME}@${PKG_VER}"
  echo D: "Ensure we have $PKG_AT:"
  local TARBALL_FILE="3rd-party/${PKG_AT//@/-}.tgz"
  local DEST_BASE="3rd-party/npm/$PKG_AT"
  [ "$#" == 0 ] || local "$@" # overrides

  mkdir --parents -- "$DEST_BASE"
  [ -z "$(ls -A -- "$DEST_BASE")" ] || git rm --force -r -- "$DEST_BASE" || :
  [ -z "$(ls -A -- "$DEST_BASE")" ] || return 4$(
    echo E: "Flinching: $DEST_BASE is not empty!" >&2)

  [ -f "$TARBALL_FILE" ] || ( cd -- '3rd-party' && npm download "$PKG_AT" )
  echo -n D: 'verify checksum: '
  TARBALL_CKSUM="${TARBALL_CKSUM// /}"
  TARBALL_CKSUM="${TARBALL_CKSUM//$'\n'/}"
  echo "$TARBALL_CKSUM *$TARBALL_FILE" | "$CKSUM_ALGO"sum --check

  local UNPACK_DIR="$(mktemp --tmpdir=. --directory -- tmp.unpack.XXXXXX)"
  tar --directory="$UNPACK_DIR" --extract --gzip --file="$TARBALL_FILE"

  local LICENSE_KEYWORDS='
    author
    copyright
    license
    '
  ( cd -- "$UNPACK_DIR/package" && tar --create --files-from=<( (
    grep -lFie "$(printf -- '%s\n' $LICENSE_KEYWORDS)" -r .
    eval "$COPY_FILES"
    ) | sed -re '
      s~^\./~~
      /^CHANGELOG/d
      ' | LANG=C sort --unique
    ) --to-stdout
  ) | tar --directory="$DEST_BASE" --extract
  rm --one-file-system --preserve-root=all --recursive -- "$UNPACK_DIR"
}










import_airbnb_files "$@"; exit $?
