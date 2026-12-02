import Foundation

// MARK: - Погодні іконки

extension WeatherCondition {

    var symbolName: String {
        switch String(icon.prefix(2)) {
        case "01":
            return icon.hasSuffix("n")
                ? "moon.stars.fill"
                : "sun.max.fill"
        case "02":
            return icon.hasSuffix("n")
                ? "cloud.moon.fill"
                : "cloud.sun.fill"
        case "03", "04":
            return "cloud.fill"
        case "09":
            return "cloud.heavyrain.fill"
        case "10":
            return "cloud.rain.fill"
        case "11":
            return "cloud.bolt.rain.fill"
        case "13":
            return "cloud.snow.fill"
        case "50":
            return "cloud.fog.fill"
        default:
            return "cloud.fill"
        }
    }
}

// MARK: - Форматування дати

enum WeatherFormatter {

    static func temperature(_ value: Double) -> String {
        "\(Int(value.rounded()))°"
    }

    static func date(
        _ date: Date,
        format: String,
        timezone: Int
    ) -> String {

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "uk_UA")
        formatter.timeZone = TimeZone(
            secondsFromGMT: timezone
        )
        formatter.dateFormat = format

        return formatter.string(from: date)
    }
}

// MARK: - Денний прогноз

struct DailyWeather: Identifiable {
    let date: Date
    let minTemp: Double
    let maxTemp: Double
    let symbolName: String

    var id: Date {
        date
    }
}

func makeDailyForecast(
    from forecast: [ForecastItem],
    timezone: Int
) -> [DailyWeather] {

    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(
        secondsFromGMT: timezone
    ) ?? .gmt

    let today = calendar.startOfDay(for: Date())

    let grouped = Dictionary(grouping: forecast) {
        calendar.startOfDay(for: $0.date)
    }

    return grouped.keys.sorted()
        .filter { $0 > today }
        .prefix(5)
        .compactMap { day in

            guard let items = grouped[day],
                  let minTemp = items.map({
                      $0.main.tempMin
                  }).min(),
                  let maxTemp = items.map({
                      $0.main.tempMax
                  }).max()
            else {
                return nil
            }

            let midday = items.min {
                abs(calendar.component(
                    .hour, from: $0.date
                ) - 12)
                <
                abs(calendar.component(
                    .hour, from: $1.date
                ) - 12)
            }

            return DailyWeather(
                date: day,
                minTemp: minTemp,
                maxTemp: maxTemp,
                symbolName: midday?.weather.first?
                    .symbolName ?? "cloud.fill"
            )
        }
}
