import Carbon.HIToolbox
import CoreGraphics
import Foundation
import Testing
import ErgoPluginKit
@testable import ErgoCore

@Suite struct WindowLayoutCalculatorTests {
    let visible = CGRect(x: 0, y: 25, width: 1440, height: 825)
    let current = CGRect(x: 200, y: 150, width: 800, height: 500)

    @Test func appKitToQuartzPrimaryAndSecondary() {
        // 主屏 1440x900：顶部菜单栏 25，底部 Dock 50 -> AppKit visible = (0, 50, 1440, 825)
        let primary = WindowLayoutCalculator.appKitToQuartz(
            CGRect(x: 0, y: 50, width: 1440, height: 825),
            primaryScreenHeight: 900
        )
        #expect(primary == CGRect(x: 0, y: 25, width: 1440, height: 825))

        // 主屏上方副屏 1920x1080，菜单栏 25 -> AppKit visible = (0, 900, 1920, 1055)
        let above = WindowLayoutCalculator.appKitToQuartz(
            CGRect(x: 0, y: 900, width: 1920, height: 1055),
            primaryScreenHeight: 900
        )
        #expect(above == CGRect(x: 0, y: -1055, width: 1920, height: 1055))
    }

    @Test func halvesAndMaximizeWithoutGap() {
        #expect(WindowLayoutCalculator.targetFrame(for: .leftHalf, in: visible, currentFrame: current)
            == CGRect(x: 0, y: 25, width: 720, height: 825))
        #expect(WindowLayoutCalculator.targetFrame(for: .rightHalf, in: visible, currentFrame: current)
            == CGRect(x: 720, y: 25, width: 720, height: 825))
        #expect(WindowLayoutCalculator.targetFrame(for: .topHalf, in: visible, currentFrame: current)
            == CGRect(x: 0, y: 25, width: 1440, height: 412.5))
        #expect(WindowLayoutCalculator.targetFrame(for: .bottomHalf, in: visible, currentFrame: current)
            == CGRect(x: 0, y: 437.5, width: 1440, height: 412.5))
        #expect(WindowLayoutCalculator.targetFrame(for: .maximize, in: visible, currentFrame: current)
            == visible)
    }

    @Test func halvesWithGapHaveExactSpacing() {
        let left = WindowLayoutCalculator.targetFrame(for: .leftHalf, in: visible, currentFrame: current, gap: 10)!
        let right = WindowLayoutCalculator.targetFrame(for: .rightHalf, in: visible, currentFrame: current, gap: 10)!
        #expect(left.minX == 10)
        #expect(left.minY == 35)
        #expect(right.minX - left.maxX == 10)
        #expect(visible.maxX - right.maxX == 10)
        #expect(left.width == right.width)
    }

    @Test func centerAndQuarters() {
        let centered = WindowLayoutCalculator.targetFrame(for: .center, in: visible, currentFrame: current)!
        #expect(centered.width == 800)
        #expect(centered.height == 500)
        #expect(centered.midX == visible.midX)
        #expect(centered.midY == visible.midY)

        let tl = WindowLayoutCalculator.targetFrame(for: .topLeft, in: visible, currentFrame: current)!
        let br = WindowLayoutCalculator.targetFrame(for: .bottomRight, in: visible, currentFrame: current)!
        #expect(tl == CGRect(x: 0, y: 25, width: 720, height: 412.5))
        #expect(br == CGRect(x: 720, y: 437.5, width: 720, height: 412.5))
    }

    @Test func fittedFrameWithMinWidthPinsEdgeInsteadOfOverflow() {
        let visible = CGRect(x: 0, y: 25, width: 1440, height: 825)
        let leftTarget = WindowLayoutCalculator.targetFrame(for: .leftHalf, in: visible, currentFrame: current)!
        let fittedLeft = WindowLayoutCalculator.fittedFrame(
            desired: leftTarget,
            action: .leftHalf,
            actualSize: CGSize(width: 900, height: 500),
            in: visible
        )
        #expect(fittedLeft.width == 900)
        #expect(fittedLeft.minX == visible.minX)
        #expect(fittedLeft.maxX <= visible.maxX)

        let rightTarget = WindowLayoutCalculator.targetFrame(for: .rightHalf, in: visible, currentFrame: current)!
        let fittedRight = WindowLayoutCalculator.fittedFrame(
            desired: rightTarget,
            action: .rightHalf,
            actualSize: CGSize(width: 900, height: 500),
            in: visible
        )
        #expect(fittedRight.width == 900)
        #expect(fittedRight.maxX == visible.maxX)
        #expect(fittedRight.minX >= visible.minX)
    }

    @Test func fittedFrameWithMinHeightPinsVerticalEdges() {
        let visible = CGRect(x: 0, y: 25, width: 1440, height: 825)
        let topTarget = WindowLayoutCalculator.targetFrame(for: .topHalf, in: visible, currentFrame: current)!
        let fittedTop = WindowLayoutCalculator.fittedFrame(
            desired: topTarget,
            action: .topHalf,
            actualSize: CGSize(width: 1440, height: 600),
            in: visible
        )
        #expect(fittedTop.height == 600)
        #expect(fittedTop.minY == visible.minY)
        #expect(fittedTop.maxY <= visible.maxY)

        let bottomTarget = WindowLayoutCalculator.targetFrame(for: .bottomHalf, in: visible, currentFrame: current)!
        let fittedBottom = WindowLayoutCalculator.fittedFrame(
            desired: bottomTarget,
            action: .bottomHalf,
            actualSize: CGSize(width: 1440, height: 600),
            in: visible
        )
        #expect(fittedBottom.height == 600)
        #expect(fittedBottom.maxY == visible.maxY)
        #expect(fittedBottom.minY >= visible.minY)
    }

    @Test func moveToDisplayClampsToSmallerScreen() {
        let big = CGRect(x: 0, y: 25, width: 2560, height: 1415)
        let small = CGRect(x: 2560, y: 25, width: 1280, height: 775)
        let oversizedWindow = CGRect(x: 100, y: 100, width: 1600, height: 900)
        let moved = WindowLayoutCalculator.moveToDisplay(currentFrame: oversizedWindow, from: big, to: small)
        #expect(moved.width == 1280)
        #expect(moved.height == 775)
        #expect(moved.minX >= small.minX && moved.maxX <= small.maxX)
        #expect(moved.minY >= small.minY && moved.maxY <= small.maxY)
    }
}

