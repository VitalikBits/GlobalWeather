import Foundation

enum CitySearchService {

    static func search(
        query: String
    ) async throws -> [CitySuggestion] {

        var components = URLComponents(
            string: "https://geocoding-api.open-meteo.com/v1/search"
        )

        components?.queryItems = [
            URLQueryItem(
                name: "name",
                value: query
            ),
            URLQueryItem(
                name: "count",
                value: "100"
            ),
            URLQueryItem(
                name: "language",
                value: "uk"
            ),
            URLQueryItem(
                name: "format",
                value: "json"
            )
        ]

        guard let url = components?.url else {
            throw URLError(.badURL)
        }

        let (data, response) =
            try await URLSession.shared.data(from: url)

        guard let httpResponse =
                response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {

            throw URLError(.badServerResponse)
        }

        let result = try JSONDecoder().decode(
            CitySearchResponse.self,
            from: data
        )

        return (result.results ?? []).filter {
            $0.featureCode?.hasPrefix("P") == true
        }
    }
}
