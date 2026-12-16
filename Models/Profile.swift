struct Profile: Codable, Equatable {
    var firstName = ""
    var lastName = ""
    var phone = ""
    var notes = ""
    var emoji = ["🐱", "🦊", "🐼", "🐨", "🐸", "🐯", "🐧", "🦁"].randomElement() ?? "🙂"
}
