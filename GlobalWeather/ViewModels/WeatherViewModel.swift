import Foundation
import Combine

@MainActor
final class WeatherViewModel: ObservableObject {

    @Published var cityName = "Lviv"
    @Published var selectedCity: CitySuggestion?
    @Published var currentWeather: CurrentWeather?
    @Published var forecast: [ForecastItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let weatherService = WeatherService()

    func loadWeather(
        location: WeatherLocation? = nil,
        citySuggestion: CitySuggestion? = nil
    ) async {

        guard !isLoading else { return }

        let selectedLocation: WeatherLocation

        if let location = location {

            selectedLocation = location

        } else {

            let city = cityName.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            guard !city.isEmpty else {
                errorMessage = "Введіть назву міста."
                return
            }

            selectedLocation = .city(city)
        }

        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {

            async let weatherRequest =
                weatherService.fetchCurrentWeather(
                    location: selectedLocation
                )

            async let forecastRequest =
                weatherService.fetchForecast(
                    location: selectedLocation
                )

            let (weather, forecastResponse) =
                try await (weatherRequest, forecastRequest)

            currentWeather = weather
            forecast = forecastResponse.list
            selectedCity = citySuggestion

            if case .coordinates = selectedLocation {
                cityName = citySuggestion?.name ?? weather.name
            }

        } catch {

            currentWeather = nil
            forecast = []
            errorMessage = error.localizedDescription
        }
    }
}