@Suite struct TrackpadGestureRecognizerTests {
    @Test func oneFingerCornerTapsAndIgnoreCenter() {
        let r = TrackpadGestureRecognizer()

        // 普通中心单指轻拍不应误触发
        #expect(r.process(TouchFrame(timestamp: 1.0, touches: [TouchPoint(id: 1, x: 0.5, y: 0.5)])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.08, touches: [])) == nil)

        // 左上角轻拍
        #expect(r.process(TouchFrame(timestamp: 2.0, touches: [TouchPoint(id: 2, x: 0.08, y: 0.92)])) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.08, touches: [])) == .oneFingerTapTopLeft)

        // 右下角轻拍
        #expect(r.process(TouchFrame(timestamp: 3.0, touches: [TouchPoint(id: 3, x: 0.92, y: 0.08)])) == nil)
        #expect(r.process(TouchFrame(timestamp: 3.08, touches: [])) == .oneFingerTapBottomRight)
    }

    @Test func hotCornerZoneShrunkAndTapStrictness() {
        let r = TrackpadGestureRecognizer()

        // 0.12 落在旧版 0.16 感应区内，但已超出收紧后的 0.10 感应区，不应触发
        #expect(r.process(TouchFrame(timestamp: 1.0, touches: [TouchPoint(id: 1, x: 0.12, y: 0.92)])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.06, touches: [])) == nil)

        // 角落按压过久（> 0.22s）不视为轻拍
        #expect(r.process(TouchFrame(timestamp: 2.0, touches: [TouchPoint(id: 2, x: 0.05, y: 0.95)])) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.25, touches: [TouchPoint(id: 2, x: 0.05, y: 0.95)])) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.26, touches: [])) == nil)

        // 角落内位移超过 0.025 不触发
        #expect(r.process(TouchFrame(timestamp: 3.0, touches: [TouchPoint(id: 3, x: 0.04, y: 0.94)])) == nil)
        #expect(r.process(TouchFrame(timestamp: 3.04, touches: [TouchPoint(id: 3, x: 0.07, y: 0.94)])) == nil)
        #expect(r.process(TouchFrame(timestamp: 3.08, touches: [])) == nil)

        // 干净的角落轻拍仍然触发
        #expect(r.process(TouchFrame(timestamp: 4.0, touches: [TouchPoint(id: 4, x: 0.05, y: 0.95)])) == nil)
        #expect(r.process(TouchFrame(timestamp: 4.07, touches: [])) == .oneFingerTapTopLeft)
    }

