struct HourForecast: Identifiable {
    var hour: String
    var symbol: String
    var temperature: Int

    var id: String { hour }
}
