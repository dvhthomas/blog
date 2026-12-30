---
title: "How Android Handles AI Models, Explained Through Sidewall"
date: 2026-12-29T10:55:00-08:00
tags: [android, ai, on-device-ai, ios, sidewall]
toc: true
series: [Sidewall]
summary: "Sidewall is an offline Android app that reads bicycle tire markings. Its model picker is a simple way to see how Android handles on-device AI models, and how the same setup maps to the iPhone version I'm building next."
draft: false
featured: false
images: [hero.png]
hero_alt: "Sidewall banner in cobalt blue with the tagline Snap any bike tire sidewall, 100% Offline Zero Cloud, and a phone showing a 700x37C tire and 700x35-45c Presta inner tube recommendation"
---

Look at the App Info screen of [Sidewall](https://github.com/dvhthomas/sidewall), an open-source Android app I built to read bicycle tire markings and tell you what inner tube to buy.

{{< figure src="sidewall-app-info.png" w="360" alt="Sidewall's App Info screen showing version 0.8.0, Active AI reader set to Auto (Best Local AI), 100% offline with no internet permission, and an On-Device AI Reader card offering to enable built-in Gemini Nano via AICore or choose an AI engine and import a model" title="Sidewall's App Info screen on a Pixel." >}}

Near the top it says **100% offline · No internet permission**. Right below that, in the **On-Device AI Reader** box, it offers to enable built-in Gemini Nano, choose another AI engine, or import a model file.

Wait: if the app has no internet permission, why does it have a model picker at all, and how can it offer to download Gemini Nano? Answering that is a straightforward way to understand how Android handles AI models on a phone.

## What an AI Model Actually Is on a Phone

Strip away the buzzwords and an on-device AI model is just two things:

1. **A file of numbers** (the model weights, trained ahead of time).
2. **A runtime** (the code that feeds your photo into those numbers and runs the math on your phone's CPU, GPU, or NPU).

The catch on a phone is file size. A small, single-purpose model for reading printed text might be a few megabytes. A vision-language model (one that can look at a dim photo of raised black-on-black rubber and figure out worn tire numbers) is hundreds of megabytes to a couple of gigabytes.

Those two kinds of models also work differently when you call them. The small OCR model is still a real AI model (a specialized computer-vision neural network), just not an LLM---it takes no prompt at all. You hand it a bitmap and it returns every line of text it detects. By contrast, a general-purpose multimodal LLM like Gemini Nano or Gemma doesn't know what you want from a photo unless you tell it, so Sidewall sends the images alongside a text prompt ([`SidewallPrompts.TRANSCRIBE_SIDEWALL`](https://github.com/dvhthomas/sidewall/blob/main/app/src/main/kotlin/dev/sidewall/app/ai/SidewallReader.kt)) asking it to transcribe only tire sizes, rim stamps, and pressure markings.

That size gap creates a packaging problem: where does the model file live? You can't stuff a 2 GB model inside every app on the Play Store. Before looking at the three places a model can live, it helps to separate what the Android operating system provides from what Google Play adds on top of it.

## What Android Provides vs. What Google Play Adds

People often lump everything on an Android phone together, but on-device AI spans four distinct layers---and open-source Android (AOSP) itself ships **zero AI models** and **zero high-level AI APIs**:

{{< d2 src="android-os-vs-play-stack.d2" >}}Four color-coded layers on an Android phone: hardware (gray), Android OS / AOSP (green), Google Play components (blue, including AICore running inside Android's Private Compute Core sandbox), and your app (amber).{{< /d2 >}}

**Android OS / AOSP (green)** is the open-source operating system on every Android device, even without Google Play. It only gives you low-level plumbing: the camera, GPU and NPU drivers (OpenCL, Vulkan, and the Neural Networks HAL; Android's old OS-level [NNAPI](https://developer.android.com/ndk/guides/neuralnetworks/migration-guide) NDK API was deprecated in Android 15), the system file picker, private app storage, and the permission sandbox. Android is what enforces Sidewall's lack of `INTERNET` permission and builds the **locked room**: **Private Compute Core**, an isolated OS sandbox with no direct network access.

**The Google Play layer (blue)** is Google's proprietary layer on top of Android, delivered and updated through Google Play rather than OS updates. **Android AICore** (`com.google.android.aicore`) is a Google Play-delivered system app that lives *inside* Android's Private Compute Core sandbox and hosts Gemini Nano. **Private Compute Services** is the companion app that fetches the model weights over Wi-Fi so AICore never needs direct internet access.

**Your app (amber)** sits on top of both. Sidewall's bundled OCR and LiteRT-LM runtime only need the green Android OS layer and the gray hardware underneath. Only Gemini Nano reaches into the blue Google Play layer, which is why an app can't assume it's present on every device.

## The Three Places a Model Can Live on Android

{{< d2 src="android-model-tiers.d2" >}}Where each AI model lives on an Android phone, and how AICore downloads Gemini Nano through Private Compute Services while Sidewall stays offline.{{< /d2 >}}

### 1. Bundled Inside the App

If a model is small enough, you just ship it inside the app package (the APK).

Sidewall does this with [ML Kit Text Recognition](https://developers.google.com/ml-kit/vision/text-recognition/v2) in [`MlKitOcrReader.kt`](https://github.com/dvhthomas/sidewall/blob/main/app/src/main/kotlin/dev/sidewall/app/ai/MlKitOcrReader.kt). Because it is bundled right in the app, it works out of the box on any Android 8+ phone with zero setup and runs in around 100 ms. Sidewall runs three quick passes (the raw photo, a contrast-enhanced version, and a cropped center strip) to give the text reader its best shot.

The trade-off is capability. Standard optical character recognition (OCR) is fast and reliable on crisp printed labels, but it struggles with faint, molded black-on-black rubber.

### 2. Managed by the Operating System

Instead of every app shipping its own gigabyte-sized model, Android can host one shared model at the OS level through a system service called [AICore](https://developer.android.com/ai/gemini-nano#architecture), delivered and updated through Google Play services. AICore manages and runs [Gemini Nano](https://developer.android.com/ai/gemini-nano) on-device, and apps talk to it through the [ML Kit GenAI Prompt API](https://developers.google.com/ml-kit/genai/prompt/android) ([`GeminiNanoReader.kt`](https://github.com/dvhthomas/sidewall/blob/main/app/src/main/kotlin/dev/sidewall/app/ai/GeminiNanoReader.kt)). Your app adds zero megabytes to its APK because the weights live with AICore, not inside your app.

This also explains the apparent contradiction in the screenshot. Sidewall's [`AndroidManifest.xml`](https://github.com/dvhthomas/sidewall/blob/main/app/src/main/AndroidManifest.xml) explicitly strips out network access:

```xml
<uses-permission
    android:name="android.permission.INTERNET"
    tools:node="remove" />
```

Sidewall itself cannot open a socket or call a server. Even more surprisingly, AICore doesn't have direct internet access either---it runs inside Android's Private Compute Core sandbox. When you tap **Enable Gemini Nano**, Sidewall asks AICore for the model, and AICore routes the download through a separate, open-source companion component called [Private Compute Services](https://github.com/google/private-compute-services) (updated alongside Google Play services). Your phone still needs an internet connection once (usually Wi-Fi) to pull down the weights, and it depends on Google Play services to deliver AICore and the model, even though Sidewall itself never touches the network. Once the weights are downloaded, every scan runs offline.

The catch is hardware and platform support. AICore and Gemini Nano only run on supported newer phones (like Pixel 9, 10, and 11, plus recent flagships) with Google Play services and a locked bootloader. You can't assume every user has it.

### 3. Imported by the User

What if your phone doesn't support AICore, or you want to try an open multimodal model like Gemma 4 E2B or Gemma 3n?

Sidewall ships the runtime ([LiteRT-LM](https://developers.google.com/edge/litert-lm/overview), Google's open-source on-device inference engine) inside the app ([`LiteRtLmReader.kt`](https://github.com/dvhthomas/sidewall/blob/main/app/src/main/kotlin/dev/sidewall/app/ai/LiteRtLmReader.kt)), while leaving the model weights out. To use it, you download a ready-made `.litertlm` file---Google's single-file bundle format that packs the model weights and tokenizer together, similar to `.gguf` in the llama.cpp world. Those files are **quantized**, meaning the model's decimal weights have been rounded down to smaller 4-bit or 8-bit integers (like compressing a raw photo into a JPEG) so a multi-gigabyte model shrinks small enough to fit in a phone's memory.

You don't have to generate that file yourself. You open Chrome on your phone, download a pre-converted `.litertlm` file from Hugging Face's [`litert-community`](https://huggingface.co/litert-community) repository into your `Downloads` folder, and then pick it inside Sidewall using Android's file picker. (You only need to build one yourself with Google's Python `litert-torch` converter if you're converting your own custom or fine-tuned model.)

Sidewall copies that file into its private app storage (`filesDir/models/`) after checking a few basic guardrails in [`ModelImportPolicy.kt`](https://github.com/dvhthomas/sidewall/blob/main/app/src/main/kotlin/dev/sidewall/app/data/ModelImportPolicy.kt): the file has to be between 1 MB and 4 GB, and the phone needs at least 256 MB of free space left over. When you scan a tire, LiteRT-LM loads the model onto the phone's GPU (falling back to CPU if GPU initialization fails) and runs inference locally.

## How Sidewall's Model Picker Actually Works

All three readers sit behind the same small interface in [`SidewallReader.kt`](https://github.com/dvhthomas/sidewall/blob/main/app/src/main/kotlin/dev/sidewall/app/ai/SidewallReader.kt):

```kotlin
interface SidewallReader {
    val engine: ReaderEngine
    suspend fun status(): EngineStatus
    suspend fun read(rawBitmap: Bitmap, enhancedBitmap: Bitmap): ReadResult
    fun close() {}
}
```

Each reader answers two questions: "Are you ready right now?" (`status()`) and "What text do you see in these two images?" (`read()`). Both the raw photo and a contrast-enhanced version get passed in so the vision models can compare them.

When you open the settings screen ([`EngineSettingsSheet.kt`](https://github.com/dvhthomas/sidewall/blob/main/app/src/main/kotlin/dev/sidewall/app/ui/EngineSettingsSheet.kt)), Sidewall asks each reader for its status:

- `MlKitOcrReader` always reports `AVAILABLE`.
- `GeminiNanoReader` asks AICore and gets back `AVAILABLE`, `DOWNLOADABLE`, `DOWNLOADING`, or `UNAVAILABLE`. In the screenshot above, AICore reported `DOWNLOADABLE`, which is why the blue **Upgrade to built-in Gemini Nano** card appeared.
- `LiteRtLmReader` checks `filesDir/models/` for a `.litertlm` file and reports either `AVAILABLE` or `NEEDS_MODEL_FILE`.

In the default **Auto (Best Local AI)** mode, [`SidewallReaderCoordinator.kt`](https://github.com/dvhthomas/sidewall/blob/main/app/src/main/kotlin/dev/sidewall/app/ai/SidewallReaderCoordinator.kt) chains them together so you don't have to pick manually:

{{< d2 src="sidewall-pipeline.d2" >}}Sidewall's Auto mode fallback chain, handing raw literal text off to the deterministic :core-tire library.{{< /d2 >}}

1. Run ML Kit OCR first. It's fast and always works.
2. If Gemini Nano is `AVAILABLE`, run it on the raw and contrast-enhanced photos, then merge its transcript with the OCR text.
3. Otherwise, if OCR didn't find a tire size and you imported a `.litertlm` model, escalate to LiteRT-LM and merge the results.
4. If neither vision model is ready (or either throws an error), fall back to the OCR output.

The AI model's only job is to transcribe the literal markings it sees on the rubber. It never calculates tire or tube compatibility. Once Sidewall has the raw text, a deterministic Kotlin library ([`:core-tire`](https://github.com/dvhthomas/sidewall/tree/main/core-tire/src/commonMain/kotlin/dev/sidewall/core)) parses the numbers and matches inner tubes, so the model can't hallucinate a tube size.

{{< figure src="scan-result.png" w="360" alt="Sidewall Scan Result screen showing a 700x37C (37-622) tire with 50-85 PSI pressure and a matching 700x35-45c inner tube recommendation with Presta valve guidance" title="The deterministic output from :core-tire once the AI hands over raw text." >}}

## What About Plain AOSP Devices (Like AAOS Cars)?

Once you see that the blue Google Play layer isn't part of open-source Android, an obvious question follows: what happens if you're building an AOSP device without Google Play?

[Android Automotive OS (AAOS)](https://source.android.com/docs/automotive/start/what_automotive) is a good example. Cars with **Google Automotive Services (GAS)** ("Google built-in") license Google's services layer and get Google Play, Maps, and Gemini. Cars running plain AOSP without GAS (or custom industrial tablets, kiosks, and Fire OS devices) have no Google Play services, no AICore, and no Gemini Nano.

On a plain AOSP device, there are two ways to run on-device AI:

- **Bring your own runtime inside each app.** Open-source runtimes like standalone [LiteRT](https://developers.google.com/edge/litert/android/play_services) / LiteRT-LM, ONNX Runtime, or llama.cpp do not need Google Play services. They run straight on AOSP inside the app's process, just like Sidewall's LiteRT-LM tier.
- **Build your own shared system service.** If a carmaker wants one on-device model shared across the head unit (say, for a local voice assistant or driver features) without every app loading its own gigabytes of weights into RAM, the OEM has to build its own equivalent of AICore: a privileged system service exposed to apps over Android Binder/AIDL that owns the weights, memory budget, and hardware access.

An automaker on AAOS also has one hardware advantage over a third-party phone app: it controls the exact SoC in the dashboard, so it can target that chip's NPU directly (more on how CPU, GPU, and NPU differ in the [Appendix](#appendix-chip-types-cpu-gpu-and-npu)).

## How This Maps to iPhone

I'm building the iPhone version of Sidewall next as part of the same Kotlin Multiplatform project, and the same three-tier pattern maps onto iOS almost one-for-one. For fast offline OCR, iOS doesn't even require bundling a library like ML Kit---Apple's [Vision framework](https://developer.apple.com/documentation/vision) (`VNRecognizeTextRequest`) is already built into the OS, runs offline on every iPhone, and adds zero bytes to the app binary.

For the OS-managed model, Apple's counterpart to Android AICore and Gemini Nano is the [Foundation Models framework](https://developer.apple.com/documentation/foundationmodels), which gives Swift apps direct access to the on-device model behind Apple Intelligence. Just like AICore, iOS manages the model weights so the app stays small, it supports [multimodal image-and-text prompts](https://developer.apple.com/documentation/foundationmodels/analyzing-images-with-multimodal-prompting) (and can call Vision OCR tools directly), and it only runs on newer iPhones that support Apple Intelligence. Unlike Android, both Vision OCR and Foundation Models ship directly as first-party OS frameworks because Apple controls the whole stack.

For bring-your-own local models, the packaging constraint is the same: you still don't ship a 2 GB model inside an App Store download. Instead, the user picks a local model file from the Files app (or downloads one on demand) and runs it with [LiteRT-LM](https://developers.google.com/edge/litert-lm/overview) (which also runs on iOS via Metal), [MLX Swift](https://github.com/ml-explore/mlx-swift), or [Core ML](https://developer.apple.com/documentation/coreml).

{{< d2 src="android-vs-ios-stack.d2" >}}The same three-tier on-device AI architecture on Android and iPhone, sharing the :core-tire KMP engine underneath.{{< /d2 >}}

| Tier | Android (Sidewall) | iPhone (iOS) |
|---|---|---|
| Fast offline OCR | ML Kit Text Recognition (bundled in APK) | Vision framework (`VNRecognizeTextRequest`, built into iOS) |
| OS-managed local model | Gemini Nano via Android AICore | Apple Foundation Models framework |
| User-imported local model | LiteRT-LM (`.litertlm` in app storage) | LiteRT-LM (Metal), MLX Swift, or Core ML |

The sizing logic itself doesn't need a rewrite. Sidewall's `:core-tire` module is already a Kotlin Multiplatform library targeting both JVM and iOS, so the iPhone app shares the sizing engine and only needs the iOS camera UI and those three reader adapters.

## Appendix: Chip Types (CPU, GPU, and NPU)

Modern phones and car head units pack three different processors that can run an AI model. The trade-off between them comes down to **how specialized the silicon is** and **whether there is a standard API for it**.

- **CPU (Central Processing Unit)** is the general-purpose brain. It handles everyday app logic and works on any ARM64 Android device with zero vendor glue, but it's slow at the giant matrix multiplications AI models require.
- **GPU (Graphics Processing Unit)** is built to run thousands of simple math operations in parallel (originally for graphics). That makes it much faster than a CPU for AI. Better yet, mobile GPUs speak standard APIs---**OpenCL** and **Vulkan** on Android, **Metal** on iPhone---so one generic model file runs across almost any chip. The trade-off is higher power draw and heat.
- **NPU (Neural Processing Unit)** is dedicated silicon built solely for low-precision (4-bit and 8-bit) neural-network matrix math. Different vendors give it different names: **Google Tensor TPU** on Pixel, **Qualcomm Hexagon NPU** on Snapdragon, **MediaTek APU**, and **Apple Neural Engine** on iPhone. Because it skips all the graphics hardware a GPU carries, it runs AI faster while using far less battery and generating less heat.

| Chip | Built For | Portability | Speed & Power |
|---|---|---|---|
| **CPU** | General-purpose app logic | Runs on every ARM64 device | Slowest |
| **GPU** | Parallel graphics & general compute | High (standard OpenCL / Vulkan / Metal APIs) | Fast, higher power & heat |
| **NPU** | Dedicated 4-bit / 8-bit matrix math | Low (chip-specific compiler & dispatch library) | Fastest, lowest power |

### Why NPU Instruction Sets Aren't Standardized Yet

Unlike CPUs (ARM64, x86) or GPUs (OpenCL, Vulkan, SPIR-V), there is still no universal instruction set for NPUs. That comes down to three practical realities:

- **The hardware hasn't settled.** Every chipmaker builds NPUs differently: different-sized grids of tiny math calculators wired together, tiny built-in memory workbenches (just a few megabytes) that the compiler has to choreograph by hand instead of relying on automatic CPU caches, and fast-moving ways to pack numbers smaller (8-bit or 4-bit whole numbers, 8-bit decimals, or groups of numbers sharing a single scaling factor). Freezing a low-level instruction set too early would lock out hardware changes.
- **Each vendor differentiates on its own stack.** Just like NVIDIA's CUDA on desktop GPUs, Qualcomm (QNN), MediaTek (NeuroPilot), Google (Tensor), and Apple (Neural Engine) ship proprietary compilers tuned closely to their own silicon.
- **OS-level abstractions couldn't keep up.** Android actually tried to provide a universal OS-level NPU API with [NNAPI](https://developer.android.com/ndk/guides/neuralnetworks/migration-guide), and ended up deprecating the NDK API in Android 15 because the OS release cycle couldn't keep pace with new NPU hardware and LLM operators.

Instead of agreeing on one low-level machine language for every NPU chip, standardization is happening one step higher: agreeing on a common way to write down the model's **recipe of math steps** (multiply these matrices, add these numbers, pass the result to the next layer). Open formats like [ONNX](https://onnx.ai/) and Arm's [TOSA](https://mlir.llvm.org/docs/Dialects/TOSA/) describe that recipe in a chip-neutral way, and runtimes like [LiteRT](https://developers.google.com/edge/litert/next/npu) give your app one API to run it. Underneath, though, each chipmaker's compiler still translates that recipe into private machine code for its own NPU, and running it still requires a **dispatch library** (a small vendor `.so` bridge---like a printer driver plugin---that translates LiteRT calls into that chipmaker's private NPU driver calls) plus a model compiled for that specific SoC.

That explains why cars and phones make different choices. An automaker building an AAOS head unit controls the exact SoC in the dash, so compiling a model once for that chip's NPU is practical. A third-party phone app shipping to thousands of devices can't bundle compiled binaries and dispatch libraries for every chip on earth, so phone apps either let Google Play match models to hardware (via AICore) or target GPU with a CPU fallback. In [`LiteRtLmReader.kt`](https://github.com/dvhthomas/sidewall/blob/main/app/src/main/kotlin/dev/sidewall/app/ai/LiteRtLmReader.kt), Sidewall writes that fallback explicitly: it tries `Backend.GPU()` for the language decoder first (using `libOpenCL.so`, declared optional in `AndroidManifest.xml`), and catches any initialization failure to retry on pure `Backend.CPU()`.
