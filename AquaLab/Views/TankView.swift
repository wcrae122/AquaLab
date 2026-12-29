import SwiftUI
import UIKit

/// 魚缸預覽需要的所有資訊（來自草稿或已創建魚缸的紀錄）。
struct TankConfiguration: Equatable {
    var tankSize: TankSize
    var species: FishSpecies
    var fishCount: Int
    var theme: AquariumTheme
    var waterTemperature: Double
    var lightBrightness: Double
    var ledTint: TankTint
    var aerator: Bool
    var filter: Bool
    var livePlants: Bool
    var heater: Bool
    var backdropPhotoData: Data?

    init(
        tankSize: TankSize,
        species: FishSpecies,
        fishCount: Int,
        theme: AquariumTheme,
        waterTemperature: Double,
        lightBrightness: Double,
        ledTint: TankTint,
        aerator: Bool,
        filter: Bool,
        livePlants: Bool,
        heater: Bool,
        backdropPhotoData: Data? = nil
    ) {
        self.tankSize = tankSize
        self.species = species
        self.fishCount = fishCount
        self.theme = theme
        self.waterTemperature = waterTemperature
        self.lightBrightness = lightBrightness
        self.ledTint = ledTint
        self.aerator = aerator
        self.filter = filter
        self.livePlants = livePlants
        self.heater = heater
        self.backdropPhotoData = backdropPhotoData
    }

    init(draft: AquariumDraft) {
        self.init(
            tankSize: draft.tankSize,
            species: draft.species,
            fishCount: draft.fishCount,
            theme: draft.theme,
            waterTemperature: draft.waterTemperature,
            lightBrightness: draft.lightBrightness,
            ledTint: draft.ledTint,
            aerator: draft.aerator,
            filter: draft.filter,
            livePlants: draft.livePlants,
            heater: draft.heater,
            backdropPhotoData: draft.backdropPhotoData
        )
    }

    /// 0...1：LED 亮度換算成畫面亮度（20% 最暗、100% 最亮）。
    var brightnessFactor: Double {
        min(max((lightBrightness - EcologyEngine.minBrightness) / (EcologyEngine.maxBrightness - EcologyEngine.minBrightness), 0), 1)
    }

    var displayFishCount: Int {
        min(max(fishCount, 0), EcologyEngine.maxFishCount)
    }
}

/// 用 SwiftUI `Canvas` 畫出來的魚缸：水體漸層、背景照片、光線、底砂與造景、搖擺的水草、
/// 游來游去的魚、上升的氣泡、LED 燈罩與玻璃反光。
/// `animated: false` 時只畫一張靜態縮圖（給「我的水族館」列表用）。
struct TankView: View {
    let configuration: TankConfiguration
    var animated: Bool = true
    /// 開始餵食的時間（nil = 沒在餵）；5.5 秒內魚群會游向落下的飼料。
    var feedingStart: Date? = nil
    /// 開始換水的時間（nil = 沒在換）；2.6 秒內會冒出閃亮水花。
    var waterChangeStart: Date? = nil

    var body: some View {
        Group {
            if animated {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    canvasView(date: timeline.date)
                }
            } else {
                canvasView(date: Date(timeIntervalSince1970: 20))
            }
        }
        .aspectRatio(1.32, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        "\(configuration.tankSize.title)，\(configuration.theme.title)，\(configuration.species.title) \(configuration.fishCount) 尾，水溫 \(EcologyEngine.temperatureText(configuration.waterTemperature))"
    }

    private func canvasView(date: Date) -> some View {
        let photo = configuration.backdropPhotoData.flatMap { UIImage(data: $0) }
        return Canvas { context, size in
            render(&context, size: size, date: date, photo: photo)
        }
    }

    // MARK: - 整體繪製

