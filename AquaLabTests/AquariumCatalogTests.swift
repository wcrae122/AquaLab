import XCTest
@testable import AquaLab

final class AquariumCatalogTests: XCTestCase {
    // MARK: - 魚缸尺寸

    func testTankSizeOptions() {
        XCTAssertEqual(TankSize.allCases.map(\.title), ["小型缸", "中型缸", "大型缸"])
        XCTAssertEqual(TankSize.allCases.map(\.shortTitle), ["小缸", "中缸", "大缸"])
        XCTAssertEqual(TankSize.allCases.map(\.capacity), [6, 12, 24])
        XCTAssertEqual(TankSize.allCases.map(\.oxygenBuffer), [0, 6, 12])
        XCTAssertEqual(TankSize.allCases.map(\.waterBuffer), [0, 4, 8])
        XCTAssertEqual(TankSize.allCases.map(\.glassInset), [30, 20, 10])
    }

    // MARK: - 魚種

    func testSpeciesCatalogHasFiveSpeciesWithSensibleData() {
        let catalog = FishSpecies.allCases
        XCTAssertEqual(catalog.count, 5)
        XCTAssertEqual(Set(catalog.map(\.title)).count, catalog.count)
        XCTAssertEqual(catalog.map(\.title), ["孔雀魚", "日光燈", "金魚", "小丑魚", "清潔蝦"])

        for species in catalog {
            XCTAssertFalse(species.tagline.isEmpty)
            XCTAssertGreaterThan(species.spacePerFish, 0)
            XCTAssertGreaterThan(species.oxygenUse, 0)
            XCTAssertGreaterThan(species.wastePerFish, 0)
            XCTAssertTrue((18.0...30.0).contains(species.idealTemperature), "\(species.title) 的理想水溫要在滑桿範圍內")
            XCTAssertGreaterThan(species.drawScale, 0)
        }
    }

    func testSpeciesEcologyNumbers() {
        XCTAssertEqual(FishSpecies.allCases.map(\.spacePerFish), [1.0, 1.0, 2.0, 1.5, 0.5])
        XCTAssertEqual(FishSpecies.allCases.map(\.oxygenUse), [1.0, 1.25, 2.0, 1.5, 0.5])
        XCTAssertEqual(FishSpecies.allCases.map(\.wastePerFish), [0.6, 0.6, 1.25, 1.0, 0.25])
        XCTAssertEqual(FishSpecies.allCases.map(\.idealTemperature), [26.0, 25.0, 20.0, 26.5, 25.5])
        XCTAssertEqual(FishSpecies.allCases.filter(\.cleansWater), [.shrimp])
    }

    // MARK: - 造景主題

    func testThemeCatalogHasFourThemes() {
        let catalog = AquariumTheme.allCases
        XCTAssertEqual(catalog.count, 4)
        XCTAssertEqual(catalog.map(\.title), ["自然草原", "日式枯山水", "沉船秘境", "霓虹礁岩"])
        XCTAssertEqual(Set(catalog.map(\.title)).count, catalog.count)
        for theme in catalog {
            XCTAssertFalse(theme.tagline.isEmpty)
            for tint in [theme.sandTint, theme.plantTint, theme.rockTint] {
                XCTAssertTrue((0...1).contains(tint.red))
                XCTAssertTrue((0...1).contains(tint.green))
                XCTAssertTrue((0...1).contains(tint.blue))
            }
        }
    }

    // MARK: - 草稿預設值

    func testDefaultDraftIsBalancedTwoStarTank() {
        let draft = AquariumDraft()
        XCTAssertEqual(draft.tankName, "")
        XCTAssertEqual(draft.tankSize, .medium)
        XCTAssertEqual(draft.species, .guppy)
        XCTAssertEqual(draft.fishCount, 8)
        XCTAssertEqual(draft.theme, .meadow)
        XCTAssertEqual(draft.waterTemperature, 26.0)
        XCTAssertEqual(draft.lightBrightness, 80)
        XCTAssertEqual(draft.ledTint, .aqua)
        XCTAssertTrue(draft.aerator)
        XCTAssertTrue(draft.filter)
        XCTAssertTrue(draft.livePlants)
        XCTAssertFalse(draft.heater)
        XCTAssertTrue(draft.maintenanceDates.isEmpty)
        XCTAssertNil(draft.backdropPhotoData)
        XCTAssertFalse(draft.hasPhotoBackdrop)
        XCTAssertEqual(draft.maxFishCount, 12)
        XCTAssertEqual(draft.loadRatio, 8.0 / 12.0, accuracy: 0.0001)
        XCTAssertEqual(draft.equipmentText, "打氣石、過濾器、水草")

        let report = EcologyEngine.report(for: draft)
        XCTAssertTrue(report.isBalanced)
        XCTAssertEqual(report.score, 87)
        XCTAssertEqual(report.stars, 2, "預設值故意留一點進步空間：少養兩隻就能拿三星")
    }

    func testDraftEquipmentText() {
        XCTAssertEqual(AquariumDraft(aerator: false, filter: false, livePlants: false, heater: false).equipmentText, "無")
        XCTAssertEqual(AquariumDraft(aerator: true, filter: false, livePlants: false, heater: true).equipmentText, "打氣石、加熱棒")
        XCTAssertEqual(AquariumDraft(aerator: false, filter: true, livePlants: true, heater: false).equipmentText, "過濾器、水草")
    }

    // MARK: - 元件檢核清單（對照題目要求）

    func testSwiftUIComponentChecklistCoversEveryRequiredComponent() {
        XCTAssertEqual(
            ComponentCatalog.swiftUI.map(\.name),
            ["TextField", "Slider", "Toggle（Switch）", "Picker", "DatePicker", "MultiDatePicker", "Stepper", "TextEditor", "contextMenu", "alert", "PhotoPicker", "ColorPicker"]
        )
    }

    func testUIKitComponentChecklistCoversEveryRequiredComponent() {
        XCTAssertEqual(
            ComponentCatalog.uiKit.map(\.name),
            ["UIButton", "UITextField", "UISlider", "UISwitch", "UISegmentedControl", "UIDatePicker", "UITextView", "UIStepper", "UIAlertController", "Pull Down Button", "Pop Up Button"]
        )
    }

    func testComponentCountsMatchTheArticleRequirements() {
        XCTAssertEqual(ComponentCatalog.swiftUI.count, 12)
        XCTAssertEqual(ComponentCatalog.uiKit.count, 11)
        XCTAssertEqual(ComponentCatalog.swiftUI.count, ComponentCatalog.swiftUIRequiredCount)
        XCTAssertEqual(ComponentCatalog.uiKit.count, ComponentCatalog.uiKitRequiredCount)
    }

    func testChecklistItemsAreWellFormed() {
        let all = ComponentCatalog.swiftUI + ComponentCatalog.uiKit
        XCTAssertEqual(all.count, 23)
        XCTAssertEqual(Set(all.map(\.id)).count, all.count)
        for item in all {
            XCTAssertFalse(item.usage.isEmpty, "\(item.name) 應該說明用在哪裡")
        }
    }
}
