#!/usr/bin/env bash
# SPDX-FileCopyrightText: The metio-hugo-theme Authors
# SPDX-License-Identifier: CC0-1.0
#
# Builds tests/fixture with this checkout as its theme and checks the FOAF
# document it writes: it parses as XML, every node it names is a valid
# reference, primaryTopic is the project node, and every maker is a person
# node of the same document.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
: >"$work/failures"

# Command substitutions run in subshells, so failures are counted in a file.
fail() { printf 'FAIL %s\n' "$*" >&2; echo >>"$work/failures"; }

build() { # name design environment
  HUGO_PARAMS_DESIGN="$2" hugo --quiet --source "$root/tests/fixture" \
    --themesDir "$(dirname "$root")" --theme "$(basename "$root")" \
    --environment "$3" --destination "$work/$1" --noBuildLock \
    --clock 2026-01-01T00:00:00Z
}

rdf_ns="http://www.w3.org/1999/02/22-rdf-syntax-ns#"
foaf_ns="http://xmlns.com/foaf/0.1/"

# XPath steps for an element of FOAF or RDF and an attribute of RDF.
foaf_el() { printf '*[namespace-uri()="%s" and local-name()="%s"]' "$foaf_ns" "$1"; }
rdf_el() { printf '*[namespace-uri()="%s" and local-name()="%s"]' "$rdf_ns" "$1"; }
rdf_at() { printf '@*[namespace-uri()="%s" and local-name()="%s"]' "$rdf_ns" "$1"; }

# The string value of each node an XPath expression selects, one per line,
# or nothing when the file does not parse.
rdf_values() { # file expression
  local n i
  n="$(xmllint --xpath "count($2)" "$1" 2>/dev/null)" || return 0
  for ((i = 1; i <= n; i++)); do
    printf "%s\n" "$(xmllint --xpath "string(($2)[$i])" "$1")"
  done
}

# The reference each element an expression selects is known by within its
# document: "#" and its rdf:ID, which must be an XML name, or its rdf:about.
rdf_names() { # build file expression
  local n i id
  n="$(xmllint --xpath "count($3)" "$2" 2>/dev/null)" || return 0
  for ((i = 1; i <= n; i++)); do
    if [[ $(xmllint --xpath "count(($3)[$i]/$(rdf_at ID))" "$2") != 0 ]]; then
      id="$(xmllint --xpath "string(($3)[$i]/$(rdf_at ID))" "$2")"
      [[ $id =~ ^[A-Za-z_][-A-Za-z0-9._]*$ ]] || fail "$1: rdf:ID \"$id\" is not an XML name"
      printf '#%s\n' "$id"
    else
      printf "%s\n" "$(xmllint --xpath "string(($3)[$i]/$(rdf_at about))" "$2")"
    fi
  done
}

check_foaf() { # build title person-name...
  local b="$1" title="$2" file n=0
  shift 2
  while IFS= read -r -d '' file; do
    n=$((n + 1))
    check_foaf_file "$b" "$file" "$title" "$@"
  done < <(find "$work/$b" -name foaf.rdf -print0)
  ((n)) || fail "$b: the build holds no foaf.rdf"
}

check_foaf_file() { # build file title person-name...
  local b="$1 ${2#"$work/$1/"}" f="$2" title="$3"
  shift 3
  if ! xmllint --noout "$f" >/dev/null 2>&1; then fail "$b: not well-formed XML"; return; fi
  local top doc project topic people makers maker ref
  top="/$(rdf_el RDF)"
  doc="$top/$(foaf_el PersonalProfileDocument)"

  project="$(rdf_names "$b" "$f" "$top/$(foaf_el Project)")"
  [[ -n $project && $project != *$'\n'* ]] || fail "$b: names $(grep -c . <<<"$project") projects, expected 1"
  [[ $(rdf_values "$f" "$top/$(foaf_el Project)/$(foaf_el name)") == "$title" ]] || fail "$b: the project is not named \"$title\""
  topic="$(rdf_values "$f" "$doc/$(foaf_el primaryTopic)/$(rdf_at resource)")"
  [[ $topic == "$project" ]] || fail "$b: primaryTopic is \"$topic\", the project is \"$project\""

  people="$(rdf_names "$b" "$f" "$top/$(foaf_el Person)")"
  [[ $(rdf_values "$f" "$top/$(foaf_el Person)/$(foaf_el name)") == "$(printf '%s\n' "$@" | sed '/^$/d')" ]] ||
    fail "$b: the people are \"$(rdf_values "$f" "$top/$(foaf_el Person)/$(foaf_el name)" | tr '\n' ',')\", expected \"$(IFS=,; echo "$*")\""
  makers="$(rdf_values "$f" "$doc/$(foaf_el maker)/$(rdf_at resource)")"
  [[ $(grep -c . <<<"$makers" || true) == "$#" ]] || fail "$b: names $(grep -c . <<<"$makers" || true) makers, expected $#"
  while IFS= read -r maker; do
    [[ -z $maker ]] || grep -qxF -- "$maker" <<<"$people" || fail "$b: maker \"$maker\" is no person of the document"
  done <<<"$makers"

  while IFS= read -r ref; do
    [[ $ref =~ ^[^[:space:]\<\>\"{}|^\`\\]*$ ]] || fail "$b: \"$ref\" is not a valid reference"
  done < <(rdf_values "$f" "//$(rdf_at about)|//$(rdf_at resource)")
  while IFS= read -r ref; do
    [[ $ref != "" && $ref != mailto: ]] || fail "$b: a resource is \"$ref\""
  done < <(rdf_values "$f" "//*[not(self::$(foaf_el PersonalProfileDocument))]/$(rdf_at resource)")
  [[ $(xmllint --xpath "count(//*[not(*) and not(@*) and normalize-space()=''])" "$f") == 0 ]] ||
    fail "$b: holds an empty element"
}

for b in foaf:"StageSet Controller":"Ada Lovelace":"Grace Hopper" foaf-plain:tik; do
  IFS=: read -r -a args <<<"$b"
  env="${args[0]}"
  if build "default-$env" default "$env"; then
    check_foaf "default-$env" "${args[@]:1}"
  else
    fail "default-$env: hugo could not build the fixture"
  fi
done

failures="$(wc -l <"$work/failures" | tr -d " ")"
if ((failures)); then printf '%d checks failed\n' "$failures" >&2; exit 1; fi
echo "every check passed"