    @Test func hotCornerDoubleTapRequirement() {
        let r = TrackpadGestureRecognizer()
        r.requireDoubleTap = true

        // 第一次轻拍只进入待确认，不立即触发
        #expect(r.process(TouchFrame(timestamp: 1.0, touches: [TouchPoint(id: 1, x: 0.05, y: 0.95)])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.07, touches: [])) == nil)

        // 间隔内第二次轻拍同一角落才触发
        #expect(r.process(TouchFrame(timestamp: 1.30, touches: [TouchPoint(id: 2, x: 0.05, y: 0.95)])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.37, touches: [])) == .oneFingerTapTopLeft)

        // 超过确认窗口的两次轻拍不触发
        let expired = TrackpadGestureRecognizer()
        expired.requireDoubleTap = true
        #expect(expired.process(TouchFrame(timestamp: 1.0, touches: [TouchPoint(id: 1, x: 0.05, y: 0.95)])) == nil)
        #expect(expired.process(TouchFrame(timestamp: 1.07, touches: [])) == nil)
        #expect(expired.process(TouchFrame(timestamp: 1.90, touches: [TouchPoint(id: 2, x: 0.05, y: 0.95)])) == nil)
        #expect(expired.process(TouchFrame(timestamp: 1.97, touches: [])) == nil)

        // 两次轻拍落在不同角落不触发
        let different = TrackpadGestureRecognizer()
        different.requireDoubleTap = true
        #expect(different.process(TouchFrame(timestamp: 1.0, touches: [TouchPoint(id: 1, x: 0.05, y: 0.95)])) == nil)
        #expect(different.process(TouchFrame(timestamp: 1.07, touches: [])) == nil)
        #expect(different.process(TouchFrame(timestamp: 1.30, touches: [TouchPoint(id: 2, x: 0.95, y: 0.95)])) == nil)
        #expect(different.process(TouchFrame(timestamp: 1.37, touches: [])) == nil)
    }

    @Test func threeFingerTipTapMiddleHoldIndexAndRingTapMiddle() {
        let r = TrackpadGestureRecognizer()
        let index = TouchPoint(id: 1, x: 0.30, y: 0.55)
        let ring = TouchPoint(id: 2, x: 0.70, y: 0.55)
        let middle = TouchPoint(id: 3, x: 0.50, y: 0.60)

        // 1. 食指与无名指先放上并稳定保持 >= 160ms
        #expect(r.process(TouchFrame(timestamp: 1.00, touches: [index, ring])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.18, touches: [index, ring])) == nil)

        // 2. 中指在中间落下并快速抬起，抬起后食指与无名指继续稳定保持 >= 60ms 确认
        #expect(r.process(TouchFrame(timestamp: 1.20, touches: [index, ring, middle])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.28, touches: [index, ring])) == nil)
        let detected = r.process(TouchFrame(timestamp: 1.35, touches: [index, ring]))
        #expect(detected == .threeFingerTipTapMiddle)

        // 3. 随后抬起食指与无名指，不应再次误触发双指/三指轻拍
        #expect(r.process(TouchFrame(timestamp: 1.45, touches: [])) == nil)
    }

    @Test func twoFingerTipTapLeftAndRight() {
        let r = TrackpadGestureRecognizer()
        let left = TouchPoint(id: 1, x: 0.35, y: 0.5)
        let right = TouchPoint(id: 2, x: 0.65, y: 0.5)

        // 固定左指 >= 160ms，敲击右指，确认延时 60ms 后触发
        #expect(r.process(TouchFrame(timestamp: 1.00, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.18, touches: [left, right])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.26, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.33, touches: [left])) == .twoFingerTipTapRight)
        #expect(r.process(TouchFrame(timestamp: 1.42, touches: [])) == nil)

        // 固定右指 >= 160ms，敲击左指，确认延时 60ms 后触发
        #expect(r.process(TouchFrame(timestamp: 2.00, touches: [right])) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.18, touches: [left, right])) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.26, touches: [right])) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.33, touches: [right])) == .twoFingerTipTapLeft)
        #expect(r.process(TouchFrame(timestamp: 2.42, touches: [])) == nil)
    }

