import Foundation

func handleAPIError(_ error: Error) {
  if let apiErr = error as? APIError {
    printError(apiErr.message)
  } else {
    printError(error.localizedDescription)
  }
}

func printError(_ message: String) {
  let stderr = FileHandle.standardError
  stderr.write(Data("Error: \(message)\n".utf8))
}

func formatPrice(_ price: Double) -> String {
  String(format: "%.2f€", price)
}

func formatDate(_ date: Date?) -> String {
  guard let date else { return "N/A" }
  let formatter = DateFormatter()
  formatter.dateFormat = "yyyy-MM-dd"
  return formatter.string(from: date)
}

let separator = String(repeating: "─", count: 65)

extension String {
  func pad(_ length: Int) -> String {
    padding(toLength: length, withPad: " ", startingAt: 0)
  }
}
