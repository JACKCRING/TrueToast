# TrueToast

[English](README.md) · **繁體中文（香港）**

> 輕量、零配置的 SwiftUI Toast —— 只要在根視圖掛一次 `.toast()`，就能在 App 任意位置呼叫 `ToastManager.shared.show(...)`，甚至在主執行緒之外也能使用。

```swift
RootView().toast()                                       // 掛載一次
ToastManager.shared.show("已複製名稱", style: .success)   // 任意位置呼叫
```

![Swift](https://img.shields.io/badge/Swift-6.3-FA7343?logo=swift&logoColor=white)
![iOS](https://img.shields.io/badge/iOS-15%2B-FA7343?logo=apple&logoColor=white)
![SPM](https://img.shields.io/badge/SPM-compatible-FA7343?logo=swift&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-blue)

---

## Example

> 在此放入截圖或 GIF，例如 `Docs/demo.gif`
>
> ![TrueToast demo](Docs/demo.gif)

## Features

- **掛載一次，任意呼叫** —— 只要在根視圖掛上 `.toast()`，全 App 的 `ToastManager.shared.show(...)` 都會共用同一個浮層。
- **天生執行緒安全** —— 可在背景執行緒、手勢、`Task` 中呼叫 `show(...)`，內部自動切回主執行緒。Swift 6 嚴格並發相容。
- **三種內建樣式** —— `success` / `error` / `info`，搭配 SF Symbols 與對應圖示顏色。
- **流暢轉場動畫** —— 從頂部掉落、縮放退出；新 Toast 會以 spring 動畫優雅地頂替舊的。
- **自動消失與點擊關閉** —— 可設定顯示時長（預設 2.5 秒），點擊 Toast 可提前關閉。
- **文字微光效果** —— 訊息上有一道輕柔移動的高光，讓畫面更生動。
- **零依賴** —— 純 SwiftUI，透過 Swift Package Manager 發佈。

## Installation

> **需求：** Swift 6.3+ 工具鏈（Xcode 16 或更新版本）。套件以 **Swift 6 語言模式**編譯，strict-concurrency 完全相容 —— 接入 Swift 6 App 不會出現 actor 隔離錯誤。`ToastManager.shared` 為 `Sendable` 安全，因此 `show(...)` 可在任意並發域（背景執行緒、`Task`、手勢）中呼叫。

### Swift Package Manager（Xcode 操作）

1. 在 Xcode 打開你的專案 → **File → Add Package Dependencies…**
2. 輸入倉庫網址：`https://github.com/jackcring/TrueToast.git`
3. 選擇 **Up to Next Major**，從 `1.0.0` 起，勾選 `TrueToast` 函式庫，再點 **Add Package**。

### Package.swift

```swift
// 需求 Swift 6.3+ 工具鏈（Xcode 16+）；套件使用 Swift 6 語言模式。
dependencies: [
    .package(url: "https://github.com/jackcring/TrueToast.git", from: "1.0.0"),
],
targets: [
    .target(name: "YourApp", dependencies: ["TrueToast"]),
]
```

### 最低支援平台

| 平台 | 最低版本 |
| --- | --- |
| iOS | 15.0+ |
| macOS | 12.0+ |
| tvOS | 15.0+ |
| watchOS | 8.0+ |
| visionOS | 1.0+ |

## Quick Start (zero-config)

1. 加入套件（見 [Installation](#installation)）。
2. 在根視圖掛上 `.toast()` **一次** —— 之後就能在任意位置呼叫 `ToastManager.shared.show(...)`。

```swift
import SwiftUI
import TrueToast

@main
struct MyApp: App {
    var body: some View {
        ContentView()
            .toast()   // ← 在根視圖掛載一次
    }
}

// App 任意位置：
struct Row: View {
    let nickName: String
    var body: some View {
        Text(nickName)
            .onTapGesture {
                UIPasteboard.general.string = nickName
                ToastManager.shared.show(NSLocalizedString("已複製名稱", comment: ""), style: .success)
            }
    }
}
```

> **提示：** 不必在每個頁面都掛 `.toast()`。只要在根視圖掛一次即可 —— `ToastManager.shared` 是單例 `ObservableObject`，所有 `show(...)` 都會重用同一個浮層。

## Usage

### 顯示一則 Toast

```swift
ToastManager.shared.show("儲存成功", style: .success)
ToastManager.shared.show("操作失敗，請重試", style: .error)
ToastManager.shared.show("已複製到剪貼簿", style: .info)
ToastManager.shared.show(style: .info)   // 使用該樣式的預設訊息
ToastManager.shared.show(nil, style: .success)
```

### 自訂顯示時長

```swift
ToastManager.shared.show("上傳中…", style: .info, duration: 5)
```

預設時長為 `2.5` 秒。

### 任意位置呼叫（推薦用法）

`show(...)` 為 nonisolated，可在手勢、async task、背景佇列中使用：

```swift
// 點擊手勢
.onTapGesture {
    UIPasteboard.general.string = item.nickName
    ToastManager.shared.show(NSLocalizedString("已複製名稱", comment: ""), style: .success)
}

// async task
Task {
    await api.rename()
    ToastManager.shared.show("已重新命名", style: .success)
}

// 背景執行緒 —— 內部自動切回主執行緒
DispatchQueue.global().async {
    ToastManager.shared.show("背景任務完成", style: .info)
}
```

### 手動關閉

```swift
ToastManager.shared.dismiss()
```

### Resolution order

當多則 Toast 接連到來時，TrueToast 依下列優先順序處理：

1. **新 Toast 優先** —— 若已有 Toast 顯示中，會先往上收起，再讓新的從頂部掉落（約 0.28 秒間隔）。
2. **自動消失** —— 經過 `duration`（預設 2.5 秒）。
3. **點擊關閉** —— 點擊 Toast 立即關閉。
4. **排程可取消** —— 較新的 `show(...)` 會取消尚未執行的交替排程。

### 小提示：檢視 / 除錯當前 Toast

```swift
print(ToastManager.shared.currentToast?.message ?? "無 Toast")
```

## Behavior details

- **觸發時機** —— 任何對 `ToastManager.shared.show(...)` 的呼叫。
- **渲染目標** —— 離呼叫端最近、掛有 `.toast()` 的視圖；以頂部對齊的 overlay 呈現，距頂 60pt。
- **支援範圍** —— `String` 訊息、3 種樣式（`success` / `error` / `info`）、可自訂 `duration`。
- **自動消失** —— 於 Toast `onAppear` 時排程；在 `onDisappear`、`dismiss()` 或被替換時取消。
- **讓 Toast 顯示到手動關閉為止** —— 傳入極大的 duration，再自行呼叫 `dismiss()`：
  ```swift
  ToastManager.shared.show("處理中…", style: .info, duration: .greatestFiniteMagnitude)
  // 之後：
  ToastManager.shared.dismiss()
  ```

## Debugging

套件內附互動式 `#Preview`（包在 `#if DEBUG` 中）。在 Xcode 打開 `Package.swift`，再打開 `Sources/TrueToast/TrueToast.swift`，於檔案底部對 canvas 點 Resume：

- **TrueToast · 单条样式** —— 各樣式、預設訊息、自訂時長。
- **TrueToast · 快速连切 & 跨线程** —— 快速連切、背景執行緒呼叫、手動關閉。

```swift
// 快速主控台驗證
let m = ToastManager.shared
m.show("test", style: .info)
print(m.currentToast?.message ?? "nil")
```

## Advanced：直接渲染 Toast 視圖

`ToastView` 為 public，需要完全控制版面時可直接嵌入自己的 overlay／動畫：

```swift
ToastView(data: ToastData(style: .info, message: "hello", duration: 2.5))
```

## ToastStyle reference

| 樣式 | 圖示 | 圖示顏色 | 預設訊息 |
| --- | --- | --- | --- |
| `.success` | `checkmark.circle.fill` | 綠色 | 操作成功 |
| `.error` | `xmark.circle.fill` | 紅色 | 操作失敗 |
| `.info` | `info.circle.fill` | 白色 80% | 提示 |

## FAQ

**Q：需要在每個頁面都掛 `.toast()` 嗎？**
A：不用。在 App / 場景的根視圖掛一次即可。

**Q：可以從背景執行緒呼叫 `show(...)` 嗎？**
A：可以。`ToastManager` 內部會切回主執行緒，從任何情境呼叫都安全。

**Q：我的 Toast 沒出現。**
A：請確認 `.toast()` 掛在實際顯示中的視圖（通常是根視圖），且呼叫的是 `ToastManager.shared` —— 也就是 modifier 觀察的同一個實例。

**Q：支援哪些平台？**
A：iOS 15+、macOS 12+、tvOS 15+、watchOS 8+、visionOS 1+。套件使用的 SwiftUI API 在上述平台皆可用（`foregroundStyle`、`overlay(alignment:)`）。

> **平台注意事項：** Toast 介面本身是跨平台的。tvOS 沒有觸控 —— Toast 可透過 Siri Remote 聚焦後以選取手勢關閉。watchOS 螢幕較小，建議訊息盡量簡短。範例中的 `UIPasteboard.general` 僅適用 iOS/iPadOS；macOS 請改用 `NSPasteboard`，watchOS/tvOS 則無通用剪貼簿 API。

**Q：可以自訂 Toast 外觀嗎？**
A：需要自訂版面時，可直接把 `ToastView(data:)` 嵌入你自己的 overlay。

## Contributing

1. 在 Xcode 打開 `Package.swift`。
2. 使用內建 `#Preview` 互動驗證行為。
3. 維持 Swift 6 / iOS 15 相容，再開 PR。

## License

MIT —— 詳見 [LICENSE](./LICENSE)。

## Author

Jc © jackcring.com
