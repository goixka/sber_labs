struct Product: Codable, Sendable {
    let id: Int
    let title: String
    let price: Double
    let thumbnail: String?
}

struct ProductResponse: Codable {
    let products: [Product]
}
