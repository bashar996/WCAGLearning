import SwiftUI

extension Path {
    /// A path from SVG path data, for drawings that come from a web prototype. Takes M L H V C Q T A and Z, in both
    /// cases. Arcs must be circular, which is all the drawings use.
    init(svg: String) {
        self.init()
        var scan = Scanner(svg)
        var at = CGPoint.zero, start = CGPoint.zero, control: CGPoint?
        var command: Character = "M"
        while let next = scan.command(after: command) {
            command = next
            let relative = command.isLowercase, origin = relative ? at : .zero
            func point() -> CGPoint {
                let x = scan.number(), y = scan.number()
                return CGPoint(x: origin.x + x, y: origin.y + y)
            }
            var newControl: CGPoint?
            switch command.uppercased() {
            case "M":
                at = point()
                start = at
                move(to: at)
                command = relative ? "l" : "L"      // more pairs after a move are lines
            case "L": at = point(); addLine(to: at)
            case "H": at.x = origin.x + scan.number(); addLine(to: at)
            case "V": at.y = origin.y + scan.number(); addLine(to: at)
            case "C":
                let a = point(), b = point()
                at = point()
                addCurve(to: at, control1: a, control2: b)
            case "Q":
                let c = point()
                at = point()
                addQuadCurve(to: at, control: c)
                newControl = c
            case "T":
                let c = control.map { CGPoint(x: 2 * at.x - $0.x, y: 2 * at.y - $0.y) } ?? at
                at = point()
                addQuadCurve(to: at, control: c)
                newControl = c
            case "A":
                let r = scan.number()
                _ = scan.number(); _ = scan.number()
                let large = scan.number() != 0, sweep = scan.number() != 0
                let end = point()
                arc(from: at, to: end, radius: r, large: large, sweep: sweep)
                at = end
            case "Z": closeSubpath(); at = start
            default: return
            }
            control = newControl
        }
    }

    private mutating func arc(from a: CGPoint, to b: CGPoint, radius: CGFloat, large: Bool, sweep: Bool) {
        let dx = b.x - a.x, dy = b.y - a.y, chord = hypot(dx, dy)
        guard chord > 0 else { return }
        let r = max(radius, chord / 2)
        let h = sqrt(max(0, r * r - chord * chord / 4)) * (large == sweep ? -1 : 1)
        let c = CGPoint(x: (a.x + b.x) / 2 - h * dy / chord, y: (a.y + b.y) / 2 + h * dx / chord)
        addArc(center: c, radius: r, startAngle: .radians(atan2(a.y - c.y, a.x - c.x)),
               endAngle: .radians(atan2(b.y - c.y, b.x - c.x)), clockwise: !sweep)
    }

    private struct Scanner {
        private let text: [Character]
        private var i = 0
        init(_ s: String) { text = Array(s) }

        private mutating func skip() { while i < text.count, text[i] == " " || text[i] == "," { i += 1 } }

        /// The next command, or the last one again when numbers follow it directly. Nil at the end.
        mutating func command(after last: Character) -> Character? {
            skip()
            guard i < text.count else { return nil }
            guard text[i].isLetter else { return last.uppercased() == "Z" ? nil : last }
            defer { i += 1 }
            return text[i]
        }

        mutating func number() -> CGFloat {
            skip()
            var s = ""
            while i < text.count {
                let c = text[i]
                guard c.isNumber || (c == "-" && s.isEmpty) || (c == "." && !s.contains(".")) else { break }
                s.append(c)
                i += 1
            }
            return CGFloat(Double(s) ?? 0)
        }
    }
}
