---
title: CalcMark Results in a Hugo Page
date: 2026-12-21T11:00:00-06:00
tags: [calcmark, hugo, tools]
toc: false
series: [CalcMark]
summary: A Hugo page can hold CalcMark calculations in code fences and show the answers beside them, without writing the answers into the Markdown.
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

Everything in a page's fences shares one scope from top to bottom, so a later fence can use `fuel_cost` even with prose and other code in between. Ordinary fences like this one stay ordinary code:

```sh
calcmark fences --hugo content -o data/calcmark.json
hugo build
```

That command is the whole build change. `calcmark fences` evaluates every page under `content/` and writes the results to one data file, and the [hugo-calcmark module](https://calcmark.org/docs/hugo/) reads it when Hugo renders each fence. If a fence changes and the data file is stale, the module shows the fence as plain code instead of an old answer.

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

Wiring it into the site took two pieces. One is the module import in `config.toml`:

```toml
[module]
  [[module.imports]]
    path = "github.com/CalcMark/go-calcmark/integrations/hugo-calcmark"
```

The other is the `calcmark fences` step before `hugo` in the deploy workflow. The Markdown source of this page has no answers in it, only the fences.
