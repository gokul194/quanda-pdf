import Foundation
import Security
import PDFKit
import CryptoKit

class DigitalSignatureService {
    enum SignatureError: LocalizedError {
        case noIdentity
        case keyGenerationFailed(String)
        case signingFailed(String)
        case verificationFailed(String)
        case dataError

        var errorDescription: String? {
            switch self {
            case .noIdentity: "No signing identity available"
            case .keyGenerationFailed(let msg): "Key generation failed: \(msg)"
            case .signingFailed(let msg): "Signing failed: \(msg)"
            case .verificationFailed(let msg): "Verification failed: \(msg)"
            case .dataError: "Failed to process document data"
            }
        }
    }

    struct SignatureVerificationResult {
        let isSigned: Bool
        let isValid: Bool?
        let signerName: String?
        let signDate: Date?
        let message: String
    }

    // MARK: - Key Pair Generation

    static func generateSigningKeyPair(label: String) throws -> SecKey {
        let tag = "com.pdfreader.signing.\(label)".data(using: .utf8)!

        let attributes: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
            kSecAttrKeySizeInBits as String: 2048,
            kSecAttrLabel as String: label,
            kSecPrivateKeyAttrs as String: [
                kSecAttrIsPermanent as String: true,
                kSecAttrApplicationTag as String: tag
            ] as [String: Any]
        ]

        var error: Unmanaged<CFError>?
        guard let privateKey = SecKeyCreateRandomKey(attributes as CFDictionary, &error) else {
            let msg = error?.takeRetainedValue().localizedDescription ?? "Unknown error"
            throw SignatureError.keyGenerationFailed(msg)
        }
        return privateKey
    }

    // MARK: - Signing

    static func signDocument(_ document: PDFDocument, signerName: String) throws -> (signedData: Data, signature: Data) {
        guard let docData = document.dataRepresentation() else {
            throw SignatureError.dataError
        }

        // Generate or retrieve signing key
        let privateKey = try getOrCreateSigningKey(for: signerName)

        // Hash the document
        let digest = SHA256.hash(data: docData)
        let digestData = Data(digest)

        // Sign the hash
        var signError: Unmanaged<CFError>?
        guard let signature = SecKeyCreateSignature(
            privateKey,
            .rsaSignatureMessagePKCS1v15SHA256,
            digestData as CFData,
            &signError
        ) as Data? else {
            let msg = signError?.takeRetainedValue().localizedDescription ?? "Unknown"
            throw SignatureError.signingFailed(msg)
        }

        // Store signature metadata
        let metadata = SignatureMetadata(
            signerName: signerName,
            signDate: Date(),
            signatureData: signature.base64EncodedString(),
            documentHash: digestData.base64EncodedString()
        )

        let metadataJSON = try JSONEncoder().encode(metadata)

        // Write signature into PDF document attributes
        var attrs = document.documentAttributes ?? [:]
        attrs[PDFDocumentAttribute.subjectAttribute] = "Digitally Signed"
        attrs[PDFDocumentAttribute.keywordsAttribute] = String(data: metadataJSON, encoding: .utf8)
        document.documentAttributes = attrs

        guard let signedData = document.dataRepresentation() else {
            throw SignatureError.dataError
        }

        return (signedData, signature)
    }

    // MARK: - Verification

    static func verifyDocument(_ document: PDFDocument) -> SignatureVerificationResult {
        guard let attrs = document.documentAttributes,
              let subject = attrs[PDFDocumentAttribute.subjectAttribute] as? String,
              subject == "Digitally Signed",
              let keywordsStr = attrs[PDFDocumentAttribute.keywordsAttribute] as? String,
              let keywordsData = keywordsStr.data(using: .utf8),
              let metadata = try? JSONDecoder().decode(SignatureMetadata.self, from: keywordsData)
        else {
            return SignatureVerificationResult(
                isSigned: false,
                isValid: nil,
                signerName: nil,
                signDate: nil,
                message: "Document is not digitally signed"
            )
        }

        // Attempt to verify with the stored public key
        guard let signatureData = Data(base64Encoded: metadata.signatureData),
              let hashData = Data(base64Encoded: metadata.documentHash)
        else {
            return SignatureVerificationResult(
                isSigned: true,
                isValid: false,
                signerName: metadata.signerName,
                signDate: metadata.signDate,
                message: "Signature data is corrupted"
            )
        }

        // Try to get the public key for this signer
        if let privateKey = try? getExistingSigningKey(for: metadata.signerName),
           let publicKey = SecKeyCopyPublicKey(privateKey) {
            var error: Unmanaged<CFError>?
            let isValid = SecKeyVerifySignature(
                publicKey,
                .rsaSignatureMessagePKCS1v15SHA256,
                hashData as CFData,
                signatureData as CFData,
                &error
            )

            return SignatureVerificationResult(
                isSigned: true,
                isValid: isValid,
                signerName: metadata.signerName,
                signDate: metadata.signDate,
                message: isValid
                    ? "Signature is valid. Signed by \(metadata.signerName)"
                    : "Signature verification failed - document may have been modified"
            )
        }

        return SignatureVerificationResult(
            isSigned: true,
            isValid: nil,
            signerName: metadata.signerName,
            signDate: metadata.signDate,
            message: "Signed by \(metadata.signerName) on \(metadata.signDate.formatted()). Cannot verify - signing key not found on this machine."
        )
    }

    // MARK: - Key Management

    private static func getOrCreateSigningKey(for name: String) throws -> SecKey {
        if let existing = try? getExistingSigningKey(for: name) {
            return existing
        }
        return try generateSigningKeyPair(label: name)
    }

    private static func getExistingSigningKey(for name: String) throws -> SecKey? {
        let tag = "com.pdfreader.signing.\(name)".data(using: .utf8)!
        let query: [String: Any] = [
            kSecClass as String: kSecClassKey,
            kSecAttrApplicationTag as String: tag,
            kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
            kSecReturnRef as String: true
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        guard status == errSecSuccess else { return nil }
        return (item as! SecKey)
    }
}

// MARK: - Signature Metadata

struct SignatureMetadata: Codable {
    let signerName: String
    let signDate: Date
    let signatureData: String
    let documentHash: String
}
