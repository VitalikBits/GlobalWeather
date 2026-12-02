import Foundation

// MARK: - Помилки API

enum WeatherError: LocalizedError {
    case invalidURL
    case invalidResponse
    case invalidAPIKey
    case cityNotFound
    case tooManyRequests
    case serverError(Int)
    case decodingError
    case networkError

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Некоректна адреса запиту."
        case .invalidResponse:
            return "Некоректна відповідь сервера."
        case .invalidAPIKey:
            return "Некоректний або неактивний API-ключ."
        case .cityNotFound:
            return "Місто не знайдено."
        case .tooManyRequests:
            return "Перевищено ліміт запитів."
        case .serverError(let code):
            return "Помилка сервера: \(code)."
        case .decodingError:
            return "Не вдалося обробити дані погоди."
        case .networkError:
            return "Перевірте підключення до інтернету."
        }
    }
}

// MARK: - Тип пошуку погоди

enum WeatherLocation: Sendable {
    case city(String)
    case coordinates(latitude: Double, longitude: Double)
}

// MARK: - Мережевий сервіс

final class WeatherService {

    func fetchCurrentWeather(
        location: WeatherLocation
    ) async throws -> CurrentWeather {

        try await request(
            endpoint: "weather",
            location: location
        )
    }

    func fetchForecast(
        location: WeatherLocation
    ) async throws -> ForecastResponse {

        try await request(
            endpoint: "forecast",
            location: location
        )
    }

    // MARK: - Універсальний запит

    private func request<T: Decodable>(
        endpoint: String,
        location: WeatherLocation
    ) async throws -> T {

        var components = URLComponents(
            string: "\(APIConfig.baseURL)/\(endpoint)"
        )

        var queryItems = [
            URLQueryItem(
                name: "appid",
                value: APIConfig.apiKey
            ),
            URLQueryItem(
                name: "units",
                value: "metric"
            ),
            URLQueryItem(
                name: "lang",
                value: "uk"
            )
        ]

        switch location {

        case .city(let name):

            queryItems.append(
                URLQueryItem(
                    name: "q",
                    value: name
                )
            )

        case .coordinates(let latitude, let longitude):

            queryItems.append(
                URLQueryItem(
                    name: "lat",
                    value: String(latitude)
                )
            )

            queryItems.append(
                URLQueryItem(
                    name: "lon",
                    value: String(longitude)
                )
            )
        }

        components?.queryItems = queryItems

        guard let url = components?.url else {
            throw WeatherError.invalidURL
        }

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await URLSession.shared
                .data(from: url)
        } catch {
            throw WeatherError.networkError
        }

        guard let httpResponse =
                response as? HTTPURLResponse else {

            throw WeatherError.invalidResponse
        }

        switch httpResponse.statusCode {

        case 200...299:
            break

        case 401:
            throw WeatherError.invalidAPIKey

        case 404:
            throw WeatherError.cityNotFound

        case 429:
            throw WeatherError.tooManyRequests

        default:
            throw WeatherError.serverError(
                httpResponse.statusCode
            )
        }

        do {
            return try JSONDecoder().decode(
                T.self,
                from: data
            )
        } catch {
            throw WeatherError.decodingError
        }
    }
}
