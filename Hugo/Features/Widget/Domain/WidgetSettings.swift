import Foundation
import SwiftData

/// The settings the home screen widget needs, copied into the App Group so the widget can read them.
nonisolated struct WidgetSettings: Codable, Equatable, Sendable {
    /// `UserDefaultsKeys.publisherStatus`, so `PublisherStatus.status(for:)` finds the Monthly goal.
    var publisherStatusID: String
    /// The Buffer hours the Overview adds to the goal: 0 when its switch is off.
    var bufferHours: Int
    /// "major.minor.patch" of the schema of the app build that wrote this.
    var storeSchemaVersion: String
    /// `UserDefaultsKeys.usesSecretAccent`: whether the widget draws its accent in `SecretColor`.
    var usesSecretAccent: Bool = false

    init(
        publisherStatusID: String, bufferHours: Int, storeSchemaVersion: String, usesSecretAccent: Bool = false
    ) {
        self.publisherStatusID = publisherStatusID
        self.bufferHours = bufferHours
        self.storeSchemaVersion = storeSchemaVersion
        self.usesSecretAccent = usesSecretAccent
    }

    /// Settings written before `usesSecretAccent` existed decode with it off.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        publisherStatusID = try container.decode(String.self, forKey: .publisherStatusID)
        bufferHours = try container.decode(Int.self, forKey: .bufferHours)
        storeSchemaVersion = try container.decode(String.self, forKey: .storeSchemaVersion)
        usesSecretAccent = try container.decodeIfPresent(Bool.self, forKey: .usesSecretAccent) ?? false
    }

    /// Reads the standard keys the Overview and the accent read.
    static func current(defaults: UserDefaults) -> WidgetSettings {
        let includeBuffer = defaults.bool(forKey: UserDefaultsKeys.bufferInOverview)
        return WidgetSettings(
            publisherStatusID: defaults.string(forKey: UserDefaultsKeys.publisherStatus) ?? "",
            bufferHours: includeBuffer ? defaults.integer(forKey: UserDefaultsKeys.plannerExtraHours) : 0,
            storeSchemaVersion: schemaVersionString(),
            usesSecretAccent: defaults.bool(forKey: UserDefaultsKeys.usesSecretAccent)
        )
    }

    /// The version of the schema this build uses.
    static func schemaVersionString() -> String {
        let version = CurrentSchema.versionIdentifier
        return "\(version.major).\(version.minor).\(version.patch)"
    }
}
