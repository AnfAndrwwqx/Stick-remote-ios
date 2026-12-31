import Foundation
import Security
import CryptoKit

/// Принимает самоподписанный сертификат только для выбранного локального IP,
/// запоминает отпечаток и блокирует соединение при его смене.
final class TVCertificateTrust: NSObject, URLSessionDelegate {
    private let host: String
    private let knownFingerprint: String?
    private let onNewFingerprint: (String) -> Void
    private let onMismatch: (String) -> Void
    private let onInvalidHost: () -> Void

    init(
        host: String,
        knownFingerprint: String?,
        onNewFingerprint: @escaping (String) -> Void,
        onMismatch: @escaping (String) -> Void,
        onInvalidHost: @escaping () -> Void
    ) {
        self.host = host
        self.knownFingerprint = knownFingerprint
        self.onNewFingerprint = onNewFingerprint
        self.onMismatch = onMismatch
        self.onInvalidHost = onInvalidHost
        super.init()
    }

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let trust = challenge.protectionSpace.serverTrust else {
            completionHandler(.performDefaultHandling, nil)
            return
        }

        guard challenge.protectionSpace.host == host || host.isEmpty,
              TVCommands.isLocalIPv4(challenge.protectionSpace.host) else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            DispatchQueue.main.async { self.onInvalidHost() }
            return
        }

        guard SecTrustGetCertificateCount(trust) > 0,
              let certificate = SecTrustGetCertificateAtIndex(trust, 0) else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }

        let der = SecCertificateCopyData(certificate) as Data
        let fingerprint = SHA256.hash(data: der).map { String(format: "%02x", $0) }.joined()

        if let known = knownFingerprint, !known.isEmpty {
            if known.lowercased() != fingerprint.lowercased() {
                completionHandler(.cancelAuthenticationChallenge, nil)
                DispatchQueue.main.async { self.onMismatch(fingerprint) }
                return
            }
        } else {
            DispatchQueue.main.async { self.onNewFingerprint(fingerprint) }
        }

        completionHandler(.useCredential, URLCredential(trust: trust))
    }
}
