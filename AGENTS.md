# AGENTS.md

Guidance for AI agents working in this repo. Humans: see `README.md`.

## What this is

Static website for St. Vladimir Memorial Church, Jackson, NJ — bilingual (en / ru),
built with [Astro](https://astro.build). Content is MDX; client-side JS is one Svelte
island (the candle box) plus a ~10-line inline script in `Nav.astro` that closes the
mobile menu. Keep it that way — no frameworks, no jQuery. Migrated from Jekyll +
Bootstrap + jQuery; that stack is gone, do not reintroduce it.

## Setup & commands

Node **≥ 22.23.4** is required (Astro 7.4 raised the floor from 22.12). If `node -v`
shows older, run `nvm install 22` — `nvm use 22` only picks the newest 22.x you already
have, which may predate the floor.

```sh
npm ci                 # install — npm only; package-lock.json is the one lockfile
npm run dev            # http://localhost:4321
npm run build          # -> dist/
SITE_URL=https://test.stvladnj.org npm run build   # what the staging deploy runs
```

Always `npm run build` before committing — it's the only check (no test suite, no
linter, no CI beyond the deploy).

There is no browser tooling here, so **check a visual change by rendering it**, don't
reason about the CSS — that way lies three wrong fixes in a row. `npm run dev`, then:

```sh
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
"$CHROME" --headless=new --disable-gpu --window-size=800,2400 \
  --virtual-time-budget=6000 --screenshot=out.png http://localhost:4321/
```

For numbers rather than a picture, put a `<script is:inline>` on the page that writes
`getBoundingClientRect()` into a `<pre>` and read it back with `--dump-dom`. Boxes lie
about where text *looks*: for optical alignment measure the glyph ink, via canvas
`measureText()`'s `actualBoundingBoxAscent` / `Descent`. A scratch page under
`src/pages/` can render one component on its own — but **don't name it `_foo.astro`**,
Astro excludes underscore-prefixed files from routing and you'll screenshot a 404.

## Branches & deploy

| Branch | Deploys to | How |
|---|---|---|
| `master` | https://stvladnj.org (production) | this repo's GitHub Pages, source = GitHub Actions |
| `staging` | https://test.stvladnj.org | built here, force-pushed to the `stvladnj/website` bucket repo |

- `staging` is the working branch. Commit there; push when the user asks.
- Promote to production: `git checkout master && git merge --ff-only staging && git push`.
- `SITE_URL` (set by `.github/workflows/deploy.yml`) drives `astro.config.mjs` `site`,
  the hreflang links, and the `noindex` meta. Non-production builds get `<meta robots noindex>`.

### Candle webhook (separate repo, deployed by hand)

`pgmmpk/online-candle-box-webhook`, local copy `~/git/online-candle-box-webhook`. A Cloud
Functions **2nd gen** function (Node 24) in GCP project `church-1917`, region `us-central1`.

- Deploy: `npm run deploy` in that repo, with `gcloud` logged in. It refuses unless on a clean
  `main` matching GitHub with `secret.json` present, runs the tests, keeps the live
  `SECRET_MOUNT_POINT`, and smoke-tests `/api/orders`. No CI, by choice.
- **Never rename the function.** Its URL,
  `https://us-central1-church-1917.cloudfunctions.net/online-candle-box-webhook`, is baked
  into the prebuilt `public/admin/` bundle and into PayPal's webhook settings.
- `secret.json` (admin users: bcrypt hashes + tokens) is gitignored and exists only in the
  local copy and inside the deployed source; the function reads it at startup.
- Right after a function is *created* (not redeployed), Cloud Run answers the admin's
  `Authorization: Basic` calls with 401 for about a minute — IAM propagation, wait it out.
- Runtime Node 24 is decommissioned 2028-10-31; bump `--runtime` in `deploy.sh` and
  `engines` together before then.

## Where content lives

- **Sections**: `src/content/sections/{en,ru}/*.mdx`, one file per section per language.
  Frontmatter: `title` (nav label), `anchor` (same in both languages), `order` (page sort),
  optional `parallax` (bg image), optional `people` (clergy cards). Schema in `src/content.config.js`.
