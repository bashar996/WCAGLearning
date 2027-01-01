import SwiftUI

/// The drawings in MoreDemos.swift, from the prototype's SVG. They look the same in light and dark mode.
enum DemoArt {
    private static let ink = Color(rgb: 0x1F1D1A), cream = Color(rgb: 0xFBF9F4), rust = Color(rgb: 0xB23A22)
    private static let blue = Color(rgb: 0x2F4A63), sand = Color(rgb: 0xE0B366), skin = Color(rgb: 0xC98F62), leaf = Color(rgb: 0x3F6B4C)

    // MARK: 1.1.1 The photo, 162 x 142

    static let photoSize = CGSize(width: 162, height: 142)

    static func photo(_ g: GraphicsContext) {
        func fill(_ d: String, _ c: Color, _ g: GraphicsContext) { g.fill(Path(svg: d), with: .color(c)) }
        fill("M0 0h162v142H0z", Color(rgb: 0x9FB0BB), g)
        fill("M0 0h162v44C130 36 100 52 60 42 36 36 14 46 0 40z", Color(rgb: 0x7C8E9B), g)
        fill("M8 30a13 13 0 0 1 22-9 17 17 0 0 1 31 3 11 11 0 0 1 8 20H16A9 9 0 0 1 8 30z", Color(rgb: 0x5D6F7D), g)
        for p in [(20, 50), (34, 54), (48, 50), (62, 55), (76, 48), (28, 66), (90, 54), (14, 70), (98, 70)] {
            g.stroke(Path(svg: "M\(p.0) \(p.1)l-4 10"), with: .color(Color(rgb: 0xDCE6EC)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
        fill("M0 100q10-9 20 0t20 0 20 0 20 0 20 0 20 0 20 0 24 0v42H0z", Color(rgb: 0x3F5F73), g)

        let boat = turned(g, by: -3, about: CGPoint(x: 60, y: 90))
        boat.fill(Path(roundedRect: CGRect(x: 47, y: 46, width: 11, height: 20), cornerRadius: 1.5), with: .color(rust))
        fill("M34 65h44v18H34z", cream, boat)
        for x in [39, 51, 63] {
            boat.fill(Path(roundedRect: CGRect(x: x, y: 70, width: 7, height: 6), cornerRadius: 1), with: .color(Color(rgb: 0x3F5F73)))
        }
        fill("M16 82h88l-9 19H28z", ink, boat)
        fill("M19 88h82l-1.5 3.5H21z", sand, boat)

        g.stroke(Path(svg: "M97 88q8 9 14 6"), with: .color(ink), lineWidth: 1.5)
        fill("M0 112q10-8 20 0t20 0 20 0 20 0 20 0 20 0 20 0 24 0v30H0z", blue, g)
        fill("M0 126q12-7 24 0t24 0 24 0 24 0 24 0 24 0 20 0v18H0z", Color(rgb: 0x26405A), g)
        fill("M106 93h56v7h-56zM112 100h6v34h-6zM138 100h6v34h-6z", Color(rgb: 0x7A5B3A), g)
        fill("M127 70h6v24h-6z", Color(rgb: 0x5B4229), g)
        let sign = Path(roundedRect: CGRect(x: 101, y: 26, width: 58, height: 46), cornerRadius: 3)
        g.fill(sign, with: .color(cream))
        g.stroke(sign, with: .color(rust), lineWidth: 2.5)
        for (word, baseline) in [("No", 41.0), ("sailings", 53), ("today", 65)] {
            g.draw(Text(word).font(Fonts.fixed(.sansBold, 11)).foregroundStyle(ink), at: CGPoint(x: 130, y: baseline - 3.8))
        }
    }

    // MARK: 1.2.2 The film, 334 x 188

    static let filmSize = CGSize(width: 334, height: 188)

    static func film(_ g: GraphicsContext, at t: Double) {
        room(g)
        man(g, at: t)
    }

    private static let scenery: [(Path, Color)] = [
        (Path(svg: "M0 0h334v188H0z"), Color(rgb: 0xEBD9BD)),
        (Path(svg: "M0 150h334v38H0z"), Color(rgb: 0xC6A174)),
        (Path(svg: "M0 147h334v4H0z"), Color(rgb: 0xFBF4E6)),
        (Path(roundedRect: CGRect(x: 22, y: 22, width: 70, height: 84), cornerRadius: 3), Color(rgb: 0xFBF4E6)),
        (Path(svg: "M27 27h28v74H27zM59 27h28v74H59z"), Color(rgb: 0xBFD9DE)),
        (Path(svg: "M27 86q14-14 28-4v19H27zM59 80q16-10 28 6v15H59z"), Color(rgb: 0x8DB08A)),
        (Path(roundedRect: CGRect(x: 268.5, y: 28.5, width: 47, height: 37), cornerRadius: 3.5), Color(rgb: 0x8A5A14)),
        (Path(roundedRect: CGRect(x: 271.5, y: 31.5, width: 41, height: 31), cornerRadius: 0.5), Color(rgb: 0xFBF4E6)),
        (Path(svg: "M275 58l11-14 8 9 6-6 9 11z"), Color(rgb: 0x3D5E7C)),
        (Path(ellipseIn: CGRect(x: 50, y: 157, width: 220, height: 24)), Color(rgb: 0xA9583F, opacity: 0.55)),
        (Path(svg: "M232 138h34l-5 30h-24z"), Color(rgb: 0x8A5A14)),
        (Path(svg: "M249 138c-4-22-20-30-30-30 2 16 12 28 30 30z"), leaf),
        (Path(svg: "M249 138c2-26 16-38 28-40 0 20-10 36-28 40z"), leaf),
        (Path(svg: "M249 138c-6-20-4-38 2-50 8 14 8 34-2 50z"), leaf),
    ]

    private static func room(_ g: GraphicsContext) {
        for (path, color) in scenery { g.fill(path, with: .color(color)) }
    }

    private static let can = Path(svg: "M-2-4h15v15H-2zM13 5l12-7")
    private static let hatTop = Path(svg: "M-12-3v-9a6 6 0 0 1 6-6H6a6 6 0 0 1 6 6v9z")
    private static let hatBand = Path(svg: "M-12-6h24v3.5h-24z")

    /// Omar, as a pure function of the film's time: watering, then "dancing", then frozen on one leg.
    private static func man(_ g: GraphicsContext, at t: Double) {
        let dance = t >= 1.6 && t < 7, k = dance ? t - 1.6 : 0
        var x = 150.0, y = 0.0, lean = 0.0
        var armL = (100.0, 95.0), armR = (55.0, -5.0), legL = (96.0, 90.0), legR = (84.0, 90.0)
        if dance {
            x = 150 + 26 * sin(k * 1.35)
            y = -9 * abs(sin(k * 4.4))
            lean = 9 * sin(k * 2.2)
            armL = (200 + 42 * sin(k * 5.2), 235 + 60 * sin(k * 5.2 + 1))
            armR = (-22 + 42 * sin(k * 5.2 + 1.7), -62 + 60 * sin(k * 5.2 + 2.6))
            legL = (104 + 20 * sin(k * 4.4), 88 + 24 * sin(k * 4.4 + 0.8))
            legR = (76 + 20 * sin(k * 4.4 + 2), 92 - 24 * sin(k * 4.4 + 1))
        } else if t >= 7 {
            x = 158
            lean = -7
            armL = (205, 270)
            armR = (-28, -88)
            legL = (96, 92)
            legR = (48, 128)
        }

        func reach(_ o: CGPoint, _ degrees: Double, _ length: Double) -> CGPoint {
            CGPoint(x: o.x + length * cos(degrees * .pi / 180), y: o.y + length * sin(degrees * .pi / 180))
        }
        /// Draws an arm or a leg and returns where it ends.
        func limb(_ o: CGPoint, _ a: (Double, Double), _ upper: Double, _ lower: Double, _ color: Color, _ width: Double) -> CGPoint {
            let joint = reach(o, a.0, upper), end = reach(joint, a.1, lower)
            var p = Path()
            p.addLines([o, joint, end])
            g.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            return end
        }
        func oval(_ c: CGPoint, _ rx: Double, _ ry: Double, _ color: Color) {
            g.fill(Path(ellipseIn: CGRect(x: c.x - rx, y: c.y - ry, width: 2 * rx, height: 2 * ry)), with: .color(color))
        }
        func wateringCan(_ at: CGPoint, turn: Double) {
            var c = g
            c.translateBy(x: at.x, y: at.y)
            c.rotate(by: .degrees(turn))
            c.fill(can, with: .color(leaf))
            c.stroke(can, with: .color(leaf), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }

        let hip = CGPoint(x: x, y: 120 + y), neck = CGPoint(x: x + lean, y: 80 + y), shoulder = CGPoint(x: neck.x, y: neck.y + 5)
        oval(CGPoint(x: x, y: 167), 24 + y * 0.7, 4, .black.opacity(0.16))
        if t < 1.6 {
            wateringCan(reach(reach(shoulder, armR.0, 21), armR.1, 19), turn: 0)
        } else {
            wateringCan(CGPoint(x: 196, y: 163), turn: 82)
        }
        oval(limb(shoulder, armL, 21, 19, rust, 9), 5, 5, skin)
        let feet = [limb(CGPoint(x: hip.x - 4, y: hip.y), legL, 22, 22, blue, 11), limb(CGPoint(x: hip.x + 4, y: hip.y), legR, 22, 22, blue, 11)]
        for f in feet { oval(CGPoint(x: f.x + 3, y: f.y), 8, 4.5, ink) }
        var body = Path()
        body.addLines([neck, hip])
        g.stroke(body, with: .color(rust), style: StrokeStyle(lineWidth: 24, lineCap: .round))
        oval(limb(shoulder, armR, 21, 19, rust, 9), 5, 5, skin)

        let head = CGPoint(x: neck.x + lean * 0.3, y: neck.y - 15)
        let talking = t > 4.9 && t < 6.5, wide = dance || t >= 7
        oval(head, 13, 13, skin)
        for dx in [-4.0, 5] { oval(CGPoint(x: head.x + dx, y: head.y - 1), wide ? 2.2 : 1.5, wide ? 2.2 : 1.5, ink) }
        oval(CGPoint(x: head.x, y: head.y + 6), talking ? 4 : 3.5, talking ? 1.5 + 2.5 * abs(sin(t * 9)) : wide ? 2 : 0.9, ink)
        var hat = g
        hat.translateBy(x: head.x, y: head.y - 8)
        hat.rotate(by: .degrees(lean * 0.8))
        hat.fill(Path(roundedRect: CGRect(x: -20, y: -3, width: 40, height: 5), cornerRadius: 2.5), with: .color(sand))
        hat.fill(hatTop, with: .color(sand))
        hat.fill(hatBand, with: .color(Color(rgb: 0x8A5A14)))
    }

    // MARK: 4.1.2 The people on the call, 334 x 90

    static let callSize = CGSize(width: 334, height: 90)

    static func call(_ g: GraphicsContext, smiling: Bool) {
        for (x, color) in [(6.0, 0x3D5E7C as UInt32), (117, 0x6A4A7A), (228, 0x3F6B4C)] {
            var c = g
            c.translateBy(x: x, y: 8)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: 100, height: 74), cornerRadius: 12)
            c.fill(tile, with: .color(Color(rgb: color)))
            c.fill(Path(ellipseIn: CGRect(x: 31, y: 17, width: 38, height: 38)), with: .color(Color(rgb: 0xEFC9A4)))
            c.fill(Path(svg: "M30 34a20 20 0 0 1 40 0c-8-9-30-10-40 0z"), with: .color(ink))
            for eye in [41.0, 55] { c.fill(Path(ellipseIn: CGRect(x: eye, y: 35, width: 4, height: 4)), with: .color(ink)) }
            c.stroke(Path(svg: smiling ? "M42 44q8 8 16 0" : "M43 47q7-5 14 0"), with: .color(ink), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            // A half oval, 52 x 40, that sits on the tile's lower edge.
            var shirt = c
            shirt.clip(to: tile)
            shirt.fill(Path(ellipseIn: CGRect(x: 24, y: 54, width: 52, height: 40)), with: .color(cream))
        }
    }

    private static func turned(_ g: GraphicsContext, by degrees: Double, about p: CGPoint) -> GraphicsContext {
        var c = g
        c.translateBy(x: p.x, y: p.y)
        c.rotate(by: .degrees(degrees))
        c.translateBy(x: -p.x, y: -p.y)
        return c
    }
}

/// A drawing made at a fixed size, scaled to the width it is given.
struct ScaledArt: View {
    let size: CGSize
    let draw: (GraphicsContext) -> Void

    var body: some View {
        Canvas { g, given in
            var c = g
            c.scaleBy(x: given.width / size.width, y: given.height / size.height)
            draw(c)
        }
        .aspectRatio(size.width / size.height, contentMode: .fit)
    }
}
