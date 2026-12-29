import AVFoundation

/// 播放 App 內建的短音效（Kenney Interface Sounds，CC0）。
@MainActor
final class SoundPlayer {
    static let shared = SoundPlayer()

    enum Effect: String, CaseIterable {
        case tap
        case toggle
        case tick
        case bubble
        case splash
        case feed
        case success
        case error
        case pick
    }

    /// 由設計頁的喇叭按鈕控制（存在 @AppStorage）。
    var isEnabled = true

    private var players: [Effect: AVAudioPlayer] = [:]

    private init() {}

    /// 預先載入所有音效，第一次播放才不會延遲。
    func preload() {
        for effect in Effect.allCases {
            _ = player(for: effect)
        }
    }

    func play(_ effect: Effect) {
        guard isEnabled, let player = player(for: effect) else { return }
        if player.isPlaying {
            player.stop()
        }
        player.currentTime = 0
        player.play()
    }

    private func player(for effect: Effect) -> AVAudioPlayer? {
        if let existing = players[effect] {
            return existing
        }
        guard let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav"),
              let player = try? AVAudioPlayer(contentsOf: url) else {
            return nil
        }
        player.prepareToPlay()
        players[effect] = player
        return player
    }
}