    private func render(_ context: inout GraphicsContext, size: CGSize, date: Date, photo: UIImage?) {
        let t = date.timeIntervalSinceReferenceDate
        let width = size.width
        let scale = max(0.25, width / 360.0)
        let outer = CGRect(origin: .zero, size: size).insetBy(dx: 5 * scale, dy: 4 * scale)
        let inset = max(3, CGFloat(configuration.tankSize.glassInset) * scale)
        let glass = outer.insetBy(dx: inset, dy: inset * 0.7)
        let corner = max(6, 28 * scale)
        let glassPath = Path(roundedRect: glass, cornerRadius: corner)
        let tint = configuration.ledTint
        let bright = CGFloat(configuration.brightnessFactor)
        let sandTopY = glass.maxY - glass.height * 0.19

        // ---- 玻璃內 ----
        var inside = context
        inside.clip(to: glassPath)

        let waterTop = TankTint(red: 0.16, green: 0.56, blue: 0.64)
            .mixed(with: tint, amount: 0.22 + 0.36 * Double(bright))
            .lightened(0.04 + 0.16 * Double(bright))
        let waterBottom = TankTint(red: 0.02, green: 0.12, blue: 0.22)
            .mixed(with: tint, amount: 0.08 + 0.10 * Double(bright))
        let topPoint = CGPoint(x: glass.midX, y: glass.minY)
        let bottomPoint = CGPoint(x: glass.midX, y: glass.maxY)

        // 1. 水體漸層
        inside.fill(
            glassPath,
            with: .linearGradient(
                Gradient(colors: [waterTop.color, waterBottom.color]),
                startPoint: topPoint,
                endPoint: bottomPoint
            )
        )

        // 2. 背景照片（貼在玻璃後面，再覆蓋一層水色）
        if let photo {
            drawAspectFill(photo, in: glass, context: &inside)
            inside.fill(
                glassPath,
                with: .linearGradient(
                    Gradient(colors: [waterTop.color.opacity(0.34), waterBottom.color.opacity(0.56)]),
                    startPoint: topPoint,
                    endPoint: bottomPoint
                )
            )
        }

        // 3. 光線
        if bright > 0.04 {
            drawLightRays(&inside, glass: glass, scale: scale, t: t, bright: bright, tint: tint)
        }

        // 4. 底砂與造景
        drawSubstrate(&inside, glass: glass, sandTopY: sandTopY, scale: scale, t: t)
        drawHardscape(&inside, glass: glass, sandTopY: sandTopY, scale: scale, t: t, bright: bright)

        // 5. 水草（會搖擺）
        if configuration.livePlants {
            drawPlants(&inside, glass: glass, sandTopY: sandTopY, scale: scale, t: t)
        }

        // 6. 設備
        if configuration.filter {
            drawFilter(&inside, glass: glass, scale: scale, t: t)
        }
        if configuration.heater {
            drawHeater(&inside, glass: glass, sandTopY: sandTopY, scale: scale, t: t)
        }

        // 7. 魚群
        drawFishSchool(&inside, glass: glass, sandTopY: sandTopY, scale: scale, t: t, now: date)

        // 8. 飼料
        if let feedingStart {
            drawPellets(&inside, glass: glass, sandTopY: sandTopY, scale: scale, now: date, start: feedingStart)
        }

        // 9. 氣泡（打氣石）
        if configuration.aerator {
            drawBubbles(&inside, glass: glass, sandTopY: sandTopY, scale: scale, t: t)
        }

        // 10. 換水時的水花
        if let waterChangeStart {
            drawWaterChangeSparkles(&inside, glass: glass, scale: scale, now: date, start: waterChangeStart)
        }

        // 11. LED 在玻璃頂部的光暈
        let glowHeight = glass.height * 0.34
        inside.fill(
            Path(CGRect(x: glass.minX, y: glass.minY, width: glass.width, height: glowHeight)),
            with: .linearGradient(
                Gradient(colors: [tint.lightened(0.35).color.opacity(0.10 + 0.26 * Double(bright)), tint.color.opacity(0)]),
                startPoint: CGPoint(x: glass.midX, y: glass.minY),
                endPoint: CGPoint(x: glass.midX, y: glass.minY + glowHeight)
            )
        )

        // 12. 玻璃反光
        drawGlassHighlights(&inside, glass: glass, scale: scale)

        // ---- 玻璃外：光暈、玻璃邊框、LED 燈罩 ----
        var glow = context
        glow.addFilter(.shadow(color: tint.color.opacity(0.30 + 0.32 * Double(bright)), radius: max(3, 18 * scale), x: 0, y: 5 * scale))
        glow.stroke(glassPath, with: .color(tint.color.opacity(0.55)), lineWidth: max(1.6, 3.4 * scale))

        context.stroke(glassPath, with: .color(.white.opacity(0.55)), lineWidth: max(1.0, 2.2 * scale))
        context.stroke(
            Path(roundedRect: glass.insetBy(dx: max(1, 2.4 * scale), dy: max(1, 2.4 * scale)), cornerRadius: max(4, corner - 2 * scale)),
            with: .color(.white.opacity(0.10)),
            lineWidth: max(0.8, 1.2 * scale)
        )

        // LED 燈罩
        let hoodHeight = max(4, 15 * scale)
        let hoodRect = CGRect(
            x: glass.minX - 4 * scale,
            y: glass.minY - hoodHeight * 0.92,
            width: glass.width + 8 * scale,
            height: hoodHeight
        )
        let hoodPath = Path(roundedRect: hoodRect, cornerRadius: hoodHeight * 0.45)
        context.fill(
            hoodPath,
            with: .linearGradient(
                Gradient(colors: [Color(rgbHex: 0x16404F), Color(rgbHex: 0x0A2430)]),
                startPoint: CGPoint(x: hoodRect.midX, y: hoodRect.minY),
                endPoint: CGPoint(x: hoodRect.midX, y: hoodRect.maxY)
            )
        )
        context.stroke(hoodPath, with: .color(.white.opacity(0.22)), lineWidth: max(0.8, 1.1 * scale))

        // 燈罩下的 LED 燈條（外發光）
        let stripRect = CGRect(
            x: glass.minX + glass.width * 0.2,
            y: hoodRect.maxY - max(1.2, 2.4 * scale),
            width: glass.width * 0.6,
            height: max(1.2, 2.4 * scale)
        )
        let stripPath = Path(roundedRect: stripRect, cornerRadius: max(0.8, 1.6 * scale))
        var stripGlow = context
        stripGlow.addFilter(.shadow(color: tint.color.opacity(0.4 + 0.55 * Double(bright)), radius: max(2, 13 * scale), x: 0, y: 0))
        stripGlow.fill(stripPath, with: .color(tint.lightened(0.55).color.opacity(0.45 + 0.55 * Double(bright))))
        context.fill(stripPath, with: .color(tint.lightened(0.6).color.opacity(0.5 + 0.5 * Double(bright))))
    }

    // MARK: - 背景照片

    private func drawAspectFill(_ photo: UIImage, in rect: CGRect, context: inout GraphicsContext) {
        let resolved = context.resolve(Image(uiImage: photo))
        let imageSize = photo.size
        guard imageSize.width > 0, imageSize.height > 0 else { return }
        let sourceAspect = imageSize.width / imageSize.height
        let targetAspect = rect.width / rect.height
        let drawRect: CGRect
        if sourceAspect > targetAspect {
            let width = rect.height * sourceAspect
            drawRect = CGRect(x: rect.midX - width / 2, y: rect.minY, width: width, height: rect.height)
        } else {
            let height = rect.width / sourceAspect
            drawRect = CGRect(x: rect.minX, y: rect.midY - height / 2, width: rect.width, height: height)
        }
        context.draw(resolved, in: drawRect)
    }

    // MARK: - 光線

    private func drawLightRays(_ context: inout GraphicsContext, glass: CGRect, scale: CGFloat, t: TimeInterval, bright: CGFloat, tint: TankTint) {
        let rayColor = tint.lightened(0.6).color
        for index in 0..<3 {
            let drift = CGFloat(sin(t * 0.32 + Double(index) * 1.9)) * 10 * scale
            let startX = glass.minX + glass.width * (0.16 + CGFloat(index) * 0.25) + drift
            let rayWidth = glass.width * (0.08 + 0.03 * CGFloat(index % 2))
            var ray = Path()
            ray.move(to: CGPoint(x: startX, y: glass.minY))
            ray.addLine(to: CGPoint(x: startX + rayWidth, y: glass.minY))
            ray.addLine(to: CGPoint(x: startX + rayWidth + glass.height * 0.30, y: glass.maxY))
            ray.addLine(to: CGPoint(x: startX + glass.height * 0.22, y: glass.maxY))
            ray.closeSubpath()
            context.fill(
                ray,
                with: .linearGradient(
                    Gradient(colors: [rayColor.opacity(0.20 * Double(bright) + 0.03), rayColor.opacity(0)]),
                    startPoint: CGPoint(x: startX, y: glass.minY),
                    endPoint: CGPoint(x: startX + glass.height * 0.1, y: glass.maxY)
                )
            )
        }
    }

    // MARK: - 底砂

