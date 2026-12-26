import SwiftUI

/// The app's drawings: every gesture and expression as the points and lines
/// the detector itself sees, in a 122 x 122 box. All hands have the same 21
/// points and all faces the same 32, so one can turn into another.
///
/// Web twin: FaceAIID/src/lib/figures.ts.
struct Figure: Equatable {
    enum Kind { case hand, face }
    /// Double arrow beside the head, for movements a still can't show.
    enum Arrow { case vertical, horizontal }

    static let side: CGFloat = 122

    let kind: Kind
    var points: [CGPoint]
    var arrow: Arrow?

    var lines: [(Int, Int)] { kind == .hand ? Self.handLines : Self.faceLines }
    /// Points drawn in the accent colour: the fingertips, the mouth.
    var accents: [Int] { kind == .hand ? [4, 8, 12, 16, 20] : Array(26...31) }

    private static let handLines = [
        (0, 1), (1, 2), (2, 3), (3, 4), (0, 5), (5, 6), (6, 7), (7, 8), (5, 9), (9, 10), (10, 11), (11, 12),
        (9, 13), (13, 14), (14, 15), (15, 16), (13, 17), (17, 18), (18, 19), (19, 20), (0, 17),
    ]
    private static let faceLines = (0..<12).map { ($0, ($0 + 1) % 12) } + [
        (12, 13), (13, 14), (15, 16), (16, 17),
        (18, 19), (19, 20), (20, 21), (21, 18), (22, 23), (23, 24), (24, 25), (25, 22),
        (26, 27), (27, 28), (28, 29), (29, 30), (30, 31), (31, 26),
    ]

    /// Moves a drawing to the middle of the box, enlarging small ones (a
    /// fist) up to `growth` times.
    private static func centred(_ points: [CGPoint], growth: CGFloat) -> [CGPoint] {
        let box = points.dropFirst().reduce(CGRect(origin: points[0], size: .zero)) {
            $0.union(CGRect(origin: $1, size: .zero))
        }
        let scale = min(growth, 100 / max(box.width, box.height, 0.01))
        return points.map { CGPoint(x: 60 + ($0.x - box.midX) * scale, y: 60 + ($0.y - box.midY) * scale) }
    }

    private static func rotated(_ points: [CGPoint], _ degrees: CGFloat) -> [CGPoint] {
        let angle = degrees * .pi / 180
        return points.map {
            CGPoint(
                x: 60 + ($0.x - 60) * cos(angle) - ($0.y - 60) * sin(angle),
                y: 60 + ($0.x - 60) * sin(angle) + ($0.y - 60) * cos(angle)
            )
        }
    }
}

// MARK: - Hands

extension Figure {
    private enum Thumb {
        case out, side, folded
        /// Tip against the index or middle fingertip.
        case pinch, toMiddle

        var points: [CGPoint] {
            switch self {
            case .out: return Figure.list((38, 100), (27, 86), (16, 75), (7, 66))
            case .side: return Figure.list((38, 100), (26, 89), (13, 85), (1, 83))
            case .folded: return Figure.list((38, 100), (31, 87), (40, 79), (51, 79))
            case .pinch: return Figure.list((38, 100), (25, 91), (17, 81), (15, 70))
            case .toMiddle: return Figure.list((38, 100), (29, 90), (33, 80), (41, 77))
            }
        }
    }

    private enum Finger {
        /// Extended, at an angle from straight up.
        case up(CGFloat)
        case folded, pinch, toThumb
    }

    private static let knuckles = list((36, 64), (48, 60), (60, 63), (71, 70))
    private static let bones: [[CGFloat]] = [[19, 11, 9], [21, 12, 9], [19, 12, 9], [14, 9, 8]]

    private static func list(_ points: (CGFloat, CGFloat)...) -> [CGPoint] {
        points.map { CGPoint(x: $0.0, y: $0.1) }
    }

    private static func finger(_ index: Int, _ pose: Finger) -> [CGPoint] {
        let base = knuckles[index]
        switch pose {
        case .folded: return [base] + list((base.x, base.y - 10), (base.x + 2, base.y - 1), (base.x + 2, base.y + 9))
        case .pinch: return [base] + list((27, 49), (17, 56), (14, 68))
        case .toThumb: return [base] + list((47, 48), (43, 62), (42, 75))
        case .up(let degrees):
            let angle = degrees * .pi / 180
            return bones[index].reduce(into: [base]) { points, bone in
                let last = points[points.count - 1]
                points.append(CGPoint(x: last.x + bone * sin(angle), y: last.y - bone * cos(angle)))
            }
        }
    }

    private static func hand(_ thumb: Thumb, _ fingers: [Finger], turn: CGFloat = 0) -> Figure {
        let points = [CGPoint(x: 54, y: 114)] + thumb.points + fingers.enumerated().flatMap { finger($0.offset, $0.element) }
        return Figure(kind: .hand, points: centred(rotated(points, turn), growth: 1.35))
    }

