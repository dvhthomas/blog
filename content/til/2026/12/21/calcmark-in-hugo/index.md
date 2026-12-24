---
title: CalcMark Results in a Hugo Page
date: 2026-12-21T11:00:00-06:00
tags: [calcmark, hugo, tools]
toc: true
series: [CalcMark]
summary: A Hugo page can hold CalcMark calculations in code fences and show the answers beside them, without writing the answers into the Markdown. The look is yours to change with CSS variables and classes.
draft: false
featured: false
images: []
hero_alt:
calcmark:
  globals:
    gas_price: $3.40/gallon
    trip_miles: 1200 miles
---

[CalcMark](https://calcmark.org) is a small language for calculations that live in Markdown. As of [v2.8.0](https://github.com/CalcMark/go-calcmark/releases/tag/v2.8.0) a Hugo site can render ` ```cm ` fences with their results next to each line. This page is built that way, so the numbers below were worked out at build time.

## A Worked Example

Here's a road trip. The frontmatter of this page has a `calcmark:` key next to Hugo's own keys, with two values in it:

```yaml
calcmark:
  globals:
    gas_price: $3.40/gallon
    trip_miles: 1200 miles
```

The first fence reads them:

```cm
mpg = 32 miles/gallon
fuel = @globals.trip_miles / mpg
fuel_cost = fuel * @globals.gas_price
```

Everything in a page's fences shares one scope from top to bottom, so a later fence can use `fuel_cost` even with prose and other code in between. Ordinary fences, like the YAML one above, stay ordinary code.

The second fence picks up where the first left off:

```cm
nights = 3
hotel = nights * $140
total = fuel_cost + hotel
per_person = total / 2
```

Prose can quote a value with a shortcode, so the gas alone comes to {{< calcmark "fuel_cost" >}} and the whole trip to {{< calcmark "total" >}}.

Units carry through, too:

```calcmark
distance_km = @globals.trip_miles in km
liters = fuel in liters
```

## Setting It Up on Your Computer

There are two parts: a Hugo module that displays the results, and the `cm` command that works them out. A Hugo module is only templates and CSS, and [Hugo limits which programs a build can run](https://gohugo.io/configuration/security/), so the module can't do the math itself. You run `cm` first, it writes the answers to a data file, and the module reads that file.

Install `cm` with Homebrew (there are [other downloads](https://calcmark.org/docs/getting-started/#installation) too):

```sh
brew install calcmark/tap/calcmark
```

Your site needs a `go.mod` file, because that's how [Hugo tracks modules](https://gohugo.io/hugo-modules/use-modules/). It also means you need Go and Git installed. If you don't have the file yet, this makes one:

```sh
hugo mod init my-site
```

Then import the module in `hugo.toml` (it's [`config.toml`](https://github.com/dvhthomas/blog/blob/main/config.toml) on this site):

```toml
[[module.imports]]
  path = "github.com/CalcMark/go-calcmark/integrations/hugo-calcmark"
```

Now work out the answers and start Hugo:

```sh
cm fences --hugo content -o data/calcmark.json
hugo server
```

## Editing with the Server Running

`hugo server` won't redo the math when you save a page. Leave it running, and run the `cm fences` line again in a second terminal. Hugo sees the new data file and refreshes the page.

Until you do that, the fence you edited shows as plain code with no answers. The rest of the page keeps its old answers, even in a later fence that depends on the number you just changed, so run it after every change to a calculation.

## Setting It Up in CI

CI needs the same two things in the same order: install `cm`, then run it before `hugo`. In GitHub Actions that's two steps:

```yaml
- name: Install CalcMark
  env:
    CALCMARK_VERSION: 2.13.0
  run: |
    curl -sSfL "https://github.com/CalcMark/go-calcmark/releases/download/v${CALCMARK_VERSION}/calcmark_${CALCMARK_VERSION}_linux_amd64.tar.gz" |
      sudo tar -xz -C /usr/local/bin cm
- name: Calculate CalcMark results
  run: cm fences --hugo content -o data/calcmark.json
```

Commit `go.mod` and `go.sum`, and add `/data/calcmark.json` to `.gitignore` since every build makes a fresh one. The [deploy workflow for this site](https://github.com/dvhthomas/blog/blob/main/.github/workflows/deploy.yml) does the same thing but installs with `go install`, which names the program `calcmark` instead of `cm`.

The Markdown source of this page has no answers in it, only the fences. The [Hugo page on calcmark.org](https://calcmark.org/docs/hugo/) has the same steps with more detail.

## What the Module Renders

The first version of the module put each fence in an HTML `<table>`, so a theme's table borders came along with it. [That changed](https://github.com/CalcMark/go-calcmark/pull/251) in v2.12.0. Each line is now a `div`, with dotted leaders running across to a right-aligned result. This is the `hotel` line from above:

```html
<div class="calcmark-line" data-variable="hotel">
  <span class="calcmark-source"><code><span class="calcmark-definition">hotel</span> = <span class="calcmark-variable">nights</span> * $140</code></span>
  <span class="calcmark-result">
    <span class="calcmark-arrow"> → </span>
    <span class="calcmark-value">$420.00</span>
  </span>
</div>
```

The arrow is hidden by default. It's there for places that drop the stylesheet, such as a feed reader, where it keeps the line and its answer apart.

Since [v2.13.0](https://github.com/CalcMark/go-calcmark/releases/tag/v2.13.0) the parts of a line have colors of their own, close to the ones on [calcmark.app](https://calcmark.app). A name gets a light tint where it's defined and a color where it's used, and functions and keywords (the `in` of `fuel in liters`) get another color.

The two trip fences and the units one use the module's [default stylesheet](https://github.com/CalcMark/go-calcmark/blob/main/integrations/hugo-calcmark/assets/css/calcmark.css) with nothing added. It mixes its colors from the page's own text color, so it works on light and dark themes, and it keeps the site's code font. On a phone, a result that doesn't fit next to its line drops underneath it.

## Changing the Look

There are nine CSS variables for the common changes:

| Variable | What it sets |
| --- | --- |
| `--calcmark-width` | The narrowest a block of lines gets (`32rem` by default) |
| `--calcmark-source-color` | The lines you wrote |
| `--calcmark-definition-color` | The tint behind a name where it's defined |
| `--calcmark-variable-color` | A name where it's used |
| `--calcmark-function-color` | Function names |
| `--calcmark-keyword-color` | Keywords |
| `--calcmark-result-color` | The results |
| `--calcmark-error-color` | Errors |
| `--calcmark-leader-color` | The dotted leaders |

For anything else there are classes. The main ones are:

| Class | What it's on |
| --- | --- |
| `calcmark-fence` | The whole fence |
| `calcmark-line` | One line, with the name it defines in `data-variable` |
| `calcmark-source` | The line you wrote |
| `calcmark-result` | The leader and the result |
| `calcmark-value` | The result by itself |
| `calcmark-error` | An error message |
| `calcmark-has-error` | A line that failed |
| `calcmark-inline` | A value the shortcode puts into prose |

The [full list is on calcmark.org](https://calcmark.org/docs/hugo/#style). The module's colors and layout are wrapped in [`:where()`](https://developer.mozilla.org/en-US/docs/Web/CSS/:where), which adds no specificity, so a plain class rule in your own stylesheet wins without `!important`.

Here's some CSS that sets two of the variables, removes the leaders, and uses `data-variable` to rule off one line:

```css
.trip-total {
  --calcmark-width: 20rem;
  --calcmark-result-color: rebeccapurple;
}
.trip-total .calcmark-result::before {
  border: 0;
}
.trip-total .calcmark-line[data-variable="grand_total"] {
  border-top: 1px solid;
}
```

And here it is on a fence inside a `<div class="trip-total">`:

<style>
.trip-total { --calcmark-width: 20rem; --calcmark-result-color: rebeccapurple; }
.trip-total .calcmark-result::before { border: 0; }
.trip-total .calcmark-line[data-variable="grand_total"] { border-top: 1px solid; }
</style>

<div class="trip-total">

```cm
snacks = $45
parking = nights * $12
grand_total = total + snacks + parking
```

</div>

## Replacing the Stylesheet

The styles are an ordinary Hugo asset at `assets/css/calcmark.css`. Hugo [looks in your site before its modules](https://gohugo.io/hugo-modules/theme-components/), so a file of your own at that path replaces the module's, and an empty one turns the styles off.

The first fence on a page adds the stylesheet link, so pages without a fence don't load it. To put the link in `<head>` instead, add this to your base template and the fences won't add it again:

```go-html-template
{{ partial "calcmark/style.html" . }}
```
