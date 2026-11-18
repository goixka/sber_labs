struct Product: Codable, Sendable {
    let id: Int
    let title: String
    let price: Double
}

struct ProductResponse: Codable {
    let products: [Product]
}
