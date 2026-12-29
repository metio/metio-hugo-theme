<!--
SPDX-FileCopyrightText: The metio-hugo-theme Authors
SPDX-License-Identifier: CC0-1.0
-->

# metio.wtf hugo theme

[Hugo](https://gohugo.io/) theme for projects @ [metio](https://github.com/metio).

## Parameters

```toml
[params]
  mainSections = ["<SECTION>"]
  author = "<NAME>"
  email = "<EMAIL>"
  matrix = "@<USERNAME>:<HOME_SERVER>"
  github = "<USERNAME>"
  mastodon = "<MASTODON_URL>"
  calendar = "<RELEASE_CALENDAR_URL>"
  legalName = "<NAME>"
  description = "<SITE_DESCRIPTION>"

  # Optional "edit this page" / "history" links in the header of single pages.
  # Both render only when github and editContentPath are set.
  editContentPath = "<PATH_TO_CONTENT_DIR>" # e.g. "docs/content"
  editBranch = "<BRANCH>"                   # optional, defaults to "main"
```

Every social/header entry (`matrix`, `email`, `mastodon`, `github`, `calendar`)
renders only when its parameter is set, so each project opts in to exactly the
links it wants.

The feed links (the Atom, RSS, Humans and FOAF alternates in the head and the
feed icon of the header and sidebar) render only for the formats the site lists
in `outputs.home`.

The Atom feed takes a page's `author` and `params.author` as one name or a
list, and gives `params.email` to the first site author. A translated site's
feed names each language by its entry in `data/i18n` (`[languages]`,
`<code> = "<name>"`), else by the language's `label`, else by its code. The
entry of an undated page leaves out `published` and takes `updated` from
`lastmod`, the date or the build time.

Include the theme as a git submodule at `themes/metio` (or `docs/themes/metio`)
and reference it with `theme = "metio"`.

Markdown links to `.md` files resolve to the rendered page. A link whose
destination starts with `javascript:`, `vbscript:`, `file:` or `data:` (other than
a PNG, GIF, JPEG or WebP image) renders with an empty `href`, as Goldmark renders
it. This also holds on sites that set `markup.goldmark.renderer.unsafe = true`,
because the link render hook cannot read that setting.

## The pages design

The theme carries a second design, the metio project pages design: a navy field
drawn on with peach hairlines, set in Jost, IBM Plex Sans and JetBrains Mono. A
site opts in with one parameter; a site without it renders as before.

```toml
pygmentsUseClasses = true # the code colours rely on Chroma's classes

[params]
  design = "pages"
  shortName = "<WORDMARK>"     # optional, the lowercase name beside the tile; defaults to the title
  logo = "/images/logo.svg"    # the project's mark, a navy squircle
  tile = "/images/tile.svg"    # optional, a 32px variant of the mark for the header
  projectAccent = "gold"       # optional: mint, gold, lilac or sky; defaults to peach
  colorScheme = "dark"         # optional: light or dark pins a scheme; by default the reader's preference wins
```

The header shows the tile and wordmark, then the links of `github`, `mastodon`,
`matrix`, `email` and `calendar` when they are set, the Atom feed, and "All pages"
when the site has a `/sitemap/` page. The navigation is the `main` menu, one group
per top-level entry. Single pages show their section, title, the date they last
changed (`enableGitInfo = true`) and, with `github` and `editContentPath`, the
"Edit this page" and "History" links. A section page with no text of its own lists
its pages as cards, each with its `description`.

GitHub-style alerts render as callouts; a plain blockquote stays a quote:

```markdown
> [!NOTE]
> The two modes are mutually exclusive in one chart release.
```

`[!NOTE]` and `[!IMPORTANT]` are notes, `[!TIP]` a success, `[!WARNING]` a warning
and `[!CAUTION]` a danger callout. A title after the marker (`> [!CAUTION] Breaking
change`) replaces the label word.

A code block's `title` attribute names it in the block's bar:

````markdown
```yaml {title="values.yaml"}
operator:
  enabled: true
```
````

### Home hero

The home page opens with a hero when it has every piece: the mark (`logo`), a
title, a description, two destinations, and an example or, without one, an image
or a list of links. The pieces come from the home page's front matter `hero`, or
else from `[params.hero]`. The title defaults to the site title, the description
to the home page's or the site's `description`. Without all of them the home page
renders as a normal page.

```toml
[params.hero]
  title = "<TITLE>"             # optional
  description = "<ONE LINE>"    # optional
  [[params.hero.actions]]       # the first is the primary
    name = "Get started"
    url = "/get-started/"
  [[params.hero.actions]]
    name = "API reference"
    url = "/api/"
  [params.hero.example]
    title = "Render a dashboard"         # what the example does
    command = "curl -s localhost:8080/…" # shown after a $ prompt; Copy copies it
    output = """{ "title": "…" }"""      # the output the command really prints
    lang = "json"                        # highlights the output; defaults to text
```

An example needs both `command` and `output`. Without an example, the hero shows
an image, a list of links, or the image above the links in its place. When an
example is set, the image and the links are not shown.

```toml
[params.hero]
  # title, description and the two actions as above
  [params.hero.image]
    src = "/images/overview.svg" # relative to the site root
    alt = "<WHAT IT SHOWS>"       # leave empty for a decorative image
    width = 320                   # optional, reserves the space while it loads
    height = 320                  # optional
  [[params.hero.links]]
    name = "Command line"
    url = "/clients/cli/"
    description = "Scripts and terminals" # optional
  [[params.hero.links]]
    name = "Android app"
    url = "/clients/android/"
```

### What the design ships

The stylesheet is built from `assets/pages/tokens.json`, the design's colours,
type, spacing, radii, shadows and widths, so a change to a token is a change to
that file. Light values apply by default, dark ones when the reader prefers a dark
scheme or `colorScheme = "dark"` is set. The fonts are served from the site itself
with `font-display: swap`; no request goes to a font host. One script,
`assets/js/pages/copy.js`, adds the Copy buttons to code blocks; a button copies
the code without its prompts and line numbers, whether Chroma puts the numbers in
a table or inline. It makes no network request, and without it the page reads the
same with no buttons.

Decorative images (the header tile, the hero mark and the icons beside "Edit this
page", "History" and the language name) carry an empty `alt`, so a screen reader
skips them. htmltest reports an empty `alt` as an error unless
`IgnoreAltEmpty: true` is set; a missing `alt` still fails with it.

The language switch at the foot of a translated page names each language in its
own words (`languageName`) beside the [Language Icon](https://languageicon.org/).

## Testing

`breto run test` builds the fixture site under `tests/fixture` with this checkout
as its theme, in both designs, with and without feeds. It checks that the
language and tag links follow the page language and the base path of `baseURL`,
and that the feed links name only feeds the site builds. It also checks that the
Atom feeds are well-formed XML and that their authors, language names, dates, and
titles read back as the fixture sets them.

The script of the Copy button is tested with Node's test runner against code
blocks as hugo v0.169.0 renders them, in `tests/copy/code-blocks.html`. In a
`breto env` of this repository, which brings Node and npm,
`npm ci --ignore-scripts` installs jsdom and `npm test` runs `tests/*.test.js`.

## License

[CC0-1.0](LICENSES/CC0-1.0.txt). The fonts under `assets/pages/fonts/` keep their
[OFL-1.1](LICENSES/OFL-1.1.txt), and the Language Icon its
[CC-BY-4.0](LICENSES/CC-BY-4.0.txt); `REUSE.toml` names their authors.
