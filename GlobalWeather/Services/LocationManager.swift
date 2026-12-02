import Foundation
import CoreLocation
import Combine

struct WeatherCoordinates: Equatable {
    let latitude: Double
    let longitude: Double
}

@MainActor
final class LocationManager: NSObject,
                             ObservableObject,
                             CLLocationManagerDelegate {

    private let manager = CLLocationManager()

    @Published var coordinates: WeatherCoordinates?
    @Published var errorMessage: String?
    @Published var isLocating = false

    private var timeoutTask: Task<Void, Never>?
    private var requestStarted = false

    override init() {
        super.init()

        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    // MARK: - Запит геолокації

    func requestLocation() {

        guard !isLocating else { return }

        coordinates = nil
        errorMessage = nil
        isLocating = true
        requestStarted = false

        print("Початок визначення геолокації")

        startTimeout()
        checkAuthorization()
    }

    // MARK: - Перевірка дозволу

    private func checkAuthorization() {

        guard isLocating else { return }

        switch manager.authorizationStatus {

        case .notDetermined:

            print("Запит дозволу")
            manager.requestWhenInUseAuthorization()

        case .authorizedWhenInUse, .authorizedAlways:

            guard !requestStarted else { return }

            requestStarted = true

            print("Дозвіл отримано")
            manager.startUpdatingLocation()

        case .denied, .restricted:

            errorMessage = "Доступ до геолокації заборонено."
            finishLocation()

        @unknown default:

            errorMessage = "Невідомий статус геолокації."
            finishLocation()
        }
    }

    // MARK: - Обмеження часу очікування

    private func startTimeout() {

        timeoutTask?.cancel()

        timeoutTask = Task { [weak self] in

            do {
                try await Task.sleep(
                    nanoseconds: 30_000_000_000
                )
            } catch {
                return
            }

            guard let self = self,
                  self.isLocating else {
                return
            }

            self.errorMessage = """
            Не вдалося отримати геолокацію.
            Перевірте налаштування та спробуйте ще раз.
            """

            self.finishLocation()

            print("Час очікування вичерпано")
        }
    }

    // MARK: - Завершення визначення

    private func finishLocation() {

        manager.stopUpdatingLocation()

        timeoutTask?.cancel()
        timeoutTask = nil

        requestStarted = false
        isLocating = false
    }

    // MARK: - Зміна дозволу

    nonisolated func locationManagerDidChangeAuthorization(
        _ manager: CLLocationManager
    ) {

        Task { @MainActor in
            self.checkAuthorization()
        }
    }

    // MARK: - Отримання координат

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {

        guard let location = locations.last,
              location.horizontalAccuracy >= 0 else {
            return
        }

        let latitude = location.coordinate.latitude
        let longitude = location.coordinate.longitude

        Task { @MainActor in

            guard self.isLocating else { return }

            print("Latitude: \(latitude)")
            print("Longitude: \(longitude)")

            self.finishLocation()
            self.errorMessage = nil

            self.coordinates = WeatherCoordinates(
                latitude: latitude,
                longitude: longitude
            )
        }
    }

    // MARK: - Обробка помилок

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didFailWithError error: Error
    ) {

        let message = error.localizedDescription

        if let locationError = error as? CLError,
           locationError.code == .locationUnknown {
            print("Очікуємо координати...")
                        return
                    }

                    Task { @MainActor in

                        guard self.isLocating else { return }

                        print("Location error: \(message)")

                        self.errorMessage =
                            "Не вдалося визначити геолокацію."

                        self.finishLocation()
                    }
                }
            }
