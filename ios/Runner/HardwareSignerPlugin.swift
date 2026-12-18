import Flutter
import LocalAuthentication
import Security
import UIKit

public class HardwareSignerPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.tursinalabs.kelola/hardware_signer",
      binaryMessenger: registrar.messenger()
    )
    let instance = HardwareSignerPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "generateKey":
      guard let alias = args?["alias"] as? String else {
        result(FlutterError(code: "bad_args", message: "alias required", details: nil))
        return
      }
      do {
        result(try generateKey(alias: alias))
      } catch {
        result(FlutterError(code: "generate_failed", message: error.localizedDescription, details: nil))
      }
    case "sign":
      guard let alias = args?["alias"] as? String,
            let data = args?["data"] as? FlutterStandardTypedData else {
        result(FlutterError(code: "bad_args", message: "alias and data required", details: nil))
        return
      }
      do {
        result(try sign(alias: alias, data: data.data))
      } catch {
        result(signError(error))
      }
    case "confirmPresence":
      let given = args?["reason"] as? String ?? ""
      let reason = given.isEmpty ? "Confirm destructive action" : given
      confirmPresence(reason: reason, result: result)
    case "keyExists":
      guard let alias = args?["alias"] as? String else {
        result(FlutterError(code: "bad_args", message: "alias required", details: nil))
        return
      }
      result(loadKey(alias: alias) != nil)
    case "keyPresence":
      guard let alias = args?["alias"] as? String else {
        result(FlutterError(code: "bad_args", message: "alias required", details: nil))
        return
      }
      // M60.1. Without signing (which would prompt) the Secure Enclave cannot
      // say whether .biometryCurrentSet invalidated the key, so this reports
      // present or missing; an invalidated key surfaces on its first sign.
      result(loadKey(alias: alias) == nil ? "missing" : "present")
    case "deleteKey":
      guard let alias = args?["alias"] as? String else {
        result(FlutterError(code: "bad_args", message: "alias required", details: nil))
        return
      }
      deleteKey(alias: alias)
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private var presencePending = false

  /// Destructive actions and TOFU pinning. Same contract as Android: nil on
  /// success, auth_failed on cancel or failure, busy while a prompt is open.
  /// A new LAContext each call, so an earlier unlock is never reused.
  /// Biometrics only, with no passcode button, to match Android's
  /// BIOMETRIC_STRONG and the key's .biometryCurrentSet policy.
  private func confirmPresence(reason: String, result: @escaping FlutterResult) {
    if presencePending {
      result(FlutterError(code: "busy", message: "another prompt is open", details: nil))
      return
    }
    let context = LAContext()
    context.touchIDAuthenticationAllowableReuseDuration = 0
    context.localizedFallbackTitle = ""
    var policyError: NSError?
    guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &policyError) else {
      result(FlutterError(
        code: "auth_failed",
        message: policyError?.localizedDescription ?? "authentication unavailable",
        details: nil
      ))
      return
    }
    presencePending = true
    context.evaluatePolicy(
      .deviceOwnerAuthenticationWithBiometrics,
      localizedReason: reason
    ) { success, error in
      DispatchQueue.main.async {
        self.presencePending = false
        if success {
          result(nil)
        } else {
          result(FlutterError(
            code: "auth_failed",
            message: error?.localizedDescription ?? "authentication failed",
            details: nil
          ))
        }
      }
    }
  }

  private func generateKey(alias: String) throws -> [String: Any] {
    if let existing = loadKey(alias: alias) {
      return try publicPayload(privateKey: existing, backend: currentBackendLabel(), auth: true)
    }

    var error: Unmanaged<CFError>?
    let access = SecAccessControlCreateWithFlags(
      kCFAllocatorDefault,
      kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
      [.privateKeyUsage, .biometryCurrentSet],
      &error
    )
    if let error {
      throw error.takeRetainedValue() as Error
    }

    var attrs: [String: Any] = [
      kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
      kSecAttrKeySizeInBits as String: 256,
      kSecPrivateKeyAttrs as String: [
        kSecAttrIsPermanent as String: true,
        kSecAttrApplicationTag as String: alias.data(using: .utf8)!,
        kSecAttrAccessControl as String: access!,
      ],
    ]

    var backend = "software"
    #if !targetEnvironment(simulator)
      attrs[kSecAttrTokenID as String] = kSecAttrTokenIDSecureEnclave
      backend = "secureEnclave"
    #endif

    guard let privateKey = SecKeyCreateRandomKey(attrs as CFDictionary, &error) else {
      throw error!.takeRetainedValue() as Error
    }
    return try publicPayload(privateKey: privateKey, backend: backend, auth: true)
  }

  private func publicPayload(privateKey: SecKey, backend: String, auth: Bool) throws -> [String: Any] {
    guard let publicKey = SecKeyCopyPublicKey(privateKey) else {
      throw NSError(domain: "kelola", code: 1, userInfo: [NSLocalizedDescriptionKey: "no public key"])
    }
    var error: Unmanaged<CFError>?
    guard let representation = SecKeyCopyExternalRepresentation(publicKey, &error) as Data? else {
      throw error!.takeRetainedValue() as Error
    }
    return [
      "publicKeySpki": FlutterStandardTypedData(bytes: representation),
      "backend": backend,
      "authRequired": auth,
    ]
  }

  private static let missingKeyCode = 2

  /// M60.1: a key the Secure Enclave no longer holds or can use reaches Dart
  /// as key_missing / key_invalidated, never a raw Security error.
  private func signError(_ error: Error) -> FlutterError {
    let ns = error as NSError
    if ns.domain == "kelola" && ns.code == Self.missingKeyCode {
      return FlutterError(code: "key_missing", message: "Key not on this device", details: nil)
    }
    if ns.domain == NSOSStatusErrorDomain {
      switch OSStatus(ns.code) {
      case errSecItemNotFound, errSecInvalidKeyRef:
        return FlutterError(code: "key_missing", message: "Key not on this device", details: nil)
      case errSecAuthFailed where biometryStillUsable():
        // .biometryCurrentSet keys stop working when enrolled biometrics
        // change. A plain failed touch ends as errSecUserCanceled instead.
        return FlutterError(
          code: "key_invalidated",
          message: "Key invalidated by biometric change",
          details: nil
        )
      default:
        break
      }
    }
    return FlutterError(code: "sign_failed", message: error.localizedDescription, details: nil)
  }

  /// False when biometrics are locked out or not set up, so a lockout is not
  /// mistaken for a biometric change.
  private func biometryStillUsable() -> Bool {
    var laError: NSError?
    return LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &laError)
  }

  private func sign(alias: String, data: Data) throws -> FlutterStandardTypedData {
    guard let key = loadKey(alias: alias) else {
      throw NSError(
        domain: "kelola",
        code: Self.missingKeyCode,
        userInfo: [NSLocalizedDescriptionKey: "missing key"]
      )
    }
    var error: Unmanaged<CFError>?
    guard let sig = SecKeyCreateSignature(
      key,
      .ecdsaSignatureMessageX962SHA256,
      data as CFData,
      &error
    ) as Data? else {
      throw error!.takeRetainedValue() as Error
    }
    return FlutterStandardTypedData(bytes: sig)
  }

  private func loadKey(alias: String) -> SecKey? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassKey,
      kSecAttrApplicationTag as String: alias.data(using: .utf8)!,
      kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
      kSecReturnRef as String: true,
    ]
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    guard status == errSecSuccess else {
      return nil
    }
    return (item as! SecKey)
  }

  private func deleteKey(alias: String) {
    let query: [String: Any] = [
      kSecClass as String: kSecClassKey,
      kSecAttrApplicationTag as String: alias.data(using: .utf8)!,
    ]
    SecItemDelete(query as CFDictionary)
  }

  private func currentBackendLabel() -> String {
    #if targetEnvironment(simulator)
      return "software"
    #else
      return "secureEnclave"
    #endif
  }
}
