---
title: Old Cloud Run Revisions Can Keep Billing You
date: 2026-12-22T08:00:00-07:00
tags: [gcp, cloud-run, terraform, billing]
toc: true
series: []
summary: Every deploy of my app left an old version running, and I was paying for all of them. Here's what caused it, how I stopped it, and how to spot it.
draft: false
featured: false
images: [hero.png]
hero_alt: "Hand-drawn grid of 132 squares: about 130 in gray labeled old versions, and two in blue labeled 2 I needed"
---

I discovered a massive increase in my Google Cloud bill while working on MapShop, the app behind [alwaysmap](https://alwaysmap.app/). The store had almost no traffic.

The app runs on [Cloud Run](https://docs.cloud.google.com/run/docs), and it needs one or two containers. More than 130 were running. Almost all of them were old versions of the app that nobody was using.

## What Went Wrong

Cloud Run calls each version you deploy a *revision*. Normally an old revision shuts down once it stops getting traffic. Mine didn't, because of two settings that are harmless on their own.

**Every deploy added a tag.** A tag gives a revision its own URL, so my deploy workflow can test a new version before sending visitors to it:

```sh
gcloud run deploy my-web --image "$IMAGE" --no-traffic --tag "sha-$SHORT_SHA"
```

Nothing ever removed the tag afterward.

**Every revision had a minimum of one container.** I wanted one container always running so the site starts quickly. In Terraform, I had that setting inside the `template` block:

```hcl
template {
  scaling {
    min_instance_count = 1
  }
}
```

Settings in `template` apply to each revision separately. So this didn't mean "keep one container running." It meant "keep one container running for every revision."

Put those together and you get the problem. Cloud Run [keeps every tagged revision at its minimum](https://docs.cloud.google.com/run/docs/configuring/min-instance), even with no traffic. Each deploy added one more container that never stopped:

| Date | Tagged revisions |
|---|---|
| December 9 | 21 |
| December 16 | 106 |
| December 22 | 152 |

I was paying for every one of them, all day.

## How I Stopped It

I pasted a command much like this one into the Google Cloud console:

```sh
gcloud run services update-traffic my-web --region us-central1 --clear-tags
```

It removes every tag from the service. The live site isn't affected, but the test URLs stop working.

That was a one-time fix. It removed about 130 old versions of the app that were somehow still running, and got it down to two active containers.

## How I Kept It Fixed

The next deploy would have started the pile again, so three things changed.

**The deploy workflow removes its own tags.** It now clears them in the same command that sends visitors to the new version:

```sh
gcloud run services update-traffic my-web --region us-central1 \
  --to-revisions "$REVISION=100" --clear-tags
```

**The minimum applies to the whole service.** In Terraform, it moved out of `template` and up a level:

```hcl
resource "google_cloud_run_v2_service" "web" {
  scaling {
    min_instance_count = 1
  }

  template {
    scaling {
      min_instance_count = 0
    }
  }
}
```

Now there's one warm container in total, however many revisions exist.

If you make this change, look for `scaling` under `ignore_changes` in the same resource. I had it there, which tells Terraform to skip exactly this setting.

**The idle container costs less.** Cloud Run can charge a [lower rate](https://cloud.google.com/run/pricing) while a container waits for requests. If your Terraform has a `resources` block, you have to [ask for that](https://registry.terraform.io/providers/hashicorp/google/6.50.0/docs/resources/cloud_run_v2_service#cpu_idle) with `cpu_idle = true`. I hadn't. Adding it cuts the cost of that idle container to about a fifth.

## My Own Test Required the Mistake

I had a TypeScript test that checked the Terraform settings. It was written before the Terraform, and it asked for the expensive version:

```ts
const scaling = block(block(web, 'template'), 'scaling');
expect(scaling?.min_instance_count).toBe(1);
```

The Terraform was then written to pass the test. From that point on, the test was protecting the mistake.

The new test says the opposite. No revision can have its own minimum:

```ts
for (const [name, svc] of all('google_cloud_run_v2_service'))
  expect(
    block(block(svc, 'template'), 'scaling')?.min_instance_count ?? 0,
    name
  ).toBe(0);
```

Other tests now check that `cpu_idle` is set, that the deploy clears its tags, and that nothing new runs around the clock unless it's on an approved list. They run on every pull request.

## How to Spot It Next Time

Look for a bill that climbs while traffic stays flat. Mine grew with every deploy.

Then check how many containers are running. In the Cloud console, that's the instance count on the service's Metrics page. To see whether old tags are the cause, list them:

```sh
gcloud run services describe my-web --region us-central1 \
  --format='yaml(status.traffic)'
```

I should see one revision and no tags.

I also have an alert now that emails me if more than six containers run for an hour.

None of this calculates what a change will cost. That's still a question to answer by hand before adding anything to a deploy or to Terraform: what does it cost in a month with no traffic, and does that go up with every deploy?
