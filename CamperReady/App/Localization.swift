import Foundation

/// German source keys, English fallback. The arguments are values, never lookup keys.
/// Split the template before inserting any user text so a name containing %@ stays literal.
func L(_ key: String, _ arguments: CustomStringConvertible...) -> String {
    let translation = Bundle.main.localizedString(forKey: key, value: nil, table: nil)
    guard !arguments.isEmpty else { return translation }
    let parts = translation.components(separatedBy: "%@")
    guard parts.count == arguments.count + 1 else { return translation }
    return zip(arguments, parts.dropFirst()).reduce(parts[0]) { $0 + $1.0.description + $1.1 }
}
