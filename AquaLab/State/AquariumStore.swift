import Foundation
import Observation

/// 「我的水族館」：已創建魚缸魚缸的持久化儲存（UserDefaults）。
@Observable
final class AquariumStore {
    private(set) var records: [AquariumRecord] = []

    /// 最多保留 30 座魚缸。
    static let maxRecords = 30
    static let defaultStorageKey = "aqualab.aquariums.v1"

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let storageKey: String

    init(defaults: UserDefaults = .standard, storageKey: String = AquariumStore.defaultStorageKey) {
        self.defaults = defaults
        self.storageKey = storageKey
        load()
    }

    /// 已創建魚缸的魚缸數。
    var totalTanks: Int { records.count }

    /// 累計養了幾尾魚。
    var totalFish: Int {
        records.reduce(0) { $0 + $1.fishCount }
    }

    /// 三星魚缸的數量。
    var threeStarTanks: Int {
        records.filter { $0.stars == 3 }.count
    }

    /// 再加一座魚缸（最新的放最前面），回傳更新後的累計創建魚缸數。
    @discardableResult
    func add(_ record: AquariumRecord) -> Int {
        records.insert(record, at: 0)
        if records.count > Self.maxRecords {
            records = Array(records.prefix(Self.maxRecords))
        }
        save()
        return totalTanks
    }

    func remove(id: UUID) {
        records.removeAll { $0.id == id }
        save()
    }

    func clear() {
        records = []
        save()
    }

    private func load() {
        guard let data = defaults.data(forKey: storageKey) else {
            records = []
            return
        }
        do {
            records = try JSONDecoder().decode([AquariumRecord].self, from: data)
        } catch {
            // 資料壞掉（例如改版格式不相容）就當作空水族館，不要讓 App 閃退。
            records = []
        }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(records)
            defaults.set(data, forKey: storageKey)
        } catch {
            // 編碼失敗時保留記憶體中的資料即可。
        }
    }
}