    @Test func accidentalTwoFingerLightTouchDoesNotTriggerTipTap() {
        let r = TrackpadGestureRecognizer()
        let left = TouchPoint(id: 1, x: 0.35, y: 0.5)
        let right = TouchPoint(id: 2, x: 0.65, y: 0.5)

        // 场景 1：双指几乎同时落下（间隔 40ms），其中一指稍早抬起 -> 不应误触 TipTap
        #expect(r.process(TouchFrame(timestamp: 1.00, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.04, touches: [left, right])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.12, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.20, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.26, touches: [])) == nil)

        // 场景 2：固定左指后右指极短暂擦碰 (< 30ms) -> 不应误触 TipTap
        #expect(r.process(TouchFrame(timestamp: 2.00, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.20, touches: [left, right])) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.215, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.30, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.35, touches: [])) == nil)

        // 场景 3：右指抬起后，左指在确认延时内 (< 60ms) 也随之抬起（整只手离开触摸板）-> 取消 TipTap 且不误触双指轻拍
        #expect(r.process(TouchFrame(timestamp: 3.00, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 3.18, touches: [left, right])) == nil)
        #expect(r.process(TouchFrame(timestamp: 3.24, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 3.27, touches: [])) == nil)

        // 场景 4：右指抬起后，左指在确认延时内发生明显滑动 -> 取消 TipTap
        let movedLeft = TouchPoint(id: 1, x: 0.45, y: 0.5)
        #expect(r.process(TouchFrame(timestamp: 4.00, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 4.18, touches: [left, right])) == nil)
        #expect(r.process(TouchFrame(timestamp: 4.24, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 4.27, touches: [movedLeft])) == nil)
        #expect(r.process(TouchFrame(timestamp: 4.35, touches: [movedLeft])) == nil)
        #expect(r.process(TouchFrame(timestamp: 4.40, touches: [])) == nil)
    }

    @Test func briefGrazeDoesNotTriggerSimultaneousTap() {
        let r = TrackpadGestureRecognizer()
        let a = TouchPoint(id: 1, x: 0.40, y: 0.50)
        let b = TouchPoint(id: 2, x: 0.60, y: 0.50)

        // 15ms 极轻擦碰不应触发双指轻拍
        #expect(r.process(TouchFrame(timestamp: 1.00, touches: [a, b])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.015, touches: [])) == nil)
    }

    @Test func flushPendingConfirmsTipTapWithoutExtraFrames() {
        let r = TrackpadGestureRecognizer()
        let left = TouchPoint(id: 1, x: 0.35, y: 0.5)
        let right = TouchPoint(id: 2, x: 0.65, y: 0.5)

        #expect(r.process(TouchFrame(timestamp: 1.00, touches: [left])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.20, touches: [left, right])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.28, touches: [left])) == nil)
        let deadline = r.pendingTipTapDeadline
        #expect(deadline != nil)
        #expect(r.flushPending(at: 1.30) == nil)
        #expect(r.flushPending(at: deadline!) == .twoFingerTipTapRight)
        #expect(r.pendingTipTapDeadline == nil)
    }

    @Test func fourFingerTipTapAndSimultaneousTap() {
        let r = TrackpadGestureRecognizer()
        let f1 = TouchPoint(id: 1, x: 0.20, y: 0.5)
        let f2 = TouchPoint(id: 2, x: 0.40, y: 0.55)
        let f3 = TouchPoint(id: 3, x: 0.60, y: 0.55)
        let f4 = TouchPoint(id: 4, x: 0.80, y: 0.5)

        // 固定左三指 >= 160ms，敲击最右指，确认延时 60ms 后触发
        #expect(r.process(TouchFrame(timestamp: 1.00, touches: [f1, f2, f3])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.18, touches: [f1, f2, f3, f4])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.26, touches: [f1, f2, f3])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.33, touches: [f1, f2, f3])) == .fourFingerTipTapRight)
        #expect(r.process(TouchFrame(timestamp: 1.42, touches: [])) == nil)

        // 四指同时轻拍
        #expect(r.process(TouchFrame(timestamp: 2.00, touches: [f1, f2, f3, f4])) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.10, touches: [])) == .fourFingerTap)
    }

