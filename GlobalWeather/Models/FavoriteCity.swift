import Foundation
import SwiftData

@Model
final class FavoriteCity {

    @Attribute(.unique)
    var key: String

    var name: String
    var country: String
    var dateAdded: Date

    init(name: String, country: String) {
        self.name = name
        self.country = country
        self.dateAdded = Date()
        self.key = Self.makeKey(
            name: name,
            country: country
        )
    }

    static func makeKey(
        name: String,
        country: String
    ) -> String {
        "\(name.lowercased()),\(country.lowercased())"
    }

    var searchQuery: String {
        country.isEmpty ? name : "\(name),\(country)"
    }
}
