//
//  TrueToast.swift
//  TrueToast
//
//  Created by Jc on 2026/4/8.
//

import SwiftUI

// MARK: - Toast 类型

public enum ToastStyle: Sendable {
    case success
    case error
    case info

    public var icon: String {
        switch self {
        case .success: return "checkmark.circle.fill"
        case .error: return "xmark.circle.fill"
        case .info: return "info.circle.fill"
        }
    }

    public var iconColor: Color {
        switch self {
        case .success: return .green
        case .error: return .red
        case .info: return .white.opacity(0.8)
        }
    }

    public var defaultMessage: String {
        switch self {
        case .success: return "操作成功"
        case .error: return "操作失败"
        case .info: return "提示"
        }
    }
}

// MARK: - Toast 数据

public struct ToastData: Equatable, Sendable {
    public let id = UUID()
    public let style: ToastStyle
    public let message: String
    public var duration: Double = 2.5

    public init(style: ToastStyle, message: String, duration: Double = 2.5) {
        self.style = style
        self.message = message
        self.duration = duration
    }

    public static func == (lhs: ToastData, rhs: ToastData) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Toast Manager

/// `ToastManager` 不做 actor 隔离，所有变更都在内部跳到主线程执行，
/// 这样在项目中任何位置（按钮回调、手势、网络回调等）都能直接 `ToastManager.shared.show(...)`。
/// 标记为 `@unchecked Sendable`：类型本身非隔离、可在任意并发域拿到 `shared`，
/// 而 `@Published`/内部状态的所有实际变更都经由 `runOnMain` 在主线程发生，故线程安全由实现保证。
public final class ToastManager: ObservableObject, @unchecked Sendable {
    public static let shared = ToastManager()

    @Published public var currentToast: ToastData?

    /// 顶部 toast 出现/消失使用的 spring 动画
    public static let toastAnimation: Animation = .spring(response: 0.4, dampingFraction: 0.8)
    /// 新旧 toast 交替时，旧 toast 收起到新 toast 掉下来之间的间隔
    /// 略短于动画 response，保证旧的先明显往上收，新的再从顶部落下
    private let switchDelay: Double = 0.28

    private var pendingSwitchWorkItem: DispatchWorkItem?
    /// 自动消失定时器由 Manager 统一持有，只对创建它的那条 toast 生效，
    /// 不依赖视图的 onAppear/onDisappear（旧 toast 退场动画结束时机晚于新 toast 出现，会误取消新定时器）
    private var autoDismissWorkItem: DispatchWorkItem?

    private init() {}

    public func show(_ message: String? = nil, style: ToastStyle = .info, duration: Double = 2.5) {
        let newToast = ToastData(style: style, message: message ?? style.defaultMessage, duration: duration)
        runOnMain { [weak self] in
            self?.performShow(newToast)
        }
    }

    public func dismiss() {
        runOnMain { [weak self] in
            guard let self else { return }
            self.pendingSwitchWorkItem?.cancel()
            self.autoDismissWorkItem?.cancel()
            withAnimation(Self.toastAnimation) {
                self.currentToast = nil
            }
        }
    }

    private func performShow(_ newToast: ToastData) {
        pendingSwitchWorkItem?.cancel()
        autoDismissWorkItem?.cancel()

        if currentToast != nil {
            // 已有 toast：先让旧的立刻往上收走，再让新的从上面掉下来
            withAnimation(Self.toastAnimation) {
                currentToast = nil
            }
            let workItem = DispatchWorkItem { [weak self] in
                guard let self else { return }
                withAnimation(Self.toastAnimation) {
                    self.currentToast = newToast
                }
                self.scheduleAutoDismiss(for: newToast)
            }
            pendingSwitchWorkItem = workItem
            DispatchQueue.main.asyncAfter(deadline: .now() + switchDelay, execute: workItem)
        } else {
            withAnimation(Self.toastAnimation) {
                currentToast = newToast
            }
            scheduleAutoDismiss(for: newToast)
        }
    }

    private func scheduleAutoDismiss(for toast: ToastData) {
        autoDismissWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self, self.currentToast?.id == toast.id else { return }
            withAnimation(Self.toastAnimation) {
                self.currentToast = nil
            }
        }
        autoDismissWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + toast.duration, execute: workItem)
    }

    /// 保证闭包在主线程执行：已在主线程则同步执行，否则派发到主队列。
    /// 闭包标记 `@Sendable`，使其可安全跨越并发域派发到主队列。
    @inline(__always)
    private func runOnMain(_ block: @Sendable @escaping () -> Void) {
        if Thread.isMainThread {
            block()
        } else {
            DispatchQueue.main.async(execute: block)
        }
    }
}

