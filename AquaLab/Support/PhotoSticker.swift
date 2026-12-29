import UIKit

/// 背景照片的圖片處理：把 PhotosPicker 選到的照片縮成小圖，準備貼在魚缸玻璃後面並存進水族館。
enum PhotoSticker {
    /// 最長邊縮到 256 px，魚缸背景與水族館縮圖都夠清楚，又不會把 UserDefaults 撐大。
    static let maxPixelSize: CGFloat = 256
    static let jpegQuality: CGFloat = 0.75

    /// 解碼 → 縮圖 → 壓縮。有透明背景的圖用 PNG 保留透明，其餘照片用 JPEG 縮小體積。
    static func prepare(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let small = resized(image, maxPixel: maxPixelSize)
        if hasAlpha(image) {
            return small.pngData() ?? small.jpegData(compressionQuality: jpegQuality)
        }
        return small.jpegData(compressionQuality: jpegQuality) ?? small.pngData()
    }

    /// 等比例縮到最長邊不超過 `maxPixel`；原本就比較小的圖不會被放大。
    static func resized(_ image: UIImage, maxPixel: CGFloat) -> UIImage {
        let pixelSize = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        guard pixelSize.width > 0, pixelSize.height > 0, maxPixel > 0 else { return image }

        let ratio = min(1, maxPixel / max(pixelSize.width, pixelSize.height))
        let target = CGSize(
            width: max(1, (pixelSize.width * ratio).rounded()),
            height: max(1, (pixelSize.height * ratio).rounded())
        )
        guard target != pixelSize else { return image }

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = !hasAlpha(image)
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    private static func hasAlpha(_ image: UIImage) -> Bool {
        guard let alphaInfo = image.cgImage?.alphaInfo else { return false }
        switch alphaInfo {
        case .first, .last, .premultipliedFirst, .premultipliedLast, .alphaOnly:
            return true
        default:
            return false
        }
    }
}
