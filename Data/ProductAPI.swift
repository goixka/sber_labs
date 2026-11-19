import Foundation

struct ProductAPI: Sendable {
    private let session = URLSession(configuration: .ephemeral)

    func loadProducts() async throws -> (orange: [Product], green: [Product]) {
        async let orange = fetchProducts(category: "beauty")
        async let green = fetchProducts(category: "groceries")
        return try await (orange, green)
    }

    private func fetchProducts(category: String) async throws -> [Product] {
        guard let url = URL(string: "https://dummyjson.com/products/category/\(category)") else {
            throw ProductAPIError.invalidURL
        }

        let request = URLRequest(url: url)
        let (data, response) = try await session.data(for: request)

        guard let response = response as? HTTPURLResponse else {
            throw ProductAPIError.invalidResponse
        }
        guard (200..<300).contains(response.statusCode) else {
            throw ProductAPIError.httpStatus(response.statusCode)
        }

        do {
            return try JSONDecoder().decode(ProductResponse.self, from: data).products
        } catch {
            throw ProductAPIError.invalidResponse
        }
    }
}

private enum ProductAPIError: LocalizedError {
    case invalidURL
    case httpStatus(Int)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Неверный адрес каталога."
        case .httpStatus(let code):
            return "Сервер вернул ошибку HTTP \(code)."
        case .invalidResponse:
            return "Не удалось прочитать ответ сервера."
        }
    }
}