    private static let fist = [Finger](repeating: .folded, count: 4)

    private static let hands: [DetectedGesture: Figure] = [
        .thumbsUp: hand(.side, fist, turn: 90),
        .thumbsDown: hand(.side, fist, turn: -90),
        .openPalm: hand(.out, [.up(-14), .up(-3), .up(9), .up(22)]),
        .closedFist: hand(.folded, fist),
        .peaceSign: hand(.folded, [.up(-15), .up(11), .folded, .folded]),
        .pointing: hand(.folded, [.up(0), .folded, .folded, .folded]),
        .threeFingers: hand(.folded, [.up(-14), .up(0), .up(14), .folded]),
        .shaka: hand(.out, [.folded, .folded, .folded, .up(24)]),
        .iLoveYou: hand(.out, [.up(-6), .folded, .folded, .up(14)]),
        .rockOn: hand(.folded, [.up(-6), .folded, .folded, .up(14)]),
        .fingersCrossed: hand(.folded, [.up(11), .up(-15), .folded, .folded]),
        .letterB: hand(.folded, [.up(6), .up(1), .up(-4), .up(-9)]),
        .letterD: hand(.toMiddle, [.up(0), .toThumb, .folded, .folded]),
        .letterF: hand(.pinch, [.pinch, .up(-4), .up(8), .up(20)]),
        .letterI: hand(.folded, [.folded, .folded, .folded, .up(6)]),
        .letterL: hand(.side, [.up(0), .folded, .folded, .folded]),
        .letterO: hand(.pinch, [.pinch, .folded, .folded, .folded]),
        .letterU: hand(.folded, [.up(6), .up(-5), .folded, .folded]),
    ]

    static func gesture(_ gesture: DetectedGesture) -> Figure { hands[gesture] ?? hands[.closedFist]! }

    /// A recorded gesture, drawn from what was recorded.
    static func recorded(_ shape: HandShape) -> Figure {
        // The iPhone's picture is already mirrored, as its owner sees the
        // hand; the Mac's isn't. Vision's y also points up.
        #if os(iOS)
        let mirror: CGFloat = 1
        #else
        let mirror: CGFloat = -1
        #endif
        var points: [CGPoint] = []
        for joint in HandLandmarks.Joint.allCases {
            // A joint Vision wasn't sure of sits on the one before it.
            let point = shape.joints[joint.rawValue].map { CGPoint(x: $0.x * mirror, y: -$0.y) }
            points.append(point ?? (joint == .wrist ? .zero : points.last ?? .zero))
        }
        return Figure(kind: .hand, points: centred(points, growth: .infinity))
    }
}

// MARK: - Faces

extension Figure {
    /// `brow` lowers the eyebrows and `frown` dips their inner ends; `eyes`
    /// is half the height of each; `look` is where the head points.
    private static func face(
        brow: CGFloat = 0, frown: CGFloat = 0, eyes: (CGFloat, CGFloat) = (3.5, 3.5),
        width: CGFloat = 11, curve: CGFloat = 1, open: CGFloat = 0,
        look: CGSize = .zero, turn: CGFloat = 0, arrow: Arrow? = nil
    ) -> Figure {
        let outline = (0..<12).map { index -> CGPoint in
            let angle = CGFloat(index) * .pi / 6
            return CGPoint(x: 60 + 38 * sin(angle), y: 60 - 47 * cos(angle))
        }
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: 60 + x + look.width, y: 60 + y + look.height) }
        func eye(_ x: CGFloat, _ height: CGFloat) -> [CGPoint] {
            [at(x - 7, -6), at(x, -6 - height), at(x + 7, -6), at(x, -6 + height)]
        }
        let middle = 22 + curve * 0.5
        let brows = [
            at(-26, -18 + brow - frown), at(-17, -22 + brow), at(-8, -19 + brow + frown),
            at(8, -19 + brow + frown), at(17, -22 + brow), at(26, -18 + brow - frown),
        ]
        let mouth = [
            at(-width, 22 - curve), at(-width / 2, middle - open * 0.4), at(width / 2, middle - open * 0.4),
            at(width, 22 - curve), at(width / 2, middle + open), at(-width / 2, middle + open),
        ]
        let points = outline + brows + eye(-17, eyes.0) + eye(17, eyes.1) + mouth
        return Figure(kind: .face, points: rotated(points, turn), arrow: arrow)
    }

    private static let expressions: [FacialExpression: Figure] = [
        .smile: face(width: 15, curve: 6),
        .laugh: face(eyes: (1.5, 1.5), width: 16, curve: 6, open: 10),
        .sad: face(brow: -1, frown: -4, width: 12, curve: -5),
        .surprised: face(brow: -6, eyes: (6, 6), width: 7, curve: 0, open: 9),
        .angry: face(brow: 4, frown: 5, eyes: (2.5, 2.5), width: 11, curve: -3),
        .kiss: face(width: 4, curve: 0, open: 4),
        .mouthOpen: face(width: 9, curve: 0, open: 13),
        .browsRaised: face(brow: -9),
        .wink: face(eyes: (0, 3.5), width: 14, curve: 5),
        .blink: face(eyes: (0, 0)),
    ]

    private static let movements: [HeadMovement: Figure] = [
        .nodYes: face(look: CGSize(width: 0, height: 4), arrow: .vertical),
        .shakeNo: face(arrow: .horizontal),
        .tilt: face(turn: 18),
        // As in a mirror: your left is on the left.
        .turnLeft: face(look: CGSize(width: -11, height: 0)),
        .turnRight: face(look: CGSize(width: 11, height: 0)),
        .lookUp: face(look: CGSize(width: 0, height: -11)),
        .lookDown: face(look: CGSize(width: 0, height: 11)),
    ]

    static func expression(_ expression: FacialExpression) -> Figure { expressions[expression] ?? expressions[.smile]! }
    static func movement(_ movement: HeadMovement) -> Figure { movements[movement] ?? movements[.tilt]! }
}

