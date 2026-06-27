#if compiler(>=6.2) && $Lifetimes
#if os(Linux)

import XCTest

#if SYSTEM_PACKAGE
    @testable import SystemPackage
#else
    import System
#endif

func requestBytes(_ request: consuming RawIORequest) -> [UInt8] {
    return withUnsafePointer(to: request.rawValue) {
        let requestBuf = UnsafeBufferPointer(start: $0, count: 1)
        let rawBytes = UnsafeRawBufferPointer(requestBuf)
        return .init(rawBytes)
    }
}

// This test suite compares various IORequests bit-for-bit to IORequests
// that were generated with liburing or manually written out,
// which are known to work correctly.
final class IORequestTests: XCTestCase {
    func testNop() {
        let req = IORing.Request.nop().makeRawRequest(
            pathBuffers: PendingPathBuffers(reservedCapacity: 0))
        let sourceBytes = requestBytes(req)
        // convenient property of nop: it's all zeros!
        // for some unknown reason, liburing sets the fd field to -1.
        // we're not trying to be bug-compatible with it, so 0 *should* work.
        XCTAssertEqual(sourceBytes, .init(repeating: 0, count: 64))
    }

    func testMultishotPollAdd() {
        let request = IORing.Request.pollAdd(
            FileDescriptor(rawValue: 7),
            pollEvents: [.pollIn, .pollOut],
            isMultiShot: true,
            context: 42
        ).makeRawRequest(pathBuffers: PendingPathBuffers(reservedCapacity: 0))

        XCTAssertEqual(request.operation, .pollAdd)
        XCTAssertEqual(request.fileDescriptor.rawValue, 7)
        XCTAssertEqual(request.rawValue.poll32_events, 0x0005)
        XCTAssertEqual(request.rawValue.len, 1)
        XCTAssertEqual(request.rawValue.user_data, 42)
    }
}
#endif // os(Linux)
#endif // compiler(>=6.2) && $Lifetimes
