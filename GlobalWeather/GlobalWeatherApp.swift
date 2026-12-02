import SwiftUI
import SwiftData

@main
struct GlobalWeatherApp: App {

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: FavoriteCity.self)
    }
}
