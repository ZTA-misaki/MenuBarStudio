import Foundation

/// A built-in macOS menu bar item that can be hidden through the
/// MenuBarClientCore visibility allow-list. The raw values come from
/// `MBSystemItemIdentifier` on macOS 27.
struct SystemItem: Identifiable, Hashable {
    let id: Int
    let name: String
    let detail: String
    let symbol: String
    let tintHex: UInt32

    static let all: [SystemItem] = [
        SystemItem(id: 0, name: "电池", detail: "电量与充电状态", symbol: "battery.75", tintHex: 0x34D399),
        SystemItem(id: 1, name: "蓝牙", detail: "蓝牙连接状态", symbol: "antenna.radiowaves.left.and.right", tintHex: 0x60A5FA),
        SystemItem(id: 2, name: "时钟", detail: "日期与时间", symbol: "clock.fill", tintHex: 0xFBBF24),
        SystemItem(id: 3, name: "显示器", detail: "亮度与显示模式", symbol: "display", tintHex: 0xA78BFA),
        SystemItem(id: 4, name: "键盘", detail: "键盘背光亮度", symbol: "keyboard.fill", tintHex: 0xF472B6),
        SystemItem(id: 5, name: "声音", detail: "音量与输出设备", symbol: "speaker.wave.2.fill", tintHex: 0xFB923C),
        SystemItem(id: 6, name: "Wi‑Fi", detail: "无线局域网", symbol: "wifi", tintHex: 0x38BDF8),
        SystemItem(id: 7, name: "屏幕镜像", detail: "隔空播放与镜像", symbol: "rectangle.on.rectangle", tintHex: 0x2DD4BF),
        SystemItem(id: 8, name: "控制中心", detail: "控制中心按钮", symbol: "switch.2", tintHex: 0xC084FC),
    ]

    static func item(for id: Int) -> SystemItem? {
        all.first { $0.id == id }
    }
}

/// System-provided menu bar items that are not covered by the numeric system
/// item identifiers. They are hidden by excluding their owning bundle.
struct SystemExtra: Identifiable, Hashable {
    let bundleID: String
    let name: String
    let detail: String
    let symbol: String
    let tintHex: UInt32

    var id: String { bundleID }

    static let all: [SystemExtra] = [
        SystemExtra(bundleID: "com.apple.weather.menu", name: "天气", detail: "菜单栏天气小组件",
                    symbol: "cloud.sun.fill", tintHex: 0x60A5FA),
        SystemExtra(bundleID: "com.apple.TextInputMenuAgent", name: "输入法菜单", detail: "当前输入源（拼）",
                    symbol: "character.cursor.ibeam", tintHex: 0xF472B6),
        SystemExtra(bundleID: "com.apple.controlcenter", name: "其他控制中心项目", detail: "专注模式、正在播放等",
                    symbol: "square.stack.3d.up.fill", tintHex: 0xA78BFA),
        SystemExtra(bundleID: "com.apple.systemuiserver", name: "旧版系统菜单项", detail: "时间机器、VPN 等",
                    symbol: "externaldrive.fill", tintHex: 0x94A3B8),
    ]
}
