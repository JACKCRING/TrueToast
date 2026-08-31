# TrueToast

**English** · [繁體中文](README.zh-HK.md)

> A lightweight, zero-config SwiftUI toast — attach `.toast()` once at the root, then call `ToastManager.shared.show(...)` from anywhere in your app, even off the main thread.

```swift
RootView().toast()                                       // attach once
ToastManager.shared.show("已复制名称", style: .success)   // call anywhere
```

![Swift](https://img.shields.io/badge/Swift-6.3-FA7343?logo=swift&logoColor=white)
![iOS](https://img.shields.io/badge/iOS-15%2B-FA7343?logo=apple&logoColor=white)
![SPM](https://img.shields.io/badge/SPM-compatible-FA7343?logo=swift&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-blue)

---

## Example

> Drop a screenshot or GIF here, e.g. `Docs/demo.gif`
>
> ![TrueToast demo](Docs/demo.gif)

## Features

- **Attach once, call anywhere** — A single `.toast()` on your root view powers every `ToastManager.shared.show(...)` call across the app.
- **Thread-safe by design** — Call `show(...)` from background threads, gestures, or `Task`s; it hops to the main thread internally. Swift 6 strict-concurrency clean.
- **Three built-in styles** — `success` / `error` / `info` with SF Symbols and matching icon colors.
- **Buttery transitions** — Drops in from the top, scales out on exit; new toasts gracefully push old ones away with a spring animation.
- **Auto-dismiss & tap-to-dismiss** — Configurable duration (default 2.5s); tap the toast to close it early.
- **Shimmer text effect** — A subtle moving highlight keeps the message lively.
- **Zero dependencies** — Pure SwiftUI, distributed via Swift Package Manager.

## Installation

> **Requirements:** Swift 6.3+ toolchain (Xcode 16 or later). The package is built in the **Swift 6 language mode** and is strict-concurrency clean — it drops into Swift 6 apps with no actor-isolation errors. `ToastManager.shared` is `Sendable`-safe, so `show(...)` is callable from any concurrency domain (background threads, `Task`s, gestures).

### Swift Package Manager (Xcode UI)

1. Open your project in Xcode → **File → Add Package Dependencies…**
2. Enter the repository URL: `https://github.com/jackcring/TrueToast.git`
3. Choose **Up to Next Major** starting at `1.0.0`, select the `TrueToast` library, then **Add Package**.

### Package.swift

```swift
// Requires a Swift 6.3+ toolchain (Xcode 16+); the package uses the Swift 6 language mode.
dependencies: [
    .package(url: "https://github.com/jackcring/TrueToast.git", from: "1.0.0"),
],
targets: [
    .target(name: "YourApp", dependencies: ["TrueToast"]),
]
```

### Minimum platform

| Platform | Minimum |
| --- | --- |
| iOS | 15.0+ |
| macOS | 12.0+ |
| tvOS | 15.0+ |
| watchOS | 8.0+ |
| visionOS | 1.0+ |

## Quick Start (zero-config)

1. Add the package (see [Installation](#installation)).
2. Attach `.toast()` to your root view **once** — then call `ToastManager.shared.show(...)` anywhere.

```swift
import SwiftUI
import TrueToast

@main
struct MyApp: App {
    var body: some View {
        ContentView()
            .toast()   // ← attach once, at the root
    }
}

// Anywhere in your app:
struct Row: View {
    let nickName: String
    var body: some View {
        Text(nickName)
            .onTapGesture {
                UIPasteboard.general.string = nickName
                ToastManager.shared.show(NSLocalizedString("已复制名称", comment: ""), style: .success)
            }
    }
}
```

> **Tip:** Don't attach `.toast()` on every screen. One attachment at the root is enough — `ToastManager.shared` is a singleton `ObservableObject`, so every `show(...)` reuses the same overlay.

## Usage

### Show a toast

```swift
ToastManager.shared.show("保存成功", style: .success)
ToastManager.shared.show("操作失败，请重试", style: .error)
ToastManager.shared.show("已复制到剪贴板", style: .info)
ToastManager.shared.show(style: .info)   // uses the style's default message
ToastManager.shared.show(nil, style: .success)
```

### Custom duration

```swift
ToastManager.shared.show("上传中…", style: .info, duration: 5)
```

Default duration is `2.5` seconds.

### Call from anywhere (recommended)

`show(...)` is nonisolated, so it works in gestures, async tasks, and background queues:

```swift
// Tap gesture
.onTapGesture {
    UIPasteboard.general.string = item.nickName
    ToastManager.shared.show(NSLocalizedString("已复制名称", comment: ""), style: .success)
}

// Async task
Task {
    await api.rename()
    ToastManager.shared.show("已重命名", style: .success)
}

// Background thread — hops to main internally
DispatchQueue.global().async {
    ToastManager.shared.show("后台任务完成", style: .info)
}
```

### Manual dismiss

```swift
ToastManager.shared.dismiss()
```

### Resolution order

When multiple toasts arrive, TrueToast resolves in this priority:

1. **New toast wins** — if a toast is visible, it slides up & out first, then the new one drops in (~0.28s gap).
2. **Auto-dismiss** — after `duration` (default 2.5s).
3. **Tap-to-dismiss** — tapping the toast closes it immediately.
4. **Queued switch is cancellable** — a newer `show(...)` cancels any pending switch work item.

### Tip: inspect / debug the current toast

```swift
print(ToastManager.shared.currentToast?.message ?? "no toast")
```

## Behavior details

- **Trigger** — any call to `ToastManager.shared.show(...)`.
- **Render target** — the nearest view with `.toast()` attached; rendered as a top-aligned overlay with a 60pt top inset.
- **Supported** — `String` messages, 3 styles (`success` / `error` / `info`), custom `duration`.
- **Auto-dismiss** — scheduled on the toast's `onAppear`; cancelled on `onDisappear`, `dismiss()`, or replacement.
- **Keep a toast until manually dismissed** — pass a very large duration and call `dismiss()` yourself:
  ```swift
  ToastManager.shared.show("处理中…", style: .info, duration: .greatestFiniteMagnitude)
  // later:
  ToastManager.shared.dismiss()
  ```

## Debugging

The package ships with interactive `#Preview`s (under `#if DEBUG`). Open `Package.swift` in Xcode, open `Sources/TrueToast/TrueToast.swift`, and resume the canvas at the bottom of the file:

- **TrueToast · 单条样式** — each style, default message, custom duration.
- **TrueToast · 快速连切 & 跨线程** — rapid switching, background-thread call, manual dismiss.

```swift
// Quick console sanity check
let m = ToastManager.shared
m.show("test", style: .info)
print(m.currentToast?.message ?? "nil")
```

## Advanced: render a toast view directly

`ToastView` is public, so you can embed it in your own overlay/animation when you need full control:

```swift
ToastView(data: ToastData(style: .info, message: "hello", duration: 2.5))
```

## ToastStyle reference

| Style | Icon | Icon color | Default message |
| --- | --- | --- | --- |
| `.success` | `checkmark.circle.fill` | green | 操作成功 |
| `.error` | `xmark.circle.fill` | red | 操作失败 |
| `.info` | `info.circle.fill` | white 80% | 提示 |

## FAQ

**Q: Do I need to attach `.toast()` on every screen?**
A: No. Attach it once at the root view of your app/scene.

**Q: Can I call `show(...)` from a background thread?**
A: Yes. `ToastManager` hops to the main thread internally; it is safe to call from any context.

**Q: My toast doesn't show.**
A: Make sure `.toast()` is attached to a view that is actually on screen (typically the root), and that you are calling `ToastManager.shared` — the same instance the modifier observes.

**Q: Which platforms are supported?**
A: iOS 15+, macOS 12+, tvOS 15+, watchOS 8+, and visionOS 1+. The package uses SwiftUI APIs available on all these platforms (`foregroundStyle`, `overlay(alignment:)`).

> **Platform note:** The toast UI itself is cross-platform. On tvOS there is no touch — the toast is focusable via Siri Remote and dismissable with the select gesture. On watchOS the screen is small, so consider a shorter message. The `UIPasteboard.general` snippets in examples are iOS/iPadOS only; on macOS use `NSPasteboard`, and on watchOS/tvOS there's no general pasteboard API.

**Q: Can I customize the toast's appearance?**
A: For custom layouts, embed `ToastView(data:)` directly inside your own overlay.

## Contributing

1. Open `Package.swift` in Xcode.
2. Use the built-in `#Preview`s to verify behavior interactively.
3. Keep changes Swift 6 / iOS 15 clean, then open a PR.

## License

MIT — see [LICENSE](./LICENSE).

## Author

Jc © jackcring.com
