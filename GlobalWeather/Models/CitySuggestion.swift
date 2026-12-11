import Foundation

struct CitySuggestion: Decodable, Identifiable, Sendable {

    let id: Int
    let name: String
    let latitude: Double
    let longitude: Double
    let country: String?
    let countryCode: String?
    let admin1: String?
    let admin2: String?
    let featureCode: String?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case latitude
        case longitude
        case country
        case countryCode = "country_code"
        case admin1
        case admin2
        case featureCode = "feature_code"
    }

    var subtitle: String {
        [admin2, admin1, country]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
}

struct CitySearchResponse: Decodable {
    let results: [CitySuggestion]?
}