// MARK: - Drawing

/// The coordinates of a figure as one value SwiftUI can animate.
struct PointVector: VectorArithmetic {
    var values: [Double]

    static let zero = PointVector(values: [])

    private static func combine(_ a: PointVector, _ b: PointVector, _ operation: (Double, Double) -> Double) -> PointVector {
        let count = max(a.values.count, b.values.count)
        return PointVector(values: (0..<count).map {
            operation($0 < a.values.count ? a.values[$0] : 0, $0 < b.values.count ? b.values[$0] : 0)
        })
    }

    static func + (a: PointVector, b: PointVector) -> PointVector { combine(a, b, +) }
    static func - (a: PointVector, b: PointVector) -> PointVector { combine(a, b, -) }
    mutating func scale(by factor: Double) { values = values.map { $0 * factor } }
    var magnitudeSquared: Double { values.reduce(0) { $0 + $1 * $1 } }
}

private struct FigureShape: Shape {
    enum Part { case lines, points, accents }

    let figure: Figure
    let part: Part
    var animatableData: PointVector

    init(_ figure: Figure, _ part: Part) {
        self.figure = figure
        self.part = part
        animatableData = PointVector(values: figure.points.flatMap { [Double($0.x), Double($0.y)] })
    }

    func path(in rect: CGRect) -> Path {
        let scale = rect.width / Figure.side
        let values = animatableData.values
        func point(_ index: Int) -> CGPoint {
            CGPoint(x: rect.minX + values[index * 2] * scale, y: rect.minY + values[index * 2 + 1] * scale)
        }
        return Path { path in
            switch part {
            case .lines:
                for (a, b) in figure.lines {
                    path.move(to: point(a))
                    path.addLine(to: point(b))
                }
            case .points, .accents:
                let big = part == .accents
                let radius: CGFloat = (figure.kind == .hand ? (big ? 4.4 : 2.8) : (big ? 2.8 : 2)) * scale
                for index in figure.points.indices where figure.accents.contains(index) == big {
                    let center = point(index)
                    path.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                }
            }
        }
    }
}

private struct ArrowShape: Shape {
    let arrow: Figure.Arrow

    func path(in rect: CGRect) -> Path {
        let scale = rect.width / Figure.side
        let strokes: [[(CGFloat, CGFloat)]] = arrow == .vertical
            ? [[(112, 45), (112, 75)], [(107, 51), (112, 45), (117, 51)], [(107, 69), (112, 75), (117, 69)]]
            : [[(45, 116), (75, 116)], [(51, 111), (45, 116), (51, 121)], [(69, 111), (75, 116), (69, 121)]]
        return Path { path in
            for stroke in strokes {
                path.addLines(stroke.map { CGPoint(x: rect.minX + $0.0 * scale, y: rect.minY + $0.1 * scale) })
            }
        }
    }
}

/// A gesture or expression as points and lines. Decorative: whatever shows it
/// also says its name.
struct FigureView: View {
    let figure: Figure
    var accent = Palette.accent

    var body: some View {
        GeometryReader { geometry in
            let scale = min(geometry.size.width, geometry.size.height) / Figure.side
            let line = StrokeStyle(lineWidth: 2.6 * scale, lineCap: .round, lineJoin: .round)
            ZStack {
                FigureShape(figure, .lines).stroke(style: line).opacity(0.55)
                if let arrow = figure.arrow {
                    ArrowShape(arrow: arrow).stroke(accent, style: line)
                }
                FigureShape(figure, .points)
                FigureShape(figure, .accents).fill(accent)
            }
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
