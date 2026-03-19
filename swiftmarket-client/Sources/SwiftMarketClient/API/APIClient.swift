import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

struct APIClient {
    let baseURL: String = "http://localhost:8080"

    private var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let str = try container.decode(String.self)
            if let date = ISO8601DateFormatter.withFractionalSeconds.date(from: str) {
                return date
            }
            if let date = ISO8601DateFormatter.withoutFractionalSeconds.date(from: str) {
                return date
            }
            throw DecodingError.dataCorruptedError(
                in: container, debugDescription: "Invalid date: \(str)")
        }
        return d
    }

    private var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }

    // MARK: - Generic helpers

    private func get<T: Decodable>(path: String) async throws -> T {
        let url = URL(string: "\(baseURL)\(path)")!
        let (data, response) = try await performRequest(URLRequest(url: url))
        try checkResponse(response, data: data)
        return try decodeResponse(data)
    }

    private func post<B: Encodable, T: Decodable>(path: String, body: B) async throws -> T {
        var request = URLRequest(url: URL(string: "\(baseURL)\(path)")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        let (data, response) = try await performRequest(request)
        try checkResponse(response, data: data)
        return try decodeResponse(data)
    }

    private func put<T: Decodable>(path: String) async throws -> T {
        var request = URLRequest(url: URL(string: "\(baseURL)\(path)")!)
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let (data, response) = try await performRequest(request)
        try checkResponse(response, data: data)
        return try decodeResponse(data)
    }

    private func delete<T: Decodable>(path: String) async throws -> T {
        var request = URLRequest(url: URL(string: "\(baseURL)\(path)")!)
        request.httpMethod = "DELETE"
        let (data, response) = try await performRequest(request)
        try checkResponse(response, data: data)
        return try decodeResponse(data)
    }

    private func performRequest(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await URLSession.shared.data(for: request)
        } catch {
            throw APIError.connectionFailed
        }
    }

    private func checkResponse(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { return }
        switch http.statusCode {
        case 200..<300:
            return
        case 404:
            let msg = parseServerReason(data) ?? "Not found."
            throw APIError.notFound(msg)
        case 409:
            let msg = parseServerReason(data) ?? "Conflict."
            throw APIError.conflict(msg)
        case 422:
            let msg = parseServerReason(data) ?? "Validation failed."
            throw APIError.validationFailed(msg)
        default:
            let msg = parseServerReason(data) ?? "Server error (HTTP \(http.statusCode))."
            throw APIError.serverError(msg)
        }
    }

    private func parseServerReason(_ data: Data) -> String? {
        try? decoder.decode(ServerError.self, from: data).reason
    }

    private func decodeResponse<T: Decodable>(_ data: Data) throws -> T {
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }

    // MARK: - Users

    func createUser(_ body: CreateUserRequest) async throws -> UserResponse {
        try await post(path: "/users", body: body)
    }

    func getUsers() async throws -> [UserResponse] {
        try await get(path: "/users")
    }

    func getUser(id: UUID) async throws -> UserResponse {
        try await get(path: "/users/\(id)")
    }

    func getUserListings(userID: UUID) async throws -> [ListingResponse] {
        try await get(path: "/users/\(userID)/listings")
    }

    // MARK: - Listings

    func createListing(_ body: CreateListingRequest) async throws -> ListingResponse {
        try await post(path: "/listings", body: body)
    }

    func getListings(page: Int = 1, category: String? = nil, query: String? = nil) async throws
        -> PagedListingResponse
    {
        var components = URLComponents(string: "\(baseURL)/listings")!
        var queryItems: [URLQueryItem] = [.init(name: "page", value: "\(page)")]
        if let category { queryItems.append(.init(name: "category", value: category)) }
        if let query { queryItems.append(.init(name: "q", value: query)) }
        components.queryItems = queryItems

        let (data, response) = try await performRequest(URLRequest(url: components.url!))
        try checkResponse(response, data: data)
        return try decodeResponse(data)
    }

    func getListing(id: UUID) async throws -> ListingResponse {
        try await get(path: "/listings/\(id)")
    }

    func deleteListing(id: UUID) async throws -> DeleteResponse {
        try await delete(path: "/listings/\(id)")
    }
}

extension ISO8601DateFormatter {
    static let withFractionalSeconds: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    static let withoutFractionalSeconds: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()
}
