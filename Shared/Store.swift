import Foundation
import BrimCore

enum Store {
    static let group = "group.com.bsavyanov.brim"

    static var file: LogFile {
        let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
            ?? URL.documentsDirectory
        return LogFile(url: folder.appending(path: "log.json"))
    }

    static func isDark(_ appearance: Appearance, at date: Date) -> Bool {
        switch appearance {
        case .auto: Sun.isDark(date)
        case .light: false
        case .dark: true
        }
    }
}