    @Test func threeFingerSwipeUp() {
        let r = TrackpadGestureRecognizer()
        let start = [
            TouchPoint(id: 1, x: 0.35, y: 0.30),
            TouchPoint(id: 2, x: 0.50, y: 0.35),
            TouchPoint(id: 3, x: 0.65, y: 0.30),
        ]
        let end = [
            TouchPoint(id: 1, x: 0.35, y: 0.52),
            TouchPoint(id: 2, x: 0.50, y: 0.57),
            TouchPoint(id: 3, x: 0.65, y: 0.52),
        ]
        #expect(r.process(TouchFrame(timestamp: 1.00, touches: start)) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.12, touches: end)) == .threeFingerSwipeUp)
        #expect(r.process(TouchFrame(timestamp: 1.20, touches: [])) == nil)
    }

    @Test func fiveFingerPinchInAndTipTap() {
        let r = TrackpadGestureRecognizer()
        let wide = [
            TouchPoint(id: 1, x: 0.15, y: 0.45),
            TouchPoint(id: 2, x: 0.32, y: 0.78),
            TouchPoint(id: 3, x: 0.50, y: 0.85),
            TouchPoint(id: 4, x: 0.68, y: 0.78),
            TouchPoint(id: 5, x: 0.85, y: 0.50),
        ]
        let tight = [
            TouchPoint(id: 1, x: 0.42, y: 0.55),
            TouchPoint(id: 2, x: 0.46, y: 0.62),
            TouchPoint(id: 3, x: 0.50, y: 0.64),
            TouchPoint(id: 4, x: 0.54, y: 0.62),
            TouchPoint(id: 5, x: 0.58, y: 0.55),
        ]
        #expect(r.process(TouchFrame(timestamp: 1.00, touches: wide)) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.14, touches: tight)) == .fiveFingerPinchIn)
        #expect(r.process(TouchFrame(timestamp: 1.20, touches: [])) == nil)

        // 固定四指 >= 160ms，敲击第五指，确认延时 60ms 后触发
        let held4 = Array(wide.prefix(4))
        #expect(r.process(TouchFrame(timestamp: 2.00, touches: held4)) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.18, touches: wide)) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.26, touches: held4)) == nil)
        #expect(r.process(TouchFrame(timestamp: 2.33, touches: held4)) == .fiveFingerTipTap)
        #expect(r.process(TouchFrame(timestamp: 2.42, touches: [])) == nil)
    }

    @Test func stalledFrameGapRecoversFromStuckState() {
        let r = TrackpadGestureRecognizer()
        let index = TouchPoint(id: 1, x: 0.30, y: 0.55)
        let ring = TouchPoint(id: 2, x: 0.70, y: 0.55)
        let middle = TouchPoint(id: 3, x: 0.50, y: 0.60)

        // 先触发一次 TipTap，随后模拟设备未发送抬手帧导致状态残留
        #expect(r.process(TouchFrame(timestamp: 1.00, touches: [index, ring])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.18, touches: [index, ring])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.20, touches: [index, ring, middle])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.28, touches: [index, ring])) == nil)
        #expect(r.process(TouchFrame(timestamp: 1.35, touches: [index, ring])) == .threeFingerTipTapMiddle)

        // 时间断层 2 秒后重新两指轻拍，应自动重置旧状态并正常识别
        let a = TouchPoint(id: 10, x: 0.40, y: 0.50)
        let b = TouchPoint(id: 11, x: 0.60, y: 0.50)
        #expect(r.process(TouchFrame(timestamp: 3.35, touches: [a, b])) == nil)
        #expect(r.process(TouchFrame(timestamp: 3.43, touches: [])) == .twoFingerTap)
    }

    @Test func keyComboDisplayFormatting() {
        let closeTab = KeyComboBinding(keyCode: UInt16(kVK_ANSI_W), modifiers: .command)
        #expect(closeTab.displayString == "⌘W")

        let nextTab = KeyComboBinding(keyCode: UInt16(kVK_ANSI_RightBracket), modifiers: [.command, .shift])
        #expect(nextTab.displayString == "⇧⌘]")

        let leftArrow = KeyComboBinding(keyCode: UInt16(kVK_LeftArrow), modifiers: [.control, .option])
        #expect(leftArrow.displayString == "⌃⌥←")
    }

