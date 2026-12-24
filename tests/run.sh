#!/usr/bin/env bash
# SPDX-FileCopyrightText: The metio-hugo-theme Authors
# SPDX-License-Identifier: CC0-1.0
#
# Builds tests/fixture with this checkout as its theme, in both designs, with
# and without feeds, and checks the links that depend on the page language,
# the base path of baseURL and the outputs the site builds, and the links that
# the link render hook writes, with and without raw HTML in Markdown.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
host="https://example.org"
base="/proj/"
failures=0

fail() { printf 'FAIL %s\n' "$*" >&2; failures=$((failures + 1)); }

build() { # name design environment
  HUGO_PARAMS_DESIGN="$2" hugo --quiet --noBuildLock --source "$root/tests/fixture" \
    --themesDir "$(dirname "$root")" --theme "$(basename "$root")" \
    --environment "$3" --destination "$work/$1" --clock 2026-01-01T00:00:00Z
}

# The file a link of the fixture names in a build, or nothing when the link
# leaves the base path. Percent escapes are decoded, as a web server does.
target() { # build url
  local path="${2#"$host"}"
  [[ $path == "$base"* ]] || return 1
  path="${path#"$base"}"
  [[ -z $path || $path == */ ]] && path+="index.html"
  printf '%s/%b' "$work/$1" "${path//%/\\x}"
}

expect_link() { # build page what url expected-url
  if [[ $4 != "$5" ]]; then fail "$1 $2: $3 links $4, expected $5"; return; fi
  local file
  file="$(target "$1" "$4")" && [[ -f $file ]] || fail "$1 $2: $3 $4 names no file of the build"
}

# The href of every match of an extended regular expression in a file.
hrefs() { grep -oE "$2" "$1" | sed -E 's/.*href="([^"]*)".*/\1/' || true; }

check_page() { # build design lang feeds
  local b="$1" design="$2" lang="$3" feeds="$4" prefix="" page
  [[ $lang == en ]] || prefix="$lang/"
  page="$work/$b/${prefix}docs/page/index.html"
  grep -q "<html lang=\"$lang\"" "$page" || fail "$b $lang: <html> does not declare lang=\"$lang\""

  local tags
  if [[ $design == pages ]]; then
    tags="$(hrefs "$page" 'href="[^"]*/tags/[^"]*"')"
  else
    tags="$(hrefs "$page" '<a class="post-tag [^"]*" href="[^"]*"')"
  fi
  expect_link "$b" "$lang" "tag Café" "$(sed -n 1p <<<"$tags")" "$base${prefix}tags/caf%C3%A9/"
  expect_link "$b" "$lang" "tag Foo Bar" "$(sed -n 2p <<<"$tags")" "$base${prefix}tags/foo-bar/"

  if [[ $feeds == no ]]; then return; fi
  local feed="$host$base${prefix}"
  expect_link "$b" "$lang" "head Atom" "$(hrefs "$page" '<link href="[^"]*" rel="alternate"[^>]*application/atom\+xml')" "${feed}atom.xml"
  expect_link "$b" "$lang" "head RSS" "$(hrefs "$page" '<link href="[^"]*" rel="alternate"[^>]*application/rss\+xml')" "${feed}index.xml"
  expect_link "$b" "$lang" "head Humans" "$(hrefs "$page" '<link rel="author" href="[^"]*"')" "${feed}humans.txt"
  expect_link "$b" "$lang" "head FOAF" "$(hrefs "$page" '<link rel="alternate" type="application/rdf\+xml" title="FOAF" href="[^"]*"')" "${feed}foaf.rdf"
  expect_link "$b" "$lang" "head sitemap" "$(hrefs "$page" '<link href="[^"]*" rel="sitemap"')" "$host${base}sitemap.xml"
  if [[ $design == pages ]]; then
    expect_link "$b" "$lang" "header feed" "$(hrefs "$page" '<a href="[^"]*" title="[^"]*"><img class="m-icon" src="[^"]*rss\.svg"')" "$base${prefix}atom.xml"
  else
    expect_link "$b" "$lang" "header feed" "$(hrefs "$page" '<a href="[^"]*" id="newsfeed"')" "${feed}atom.xml"
    expect_link "$b" "$lang" "sidebar feed" "$(hrefs "$page" '<a href="[^"]*">Subscribe to the Atom feed')" "${feed}atom.xml"
    expect_link "$b" "$lang" "sidebar sitemap" "$(hrefs "$page" '<a href="[^"]*">See all pages at the sitemap')" "${feed}sitemap/"
  fi
}

# The href of the one link of the page whose text is exactly the second
# argument, or nothing when the page holds no such link.
href_of() { # page text
  grep -oE "<a href=\"[^\"]*\"[^>]*>$2</a>" "$1" | sed -E 's/^<a href="([^"]*)".*/\1/' || true
}

expect_href() { # build page text expected-href
  local got n
  got="$(href_of "$2" "$3")"
  n="$(grep -cE "<a href=\"[^\"]*\"[^>]*>$3</a>" "$2" || true)"
  if [[ $n != 1 ]]; then fail "$1: link \"$3\" appears $n times, expected once"; return; fi
  [[ $got == "$4" ]] || fail "$1: link \"$3\" has href \"$got\", expected \"$4\""
}

# The hrefs that the link render hook writes: script destinations render
# empty, as Goldmark renders them, and every other destination passes through.
check_links() { # build
  local page="$work/$1/docs/links/index.html" text
  for text in lower upper vbscript vbscript-upper file data-html data-svg titled reference 'javascript:alert\(1\)'; do
    expect_href "$1" "$page" "$text" ""
  done
  expect_href "$1" "$page" png "data:image/png;base64,iVBORw0KGgo="
  expect_href "$1" "$page" tel "tel:&#43;491234"
  expect_href "$1" "$page" ftp "ftp://example.org/x"
  expect_href "$1" "$page" mail "mailto:a@example.org"
  expect_href "$1" "$page" query "https://example.org/a?b=1&amp;c=2#f"
  expect_href "$1" "$page" relative "../target/"
  expect_href "$1" "$page" fragment "#top"
  expect_href "$1" "$page" sibling "/proj/docs/target/"
  expect_href "$1" "$page" sibling-fragment "/proj/docs/target/#top"
}

feed_files='atom\.xml|index\.xml|humans\.txt|foaf\.rdf'
for design in default pages; do
  for env in production nofeeds; do
    b="$design-$env"
    build "$b" "$design" "$env"
    feeds=yes
    if [[ $env == nofeeds ]]; then
      feeds=no
      if grep -rlE "$feed_files" "$work/$b" --include='*.html' >/dev/null; then
        fail "$b: pages link a feed the site does not build: $(grep -rhoE "<[^>]*($feed_files)[^>]*>" "$work/$b" --include='*.html' | sort -u | tr '\n' ' ')"
      fi
    fi
    for lang in en de; do check_page "$b" "$design" "$lang" "$feeds"; done
    check_links "$b"
  done
done

build default-unsafe default unsafe
check_links default-unsafe

if ((failures)); then printf '%d checks failed\n' "$failures" >&2; exit 1; fi
echo "every check passed"
