import Foundation

// MARK: - Поточна погода

struct CurrentWeather: Codable {
    let name: String
    let main: MainWeather
    let weather: [WeatherCondition]
    let wind: Wind
    let sys: WeatherSystem
    let timezone: Int
}

// MARK: - Температура та вологість

struct MainWeather: Codable {
    let temp: Double
    let feelsLike: Double
    let tempMin: Double
    let tempMax: Double
    let pressure: Int
    let humidity: Int

    enum CodingKeys: String, CodingKey {
        case temp
        case feelsLike = "feels_like"
        case tempMin = "temp_min"
        case tempMax = "temp_max"
        case pressure
        case humidity
    }
}

// MARK: - Погодні умови

struct WeatherCondition: Codable {
    let id: Int
    let main: String
    let description: String
    let icon: String
}

// MARK: - Вітер

struct Wind: Codable {
    let speed: Double
    let deg: Int
}

// MARK: - Інформація про країну

struct WeatherSystem: Codable {
    let country: String?
    let sunrise: Int
    let sunset: Int
}

// MARK: - Прогноз погоди

struct ForecastResponse: Codable {
    let list: [ForecastItem]
    let city: ForecastCity
}

struct ForecastItem: Codable, Identifiable {
    let dt: Int
    let main: MainWeather
    let weather: [WeatherCondition]
    let wind: Wind
    let dtTxt: String

    var id: Int {
        dt
    }

    var date: Date {
        Date(timeIntervalSince1970: TimeInterval(dt))
    }

    enum CodingKeys: String, CodingKey {
        case dt
        case main
        case weather
        case wind
        case dtTxt = "dt_txt"
    }
}

struct ForecastCity: Codable {
    let name: String
    let country: String
    let timezone: Int
}
