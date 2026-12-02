import SwiftUI

enum WeatherTheme {

    static func colors(for icon: String?) -> [Color] {

        guard let icon = icon else {
            return [
                Color(red: 0.06, green: 0.15, blue: 0.30),
                Color(red: 0.20, green: 0.43, blue: 0.65)
            ]
        }

        switch String(icon.prefix(2)) {

        // Сонячна погода
        case "01":

            if icon.hasSuffix("n") {
                return [
                    Color(red: 0.03, green: 0.05, blue: 0.15),
                    Color(red: 0.19, green: 0.22, blue: 0.40)
                ]
            }

            return [
                Color(red: 0.09, green: 0.43, blue: 0.78),
                Color(red: 0.40, green: 0.75, blue: 0.93)
            ]

        // Мінлива хмарність
        case "02":

            if icon.hasSuffix("n") {
                return [
                    Color(red: 0.05, green: 0.09, blue: 0.20),
                    Color(red: 0.25, green: 0.31, blue: 0.45)
                ]
            }

            return [
                Color(red: 0.18, green: 0.40, blue: 0.65),
                Color(red: 0.45, green: 0.65, blue: 0.82)
            ]

        // Хмарно
        case "03", "04":

            return [
                Color(red: 0.22, green: 0.29, blue: 0.34),
                Color(red: 0.42, green: 0.49, blue: 0.56)
            ]

        // Дощ
        case "09", "10":

            return [
                Color(red: 0.10, green: 0.17, blue: 0.25),
                Color(red: 0.29, green: 0.40, blue: 0.49)
            ]

        // Гроза
        case "11":

            return [
                Color(red: 0.13, green: 0.11, blue: 0.21),
                Color(red: 0.32, green: 0.28, blue: 0.40)
            ]

        // Сніг
        case "13":

            return [
                Color(red: 0.27, green: 0.39, blue: 0.51),
                Color(red: 0.43, green: 0.57, blue: 0.67)
            ]

        // Туман
        case "50":

            return [
                Color(red: 0.30, green: 0.34, blue: 0.40),
                Color(red: 0.48, green: 0.53, blue: 0.58)
            ]

        default:

            return [
                Color.blue,
                Color.cyan
            ]
        }
    }
}
