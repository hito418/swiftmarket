import Fluent

struct CreateListing: AsyncMigration {
    func prepare(on database: any Database) async throws {
        let listingCategory = try await database.enum("listing_category").case("electronics").case(
            "clothing"
        ).case("furniture").case("other").create()
        try await database.schema("listings")
            .id()
            .field("title", .string, .required)
            .field("description", .string, .required)
            .field("price", .double, .required)
            .field("category", listingCategory, .required)
            .field("seller_id", .uuid, .required, .references("users", "id", onDelete: .cascade))
            .field("created_at", .time, .required)
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema("users").delete()
    }
}