    private func drawSubstrate(_ context: inout GraphicsContext, glass: CGRect, sandTopY: CGFloat, scale: CGFloat, t: TimeInterval) {
        let theme = configuration.theme
        let sand = theme.sandTint
        var path = Path()
        path.move(to: CGPoint(x: glass.minX, y: glass.maxY))
        let steps = 14
        for index in 0...steps {
            let x = glass.minX + glass.width * CGFloat(index) / CGFloat(steps)
            let wave = sin(CGFloat(index) * 0.9 + 0.4) * 4.5 * scale + 2.5 * scale
            path.addLine(to: CGPoint(x: x, y: sandTopY + wave))
        }
        path.addLine(to: CGPoint(x: glass.maxX, y: glass.maxY))
        path.closeSubpath()
        context.fill(
            path,
            with: .linearGradient(
                Gradient(colors: [sand.lightened(0.16).color, sand.darkened(0.18).color]),
                startPoint: CGPoint(x: glass.midX, y: sandTopY),
                endPoint: CGPoint(x: glass.midX, y: glass.maxY)
            )
        )

        // 小石子
        let pebbleShade = sand.darkened(0.26).color.opacity(0.8)
        let stones: [(CGFloat, CGFloat, CGFloat)] = [(0.10, 0.055, 0.016), (0.26, 0.085, 0.011), (0.42, 0.05, 0.013), (0.58, 0.10, 0.010), (0.72, 0.06, 0.014), (0.88, 0.09, 0.011)]
        for stone in stones {
            let x = glass.minX + glass.width * stone.0
            let y = glass.maxY - glass.height * stone.1
            let r = glass.width * stone.2 * 1.6
            context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r * 0.62, width: r * 2, height: r * 1.24)), with: .color(pebbleShade))
        }

        switch theme {
        case .zen:
            // 枯山水的白沙波紋
            let centers: [(CGFloat, CGFloat, CGFloat)] = [(0.34, 0.80, 0.17), (0.74, 0.86, 0.11)]
            for center in centers {
                let cx = glass.minX + glass.width * center.0
                let cy = glass.minY + glass.height * center.1
                for ring in 1...3 {
                    let rx = glass.width * center.2 * CGFloat(ring) * 0.62
                    let ry = rx * 0.26
                    let rect = CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2)
                    context.stroke(
                        Path(ellipseIn: rect),
                        with: .color(sand.darkened(0.30).color.opacity(0.55)),
                        lineWidth: max(0.8, 1.6 * scale)
                    )
                }
            }
        case .neon:
            // 發光小石子
            let tint = configuration.ledTint
            let pulse = 0.5 + 0.5 * CGFloat(sin(t * 1.6))
            for (index, stone) in stones.enumerated() {
                let x = glass.minX + glass.width * stone.0
                let y = glass.maxY - glass.height * stone.1
                let r = glass.width * stone.2 * 1.5
                let color = index % 2 == 0 ? tint : TankTint.pink
                context.fill(
                    Path(ellipseIn: CGRect(x: x - r, y: y - r * 0.8, width: r * 2, height: r * 1.6)),
                    with: .color(color.color.opacity(0.55 + 0.35 * Double(pulse)))
                )
            }
        default:
            break
        }
    }

    // MARK: - 造景（石組／沉船／珊瑚）

    private func drawHardscape(_ context: inout GraphicsContext, glass: CGRect, sandTopY: CGFloat, scale: CGFloat, t: TimeInterval, bright: CGFloat) {
        let theme = configuration.theme
        let rock = theme.rockTint
        let w = glass.width
        let h = glass.height

        switch theme {
        case .meadow:
            let rockRect = CGRect(x: glass.minX + w * 0.13, y: sandTopY - h * 0.11, width: w * 0.19, height: h * 0.19)
            context.fill(Path(ellipseIn: rockRect), with: .linearGradient(Gradient(colors: [rock.lightened(0.18).color, rock.darkened(0.22).color]), startPoint: CGPoint(x: rockRect.midX, y: rockRect.minY), endPoint: CGPoint(x: rockRect.midX, y: rockRect.maxY)))
            let smallRock = CGRect(x: glass.minX + w * 0.70, y: sandTopY - h * 0.085, width: w * 0.13, height: h * 0.14)
            context.fill(Path(ellipseIn: smallRock), with: .linearGradient(Gradient(colors: [rock.lightened(0.14).color, rock.darkened(0.2).color]), startPoint: CGPoint(x: smallRock.midX, y: smallRock.minY), endPoint: CGPoint(x: smallRock.midX, y: smallRock.maxY)))
            // 石頭上的青苔
            context.fill(Path(ellipseIn: CGRect(x: rockRect.minX + rockRect.width * 0.15, y: rockRect.minY + rockRect.height * 0.08, width: rockRect.width * 0.36, height: rockRect.height * 0.2)), with: .color(theme.plantTint.lightened(0.1).color.opacity(0.55)))

        case .zen:
            // 主石＋副石
            let mainStone = CGRect(x: glass.minX + w * 0.24, y: sandTopY - h * 0.15, width: w * 0.18, height: h * 0.24)
            context.fill(Path(ellipseIn: mainStone), with: .linearGradient(Gradient(colors: [rock.lightened(0.22).color, rock.color, rock.darkened(0.25).color]), startPoint: CGPoint(x: mainStone.midX, y: mainStone.minY), endPoint: CGPoint(x: mainStone.midX, y: mainStone.maxY)))
            context.fill(Path(ellipseIn: CGRect(x: mainStone.minX + mainStone.width * 0.18, y: mainStone.minY + mainStone.height * 0.12, width: mainStone.width * 0.42, height: mainStone.height * 0.3)), with: .color(.white.opacity(0.10)))
            let sideStone = CGRect(x: glass.minX + w * 0.68, y: sandTopY - h * 0.10, width: w * 0.11, height: h * 0.15)
            context.fill(Path(ellipseIn: sideStone), with: .linearGradient(Gradient(colors: [rock.lightened(0.2).color, rock.darkened(0.22).color]), startPoint: CGPoint(x: sideStone.midX, y: sideStone.minY), endPoint: CGPoint(x: sideStone.midX, y: sideStone.maxY)))
            // 青苔
            for (fx, fy, fr) in [(0.235, 0.045, 0.022), (0.44, 0.036, 0.018), (0.655, 0.034, 0.016), (0.80, 0.03, 0.02)] {
                let r = w * CGFloat(fr)
                context.fill(Path(ellipseIn: CGRect(x: glass.minX + w * CGFloat(fx) - r, y: sandTopY + h * CGFloat(fy) - r * 0.7, width: r * 2, height: r * 1.4)), with: .color(theme.plantTint.lightened(0.05).color.opacity(0.8)))
            }

        case .wreck:
            // 沉船船身（微微傾斜）
            var ship = context
            let shipCenter = CGPoint(x: glass.minX + w * 0.58, y: sandTopY - h * 0.04)
            ship.translateBy(x: shipCenter.x, y: shipCenter.y)
            ship.rotate(by: .degrees(-7))
            let hullW = w * 0.30
            let hullH = h * 0.20
            var hull = Path()
            hull.move(to: CGPoint(x: -hullW * 0.5, y: -hullH * 0.55))
            hull.addLine(to: CGPoint(x: hullW * 0.5, y: -hullH * 0.75))
            hull.addQuadCurve(to: CGPoint(x: hullW * 0.36, y: hullH * 0.42), control: CGPoint(x: hullW * 0.5, y: hullH * 0.45))
            hull.addLine(to: CGPoint(x: -hullW * 0.34, y: hullH * 0.42))
            hull.addQuadCurve(to: CGPoint(x: -hullW * 0.5, y: -hullH * 0.55), control: CGPoint(x: -hullW * 0.5, y: hullH * 0.42))
            hull.closeSubpath()
            ship.fill(hull, with: .linearGradient(Gradient(colors: [TankTint(red: 0.42, green: 0.29, blue: 0.22).color, TankTint(red: 0.20, green: 0.13, blue: 0.12).color]), startPoint: CGPoint(x: 0, y: -hullH * 0.7), endPoint: CGPoint(x: 0, y: hullH * 0.45)))
            ship.stroke(hull, with: .color(.black.opacity(0.35)), lineWidth: max(0.8, 1.4 * scale))
            // 甲板線
            ship.fill(Path(roundedRect: CGRect(x: -hullW * 0.48, y: -hullH * 0.48, width: hullW * 0.96, height: max(1, 2.2 * scale)), cornerRadius: 1), with: .color(TankTint(red: 0.56, green: 0.40, blue: 0.30).color.opacity(0.9)))
            // 舷窗（跟著 LED 發光）
            let tint = configuration.ledTint
            let pulse = 0.55 + 0.35 * bright
            for index in 0..<3 {
                let cx = -hullW * 0.26 + hullW * 0.26 * CGFloat(index)
                let cy = -hullH * 0.12
                let r = max(1.5, 4.2 * scale)
                ship.fill(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(tint.lightened(0.25).color.opacity(0.35 + 0.5 * pulse)))
                ship.stroke(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(.black.opacity(0.5)), lineWidth: max(0.8, 1.2 * scale))
            }
            // 桅杆
            var mast = Path()
            mast.move(to: CGPoint(x: hullW * 0.06, y: -hullH * 0.62))
            mast.addLine(to: CGPoint(x: hullW * 0.22, y: -hullH * 1.55))
            ship.stroke(mast, with: .color(TankTint(red: 0.30, green: 0.20, blue: 0.16).color), style: StrokeStyle(lineWidth: max(1.2, 3.2 * scale), lineCap: .round))
            // 斷掉的另一截船身
            let piece = CGRect(x: glass.minX + w * 0.14, y: sandTopY - h * 0.055, width: w * 0.12, height: h * 0.075)
            context.fill(Path(roundedRect: piece, cornerRadius: 3 * scale), with: .color(TankTint(red: 0.26, green: 0.17, blue: 0.14).color))

        case .neon:
            // 發光珊瑚
            let tint = configuration.ledTint
            let pulse = 0.6 + 0.4 * CGFloat(sin(t * 1.4))
            let corals: [(CGFloat, CGFloat, CGFloat, TankTint)] = [
                (0.15, 0.13, 1.0, tint),
                (0.84, 0.15, 0.9, TankTint.pink),
                (0.90, 0.07, 0.6, tint),
            ]
            for coral in corals {
                let base = CGPoint(x: glass.minX + w * coral.0, y: sandTopY + h * 0.03)
                drawCoral(&context, base: base, height: h * coral.2 * 0.30, width: w * 0.11, tint: coral.3, scale: scale, glow: 0.45 + 0.4 * bright, t: t)
            }
            // 深色礁石
            let arch = CGRect(x: glass.minX + w * 0.36, y: sandTopY - h * 0.08, width: w * 0.26, height: h * 0.14)
            context.fill(Path(ellipseIn: arch), with: .linearGradient(Gradient(colors: [rock.lightened(0.15).color, rock.darkened(0.2).color]), startPoint: CGPoint(x: arch.midX, y: arch.minY), endPoint: CGPoint(x: arch.midX, y: arch.maxY)))
        }
    }

    private func drawCoral(_ context: inout GraphicsContext, base: CGPoint, height: CGFloat, width: CGFloat, tint: TankTint, scale: CGFloat, glow: CGFloat, t: TimeInterval) {
        let sway = CGFloat(sin(t * 1.1 + Double(base.x))) * 0.05
        let lineWidth = max(1.6, 4.2 * scale)
        let stroke = StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
        var glowCtx = context
        glowCtx.addFilter(.shadow(color: tint.color.opacity(glow), radius: max(2, 9 * scale), x: 0, y: 0))
        var trunk = Path()
        let top = CGPoint(x: base.x + height * sway, y: base.y - height)
        trunk.move(to: base)
        trunk.addQuadCurve(to: top, control: CGPoint(x: base.x - height * 0.12 + height * sway, y: base.y - height * 0.55))
        glowCtx.stroke(trunk, with: .color(tint.lightened(0.15).color), style: stroke)
        let branches: [(CGFloat, CGFloat)] = [(-width * 0.55, 0.52), (width * 0.55, 0.64), (-width * 0.30, 0.80), (width * 0.34, 0.86)]
        for branch in branches {
            let origin = CGPoint(
                x: base.x + (top.x - base.x) * branch.1 - height * 0.10 * sin(branch.1 * .pi) + height * sway * branch.1,
                y: base.y - height * branch.1
            )
            let tip = CGPoint(x: origin.x + branch.0, y: origin.y - height * 0.20)
            var path = Path()
            path.move(to: origin)
            path.addQuadCurve(to: tip, control: CGPoint(x: origin.x + branch.0 * 0.7, y: origin.y - height * 0.06))
            glowCtx.stroke(path, with: .color(tint.lightened(0.2).color), style: StrokeStyle(lineWidth: lineWidth * 0.8, lineCap: .round))
            let r = max(1, lineWidth * 0.42)
            glowCtx.fill(Path(ellipseIn: CGRect(x: tip.x - r, y: tip.y - r, width: r * 2, height: r * 2)), with: .color(tint.lightened(0.5).color.opacity(0.9)))
        }
    }

    // MARK: - 水草

    private func drawPlants(_ context: inout GraphicsContext, glass: CGRect, sandTopY: CGFloat, scale: CGFloat, t: TimeInterval) {
        let theme = configuration.theme
        let tint = theme.plantTint
        let w = glass.width
        let h = glass.height
        // (基準 x, 高度比例, 葉寬比例, 初始傾角, 顏色深淺)
        let blades: [(CGFloat, CGFloat, CGFloat, CGFloat, Double)] = [
            (0.115, 0.30, 0.052, -14, 0.10), (0.135, 0.38, 0.058, 2, -0.05), (0.165, 0.28, 0.050, 18, 0.15),
            (0.245, 0.19, 0.040, 10, 0.05), (0.225, 0.24, 0.042, -8, -0.08),
            (0.80, 0.27, 0.050, -16, 0.12), (0.835, 0.36, 0.056, -2, -0.04), (0.875, 0.25, 0.048, 16, 0.16),
            (0.655, 0.18, 0.038, -6, 0.04), (0.68, 0.22, 0.040, 10, -0.06),
        ]
        for (index, blade) in blades.enumerated() {
            let base = CGPoint(x: glass.minX + w * blade.0, y: sandTopY + h * 0.035)
            let length = h * blade.1
            let width = w * blade.2
            let sway = CGFloat(sin(t * 1.45 + Double(index) * 0.62)) * (0.16 + 0.05 * CGFloat(index % 3))
            let angle = blade.3 * .pi / 180 + sway
            let tip = CGPoint(x: base.x + sin(angle) * length, y: base.y - cos(angle) * length)
            let normal = CGPoint(x: cos(angle), y: sin(angle))
            let controlOffset = length * 0.42
            let bend = -sin(angle) * length * 0.16
            let c1 = CGPoint(x: base.x + sin(angle) * controlOffset + normal.x * width * 0.62 + bend, y: base.y - cos(angle) * controlOffset + normal.y * width * 0.62)
            let c2 = CGPoint(x: base.x + sin(angle) * controlOffset - normal.x * width * 0.62 + bend, y: base.y - cos(angle) * controlOffset - normal.y * width * 0.62)
            var leaf = Path()
            leaf.move(to: base)
            leaf.addQuadCurve(to: tip, control: c1)
            leaf.addQuadCurve(to: base, control: c2)
            leaf.closeSubpath()
            let baseColor = blade.4 >= 0 ? tint.lightened(blade.4) : tint.darkened(-blade.4)
            context.fill(
                leaf,
                with: .linearGradient(
                    Gradient(colors: [baseColor.darkened(0.28).color, baseColor.lightened(0.14).color]),
                    startPoint: base,
                    endPoint: tip
                )
            )
            // 葉脈
            var vein = Path()
            vein.move(to: base)
            vein.addQuadCurve(to: tip, control: CGPoint(x: base.x + sin(angle) * controlOffset + bend, y: base.y - cos(angle) * controlOffset))
            context.stroke(vein, with: .color(.white.opacity(0.14)), lineWidth: max(0.6, 1.1 * scale))
        }
    }

    // MARK: - 設備

    private func drawFilter(_ context: inout GraphicsContext, glass: CGRect, scale: CGFloat, t: TimeInterval) {
        let w = glass.width
        let h = glass.height
        let box = CGRect(x: glass.maxX - w * 0.085, y: glass.minY + h * 0.05, width: w * 0.058, height: h * 0.26)
        context.fill(Path(roundedRect: box, cornerRadius: 4 * scale), with: .linearGradient(Gradient(colors: [Color(rgbHex: 0x35505C), Color(rgbHex: 0x152A34)]), startPoint: CGPoint(x: box.minX, y: box.minY), endPoint: CGPoint(x: box.maxX, y: box.maxY)))
        context.stroke(Path(roundedRect: box, cornerRadius: 4 * scale), with: .color(.white.opacity(0.18)), lineWidth: max(0.7, 1.1 * scale))
        // 出水口
        let spout = CGRect(x: box.minX - w * 0.045, y: box.minY + h * 0.035, width: w * 0.05, height: max(1.6, 4.2 * scale))
        context.fill(Path(roundedRect: spout, cornerRadius: 2 * scale), with: .color(Color(rgbHex: 0x2A4551)))
        // 細小水流
        for index in 0..<3 {
            let phase = (t * 0.9 + Double(index) * 0.33).truncatingRemainder(dividingBy: 1)
            let x = spout.minX - w * 0.008 - CGFloat(phase) * w * 0.05
            let y = spout.maxY + CGFloat(phase) * h * 0.05
            let r = max(0.8, 1.6 * scale)
            context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(.white.opacity(0.28 * (1 - phase))))
        }
    }

    private func drawHeater(_ context: inout GraphicsContext, glass: CGRect, sandTopY: CGFloat, scale: CGFloat, t: TimeInterval) {
        let w = glass.width
        let h = glass.height
        let tubeWidth = max(2.4, 6.5 * scale)
        let tube = CGRect(x: glass.minX + w * 0.075, y: glass.minY + h * 0.34, width: tubeWidth, height: h * 0.42)
        let pulse = 0.55 + 0.35 * CGFloat(sin(t * 2.2))
        var glow = context
        glow.addFilter(.shadow(color: Color(rgbHex: 0xFF8A65).opacity(0.65 * Double(pulse)), radius: max(2, 8 * scale), x: 0, y: 0))
        glow.fill(Path(roundedRect: tube, cornerRadius: tubeWidth / 2), with: .linearGradient(Gradient(colors: [Color(rgbHex: 0xFFB199), Color(rgbHex: 0xFF7A59).opacity(0.9)]), startPoint: CGPoint(x: tube.midX, y: tube.minY), endPoint: CGPoint(x: tube.midX, y: tube.maxY)))
        context.stroke(Path(roundedRect: tube, cornerRadius: tubeWidth / 2), with: .color(.white.opacity(0.3)), lineWidth: max(0.6, 1.0 * scale))
        // 吸盤
        let cup = CGRect(x: tube.midX - tubeWidth * 0.9, y: tube.minY + h * 0.02, width: tubeWidth * 1.8, height: tubeWidth * 0.9)
        context.fill(Path(roundedRect: cup, cornerRadius: tubeWidth * 0.3), with: .color(.black.opacity(0.35)))
        _ = sandTopY
    }

    // MARK: - 魚群

    private func drawFishSchool(_ context: inout GraphicsContext, glass: CGRect, sandTopY: CGFloat, scale: CGFloat, t: TimeInterval, now: Date) {
        let count = configuration.displayFishCount
        guard count > 0 else { return }
        let species = configuration.species
        let halfLength = 13.5 * scale * CGFloat(species.drawScale)
        let w = glass.width
        let h = glass.height

        var feedingElapsed: TimeInterval?
        if let feedingStart {
            let elapsed = now.timeIntervalSince(feedingStart)
            if elapsed >= 0, elapsed <= 5.5 {
                feedingElapsed = elapsed
            }
        }
        let pelletCenter = CGPoint(x: glass.midX, y: sandTopY - h * 0.10)

        for index in 0..<count {
            let lane = frac(index * 7 + 3)
            let orbitX = glass.midX + (lane - 0.5) * w * 0.42
            let orbitY = sandTopY - h * (0.24 + 0.34 * frac(index * 13 + 5))
            let radiusX = w * (0.13 + 0.10 * frac(index * 5 + 1))
            let radiusY = h * (0.045 + 0.05 * frac(index * 11 + 2))
            let speed = (0.42 + 0.5 * Double(frac(index * 3 + 8))) * (index % 2 == 0 ? 1.0 : -1.0)
            let phase = Double(frac(index * 17 + 4)) * 6.283
            let angle = speed * t + phase

            let baseX = orbitX + radiusX * CGFloat(sin(angle))
            let baseY = orbitY + radiusY * CGFloat(sin(2 * angle + 1.2))
            var position = CGPoint(x: baseX, y: baseY)
            var direction: CGFloat = (cos(angle) * speed >= 0) ? 1 : -1
            var excited = false

            let marginX = max(14 * scale, halfLength * 1.9)
            position.x = min(max(position.x, glass.minX + marginX), glass.maxX - marginX)
            position.y = min(max(position.y, glass.minY + 26 * scale), sandTopY - 10 * scale)

            if let elapsed = feedingElapsed {
                excited = true
                let progress = CGFloat(elapsed / 5.5)
                let blend = smoothstep(0, 0.2, progress) * (1 - smoothstep(0.76, 1.0, progress))
                let orbit = Double(index) * 1.9 + elapsed * 0.9
                let target = CGPoint(
                    x: pelletCenter.x + CGFloat(cos(orbit)) * (24 + CGFloat(index % 4) * 14) * scale,
                    y: pelletCenter.y - 8 * scale + CGFloat(sin(orbit)) * (8 + CGFloat(index % 3) * 7) * scale + CGFloat(sin(t * 6 + Double(index))) * 2 * scale
                )
                let clamped = CGPoint(
                    x: min(max(target.x, glass.minX + marginX), glass.maxX - marginX),
                    y: min(max(target.y, glass.minY + 26 * scale), sandTopY - 10 * scale)
                )
                if blend > 0.08, abs(clamped.x - position.x) > 2.5 * scale {
                    direction = clamped.x > position.x ? 1 : -1
                }
                position.x = position.x + (clamped.x - position.x) * blend
                position.y = position.y + (clamped.y - position.y) * blend
            }

            drawFishSprite(&context, species: species, at: position, halfLength: halfLength, direction: direction, t: t, phase: phase, excited: excited, index: index)
        }
    }

    private func drawFishSprite(_ context: inout GraphicsContext, species: FishSpecies, at point: CGPoint, halfLength: CGFloat, direction: CGFloat, t: TimeInterval, phase: Double, excited: Bool, index: Int) {
        var fish = context
        let unit = halfLength / 15.0
        fish.translateBy(x: point.x, y: point.y)
        fish.scaleBy(x: direction * unit, y: unit)

        let body = species.bodyTint
        let shade = species.shadeTint
        let accent = species.accentTint
        let tail = species.tailTint
        let wag = sin(t * (excited ? 12 : 6) + phase) * (excited ? 0.42 : 0.24)

        if species == .shrimp {
            drawShrimp(&fish, body: body, shade: shade, tail: tail, accent: accent, wag: wag)
            return
        }

        let roundBody = species == .goldfish
        let rx: CGFloat = 15
        let ry: CGFloat = roundBody ? 12.5 : 9.2

        // 尾鰭（以尾柄為軸擺動）
        var tailCtx = fish
        tailCtx.translateBy(x: -rx * 0.70, y: 0)
        tailCtx.rotate(by: .radians(wag))
        var tailPath = Path()
        tailPath.move(to: .zero)
        tailPath.addQuadCurve(to: CGPoint(x: -13, y: -10.5), control: CGPoint(x: -5, y: -6))
        tailPath.addQuadCurve(to: CGPoint(x: -16, y: 0), control: CGPoint(x: -11.5, y: -1))
        tailPath.addQuadCurve(to: CGPoint(x: -13, y: 10.5), control: CGPoint(x: -11.5, y: 1))
        tailPath.addQuadCurve(to: .zero, control: CGPoint(x: -5, y: 6))
        tailPath.closeSubpath()
        tailCtx.fill(tailPath, with: .linearGradient(Gradient(colors: [tail.lightened(0.2).color, tail.color.opacity(0.92)]), startPoint: .zero, endPoint: CGPoint(x: -16, y: 0)))
        tailCtx.stroke(tailPath, with: .color(.black.opacity(0.10)), lineWidth: 0.6)

        // 背鰭
        var fin = Path()
        fin.move(to: CGPoint(x: -rx * 0.18, y: -ry * 0.82))
        fin.addQuadCurve(to: CGPoint(x: rx * 0.22, y: -ry * 1.52), control: CGPoint(x: 0, y: -ry * 1.5))
        fin.addQuadCurve(to: CGPoint(x: rx * 0.48, y: -ry * 0.62), control: CGPoint(x: rx * 0.40, y: -ry * 1.05))
        fin.closeSubpath()
        fish.fill(fin, with: .color(tail.color.opacity(0.9)))

        // 身體
        let bodyRect = CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)
        fish.fill(
            Path(ellipseIn: bodyRect),
            with: .linearGradient(
                Gradient(colors: [body.lightened(0.22).color, body.color, shade.color]),
                startPoint: CGPoint(x: 0, y: -ry),
                endPoint: CGPoint(x: 0, y: ry)
            )
        )

        // 腹部亮面
        fish.fill(Path(ellipseIn: CGRect(x: -rx * 0.55, y: ry * 0.10, width: rx * 1.08, height: ry * 0.62)), with: .color(.white.opacity(0.14)))

        // 魚種花紋
        switch species {
        case .guppy:
            for (spotX, spotY, spotR) in [(-5.5, 1.2, 2.0), (0.5, -2.6, 1.5), (4.8, 2.8, 1.2), (-1.5, 3.4, 1.0)] {
                fish.fill(Path(ellipseIn: CGRect(x: CGFloat(spotX) - CGFloat(spotR), y: CGFloat(spotY) - CGFloat(spotR), width: CGFloat(spotR) * 2, height: CGFloat(spotR) * 2)), with: .color(accent.color.opacity(0.55)))
            }
        case .neon:
            let stripe = Path(roundedRect: CGRect(x: -rx * 0.78, y: -2.0, width: rx * 1.38, height: 3.6), cornerRadius: 1.8)
            var glowCtx = fish
            glowCtx.addFilter(.shadow(color: accent.color.opacity(0.8), radius: 3, x: 0, y: 0))
            glowCtx.fill(stripe, with: .color(accent.color.opacity(0.92)))
            fish.fill(Path(roundedRect: CGRect(x: -rx * 0.55, y: ry * 0.28, width: rx * 0.95, height: 2.2), cornerRadius: 1.1), with: .color(TankTint(red: 1.0, green: 0.42, blue: 0.48).color.opacity(0.75)))
        case .clownfish:
            for bandX in [-rx * 0.40, rx * 0.30] {
                let band = Path(roundedRect: CGRect(x: bandX - 2.1, y: -ry * 0.94, width: 4.2, height: ry * 1.88), cornerRadius: 1.6)
                fish.fill(band, with: .color(accent.color.opacity(0.95)))
                fish.stroke(band, with: .color(.black.opacity(0.22)), lineWidth: 0.6)
            }
        case .goldfish:
            fish.fill(Path(ellipseIn: CGRect(x: -rx * 0.5, y: -ry * 0.62, width: rx * 0.8, height: ry * 0.5)), with: .color(accent.color.opacity(0.35)))
        case .shrimp:
            break
        }

        // 胸鰭
        var pectoral = Path()
        pectoral.move(to: CGPoint(x: 3, y: 2.5))
        pectoral.addQuadCurve(to: CGPoint(x: -2.5, y: 7.2 + sin(t * 8 + phase) * 0.8), control: CGPoint(x: 0.5, y: 6))
        pectoral.addQuadCurve(to: CGPoint(x: 3, y: 2.5), control: CGPoint(x: 2.4, y: 4))
        fish.fill(pectoral, with: .color(tail.color.opacity(0.75)))

        // 眼睛
        let eye = CGPoint(x: rx * 0.52, y: -ry * 0.20)
        fish.fill(Path(ellipseIn: CGRect(x: eye.x - 3.1, y: eye.y - 3.1, width: 6.2, height: 6.2)), with: .color(Color(rgbHex: 0xFDFEFF)))
        fish.fill(Path(ellipseIn: CGRect(x: eye.x - 1.5, y: eye.y - 1.5, width: 3.2, height: 3.2)), with: .color(Color(rgbHex: 0x141824)))
        fish.fill(Path(ellipseIn: CGRect(x: eye.x - 1.7, y: eye.y - 1.9, width: 1.2, height: 1.2)), with: .color(.white.opacity(0.9)))

        // 嘴巴
        var mouth = Path()
        mouth.move(to: CGPoint(x: rx * 0.93, y: 2.2))
        mouth.addQuadCurve(to: CGPoint(x: rx * 0.80, y: 3.4), control: CGPoint(x: rx * 0.88, y: 3.6))
        fish.stroke(mouth, with: .color(shade.darkened(0.3).color.opacity(0.7)), lineWidth: 0.9)

        // 開心時的愛心
        if excited && index % 2 == 0 {
            let bob = CGFloat(sin(t * 4 + Double(index))) * 1.2
            let heartSize: CGFloat = 2.6
            var heart = Path()
            let hy = -ry - 6 + bob
            heart.move(to: CGPoint(x: 0, y: hy + heartSize))
            heart.addQuadCurve(to: CGPoint(x: -heartSize, y: hy), control: CGPoint(x: -heartSize * 0.6, y: hy + heartSize * 0.4))
            heart.addQuadCurve(to: CGPoint(x: 0, y: hy - heartSize * 0.3), control: CGPoint(x: -heartSize, y: hy - heartSize * 0.9))
            heart.addQuadCurve(to: CGPoint(x: heartSize, y: hy), control: CGPoint(x: heartSize, y: hy - heartSize * 0.9))
            heart.addQuadCurve(to: CGPoint(x: 0, y: hy + heartSize), control: CGPoint(x: heartSize * 0.6, y: hy + heartSize * 0.4))
            fish.fill(heart, with: .color(TankTint(red: 1.0, green: 0.45, blue: 0.55).color.opacity(0.9)))
        }
    }

    private func drawShrimp(_ fish: inout GraphicsContext, body: TankTint, shade: TankTint, tail: TankTint, accent: TankTint, wag: Double) {
        // 身體：一段彎曲的圓弧
        var spine = Path()
        spine.move(to: CGPoint(x: -12, y: 3))
        spine.addQuadCurve(to: CGPoint(x: 11, y: 1), control: CGPoint(x: 0, y: -12))
        fish.stroke(spine, with: .linearGradient(Gradient(colors: [shade.color, body.color, body.lightened(0.2).color]), startPoint: CGPoint(x: -12, y: 4), endPoint: CGPoint(x: 12, y: -2)), style: StrokeStyle(lineWidth: 8.6, lineCap: .round))
        // 節紋
        for index in 0..<3 {
            let x = -6.0 + CGFloat(index) * 4.6
            var ring = Path()
            ring.move(to: CGPoint(x: x, y: -6.5 + CGFloat(index) * 0.4))
            ring.addQuadCurve(to: CGPoint(x: x + 1.2, y: 1.5 + CGFloat(index) * 0.3), control: CGPoint(x: x - 1.6, y: -2.5))
            fish.stroke(ring, with: .color(shade.color.opacity(0.55)), lineWidth: 1.0)
        }
        // 尾扇
        var tailCtx = fish
        tailCtx.translateBy(x: -11, y: 3)
        tailCtx.rotate(by: .radians(wag * 0.9))
        for angle in [-0.45, 0.0, 0.45] {
            var fan = Path()
            fan.move(to: .zero)
            fan.addLine(to: CGPoint(x: -9 * cos(angle) - 2.5, y: -9 * sin(angle) + 1.2))
            tailCtx.stroke(fan, with: .color(tail.color.opacity(0.95)), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
        }
        // 頭與眼睛
        fish.fill(Path(ellipseIn: CGRect(x: 6.5, y: -4.2, width: 11, height: 10.4)), with: .color(body.lightened(0.1).color))
        fish.fill(Path(ellipseIn: CGRect(x: 9.4, y: -2.2, width: 4.6, height: 4.6)), with: .color(Color(rgbHex: 0xFDFEFF)))
        fish.fill(Path(ellipseIn: CGRect(x: 10.6, y: -1.4, width: 2.5, height: 2.5)), with: .color(Color(rgbHex: 0x141824)))
        // 長觸鬚
        var feelers = Path()
        feelers.move(to: CGPoint(x: 15.5, y: -2.6))
        feelers.addQuadCurve(to: CGPoint(x: 26, y: -10), control: CGPoint(x: 21, y: -3))
        feelers.move(to: CGPoint(x: 15.8, y: -1))
        feelers.addQuadCurve(to: CGPoint(x: 27, y: -2.5), control: CGPoint(x: 21, y: -3.5))
        fish.stroke(feelers, with: .color(accent.color.opacity(0.8)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))
        // 小腳
        for index in 0..<4 {
            let x = -6.0 + CGFloat(index) * 3.8
            var leg = Path()
            leg.move(to: CGPoint(x: x, y: 1.5))
            leg.addQuadCurve(to: CGPoint(x: x - 1.6, y: 7.0), control: CGPoint(x: x + 0.8, y: 5.0))
            fish.stroke(leg, with: .color(shade.color.opacity(0.8)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
        }
    }

    // MARK: - 飼料、氣泡、換水水花

    private func drawPellets(_ context: inout GraphicsContext, glass: CGRect, sandTopY: CGFloat, scale: CGFloat, now: Date, start: Date) {
        let elapsed = now.timeIntervalSince(start)
        guard elapsed >= 0, elapsed <= 5.5 else { return }
        let fade = elapsed > 4.5 ? max(0, 1 - (elapsed - 4.5) / 1.0) : 1
        let topY = glass.minY + 8 * scale
        let groundY = sandTopY - 5 * scale
        for index in 0..<7 {
            let x = glass.midX + CGFloat(index - 3) * 9.5 * scale + CGFloat(frac(index * 5 + 2) - 0.5) * 6 * scale
            let fallDuration = 0.95 + 0.08 * Double(index)
            let progress = CGFloat(min(1, elapsed / fallDuration))
            let y = topY + (groundY - topY) * progress * progress
            let wobble = progress < 1 ? CGFloat(sin(elapsed * 6 + Double(index))) * 3 * scale * (1 - progress) : 0
            let radius = max(1.2, 2.7 * scale)
            let center = CGPoint(x: x + wobble, y: y)
            context.fill(
                Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                with: .color(TankTint(red: 0.86, green: 0.62, blue: 0.36).color.opacity(Double(fade)))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: center.x - radius * 0.55, y: center.y - radius * 0.6, width: radius * 0.8, height: radius * 0.8)),
                with: .color(.white.opacity(0.4 * Double(fade)))
            )
        }
    }

    private func drawBubbles(_ context: inout GraphicsContext, glass: CGRect, sandTopY: CGFloat, scale: CGFloat, t: TimeInterval) {
        // 打氣石
        let stoneCenter = CGPoint(x: glass.minX + glass.width * 0.205, y: sandTopY + glass.height * 0.035)
        let stoneRect = CGRect(x: stoneCenter.x - 9 * scale, y: stoneCenter.y - 3 * scale, width: 18 * scale, height: 6 * scale)
        context.fill(Path(roundedRect: stoneRect, cornerRadius: 3 * scale), with: .color(Color(rgbHex: 0x2B3B46)))
        context.stroke(Path(roundedRect: stoneRect, cornerRadius: 3 * scale), with: .color(.white.opacity(0.18)), lineWidth: max(0.6, 1.0 * scale))

        let span = glass.height * 0.80
        let startY = stoneCenter.y - 4 * scale
        for index in 0..<9 {
            let speed = 0.14 + 0.12 * Double(frac(index * 5 + 2))
            let raw = t * speed + Double(index) * 0.137
            let progress = raw - floor(raw)
            let p = CGFloat(progress)
            let x = stoneCenter.x + CGFloat(sin(progress * 9.5 + Double(index) * 1.3)) * (6 + CGFloat(index % 3) * 2) * scale + (frac(index * 7 + 3) - 0.5) * 16 * scale * (0.4 + p)
            let y = startY - span * p
            guard y > glass.minY + 6 * scale else { continue }
            let radius = (1.5 + 2.3 * frac(index * 11 + 9)) * scale * (0.65 + 0.5 * p)
            let alpha = (1 - Double(p)) * 0.7 + 0.12
            let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.10 * alpha)))
            context.stroke(Path(ellipseIn: rect), with: .color(Color(rgbHex: 0xDFFBFF).opacity(alpha)), lineWidth: max(0.6, 1.05 * scale))
            context.fill(Path(ellipseIn: CGRect(x: x - radius * 0.45, y: y - radius * 0.5, width: radius * 0.5, height: radius * 0.5)), with: .color(.white.opacity(0.7 * alpha)))
        }
    }

    private func drawWaterChangeSparkles(_ context: inout GraphicsContext, glass: CGRect, scale: CGFloat, now: Date, start: Date) {
        let elapsed = now.timeIntervalSince(start)
        guard elapsed >= 0, elapsed <= 2.6 else { return }
        let overall = 1 - CGFloat(elapsed / 2.6)
        for index in 0..<10 {
            let raw = elapsed * 0.85 + Double(index) * 0.113
            let p = CGFloat(raw - floor(raw))
            let x = glass.minX + glass.width * (0.08 + 0.84 * frac(index * 9 + 2)) + CGFloat(sin(raw * 6.3)) * 8 * scale
            let y = glass.maxY - glass.height * 0.9 * p
            let size = (3.0 + 3.2 * frac(index * 5 + 7)) * scale * (0.5 + p)
            let alpha = Double(sin(Double(p) * .pi)) * Double(overall) * 0.9
            drawSparkle(&context, at: CGPoint(x: x, y: y), size: size, color: .white.opacity(alpha))
            let r = size * 0.32
            context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Color(rgbHex: 0xCFFBFF).opacity(alpha * 0.85)))
        }
    }

    private func drawSparkle(_ context: inout GraphicsContext, at point: CGPoint, size: CGFloat, color: Color) {
        var path = Path()
        path.move(to: CGPoint(x: point.x, y: point.y - size))
        path.addQuadCurve(to: CGPoint(x: point.x + size, y: point.y), control: point)
        path.addQuadCurve(to: CGPoint(x: point.x, y: point.y + size), control: point)
        path.addQuadCurve(to: CGPoint(x: point.x - size, y: point.y), control: point)
        path.addQuadCurve(to: CGPoint(x: point.x, y: point.y - size), control: point)
        path.closeSubpath()
        context.fill(path, with: .color(color))
    }

    // MARK: - 玻璃反光

    private func drawGlassHighlights(_ context: inout GraphicsContext, glass: CGRect, scale: CGFloat) {
        let w = glass.width
        let h = glass.height
        var streak = Path()
        streak.move(to: CGPoint(x: glass.minX + w * 0.07, y: glass.minY + h * 0.30))
        streak.addLine(to: CGPoint(x: glass.minX + w * 0.115, y: glass.minY + h * 0.07))
        streak.addLine(to: CGPoint(x: glass.minX + w * 0.155, y: glass.minY + h * 0.09))
        streak.addLine(to: CGPoint(x: glass.minX + w * 0.105, y: glass.minY + h * 0.34))
        streak.closeSubpath()
        context.fill(streak, with: .color(.white.opacity(0.10)))

        var thin = Path()
        thin.move(to: CGPoint(x: glass.minX + w * 0.185, y: glass.minY + h * 0.24))
        thin.addLine(to: CGPoint(x: glass.minX + w * 0.205, y: glass.minY + h * 0.10))
        thin.addLine(to: CGPoint(x: glass.minX + w * 0.222, y: glass.minY + h * 0.11))
        thin.addLine(to: CGPoint(x: glass.minX + w * 0.20, y: glass.minY + h * 0.26))
        thin.closeSubpath()
        context.fill(thin, with: .color(.white.opacity(0.07)))

        // 底部內側陰影
        let shadowHeight = h * 0.10
        context.fill(
            Path(CGRect(x: glass.minX, y: glass.maxY - shadowHeight, width: w, height: shadowHeight)),
            with: .linearGradient(
                Gradient(colors: [.black.opacity(0), .black.opacity(0.22)]),
                startPoint: CGPoint(x: glass.midX, y: glass.maxY - shadowHeight),
                endPoint: CGPoint(x: glass.midX, y: glass.maxY)
            )
        )
    }
}

