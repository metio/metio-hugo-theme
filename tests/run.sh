#!/usr/bin/env bash
# SPDX-FileCopyrightText: The metio-hugo-theme Authors
# SPDX-License-Identifier: CC0-1.0
#
# Builds tests/fixture with this checkout as its theme, in both designs, and
# checks that the edit and history links of each page name the file it was
# built from, also when a mount brings that file in from outside the content
# directory.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
failures=0

fail() { printf 'FAIL %s\n' "$*" >&2; failures=$((failures + 1)); }

build() { # name design environment; $src names another site directory
  HUGO_PARAMS_DESIGN="$2" hugo --quiet --source "${src:-$root/tests/fixture}" \
    --themesDir "$(dirname "$root")" --theme "$(basename "$root")" \
    --environment "$3" --destination "$work/$1" --noBuildLock \
    --clock 2026-01-01T00:00:00Z
}

# The repository paths the GitHub edit and history links of a page name, as
# "commits <path>" and "edit <path>", one per line, sorted.
edit_links() { # file
  grep -oE 'href="https://github\.com/example/proj/(edit|commits)/main/[^"]*"' "$1" |
    sed -E 's#href="https://github\.com/example/proj/(edit|commits)/main/([^"]*)"#\1 \2#' |
    sort || true
}

expect_edit() { # build page path
  local b="$1" page="$2" want="$3" file="$work/$1/$2index.html" got
  if [[ ! -f $file ]]; then fail "$b: the build holds no $2"; return; fi
  got="$(edit_links "$file" | tr '\n' ' ')"
  if [[ -n $want ]]; then want="commits $want edit $want "; fi
  [[ $got == "$want" ]] || fail "$b /$page: edit links name \"${got% }\", expected \"${want% }\""
}

# The paths the links of each page name in a variant, "" for no links. The
# variants set params.editSitePath to the fixture's path from this repository
# (site, and symlink, which builds through a symlinked checkout), to "." (root:
# the repository is the site directory, so tests/edit-kb lies outside it), to a
# path the working directory does not end in (elsewhere), or leave it unset
# (content: editContentPath joined with the path in the content tree). The
# editPath of a page or a cascade wins in every variant.
check_edit() { # build variant
  local b="$1" c="tests/fixture/edit/content/" s="tests/fixture/edit/" k="tests/edit-kb/"
  case "$2" in
  site | symlink)
    expect_edit "$b" docs/page/ "${c}docs/page.md"
    expect_edit "$b" runbooks/r/ "${s}runbooks/r.md"
    expect_edit "$b" get-started/guide/ "${s}getting-started.md"
    expect_edit "$b" concepts/c/ "${k}concepts/c.md"
    [[ $b != pages-* ]] || expect_edit "$b" runbooks/ "${s}runbooks/_index.md"
    ;;
  content)
    expect_edit "$b" docs/page/ "${c}docs/page.md"
    expect_edit "$b" runbooks/r/ "${c}runbooks/r.md"
    expect_edit "$b" get-started/guide/ "${c}get-started/guide.md"
    expect_edit "$b" concepts/c/ "${c}concepts/c.md"
    ;;
  root)
    expect_edit "$b" docs/page/ "edit/content/docs/page.md"
    expect_edit "$b" runbooks/r/ "edit/runbooks/r.md"
    expect_edit "$b" get-started/guide/ "edit/getting-started.md"
    expect_edit "$b" concepts/c/ ""
    ;;
  elsewhere)
    expect_edit "$b" docs/page/ ""
    expect_edit "$b" runbooks/r/ ""
    expect_edit "$b" concepts/c/ ""
    ;;
  esac
  expect_edit "$b" runbooks/override/ "elsewhere/override.md"
  expect_edit "$b" runbooks/cascaded/ "elsewhere/cascaded.md"
}

ln -s "$root" "$work/checkout"
for design in default pages; do
  for variant in site content root elsewhere symlink; do
    b="$design-edit-$variant"
    case "$variant" in
    site | symlink) site_dir="tests/fixture" ;;
    content) site_dir="" ;;
    root) site_dir="." ;;
    elsewhere) site_dir="docs" ;;
    esac
    if (
      if [[ -n $site_dir ]]; then export HUGO_PARAMS_EDITSITEPATH="$site_dir"; fi
      if [[ $variant == symlink ]]; then src="$work/checkout/tests/fixture"; fi
      build "$b" "$design" edit
    ); then
      check_edit "$b" "$variant"
    else
      fail "$b: hugo could not build the fixture"
    fi
  done
done

if ((failures)); then printf '%d checks failed\n' "$failures" >&2; exit 1; fi
echo "every check passed"