    @Test func smartCloseStrategyByAppType() {
        let cmdW = KeyComboBinding(keyCode: UInt16(kVK_ANSI_W), modifiers: .command)
        let shiftCmdW = KeyComboBinding(keyCode: UInt16(kVK_ANSI_W), modifiers: [.command, .shift])

        // 浏览器走 ⌘W 关闭标签页，不走 AXCloseButton
        #expect(!SmartCloseResolver.shouldCloseWindowViaAX(combo: cmdW, frontmostBundleID: "com.google.Chrome"))
        #expect(!SmartCloseResolver.shouldCloseWindowViaAX(combo: cmdW, frontmostBundleID: "com.apple.Safari"))
        #expect(!SmartCloseResolver.shouldCloseWindowViaAX(combo: cmdW, frontmostBundleID: "company.thebrowser.Browser"))
        #expect(!SmartCloseResolver.shouldCloseWindowViaAX(combo: cmdW, frontmostBundleID: "com.quark.desktop"))

        // 非浏览器应用走 AXCloseButton 直接关闭窗口
        #expect(SmartCloseResolver.shouldCloseWindowViaAX(combo: cmdW, frontmostBundleID: "com.apple.finder"))
        #expect(SmartCloseResolver.shouldCloseWindowViaAX(combo: cmdW, frontmostBundleID: "com.tencent.xinWeChat"))
        #expect(SmartCloseResolver.shouldCloseWindowViaAX(combo: cmdW, frontmostBundleID: "com.microsoft.VSCode"))
        #expect(SmartCloseResolver.shouldCloseWindowViaAX(combo: cmdW, frontmostBundleID: nil))

        // 非 ⌘W 快捷键不受影响
        #expect(!SmartCloseResolver.shouldCloseWindowViaAX(combo: shiftCmdW, frontmostBundleID: "com.apple.finder"))
    }

    @Test func permissionDragGrantSupport() {
        #expect(Permission.accessibility.supportsDragGrant)
        #expect(Permission.inputMonitoring.supportsDragGrant)
        #expect(Permission.fullDiskAccess.supportsDragGrant)
        #expect(Permission.screenRecording.supportsDragGrant)
        #expect(!Permission.pasteboard.supportsDragGrant)
    }
}

@Suite struct HotCornerTests {
    @Test func cornerGestureMapping() {
        #expect(TrackpadGesture.oneFingerTapTopLeft.hotCorner == .topLeft)
        #expect(TrackpadGesture.oneFingerTapTopRight.hotCorner == .topRight)
        #expect(TrackpadGesture.oneFingerTapBottomLeft.hotCorner == .bottomLeft)
        #expect(TrackpadGesture.oneFingerTapBottomRight.hotCorner == .bottomRight)
        #expect(TrackpadGesture.threeFingerTipTapMiddle.hotCorner == nil)
    }

    @Test func hotCornerConfigSubscriptAndRoundTrip() throws {
        var config = HotCornerConfig()
        #expect(config[.topLeft] == .none)
        config[.topLeft] = .missionControl
        config[.topRight] = .windowLeftHalf
        config[.bottomLeft] = .lockScreen
        config[.bottomRight] = .screenshotArea
        let data = try JSONEncoder().encode(config)
        let decoded = try JSONDecoder().decode(HotCornerConfig.self, from: data)
        #expect(decoded == config)
        #expect(decoded[.topRight] == .windowLeftHalf)
    }

    @Test func hotCornerActionMapping() {
        #expect(HotCornerAction.missionControl.keyCombo != nil)
        #expect(HotCornerAction.windowLeftHalf.windowAction == .leftHalf)
        #expect(HotCornerAction.windowMaximize.windowAction == .maximize)
        #expect(HotCornerAction.none.windowAction == nil)
        #expect(HotCornerAction.none.keyCombo == nil)
        #expect(!HotCornerAction.systemActions.contains(.none))
        #expect(HotCornerAction.systemActions.contains(.lockAndDisplaySleep))
        #expect(HotCornerAction.lockAndDisplaySleep.title == "锁定并息屏")
        #expect(HotCornerAction.windowActions.contains(.windowMaximize))
    }

    @Test func trackpadSettingsDecodeWithoutHotCornerKeys() throws {
        let oldJSON = """
        {"enabled":true,"showHUD":true,"swipeThreshold":0.14,"bindings":[]}
        """.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(TrackpadSettingsData.self, from: oldJSON)
        #expect(decoded.hotCornerEnabled == true)
        #expect(decoded.hotCornerSize == 0.10)
        #expect(decoded.hotCornerDoubleTapEnabled == true)
        #expect(decoded.hotCorners == HotCornerConfig())
        #expect(decoded.swipeThreshold == 0.14)
        #expect(decoded.tipTapHoldDelay == 0.16)
    }
}
