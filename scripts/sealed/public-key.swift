// Prints the public half of Sparkle's update key, which comes on standard input. Runs in Sealwax's sealed room.
import CryptoKit
import Foundation

guard let seed = Data(base64Encoded: FileHandle.standardInput.readDataToEndOfFile(), options: .ignoreUnknownCharacters), seed.count == 32,
    let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: seed)
else {
    FileHandle.standardError.write(Data("That isn't a key that Sparkle's generate_keys made.\n".utf8))
    exit(1)
}
print(key.publicKey.rawRepresentation.base64EncodedString())
