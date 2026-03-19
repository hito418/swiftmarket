import Fluent
import Vapor

struct ListingController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let listings = routes.grouped("listings")

        listings.get(use: self.list)
        listings.post(use: self.create)
        listings.group(":id") { listing in
            listing.get(use: self.details)
            listing.delete(use: self.delete)
        }
    }

    @Sendable
    func list(req: Request) async throws -> PagedListingResponse {
        let query = Listing.query(on: req.db)

        if let category: String = try? req.query.get(at: "category"),
           let value = ListingCategory(rawValue: category) {
            query.filter(\.$category == value)
        }

        if let q: String = try? req.query.get(at: "q") {
            query.group(.or) { group in
                group.filter(\.$title ~~ q)
                group.filter(\.$description ~~ q)
            }
        }

        let page = try await query
            .with(\.$seller)
            .paginate(for: req)

        let items = try page.items.map { try ListingResponse(listing: $0) }

        return PagedListingResponse(
            items: items,
            page: page.metadata.page,
            totalPages: page.metadata.pageCount,
            totalCount: page.metadata.total
        )
    }

    @Sendable
    func create(req: Request) async throws -> Response {
        try CreateListingRequest.validate(content: req)
        let dto = try req.content.decode(CreateListingRequest.self)

        guard let category = ListingCategory(rawValue: dto.category) else {
            throw Abort(.badRequest, reason: "Invalid category")
        }

        let listing = Listing()
        listing.title = dto.title
        listing.description = dto.description
        listing.Price = dto.price
        listing.category = category
        listing.$seller.id = dto.sellerID

        try await listing.save(on: req.db)
        try await listing.$seller.load(on: req.db)

        let response = Response(status: .created)
        try response.content.encode(ListingResponse(listing: listing))
        return response
    }

    @Sendable
    func details(req: Request) async throws -> ListingResponse {
        guard let listing = try await Listing.query(on: req.db)
            .with(\.$seller)
            .filter(\.$id == req.parameters.get("id", as: UUID.self) ?? UUID())
            .first()
        else {
            throw Abort(.notFound)
        }

        return try ListingResponse(listing: listing)
    }

    @Sendable
    func delete(req: Request) async throws -> DeleteResponse {
        guard let listing = try await Listing.find(req.parameters.get("id"), on: req.db) else {
            throw Abort(.notFound)
        }

        let id = listing.id!
        try await listing.delete(on: req.db)
        return DeleteResponse(id: id)
    }
}
