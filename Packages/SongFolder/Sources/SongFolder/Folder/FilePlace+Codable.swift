/// Stores a place as its path.
extension FilePlace: Codable {
    /// Reads a stored path.
    ///
    /// - Throws: The error of the decoder, also if the path names no file.
    public init(from decoder: any Decoder) throws {
        let container: any SingleValueDecodingContainer = try decoder.singleValueContainer()
        guard let place: Self = .init(path: try container.decode(String.self)) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "A file has no name.")
        }
        self = place
    }

    /// Stores the path.
    public func encode(to encoder: any Encoder) throws {
        var container: any SingleValueEncodingContainer = encoder.singleValueContainer()
        try container.encode(path)
    }
}
