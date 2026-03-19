import ArgumentParser
import Foundation

struct CreateUserCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "create-user",
        abstract: "Create a new user"
    )

    @Option(name: .long, help: "Username")
    var username: String

    @Option(name: .long, help: "Email address")
    var email: String

    func run() async throws {
        let api = APIClient()
        do {
            let user = try await api.createUser(CreateUserRequest(username: username, email: email))
            print("User created successfully.")
            print("ID:       \(user.id)")
            print("Username: \(user.username)")
            print("Email:    \(user.email)")
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct UsersCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "users",
        abstract: "List all users"
    )

    func run() async throws {
        let api = APIClient()
        do {
            let users = try await api.getUsers()
            print("Users (\(users.count))")
            print(separator)
            print("\("ID".pad(38))\("Username".pad(11))Email")
            for user in users {
                print("\("\(user.id)".pad(38))\(user.username.pad(11))\(user.email)")
            }
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}

struct UserCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "user",
        abstract: "Show user details"
    )

    @Argument(help: "User ID")
    var id: String

    func run() async throws {
        guard let uuid = UUID(uuidString: id) else {
            printError("Invalid UUID.")
            throw ExitCode.failure
        }
        let api = APIClient()
        do {
            let user = try await api.getUser(id: uuid)
            print(user.username)
            print("Email:        \(user.email)")
            print("Member since: \(formatDate(user.createdAt))")
        } catch {
            handleAPIError(error)
            throw ExitCode.failure
        }
    }
}
