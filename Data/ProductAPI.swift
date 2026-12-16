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

        let data = try await fetchData(from: url)
        do {
            return try JSONDecoder().decode(ProductResponse.self, from: data).products
        } catch {
            throw ProductAPIError.invalidResponse
        }
    }

    func fetchData(from url: URL) async throws -> Data {
        let (data, response) = try await session.data(for: URLRequest(url: url))

        guard let response = response as? HTTPURLResponse else {
            throw ProductAPIError.invalidResponse
        }
        guard (200..<300).contains(response.statusCode) else {
            throw ProductAPIError.httpStatus(response.statusCode)
        }

        return data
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