// MARK: - Toast View

public struct ToastView: View {
    public let data: ToastData

    public init(data: ToastData) {
        self.data = data
    }

    @State private var shimmerOffset: CGFloat = -1

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: data.style.icon)
                .foregroundStyle(data.style.iconColor)
                .font(.system(size: 14, weight: .semibold))

            Text(data.message)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))
                .overlay {
                    Text(data.message)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .mask(
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: 0),
                                    .init(color: .black, location: 0.8),
                                    .init(color: .clear, location: 1)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            .frame(width: 100)
                            .offset(x: shimmerOffset * 200)
                        )
                }
        }
        .padding(.leading, 10)
        .padding(.trailing, 12)
        .padding(.vertical, 10)
        .background(.black)
        .clipShape(Capsule())
        .overlay { Capsule().stroke(.black, lineWidth: 1) }
        .overlay { Capsule().inset(by: 1).stroke(.gray.opacity(0.5), lineWidth: 1) }
        .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
        .onAppear {
            withAnimation(
                .linear(duration: 2.5)
                .repeatForever(autoreverses: false)
            ) {
                shimmerOffset = 1
            }
        }
    }
}

// MARK: - Toast ViewModifier

struct ToastModifier: ViewModifier {
    @ObservedObject var manager: ToastManager

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let toast = manager.currentToast {
                    ToastView(data: toast)
                        .padding(.top, 60)
                        // 进：从顶部掉下来 + 淡入；出：原地缩小 + 淡出
                        .transition(
                            .asymmetric(
                                insertion: .move(edge: .top).combined(with: .opacity),
                                removal: .scale(scale: 0.85).combined(with: .opacity)
                            )
                        )
                        // 让不同 toast 拥有独立视图身份，避免直接替换内容导致 transition 不触发
                        .id(toast.id)
                        .onTapGesture {
                            manager.dismiss()
                        }
                }
            }
    }
}

// MARK: - View Extension

public extension View {
    /// 在根视图挂载一次 Toast 容器；之后在任意位置调用 `ToastManager.shared.show(...)` 即可显示。
    func toast(manager: ToastManager = .shared) -> some View {
        modifier(ToastModifier(manager: manager))
    }
}

// MARK: - Debug Preview
//
// 在 Xcode 中打开本包，对以下任一 #Preview 执行 Resume 即可交互验证：
//  · 点击按钮触发 toast
//  · 点击 toast 本体提前关闭
//  · 自动消失 / 新旧交替 / 后台线程调用
// `#if DEBUG` 保证发布构建不会携带预览代码。

#if DEBUG
#Preview("TrueToast · 单条样式") {
    ZStack {
        Color.gray.opacity(0.2).ignoresSafeArea()
        VStack(spacing: 16) {
            Button("success · 保存成功") {
                ToastManager.shared.show("保存成功", style: .success)
            }
            Button("error · 操作失败") {
                ToastManager.shared.show("操作失败，请重试", style: .error)
            }
            Button("info · 已复制") {
                ToastManager.shared.show("已复制到剪贴板", style: .info)
            }
            Button("默认文案 · nil") {
                ToastManager.shared.show(nil, style: .success)
            }
            Button("自定义时长 · 5s") {
                ToastManager.shared.show("这条会停 5 秒", style: .info, duration: 5)
            }
        }
        .buttonStyle(.borderedProminent)
    }
    .toast()
}

#Preview("TrueToast · 快速连切 & 跨线程") {
    ZStack {
        Color.gray.opacity(0.2).ignoresSafeArea()
        VStack(spacing: 16) {
            Button("连发 3 条（验证交替动画）") {
                ToastManager.shared.show("第一条 · success", style: .success)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    ToastManager.shared.show("第二条 · error", style: .error)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    ToastManager.shared.show("第三条 · info", style: .info)
                }
            }
            Button("后台线程触发（验证主线程跳转）") {
                DispatchQueue.global().async {
                    ToastManager.shared.show("来自后台线程的调用", style: .info)
                }
            }
            Button("手动 dismiss") {
                ToastManager.shared.dismiss()
            }
        }
        .buttonStyle(.borderedProminent)
    }
    .toast()
}
#endif
