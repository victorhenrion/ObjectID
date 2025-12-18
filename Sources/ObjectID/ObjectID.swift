import Atomics
import Foundation

/// A struct to represent the BSON ObjectID type.
public struct ObjectID: Equatable, Hashable, CustomStringConvertible {
    fileprivate static let LENGTH = 12

    fileprivate static let extJSONTypeWrapperKeys: [String] = ["$oid"]

    /// This `BSONObjectID`'s data represented as a `String`.
    public var string: String { self.oid.reduce("") { $0 + String(format: "%02x", $1) } }

    public var description: String { self.string }

    /// The timestamp portion of this `BSONObjectID` represented as a `Date`.
    public var timestamp: Date {
        var value = Int()
        _ = withUnsafeMutableBytes(of: &value) {
            self.oid[0..<4].reversed().copyBytes(to: $0)
        }
        return Date(timeIntervalSince1970: TimeInterval(value))
    }

    /// ObjectID Bytes
    fileprivate let oid: [UInt8]

    fileprivate static let generator = ObjectIDGenerator()

    /// Initializes a new `BSONObjectID`.
    public init() {
        self.oid = Self.generator.generate()
    }

    /// Initializes a new `BSONObjectID`.
    fileprivate init(_ bytes: [UInt8]) {
        precondition(
            bytes.count == ObjectID.LENGTH,
            "BSONObjectIDs must be \(ObjectID.LENGTH) bytes long, got \(bytes.count)"
        )
        self.oid = bytes
    }

    /// Initializes an `BSONObjectID` from the provided hex `String`.
    /// - Throws:
    ///   - `BSONError.InvalidArgumentError` if string passed is not a valid BSONObjectID
    public init(_ hex: String) throws {
        guard hex.utf8.count == (ObjectID.LENGTH * 2) else {
            throw Error.invalidHexString(
                "Cannot create ObjectId from \(hex). Length must be \(ObjectID.LENGTH * 2)")
        }
        var data = [UInt8](repeating: 0, count: 12)
        for i in 0..<ObjectID.LENGTH {
            let j = hex.index(hex.startIndex, offsetBy: i * 2)
            let k = hex.index(j, offsetBy: 2)
            let bytes = hex[j..<k]
            guard let num = UInt8(bytes, radix: 16) else {
                throw Error.invalidHexString(
                    "Invalid hexadecimal character \(bytes)")
            }
            data[i] = num
        }
        self = ObjectID(data)
    }

    enum Error: LocalizedError {
        case invalidHexString(String)

        var errorDescription: String? {
            switch self {
            case .invalidHexString(let message): message
            }
        }
    }
}

/// A class responsible for generating ObjectIDs for a given instance of this library
/// An ObjectID consists of a random number for this process, a timestamp, and a counter
private final class ObjectIDGenerator {
    /// Random value is 5 bytes of the ObjectID
    private let randomNumber: [UInt8]

    /// Increment counter is only 3 bytes of the ObjectID
    fileprivate let counter: ManagedAtomic<UInt32>

    private static let COUNTER_MAX: UInt32 = 0xFF_FFFF
    private static let RANDOM_MAX: UInt64 = 0xFF_FFFF_FFFF

    fileprivate init() {
        // 5 bytes of a random number
        self.randomNumber = [UInt8](
            withUnsafeBytes(
                of: UInt64.random(in: 0...ObjectIDGenerator.RANDOM_MAX), [UInt8].init
            )[0..<5])
        // 3 byte counter started randomly per process
        self.counter = ManagedAtomic(
            UInt32.random(in: 0...ObjectIDGenerator.COUNTER_MAX))
    }

    fileprivate func generate() -> [UInt8] {
        // roll over the *backing* value when it hits 0x1_000_000 (one past 24 bits).
        _ = self.counter.compareExchange(
            expected: ObjectIDGenerator.COUNTER_MAX &+ 1,
            desired: 0,
            ordering: .relaxed
        )

        // fetch current timestamp
        let timestamp = UInt32(Date().timeIntervalSince1970)

        // Atomically increment and get the incremented value.
        let incremented = self.counter.wrappingIncrementThenLoad(ordering: .relaxed)

        // Use only the lower 24 bits of the counter.
        let c24 = incremented & 0x00FF_FFFF

        var buffer = [UInt8]()
        buffer.reserveCapacity(ObjectID.LENGTH)
        buffer += withUnsafeBytes(of: timestamp.bigEndian, [UInt8].init)
        buffer += self.randomNumber
        buffer += withUnsafeBytes(of: c24.bigEndian, [UInt8].init)[1..<4]  // bottom 3 bytes
        return buffer
    }
}
