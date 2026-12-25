---
title: I'm Finally Launching AlwaysMap
date: 2026-12-22T09:00:00-07:00
tags: [alwaysmap, maps, geography, side-projects]
toc: true
series: []
summary: AlwaysMap makes a printed map of your life's journey, or the journey of someone you love. Here's what it does and why I made it.
draft: false
featured: true
images: [hero.png]
hero_alt: "An AlwaysMap world map with a red line from Seoul to Lagos, London, and Denver, joined by a blue line from Lagos onward"
---

I'm finally launching [AlwaysMap](https://alwaysmap.app/). It's a way to create a beautiful printed map of your life's journey, or that of a friend or a loved one.

You add the places that mattered, in order, and AlwaysMap draws the line that connects them. Then you can get it printed and hang it on a wall.

## Better with More Than One Person

One person's line is nice. It's even better with multiple people on the same map.

Here's [Valentina and Mateo](https://alwaysmap.app/examples/continental-southern-cone). She starts in Valparaíso, he starts in Bariloche, and their lines meet in Buenos Aires. (They're made up, like the people in the pictures below, but the map is real and you can click around in it.)

{{< figure src="valentina-and-mateo.png" alt="A map of Chile, Argentina, and Uruguay with a red line for Valentina and a blue line for Mateo meeting in Buenos Aires, next to a list of the places in Valentina's life" title="Two lives that meet in Buenos Aires." >}}

Each stop can have a bit of story attached, like "Planned to stay a year. Stayed for seven."

## Explore One Here

This is a live map, not a picture. Drag it to turn the globe, use **+** and **−** to zoom, and tap a place in the list to go there.

{{< alwaysmap six-weeks-in-southeast-asia-8b73 "Six weeks in Southeast Asia" >}}

## Making a Map

Start with the people and the places. You can put several people on one map.

{{< figure src="editor-story.png" alt="The AlwaysMap editor showing a map titled The Whitmore Family, with a numbered list of places: Caldwell, Nampa, Boise, Eagle" title="Adding Ruth's places, one at a time." >}}

Then make it look the way you want. There are built-in color themes, or you can pick any color and get a whole theme generated from it.

This one started from a single terracotta. It also shows that a journey doesn't need to cross an ocean: [Ruth and Dale's map](https://alwaysmap.app/examples/local-boise) covers about forty miles around Boise, Idaho.

{{< figure src="ruth-and-dale.png" alt="A pale terracotta map of the Boise valley with lines for Ruth and Dale, next to a list of the places in Ruth's life" title="Forty miles of Idaho, in a theme made from one color." >}}

The labels don't have to be in English, either. [This one](https://alwaysmap.app/examples/continental-east-asia) runs from Seoul to Singapore, in Chinese.

{{< figure src="east-asia.png" alt="A dark blue map of East Asia labeled in Chinese, with two lines meeting in Shanghai and running together to Singapore" title="Seoul, Tokyo, Shanghai, and Singapore in the Dark Night theme." >}}

## Bending the World

You can't [flatten a globe](https://en.wikipedia.org/wiki/Map_projection) without distorting something, so every flat map is a choice about what to stretch. AlwaysMap lets you make that choice.

Pick a map type, drag the world around, or press **Surprise me** and see what you get.

{{< figure src="world-view.png" alt="The World View step of the editor, with a world map on the left and thumbnails of map types on the right: Classic, Navigator, Globe, Panoramic, Equal Earth, and From Here" title="Choosing how to flatten the planet." >}}

These four maps all show the same journey: Seoul, Lagos, London, and Denver.

{{< figure src="four-ways.png" alt="One journey between Seoul, Lagos, London, and Denver drawn on four different map projections" title="Same trip, four different worlds." >}}

## On the Wall

The prints are made for walls: 18×24 inches and up. You can get one framed, or just the print if you already have a frame.

{{< figure src="framed-print.png" alt="A mockup of the Whitmore Family map as a print in a black frame on a pale wall" title="A mockup of a framed print, using the map from the editor." >}}

These are big maps, and there's a lot of small detail to find when you get close.

{{< figure src="print-detail.png" alt="A close-up of the Whitmore Family print, showing lines between Caldwell, Nampa, Meridian, Kuna, Eagle, and Boise with dates and notes" title="Up close, with the dates and notes along the way." >}}

Every print also carries a QR code. Scan it with your phone and you get the interactive version, with all the stories.

{{< figure src="phone.png" w="500" alt="Valentina and Mateo's map open on a phone, with the list of places and stories underneath" title="What you see after scanning the code." >}}

## Why I Made It

If you know me at all, you'll know I'm a massive geography nerd. Both of my degrees are in Geography. Most of [my career]({{< ref "work/_index.md" >}}) has involved location, or things moving through geographic space: [Android Auto]({{< ref "work/android-auto-partner-engineering/index.md" >}}), [fleet routing]({{< ref "work/google-fleet-routing-app/index.md" >}}), and [geospatial consulting]({{< ref "work/geoaccelerator/index.md" >}}).

So this is a passion project. It just gives me joy.

I also learned a lot, and used a lot of AI, along the way. Some of that is already here, like [getting global map data from Overture]({{< ref "til/2026/09/09/overture-maps/index.md" >}}) and [the Cloud Run bill that surprised me]({{< ref "til/2026/12/22/cloud-run-tags-that-keep-billing/index.md" >}}). Don't even get me started on memory issues with Chrome rendering SVG maps, or configuring third-party print and payment services.

## Try It

You can design your map first and decide about printing it later.

If you'd like a discount code, [email me](mailto:support@alwaysmap.com) and ask. I'll probably give you one.

[Start your map](https://alwaysmap.app/). I hope you'll try it.
