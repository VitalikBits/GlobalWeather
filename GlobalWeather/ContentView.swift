import SwiftUI
import SwiftData

struct ContentView: View {

    @StateObject private var viewModel = WeatherViewModel()
    @StateObject private var locationManager = LocationManager()
    @FocusState private var isSearchFocused: Bool

    @State private var citySuggestions: [CitySuggestion] = []

    @State private var isSearchingCities = false

    @State private var citySearchError: String?

    @State private var loadedQuery = ""

    private var suggestionQuery: String {
        isSearchFocused
            ? viewModel.cityName.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            : ""
    }
    
    @Environment(\.modelContext)
    private var modelContext

    @Query(sort: \FavoriteCity.name)
    private var favoriteCities: [FavoriteCity]

    @State private var showFavorites = false
    @State private var showFavoriteError = false
    
    var body: some View {
        ZStack {

            // MARK: - Фон

            LinearGradient(
                colors: WeatherTheme.colors(
                    for: viewModel.currentWeather?.weather.first?.icon
                ),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .animation(
                .easeInOut(duration: 0.8),
                value: viewModel.currentWeather?.weather.first?.icon
            )
            ScrollView {
                VStack(spacing: 20) {

                    searchBar

                    citySuggestionsView
                    
                    if let error = locationManager.errorMessage {

                        Text(error)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(
                                Color.red.opacity(0.3),
                                in: RoundedRectangle(cornerRadius: 16)
                            )
                    }
                    
                    favoriteToolbar
                    
                    if viewModel.isLoading {
                        ProgressView("Завантаження...")
                            .padding()
                    }

                    if let error = viewModel.errorMessage {
                        Text(error)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .padding()
                            .background(
                                Color.red.opacity(0.3),
                                in: RoundedRectangle(
                                    cornerRadius: 16
                                )
                            )
                    }

                    if let weather = viewModel.currentWeather {

                        currentWeatherView(weather)

                        hourlyForecast(
                            timezone: weather.timezone
                        )

                        dailyForecast(
                            timezone: weather.timezone
                        )

                        weatherDetails(weather)
                    }
                }
                .padding()
            }
            .scrollIndicators(.hidden)
        }
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showFavorites) {

            FavoriteCitiesView { city in

                viewModel.cityName = city
                searchWeather()
            }
        }
        .alert(
            "Помилка збереження",
            isPresented: $showFavoriteError
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Не вдалося оновити список улюблених міст.")
        }
        
        .onChange(of: locationManager.coordinates) { _, coordinates in

            guard let coordinates = coordinates else {
                return
            }

            Task {

                await viewModel.loadWeather(
                    location: .coordinates(
                        latitude: coordinates.latitude,
                        longitude: coordinates.longitude
                    )
                )
            }
        }
        .task {
            await viewModel.loadWeather()
        }
        .task(id: suggestionQuery) {
            await loadCitySuggestions(
                query: suggestionQuery
            )
        }
    }

    // MARK: - Улюблені міста

    private var favoriteToolbar: some View {

        HStack {

            if let weather = viewModel.currentWeather {

                Button {

                    toggleFavorite(weather)

                } label: {

                    HStack(spacing: 8) {

                        Image(
                            systemName: isFavorite(weather)
                                ? "heart.fill"
                                : "heart"
                        )
                        .foregroundStyle(
                            isFavorite(weather)
                                ? Color.red
                                : Color.white
                        )

                        Text(
                            isFavorite(weather)
                                ? "Збережено"
                                : "Зберегти"
                        )
                    }
                }
            }

            Spacer()
            
            Button {

                isSearchFocused = false
                locationManager.requestLocation()

            } label: {

                if locationManager.isLocating {

                    ProgressView()

                } else {

                    Label(
                        "Моя локація",
                        systemImage: "location.fill"
                    )
                }
            }
            Button {

                showFavorites = true

            } label: {

                Label(
                    "Улюблені",
                    systemImage: "list.bullet"
                )
            }
        }
        .font(.subheadline)
        .padding(.horizontal, 5)
        .disabled(
            viewModel.isLoading || locationManager.isLocating
        )
    }

    // MARK: - Перевірка наявності міста

    private func isFavorite(
        _ weather: CurrentWeather
    ) -> Bool {

        let key = FavoriteCity.makeKey(
            name: weather.name,
            country: weather.sys.country ?? ""
        )

        return favoriteCities.contains {
            $0.key == key
        }
    }

    // MARK: - Додавання або видалення