// MARK: - 小工具

private func frac(_ n: Int) -> CGFloat {
    CGFloat((n * 37 + 11) % 97) / 97.0
}

private func smoothstep(_ edge0: CGFloat, _ edge1: CGFloat, _ x: CGFloat) -> CGFloat {
    guard edge1 > edge0 else { return x >= edge1 ? 1 : 0 }
    let value = min(max((x - edge0) / (edge1 - edge0), 0), 1)
    return value * value * (3 - 2 * value)
}

#Preview("中型缸・自然草原") {
    ZStack {
        Theme.background.ignoresSafeArea()
        TankView(configuration: TankConfiguration(draft: AquariumDraft(tankName: "小藍的家")))
            .padding(20)
    }
    .preferredColorScheme(.dark)
}

#Preview("大型缸・枯山水・金魚") {
    ZStack {
        Theme.background.ignoresSafeArea()
        TankView(
            configuration: TankConfiguration(
                draft: AquariumDraft(
                    tankName: "枯山水・靜",
                    tankSize: .large,
                    species: .goldfish,
                    fishCount: 3,
                    theme: .zen,
                    waterTemperature: 20.0,
                    lightBrightness: 70,
                    ledTint: TankTint(red: 1.0, green: 0.80, blue: 0.48)
                )
            )
        )
        .padding(20)
    }
    .preferredColorScheme(.dark)
}
