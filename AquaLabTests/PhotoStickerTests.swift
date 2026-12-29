import SwiftUI
import UIKit
import XCTest
@testable import AquaLab

final class PhotoStickerTests: XCTestCase {
    private func makeImage(width: CGFloat, height: CGFloat, opaque: Bool) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = opaque
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            UIColor(red: 0.1, green: 0.6, blue: 0.7, alpha: 1).setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
    }

    func testLargeOpaquePhotoIsShrunkTo256PixelJPEG() throws {
        let original = try XCTUnwrap(makeImage(width: 1200, height: 800, opaque: true).jpegData(compressionQuality: 1))
        let prepared = try XCTUnwrap(PhotoSticker.prepare(original))
        let image = try XCTUnwrap(UIImage(data: prepared))

        XCTAssertEqual(image.size.width, 256)
        XCTAssertEqual(image.size.height, 171, accuracy: 1) // 800 / 1200 × 256 = 170.67 → 171
        XCTAssertEqual(Array(prepared.prefix(2)), [0xFF, 0xD8], "不透明照片應該存成 JPEG")
        XCTAssertLessThan(prepared.count, original.count)
    }

    func testPortraitPhotoKeepsAspectRatio() throws {
        let original = try XCTUnwrap(makeImage(width: 600, height: 1500, opaque: true).jpegData(compressionQuality: 0.9))
        let prepared = try XCTUnwrap(PhotoSticker.prepare(original))
        let image = try XCTUnwrap(UIImage(data: prepared))

        XCTAssertEqual(image.size.height, 256)
        XCTAssertEqual(image.size.width, 102, accuracy: 1) // 600 / 1500 × 256 = 102.4 → 102
    }

    func testSmallPhotoIsNotUpscaled() throws {
        let original = try XCTUnwrap(makeImage(width: 120, height: 90, opaque: true).jpegData(compressionQuality: 0.9))
        let prepared = try XCTUnwrap(PhotoSticker.prepare(original))
        let image = try XCTUnwrap(UIImage(data: prepared))

        XCTAssertEqual(image.size.width, 120)
        XCTAssertEqual(image.size.height, 90)
    }

    func testTransparentImageKeepsAlphaAsPNG() throws {
        let original = try XCTUnwrap(makeImage(width: 600, height: 600, opaque: false).pngData())
        let prepared = try XCTUnwrap(PhotoSticker.prepare(original))
        let image = try XCTUnwrap(UIImage(data: prepared))

        XCTAssertEqual(Array(prepared.prefix(4)), [0x89, 0x50, 0x4E, 0x47], "有透明背景的圖應該存成 PNG")
        XCTAssertEqual(image.size.width, 256)
        XCTAssertEqual(image.size.height, 256)
    }

    func testInvalidDataReturnsNil() {
        XCTAssertNil(PhotoSticker.prepare(Data("not an image".utf8)))
        XCTAssertNil(PhotoSticker.prepare(Data()))
    }

    // MARK: - TankTint

    func testTankTintRoundTripsThroughSwiftUIColor() {
        let original = TankTint(red: 0.2, green: 0.6, blue: 0.5)
        let roundTripped = TankTint(color: original.color)

        XCTAssertEqual(roundTripped.red, original.red, accuracy: 0.01)
        XCTAssertEqual(roundTripped.green, original.green, accuracy: 0.01)
        XCTAssertEqual(roundTripped.blue, original.blue, accuracy: 0.01)
    }

    func testTankTintLightenDarkenAndMix() {
        let tint = TankTint(red: 0.5, green: 0.4, blue: 0.3)
        let lighter = tint.lightened(0.2)
        let darker = tint.darkened(0.2)
        let mixed = tint.mixed(with: TankTint(red: 1, green: 1, blue: 1), amount: 0.5)

        XCTAssertEqual(lighter.red, 0.6, accuracy: 0.0001)
        XCTAssertEqual(lighter.green, 0.52, accuracy: 0.0001)
        XCTAssertEqual(lighter.blue, 0.44, accuracy: 0.0001)
        XCTAssertEqual(darker.red, 0.4, accuracy: 0.0001)
        XCTAssertEqual(darker.green, 0.32, accuracy: 0.0001)
        XCTAssertEqual(darker.blue, 0.24, accuracy: 0.0001)
        XCTAssertEqual(mixed.red, 0.75, accuracy: 0.0001)
        XCTAssertEqual(mixed.green, 0.70, accuracy: 0.0001)
        XCTAssertEqual(mixed.blue, 0.65, accuracy: 0.0001)
    }

    func testLEDPaletteHasSixDistinctTintsInRange() {
        let palette = TankTint.ledPalette
        XCTAssertEqual(palette.count, 6)
        XCTAssertEqual(Set(palette).count, palette.count)
        XCTAssertTrue(palette.contains(.aqua))
        for tint in palette {
            for component in [tint.red, tint.green, tint.blue] {
                XCTAssertTrue((0...1).contains(component))
            }
        }
    }

    func testBrightnessFactor() {
        XCTAssertEqual(TankConfiguration(draft: AquariumDraft(lightBrightness: 20)).brightnessFactor, 0, accuracy: 0.0001)
        XCTAssertEqual(TankConfiguration(draft: AquariumDraft(lightBrightness: 100)).brightnessFactor, 1, accuracy: 0.0001)
        XCTAssertEqual(TankConfiguration(draft: AquariumDraft(lightBrightness: 60)).brightnessFactor, 0.5, accuracy: 0.0001)
        XCTAssertEqual(TankConfiguration(draft: AquariumDraft(fishCount: 99)).displayFishCount, 24)
        XCTAssertEqual(TankConfiguration(draft: AquariumDraft(fishCount: 0)).displayFishCount, 0)
    }
}
