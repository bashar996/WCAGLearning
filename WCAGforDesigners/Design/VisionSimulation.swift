import Foundation

/// How a color looks with a color vision deficiency, for the 1.4.1 demo.
/// Deuteranopia and protanopia: Machado, Oliveira and Fernandes (2009), severity 1.0. Monochrome: relative luminance,
/// as in WCAG. All of it is worked out on linear light, not on the stored sRGB values, which would be wrong.
enum VisionSimulation {
    static func apply(_ rgb: UInt32, mode: String) -> UInt32 {
        let m: [Double]
        switch mode {
        case "deutan": m = [0.367322, 0.860646, -0.227968, 0.280085, 0.672501, 0.047413, -0.011820, 0.042940, 0.968881]
        case "protan": m = [0.152286, 1.052583, -0.204868, 0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998]
        case "achro": m = [0.2126, 0.7152, 0.0722, 0.2126, 0.7152, 0.0722, 0.2126, 0.7152, 0.0722]
        default: return rgb
        }
        let r = linear((rgb >> 16) & 0xFF), g = linear((rgb >> 8) & 0xFF), b = linear(rgb & 0xFF)
        return stored(m[0] * r + m[1] * g + m[2] * b) << 16
            | stored(m[3] * r + m[4] * g + m[5] * b) << 8
            | stored(m[6] * r + m[7] * g + m[8] * b)
    }

    private static func linear(_ channel: UInt32) -> Double {
        let v = Double(channel) / 255
        return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
    }

    private static func stored(_ light: Double) -> UInt32 {
        let v = min(1, max(0, light))
        let s = v <= 0.0031308 ? 12.92 * v : 1.055 * pow(v, 1 / 2.4) - 0.055
        return UInt32((s * 255).rounded())
    }
}
