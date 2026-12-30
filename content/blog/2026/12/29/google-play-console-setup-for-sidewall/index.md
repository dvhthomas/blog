---
title: Setting Up Google Play Internal Testing for Sidewall
date: 2026-12-29T09:35:00-08:00
tags: [sidewall, android, google-play, github-actions, side-projects]
toc: true
series: [Sidewall]
summary: Notes for my future self on getting a personal Android app onto a phone through Google Play Internal Testing and GitHub Actions, and all the console-hopping it took the first time.
draft: false
featured: false
images: []
hero_alt:
---

I built an Android app called [Sidewall](https://github.com/dvhthomas/sidewall) that reads bicycle tire sidewalls offline and tells you what inner tube to buy. All I wanted to do was run it on my phone and maybe invite a few people to try it.

Using the Google Play Console for the first time was really confusing. Settings are scattered across different menus, and basic things---like setting up the list of people allowed to install the app---are unintuitive. On top of that, getting GitHub Actions to ship a new release automatically meant setting up a Google Cloud project, copying service account email addresses between consoles, configuring IAM, and pasting a JSON key into GitHub Secrets.

Some of that makes sense because I want a GitHub build to ship a new release, and it's one-time setup. Still, it was a lot of fiddly work for the first time, so I'm writing the sequence down here for my future self.

## Four Places to Wire Together

To get from local code to automatic Play Store updates, you end up hopping between four places: your local machine, Google Cloud Console, Google Play Console, and GitHub. Once those are connected, shipping a new build is a git tag.

{{< d2 src="setup-wiring.d2" width="100%" >}}
One-time setup bounces across four places; after that, a git tag handles the release.
{{< /d2 >}}

I keep a [copy-paste checklist](https://github.com/dvhthomas/sidewall/blob/main/docs/PLAY_STORE_CHECKLIST.md) and an [operations manual](https://github.com/dvhthomas/sidewall/blob/main/docs/OPERATIONS.md) in the repo. Below is the order that actually worked.

## Why Internal Testing

If you just want an app on your own phone and a handful of testers' phones, skip Production and Closed Testing. **Internal testing** lets you publish to up to 100 testers in minutes with no public review and no 14-day closed-testing wait.

It also gets around work or MDM policies that block sideloading APKs directly from GitHub Releases, because the app installs through the regular Play Store.

## Creating the App

First, register a Google Play Developer account at [play.google.com/console/signup](https://play.google.com/console/signup) (one-time $25 fee plus identity verification).

In Play Console, click **Create app** and fill in the basics (`Sidewall`, Free, App). When Play Console asks for a package name, it wants your Android `applicationId` in reverse-domain format---`me.bitsby.sidewall` in my case. I already knew about reverse-domain naming, I just didn't realize that was what Play Console wanted in that text box. It gets locked in on your first upload, so double-check `applicationId` in [`app/build.gradle.kts`](https://github.com/dvhthomas/sidewall/blob/main/app/build.gradle.kts#L37-L42) before you upload anything.

## Signing Keys and the First Bundle

Play Console requires you to upload the very first `.aab` (Android App Bundle) manually in the web UI before the Play Developer API will accept uploads from CI.

In Sidewall, [`scripts/init-keystore.sh`](https://github.com/dvhthomas/sidewall/blob/main/scripts/init-keystore.sh) generates a gitignored `release.keystore` and `keystore.properties` and prints the four GitHub Actions secrets you'll need:

```sh
./scripts/init-keystore.sh
```

{{% code file="init-keystore.sh" lang="sh" options="hl_lines=20-28 45-48" %}}

Back up `release.keystore` and `keystore.properties` in your password manager, then add those four secrets under **GitHub → Settings → Secrets and variables → Actions**:

- `ANDROID_KEYSTORE_BASE64` (from `base64 < release.keystore | tr -d '\n'`)
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

At build time, [`scripts/build-release.sh`](https://github.com/dvhthomas/sidewall/blob/main/scripts/build-release.sh) decodes `ANDROID_KEYSTORE_BASE64` into a temporary keystore file (or falls back to a local `keystore.properties`), runs `:app:assembleRelease` and `:app:bundleRelease`, and writes `SHA256SUMS.txt`:

{{% code file="build-release.sh" lang="sh" options="hl_lines=24-28 31" %}}

Gradle reads those environment variables or `keystore.properties` in [`app/build.gradle.kts`](https://github.com/dvhthomas/sidewall/blob/main/app/build.gradle.kts):

{{% code file="build.gradle.kts" lang="kotlin" options="hl_lines=23-26 38 57-66" %}}

Push a tag (or run the workflow manually) so GitHub Actions builds a signed `.aab` and attaches it to a GitHub Release, then download that `.aab` for the one-time manual upload.

## Uploading the First Release and Setting Up Testers

Uploading the build and choosing who can install it live on separate tabs under **Testing → Internal testing**:

1. Open **Testing → Internal testing → Releases**, click **Create new release**, and upload `sidewall-<version>-release.aab`.
2. Click **Next**, **Save**, and **Start rollout to Internal testing**. (Yellow warnings like missing native debug symbols don't block Internal Testing.)
3. Switch to the **Testers** tab, click **Create email list**, add your Gmail address and anyone else you want to invite, and save the list.
4. Check the box next to that email list and click **Save** at the bottom of the page. Creating the list does not attach it to the track on its own.
5. Scroll down to **How testers join your test** and click **Copy link**.

Open that link on your phone, tap **Accept invite**, and tap **Download it on Google Play**. The Play Console Dashboard will still show warnings if you haven't filled out the **App content** forms (privacy policy, ads, data safety, content rating), but those only block Closed Testing and Production. (My answers for clearing them later are in [`docs/PLAY_STORE_CHECKLIST.md`](https://github.com/dvhthomas/sidewall/blob/main/docs/PLAY_STORE_CHECKLIST.md).)

## Wiring Up GCP, IAM, and the JSON Key

At this point the app installs on your phone. The Google Cloud and IAM setup is only needed so GitHub Actions can push new `.aab` builds to Internal Testing automatically.

1. In Google Cloud Console, create or pick a project and enable the **Google Play Android Developer API**.
2. Go to **IAM & Admin → Service Accounts**, create a service account (for example, `github-play-release`), and copy its email address (`...@<project-id>.iam.gserviceaccount.com`).
3. On that service account, open **Keys → Add key → Create new key → JSON** and download the `.json` file.
4. Back in Google Play Console, open **Users and permissions**, click **Invite new users**, paste the service account email address, and grant it **Release to testing tracks** under **App permissions**. Click **Invite user** and save.
5. In **GitHub → Settings → Secrets and variables → Actions**, create a secret named `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` with the full contents of the `.json` file, then delete the local download.

## Shipping Releases with a Git Tag

With `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` set, [`.github/workflows/release.yml`](https://github.com/dvhthomas/sidewall/blob/main/.github/workflows/release.yml) runs the tests, builds the signed APK and AAB, publishes a GitHub Release, and uses [`r0adkll/upload-google-play`](https://github.com/r0adkll/upload-google-play) to upload the bundle to the `internal` track:

{{% code file="release.yml" lang="yaml" options="hl_lines=23 55-58 77-86" %}}

From there, pushing a new version to my phone and anyone on the tester list is two commands:

```sh
git tag v0.8.0
git push origin v0.8.0
```