- **Site-wide settings + the hero "cry" announcement banner**: `src/site.js`.
- **Candle box** inventory, prices, PayPal client id, thank-you text: `src/data/inventory.js`.
  Orders leave here and land in a separate repo: the PayPal webhook
  `pgmmpk/online-candle-box-webhook` (see *Candle webhook* below) parses PayPal's
  order-approved event into Datastore, and `public/admin/` reads it back. **The sku is the
  contract** — `<candle id>/<location id>`, built from the `id`s in `inventory.js`. The admin
  PDF's Take/Place tables and its `parseSku` both split on it, and `parseSku` *throws* on an
  id it doesn't recognise. Renaming an `id` there breaks the admin tool for every order after
  it. The line-item `description` is passed through verbatim and read by nobody.
- **Schedule PDF**: `src/files/schedule.pdf`. Both `schedule.mdx` files `import … ?url`, so the
  build fingerprints the filename — to publish a new schedule, just replace this file (same
  path) and deploy; the download URL updates itself and no cache can serve the old one.
  `npm run schedule -- <file.pdf>` (PDF via Google Docs → Print to PDF) does the rest: preview, commit, push to production.
- **Clergy**: `people:` list in `clergy.mdx` frontmatter.
- **PWA**: `public/manifest.webmanifest` + `public/icon-*.png` / `apple-touch-icon.png`. Icons
  are rasterised from `public/favicon.svg` — if the logo changes, regenerate them with a
  `sharp` script (flame trimmed, centred on a `#333` tile for the maskable / apple-touch).
  No service worker, by design (Chrome doesn't need one to be installable).

Keep en and ru in sync — a change to one language's section almost always needs the mirror.

## Editing prose — conventions & things not to "fix"

- **Dashes**: spaced em dash `—` for a sentence break, in both languages. Hyphens only in
  compounds (`Храм-Памятник`, `pre-Lenten`, `Нью-Йоркский`) and numbers (`74-3224137`, `2-й`).
- **Russian** is modern orthography and uses `ё` where it's phonetically required — *except*
  `confessions.mdx`, a traditional pre-confession guide that deliberately keeps some Church
  Slavonic word-forms (`объядению`, `действами`, `субботным`, `иные боги`) and archaic
  phrasing. Don't "correct" these. (`наслаждением их` there is an older genitive, left as-is.)
- **`clergy.mdx`** (both languages): the see-before-name title order — "Metropolitan of
  Eastern America & New York Nicholas", "митрополит Восточно-Американский … Николай" — is the
  ecclesiastical convention and is intentional; the all-caps surname matches the frontmatter.
- **`schedule.mdx`** date list: a fixed annual block, reissued each December by Fr. Serge and
  swapped wholesale (en + ru). Past dates in it are expected, not stale.

## Conventions & gotchas

- **Images**: drop the full-resolution original in `src/images/`, reference it with a
  relative path (`../../../images/foo.jpg` from a section). Astro generates responsive
  WebP at build. Never commit hand-resized or pre-darkened copies — darkening is done
  with CSS (`filter` / overlays).
- **Icons**: SVGs in `src/icons/*.svg`, inlined by `<Icon name="foo" />` (`Icon.astro`
  globs the dir). Referenced by `name`, so a filename grep won't find usages — check for
  `name="foo"` / `icon="foo"`. Remove the SVG when its last usage goes.
- **Scroll-driven animations** (nav reveal, parallax) in `src/styles/global.css` use
  **longhand properties only** — lightningcss folds `animation-timeline` into the
  `animation` shorthand, which browsers reject. Keep it longhand.
- **Hero preload**: `Base.astro` emits a `<link rel="preload">` for the hero whose
  `getImage` call must mirror the `<Image>` params in `Hero.astro` (widths/sizes/quality/
  format) exactly — otherwise the browser downloads the hero twice. Change both together.
- `build.inlineStylesheets: 'always'` in `astro.config.mjs` — the one stylesheet is small
  and shipping it as a `<link>` was render-blocking. Keep it inlined.
- **MDX not MD**: sections are `.mdx` because column layouts use components (`<Tile>`,
  `<CandleBox>`) with JSX children. Plain `.md` still parses.
- `public/admin/` and `public/ponomar/` are separate prebuilt apps served as-is — don't
  edit their bundles.
- The candle box's "small" candle intentionally reuses `candle_large.png` in `inventory.js`.

## Commits

- Conventional-ish subject lines describing the user-visible effect (see `git log`).
- Commit on `staging`; don't push unless asked.
