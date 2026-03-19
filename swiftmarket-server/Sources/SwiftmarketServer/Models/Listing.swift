import Fluent
import Foundation
import Vapor

enum ListingCategory: String, Codable {
    case electronics, clothing, furniture, other
}

/// Property wrappers interact poorly with `Sendable` checking, causing a warning for the `@ID` property
/// It is recommended you write your model with sendability checking on and then suppress the warning
/// afterwards with `@unchecked Sendable`.
final class Listing: Model, Content, @unchecked Sendable {
    static let schema = "listings"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "title")
    var title: String

    @Field(key: "description")
    var description: String

    @Field(key: "Price")
    var Price: Double

    @Enum(key: "category")
    var category: ListingCategory

    @Parent(key: "seller_id")
    var seller: User

    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?

    init() {}

    init(
        id: UUID? = nil, title: String, description: String, price: Double,
        category: ListingCategory, sellerID: User.IDValue, createdAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.Price = price
        self.category = category
        self.$seller.id = sellerID
        self.createdAt = createdAt
    }
}
