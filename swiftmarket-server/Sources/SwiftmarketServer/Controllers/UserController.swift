import Fluent
import Vapor

struct UserController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let users = routes.grouped("users")

        users.get(use: self.list)
        users.post(use: self.create)
        users.group(":id") { user in
            user.get(use: self.details)
            user.get("listings", use: self.listings)
        }
    }

    @Sendable
    func list(req: Request) async throws -> [UserResponse] {
        return try await User.query(on: req.db).all().map { try UserResponse.init(user: $0) }
    }

    @Sendable
    func create(req: Request) async throws -> Response {
        try CreateUserRequest.validate(content: req)
        let userReq = try req.content.decode(CreateUserRequest.self)

        let user = User(
            username: userReq.username,
            email: userReq.email,
            createdAt: Date()
        )

        try await user.save(on: req.db)

        let response = Response(status: .created)
        try response.content.encode(UserResponse(user: user))
        return response
    }

    @Sendable
    func details(req: Request) async throws -> UserResponse {
        guard let user = try await User.find(req.parameters.get("id"), on: req.db) else {
            throw Abort(.notFound)
        }

        return try UserResponse.init(user: user)
    }

    @Sendable
    func listings(req: Request) async throws -> [ListingResponse] {
        guard let user = try await User.find(req.parameters.get("id"), on: req.db) else {
            throw Abort(.notFound)
        }

        return try await user.$listings.query(on: req.db)
            .with(\.$seller)
            .all()
            .map { try ListingResponse(listing: $0) }
    }
}
