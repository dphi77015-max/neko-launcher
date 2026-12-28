import Foundation

/// Messages exchanged between Witch and its JIT helper extension.
///
/// The host encodes a `NekoJITRequest` as JSON into the first
/// `NSExtensionItem.userInfo` value; the helper returns a
/// `NekoJITResponse` the same way. Pairing data never appears in logs.
struct NekoJITRequest: Codable, Sendable {
    static let itemKey = "neko-jit-request"

    enum Operation: String, Codable, Sendable {
        case prepare
        case enable
        case resetDDI
    }

    let operation: Operation
    let targetPID: Int32?
    let pairingData: Data?
    let scriptBase64: String?
    let forceScript: Bool?
    /// The RemotePairing port this boot is advertising. nil uses StikJIT's default.
    let rsdPort: UInt16?

    static func prepare(pairingData: Data, rsdPort: UInt16? = nil) -> NekoJITRequest {
        NekoJITRequest(operation: .prepare, targetPID: nil, pairingData: pairingData,
                        scriptBase64: nil, forceScript: nil, rsdPort: rsdPort)
    }

    static func enable(targetPID: Int32, pairingData: Data, scriptBase64: String,
                       forceScript: Bool, rsdPort: UInt16? = nil) -> NekoJITRequest {
        NekoJITRequest(operation: .enable, targetPID: targetPID, pairingData: pairingData,
                        scriptBase64: scriptBase64, forceScript: forceScript, rsdPort: rsdPort)
    }

    static var resetDDI: NekoJITRequest {
        NekoJITRequest(operation: .resetDDI, targetPID: nil, pairingData: nil,
                        scriptBase64: nil, forceScript: nil, rsdPort: nil)
    }
}

struct NekoJITResponse: Codable, Sendable {
    static let itemKey = "neko-jit-response"

    let success: Bool
    let message: String
    let txmPresent: Bool?
}