    private func toggleFavorite(
        _ weather: CurrentWeather
    ) {

        let key = FavoriteCity.makeKey(
            name: weather.name,
            country: weather.sys.country ?? ""
        )

        if let existingCity = favoriteCities.first(
            where: { $0.key == key }
        ) {

            modelContext.delete(existingCity)

        } else {

            let newCity = FavoriteCity(
                name: weather.name,
                country: weather.sys.country ?? ""
            )

            modelContext.insert(newCity)
        }

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            showFavoriteError = true
        }
    }
    
    // MARK: - Пошук міста

    private var searchBar: some View {

        HStack(spacing: 12) {

            Image(systemName: "magnifyingglass")

            TextField(
                "Введіть назву міста",
                text: $viewModel.cityName
            )
            .focused($isSearchFocused)
            .submitLabel(.search)
            .autocorrectionDisabled()
            .onSubmit {
                isSearchFocused = true
            }

            if !viewModel.cityName.isEmpty {

                Button {
                    viewModel.cityName = ""
                    isSearchFocused = true
                } label: {

                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(
                            .white.opacity(0.7)
                        )
                }
            }
        }
        .disabled(
            viewModel.isLoading ||
            locationManager.isLocating
        )
        .padding()
        .background(
            Color.white.opacity(0.15),
            in: RoundedRectangle(cornerRadius: 16)
        )
    }
    
    private func searchWeather() {
        isSearchFocused = false

        Task {
            await viewModel.loadWeather()
        }
    }
    
    // MARK: - Список результатів пошуку

    @ViewBuilder
    private var citySuggestionsView: some View {

        if isSearchFocused && suggestionQuery.count >= 2 {

            VStack(alignment: .leading, spacing: 10) {

                Text("РЕЗУЛЬТАТИ ПОШУКУ")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))

                if isSearchingCities ||
                    loadedQuery != suggestionQuery {

                    HStack {
                        Spacer()
                        ProgressView("Пошук міст...")
                        Spacer()
                    }
                    .padding()

                } else if let error = citySearchError {

                    Text(error)
                        .font(.subheadline)
                        .padding(.vertical, 10)

                } else if citySuggestions.isEmpty {

                    Text("Міста не знайдено")
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.vertical, 10)

                } else {

                    ScrollView {

                        LazyVStack(spacing: 0) {

                            ForEach(citySuggestions) { city in

                                Button {

                                    selectCity(city)

                                } label: {

                                    HStack(spacing: 12) {

                                        Image(systemName: "mappin.circle.fill")
                                            .font(.title2)
                                            .foregroundStyle(.cyan)

                                        VStack(
                                            alignment: .leading,
                                            spacing: 5
                                        ) {

                                            Text(city.name)
                                                .font(.headline)

                                            Text(city.subtitle)
                                                .font(.caption)
                                                .foregroundStyle(
                                                    .white.opacity(0.7)
                                                )
                                        }

                                        Spacer()

                                        Image(systemName: "chevron.right")
                                            .font(.caption)
                                    }
                                    .frame(minHeight: 64)
                                    .padding(.vertical, 3)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                if city.id != citySuggestions.last?.id {
                                    Divider()
                                }
                            }
                        }
                    }
                    .frame(
                        height: min(
                            CGFloat(citySuggestions.count) * 71,
                            260
                        )
                    )
                    .scrollDismissesKeyboard(.never)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color.white.opacity(0.15),
                in: RoundedRectangle(cornerRadius: 16)
            )
        }
    }
    
    // MARK: - Завантаження підказок

    @MainActor
    private func loadCitySuggestions(
        query: String
    ) async {

        guard !Task.isCancelled else {
            return
        }

        citySuggestions = []
        citySearchError = nil
        loadedQuery = query

        guard query.count >= 2 else {
            isSearchingCities = false
            return
        }

        isSearchingCities = true

        do {

            // Затримка 400 мілісекунд
            try await Task.sleep(
                nanoseconds: 400_000_000
            )

            let results = try await CitySearchService.search(
                query: query
            )

            try Task.checkCancellation()

            guard query == suggestionQuery else {
                return
            }

            citySuggestions = results
            isSearchingCities = false

        } catch {

            guard !Task.isCancelled,
                  query == suggestionQuery else {
                return
            }

            citySearchError =
                "Не вдалося завантажити список міст."

            isSearchingCities = false
        }
    }

    // MARK: - Вибір міста

    private func selectCity(
        _ city: CitySuggestion
    ) {

        isSearchFocused = false
        viewModel.cityName = city.name
        citySuggestions = []

        Task {

            await viewModel.loadWeather(
                location: .coordinates(
                    latitude: city.latitude,
                    longitude: city.longitude
                ),
                citySuggestion: city
            )
        }
    }
    
    // MARK: - Поточна погода

    private func currentWeatherView(
        _ weather: CurrentWeather
    ) -> some View {

        VStack(spacing: 8) {

            Text(
                (viewModel.selectedCity?.name ?? weather.name) +
                (
                    (viewModel.selectedCity?.countryCode ??
                     weather.sys.country)
                        .map { ", \($0)" } ?? ""
                )
            )
            
            .font(.largeTitle)
            .fontWeight(.medium)

            Image(
                systemName: weather.weather.first?
                    .symbolName ?? "cloud.fill"
            )
            .symbolRenderingMode(.multicolor)
            .font(.system(size: 75))
            .padding(.vertical, 5)

            Text(
                WeatherFormatter.temperature(
                    weather.main.temp
                ) + "C"
            )
            .font(.system(size: 85, weight: .thin))

            Text(
                weather.weather.first?.description ?? ""
            )
            .font(.title2)
            Text(
                "Відчувається як " +
                WeatherFormatter.temperature(
                    weather.main.feelsLike
                )
            )
            .foregroundStyle(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
    }

    // MARK: - Погодинний прогноз

    private func hourlyForecast(
        timezone: Int
    ) -> some View {

        weatherCard(
            "ПРОГНОЗ НА 24 ГОДИНИ",
            icon: "clock"
        ) {
            ScrollView(.horizontal, showsIndicators: false) {

                HStack(spacing: 24) {

                    ForEach(viewModel.forecast.prefix(8)) { item in

                        VStack(spacing: 12) {

                            Text(
                                WeatherFormatter.date(
                                    item.date,
                                    format: "HH:mm",
                                    timezone: timezone
                                )
                            )
                            .font(.subheadline)

                            Image(
                                systemName: item.weather.first?
                                    .symbolName ?? "cloud.fill"
                            )
                            .symbolRenderingMode(.multicolor)
                            .font(.system(size: 28))
                            .frame(height: 35)

                            Text(
                                WeatherFormatter.temperature(
                                    item.main.temp
                                )
                            )
                            .font(.title3)
                            .fontWeight(.medium)
                        }
                        .frame(minWidth: 48)
                    }
                }
                .padding(.vertical, 5)
            }
        }
    }

    // MARK: - Прогноз на 5 днів

    private func dailyForecast(
        timezone: Int
    ) -> some View {

        let days = makeDailyForecast(
            from: viewModel.forecast,
            timezone: timezone
        )

        return weatherCard(
            "ПРОГНОЗ НА 5 ДНІВ",
            icon: "calendar"
        ) {

            ForEach(days) { day in

                HStack {

                    Text(
                        WeatherFormatter.date(
                            day.date,
                            format: "EEEE",
                            timezone: timezone
                        )
                        .capitalized
                    )
                    .fontWeight(.medium)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )

                    Image(systemName: day.symbolName)
                        .symbolRenderingMode(.multicolor)
                        .font(.title2)
                        .frame(width: 40)

                    Text(
                        WeatherFormatter.temperature(
                            day.minTemp
                        )
                    )
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(width: 45)

                    Text(
                        WeatherFormatter.temperature(
                            day.maxTemp
                        )
                    )
                    .frame(width: 45)
                }
                .padding(.vertical, 5)

                if day.id != days.last?.id {
                    Divider()
                }
            }
        }
    }

    // MARK: - Додаткова інформація

    private func weatherDetails(
        _ weather: CurrentWeather
    ) -> some View {

        LazyVGrid(
            columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ],
            spacing: 15
        ) {

            detailCard(
                title: "ВОЛОГІСТЬ",
                value: "\(weather.main.humidity)%",
                icon: "humidity.fill"
            )
            detailCard(
                            title: "ВІТЕР",
                            value: String(
                                format: "%.1f м/с",
                                weather.wind.speed
                            ),
                            icon: "wind"
                        )

                        detailCard(
                            title: "ТИСК",
                            value: "\(weather.main.pressure) гПа",
                            icon: "gauge"
                        )

                        detailCard(
                            title: "ВІДЧУВАЄТЬСЯ",
                            value: WeatherFormatter.temperature(
                                weather.main.feelsLike
                            ),
                            icon: "thermometer.medium"
                        )
                    }
                }

                // MARK: - Картка інформації

                private func detailCard(
                    title: String,
                    value: String,
                    icon: String
                ) -> some View {

                    VStack(alignment: .leading, spacing: 15) {

                        Label(title, systemImage: icon)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))

                        Text(value)
                            .font(.title2)
                            .fontWeight(.medium)
                    }
                    .frame(
                        maxWidth: .infinity,
                        minHeight: 85,
                        alignment: .leading
                    )
                    .padding()
                    .background(
                        Color.white.opacity(0.15),
                        in: RoundedRectangle(cornerRadius: 20)
                    )
                }

                // MARK: - Універсальна картка

                private func weatherCard<Content: View>(
                    _ title: String,
                    icon: String,
                    @ViewBuilder content: () -> Content
                ) -> some View {

                    VStack(alignment: .leading, spacing: 12) {

                        Label(title, systemImage: icon)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))

                        Divider()

                        content()
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        Color.white.opacity(0.15),
                        in: RoundedRectangle(cornerRadius: 20)
                    )
                }
            }

#Preview {
    ContentView()
        .modelContainer(
            for: FavoriteCity.self,
            inMemory: true
        )
}
