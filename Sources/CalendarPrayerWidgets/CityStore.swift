import Foundation

/// Offline search over the bundled city list, built by scripts/update-cities.py.
final class CityStore: Sendable {
  static let shared = CityStore()

  private let bytes: [UInt8]
  /// Start of each line, plus the end of the file. Lines are sorted by population.
  private let lineStarts: [Int]

  private init() {
    // The installed app keeps the list in its own resources; tests use the package's bundle.
    let url =
      Bundle.main.url(forResource: "cities", withExtension: "tsv")
      ?? Bundle.module.url(forResource: "cities", withExtension: "tsv")
    let data = url.flatMap { try? Data(contentsOf: $0) } ?? Data()
    bytes = [UInt8](data)
    var starts = [0]
    bytes.withUnsafeBufferPointer { buffer in
      for index in buffer.indices where buffer[index] == UInt8(ascii: "\n") {
        starts.append(index + 1)
      }
    }
    lineStarts = starts
  }

  var all: [City] { (0..<lineStarts.count - 1).compactMap(city(at:)) }

  /// Places where every typed word starts a word of the name, region or country.
  /// Exact names come first, then larger places.
  func search(_ query: String, limit: Int = 30) -> [City] {
    let folded = Self.fold(query)
    guard !folded.isEmpty else { return [] }
    let words = folded.split(separator: " ").map { Array(" \($0)".utf8) }
    let exactName = Array("| \(folded) |".utf8)

    var exact: [Int] = []
    var partial: [Int] = []
    for line in 0..<lineStarts.count - 1 {
      if Task.isCancelled { return [] }
      guard words.allSatisfy({ contains($0, inLine: line) }) else { continue }
      if contains(exactName, inLine: line) {
        exact.append(line)
        if exact.count == limit { break }
      } else if partial.count < limit {
        partial.append(line)
      }
    }
    return (exact + partial).prefix(limit).compactMap(city(at:))
  }

  /// The largest city in the Mac's time zone, or else in its region.
  func guess(timeZoneID: String, regionCode: String?) -> City {
    first(withField: "\t\(timeZoneID)\t")
      ?? regionCode.flatMap { first(withField: "\t\($0)\t") }
      ?? .mecca
  }

  /// Lowercase, without accents or punctuation. Must match `fold` in update-cities.py.
  static func fold(_ text: String) -> String {
    var result = String.UnicodeScalarView()
    for scalar in text.decomposedStringWithCompatibilityMapping.lowercased().unicodeScalars {
      switch scalar.properties.generalCategory {
      case .nonspacingMark: continue
      case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
        .decimalNumber, .letterNumber, .otherNumber:
        switch scalar {
        case "ة": result.append("ه")
        case "ى": result.append("ي")
        default: result.append(scalar)
        }
      default: result.append(" ")
      }
    }
    return String(result).split(separator: " ").joined(separator: " ")
  }

  private func first(withField field: String) -> City? {
    let needle = Array(field.utf8)
    return (0..<lineStarts.count - 1).first { contains(needle, inLine: $0) }.flatMap(city(at:))
  }

  private func contains(_ needle: [UInt8], inLine line: Int) -> Bool {
    let start = lineStarts[line]
    return bytes.withUnsafeBytes { buffer in
      memmem(
        buffer.baseAddress! + start, lineStarts[line + 1] - start, needle, needle.count) != nil
    }
  }

  private func city(at line: Int) -> City? {
    let text = String(decoding: bytes[lineStarts[line]..<lineStarts[line + 1]], as: UTF8.self)
    let fields = text.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
    guard fields.count == 8, let id = Int(fields[0]), let latitude = Double(fields[4]),
      let longitude = Double(fields[5])
    else { return nil }
    return City(
      id: id, name: fields[1], region: fields[2], countryCode: fields[3],
      latitude: latitude, longitude: longitude, timeZoneID: fields[6])
  }
}
