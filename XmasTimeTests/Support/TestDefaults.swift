import Foundation

/// An empty defaults suite named after the calling test and file; `remove()` deletes it.
struct TestDefaults {
    let name: String
    let defaults: UserDefaults

    init(_ function: String = #function, file: String = #fileID) {
        let allowed = CharacterSet.letters.union(.decimalDigits).union(CharacterSet(charactersIn: "."))
        name = String(String.UnicodeScalarView("\(file).\(function)".unicodeScalars.map {
            allowed.contains($0) ? $0 : "_"
        }))
        defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
    }

    func remove() {
        defaults.removePersistentDomain(forName: name)
    }
}
