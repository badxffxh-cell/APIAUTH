import UIKit

/// Identificação do aparelho. O tipo de painel (OLED/LCD) não é exposto pelo iOS,
/// então é estimado a partir do identificador do modelo.
struct DeviceInfo {
    enum PanelType {
        case oled, lcd, unknown

        var name: String {
            switch self {
            case .oled: "OLED (Super Retina XDR)"
            case .lcd: "LCD (Liquid Retina / Retina HD)"
            case .unknown: "Desconhecido"
            }
        }

        var shortName: String {
            switch self {
            case .oled: "OLED"
            case .lcd: "LCD"
            case .unknown: "—"
            }
        }
    }

    let identifier: String
    let marketingName: String
    let panel: PanelType
    let systemVersion: String

    @MainActor static let current = DeviceInfo.detect()

    @MainActor private static func detect() -> DeviceInfo {
        let id = modelIdentifier()
        let device = UIDevice.current
        return DeviceInfo(
            identifier: id,
            marketingName: knownNames[id] ?? "\(device.model) (\(id))",
            panel: panelType(for: id),
            systemVersion: "\(device.systemName) \(device.systemVersion)"
        )
    }

    static func modelIdentifier() -> String {
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
            return simulated
        }
        var info = utsname()
        uname(&info)
        let machine = info.machine
        let size = MemoryLayout.size(ofValue: machine)
        return withUnsafePointer(to: machine) { pointer in
            pointer.withMemoryRebound(to: CChar.self, capacity: size) { String(cString: $0) }
        }
    }

    static func panelType(for id: String) -> PanelType {
        if id.hasPrefix("iPhone") {
            // iPhone 8/8 Plus, XR, 11, SE (2ª e 3ª geração) usam LCD.
            let lcdModels: Set<String> = [
                "iPhone10,1", "iPhone10,2", "iPhone10,4", "iPhone10,5",
                "iPhone11,8", "iPhone12,1", "iPhone12,8", "iPhone14,6",
            ]
            if lcdModels.contains(id) { return .lcd }
            return majorVersion(of: id, prefix: "iPhone") >= 10 ? .oled : .lcd
        }
        if id.hasPrefix("iPad") {
            // iPad Pro (M4) usa OLED Tandem.
            let oledPads: Set<String> = ["iPad16,3", "iPad16,4", "iPad16,5", "iPad16,6"]
            if oledPads.contains(id) { return .oled }
            return majorVersion(of: id, prefix: "iPad") >= 17 ? .unknown : .lcd
        }
        return .unknown
    }

    private static func majorVersion(of id: String, prefix: String) -> Int {
        let digits = id.dropFirst(prefix.count).split(separator: ",").first ?? ""
        return Int(digits) ?? 0
    }

    private static let knownNames: [String: String] = [
        "iPhone10,1": "iPhone 8", "iPhone10,4": "iPhone 8",
        "iPhone10,2": "iPhone 8 Plus", "iPhone10,5": "iPhone 8 Plus",
        "iPhone10,3": "iPhone X", "iPhone10,6": "iPhone X",
        "iPhone11,2": "iPhone XS", "iPhone11,4": "iPhone XS Max", "iPhone11,6": "iPhone XS Max",
        "iPhone11,8": "iPhone XR",
        "iPhone12,1": "iPhone 11", "iPhone12,3": "iPhone 11 Pro", "iPhone12,5": "iPhone 11 Pro Max",
        "iPhone12,8": "iPhone SE (2ª geração)",
        "iPhone13,1": "iPhone 12 mini", "iPhone13,2": "iPhone 12",
        "iPhone13,3": "iPhone 12 Pro", "iPhone13,4": "iPhone 12 Pro Max",
        "iPhone14,4": "iPhone 13 mini", "iPhone14,5": "iPhone 13",
        "iPhone14,2": "iPhone 13 Pro", "iPhone14,3": "iPhone 13 Pro Max",
        "iPhone14,6": "iPhone SE (3ª geração)",
        "iPhone14,7": "iPhone 14", "iPhone14,8": "iPhone 14 Plus",
        "iPhone15,2": "iPhone 14 Pro", "iPhone15,3": "iPhone 14 Pro Max",
        "iPhone15,4": "iPhone 15", "iPhone15,5": "iPhone 15 Plus",
        "iPhone16,1": "iPhone 15 Pro", "iPhone16,2": "iPhone 15 Pro Max",
        "iPhone17,3": "iPhone 16", "iPhone17,4": "iPhone 16 Plus",
        "iPhone17,1": "iPhone 16 Pro", "iPhone17,2": "iPhone 16 Pro Max",
        "iPhone17,5": "iPhone 16e",
        "iPhone18,3": "iPhone 17", "iPhone18,4": "iPhone Air",
        "iPhone18,1": "iPhone 17 Pro", "iPhone18,2": "iPhone 17 Pro Max",
    ]
}
