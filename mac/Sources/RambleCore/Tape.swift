import Foundation

/// A WAV file written as the sound arrives. If Ramble stops part way, what is there can still be read.
public final class Tape {
    public let file: URL
    public private(set) var bytes = 0
    private let handle: FileHandle

    public init(file: URL) throws {
        self.file = file
        try Sound(samples: Data()).wav.write(to: file) // the sizes are filled in by close
        handle = try FileHandle(forWritingTo: file)
        try handle.seekToEnd()
    }

    public var seconds: Double { Double(bytes) / 32000 }

    /// 16 kHz, 16-bit, mono samples.
    public func add(_ samples: Data) throws {
        try handle.write(contentsOf: samples)
        bytes += samples.count
    }

    public func close() {
        for (at, size) in [(4, 36 + bytes), (40, bytes)] {
            try? handle.seek(toOffset: UInt64(at))
            try? handle.write(contentsOf: Data((0..<4).map { UInt8(truncatingIfNeeded: size >> (8 * $0)) }))
        }
        try? handle.close()
    }

    /// The loudest sample, 0 to 32767.
    public static func peak(_ samples: Data) -> Int {
        samples.withUnsafeBytes { raw in
            stride(from: 0, to: raw.count - 1, by: 2).reduce(0) {
                max($0, min(32767, abs(Int(Int16(littleEndian: raw.loadUnaligned(fromByteOffset: $1, as: Int16.self))))))
            }
        }
    }
}
