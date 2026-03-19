import ArgumentParser
import Foundation

struct ListingsCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "listings",
    abstract: "Browse listings"
  )

  @Option(name: .long, help: "Page number")
  var page: Int = 1

  @Option(name: .long, help: "Filter by category")
  var category: String?

  @Option(name: .long, help: "Search query")
  var query: String?

  func run() async throws {
    let api = APIClient()
    do {
      let result = try await api.getListings(page: page, category: category, query: query)
      let items = result.items

      if items.isEmpty {
        print("No listings found.")
        return
      }

      if category != nil || query != nil {
        print("Listings (\(result.totalCount) results)")
      } else {
        print("Listings (page \(result.page)/\(result.totalPages) — \(result.totalCount) results)")
      }

      print(separator)
      print("\("ID".pad(38))\("Title".pad(19))\("Price".pad(10))\("Category".pad(14))Seller")

      for item in items {
        print("\("\(item.id)".pad(38))\(item.title.pad(19))\(formatPrice(item.price).pad(10))\(item.category.pad(14))\(item.seller.username)")
      }

      if category == nil, query == nil, result.page < result.totalPages {
        print(separator)
        print("Next page: swiftmarket listings --page \(result.page + 1)")
      }
    } catch {
      handleAPIError(error)
      throw ExitCode.failure
    }
  }
}

struct ListingCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "listing",
    abstract: "Show listing details"
  )

  @Argument(help: "Listing ID")
  var id: String

  func run() async throws {
    guard let uuid = UUID(uuidString: id) else {
      printError("Invalid UUID.")
      throw ExitCode.failure
    }
    let api = APIClient()
    do {
      let listing = try await api.getListing(id: uuid)
      print(listing.title)
      print(String(repeating: "─", count: 40))
      print("Price:       \(formatPrice(listing.price))")
      print("Category:    \(listing.category)")
      print("Description: \(listing.description)")
      print("Seller:      \(listing.seller.username) (\(listing.seller.email))")
      print("Posted:      \(formatDate(listing.createdAt))")
    } catch {
      handleAPIError(error)
      throw ExitCode.failure
    }
  }
}

struct PostCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "post",
    abstract: "Create a new listing"
  )

  @Option(name: .long, help: "Listing title")
  var title: String

  @Option(name: .long, help: "Description")
  var desc: String

  @Option(name: .long, help: "Price")
  var price: Double

  @Option(name: .long, help: "Category")
  var category: String

  @Option(name: .long, help: "Seller user ID")
  var seller: String

  func run() async throws {
    guard let sellerID = UUID(uuidString: seller) else {
      printError("Invalid seller UUID.")
      throw ExitCode.failure
    }
    let api = APIClient()
    do {
      let listing = try await api.createListing(CreateListingRequest(
        title: title,
        description: desc,
        price: price,
        category: category,
        sellerID: sellerID
      ))
      print("Listing created successfully.")
      print("ID:          \(listing.id)")
      print("Title:       \(listing.title)")
      print("Price:       \(formatPrice(listing.price))")
      print("Category:    \(listing.category)")
    } catch {
      handleAPIError(error)
      throw ExitCode.failure
    }
  }
}

struct DeleteCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "delete",
    abstract: "Delete a listing"
  )

  @Argument(help: "Listing ID")
  var id: String

  func run() async throws {
    guard let uuid = UUID(uuidString: id) else {
      printError("Invalid UUID.")
      throw ExitCode.failure
    }
    let api = APIClient()
    do {
      let listing = try await api.getListing(id: uuid)
      _ = try await api.deleteListing(id: uuid)
      print("Listing \"\(listing.title)\" deleted.")
    } catch {
      handleAPIError(error)
      throw ExitCode.failure
    }
  }
}

struct UserListingsCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "user-listings",
    abstract: "List all listings by a user"
  )

  @Argument(help: "User ID")
  var userID: String

  func run() async throws {
    guard let uuid = UUID(uuidString: userID) else {
      printError("Invalid UUID.")
      throw ExitCode.failure
    }
    let api = APIClient()
    do {
      let user = try await api.getUser(id: uuid)
      let listings = try await api.getUserListings(userID: uuid)
      print("Listings by \(user.username) (\(listings.count))")
      print(separator)
      print("\("ID".pad(38))\("Title".pad(19))\("Price".pad(10))Category")
      for item in listings {
        print("\("\(item.id)".pad(38))\(item.title.pad(19))\(formatPrice(item.price).pad(10))\(item.category)")
      }
    } catch {
      handleAPIError(error)
      throw ExitCode.failure
    }
  }
}
