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
  # Both render only when github and editContentPath or editSitePath are set.
  editContentPath = "<PATH_TO_CONTENT_DIR>" # e.g. "docs/content"
  editSitePath = "<PATH_TO_SITE_DIR>"       # optional, e.g. "docs"; "." when hugo.toml sits at the repository root
  editBranch = "<BRANCH>"                   # optional, defaults to "main"
```

`editContentPath` is joined with the page's path in the content tree, which is
right for files under the content directory. A site that mounts content from
elsewhere sets `editSitePath`, the path from the repository root to the
directory Hugo builds the site in. Each link then names the file the page was
built from, also for mounted files, `editContentPath` is not read, and a page
whose file lies outside the repository, such as one of a module, shows no links.
A page's `editPath`, in its front matter or from a `[[cascade]]` whose `target`
names the page, is its path from the repository root and wins over both:

```toml
[[cascade]]
  [cascade.params]
    editPath = "docs/getting-started.md"
  [cascade.target]
    path = "/get-started/guide"
```

Every social/header entry (`matrix`, `email`, `mastodon`, `github`, `calendar`)
renders only when its parameter is set, so each project opts in to exactly the
links it wants.

Include the theme as a git submodule at `themes/metio` (or `docs/themes/metio`)
and reference it with `theme = "metio"`.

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
changed (`enableGitInfo = true`) and, with `github` and `editContentPath` or
`editSitePath`, the "Edit this page" and "History" links. A section page with no
text of its own lists its pages as cards, each with its `description`.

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
`assets/js/pages/copy.js`, adds the Copy buttons to code blocks; it makes no
network request, and without it the page reads the same with no buttons.

Decorative images (the header tile, the hero mark and the icons beside "Edit this
page", "History" and the language name) carry an empty `alt`, so a screen reader
skips them. htmltest reports an empty `alt` as an error unless
`IgnoreAltEmpty: true` is set; a missing `alt` still fails with it.

The language switch at the foot of a translated page names each language in its
own words (`languageName`) beside the [Language Icon](https://languageicon.org/).

## License

[CC0-1.0](LICENSES/CC0-1.0.txt). The fonts under `assets/pages/fonts/` keep their
[OFL-1.1](LICENSES/OFL-1.1.txt), and the Language Icon its
[CC-BY-4.0](LICENSES/CC-BY-4.0.txt); `REUSE.toml` names their authors.

## Testing

`breto run test` builds the fixture site under `tests/fixture` with this checkout
as its theme, in both designs, and checks the pages it renders.
