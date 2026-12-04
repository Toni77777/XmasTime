/// Works out which overlay windows to create, close, or move to match the current screens.
enum OverlayPlan {
    struct Changes: Equatable {
        var add: [ScreenGeometry]
        var remove: [UInt32]
        var update: [ScreenGeometry]
    }

    /// `add` and `update` keep the order of `current`; `remove` is sorted by display ID.
    static func changes(existing: [UInt32: ScreenGeometry], current: [ScreenGeometry]) -> Changes {
        var changes = Changes(add: [], remove: [], update: [])
        current.forEach { geometry in
            switch existing[geometry.displayID] {
            case nil: changes.add.append(geometry)
            case geometry: break
            default: changes.update.append(geometry)
            }
        }
        let currentIDs = Set(current.map(\.displayID))
        changes.remove = existing.keys.filter { !currentIDs.contains($0) }.sorted()
        return changes
    }
}
