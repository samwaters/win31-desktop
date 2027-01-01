#pragma once

#include <QByteArray>

// The arithmetic the Keychain needs, done by libgcrypt (the library the
// password stores themselves use). Nothing here is a cipher of our own:
// these are the steps the Secret Service standard and KDE Wallet lay down.
namespace SecretCrypto {

// One side of a key agreement: numbers as bytes, most significant first.
struct KeyPair {
    QByteArray secret;
    QByteArray shared;      // what is sent to the other side
};

// A fresh pair in the 1024-bit group of the Secret Service standard
// ("dh-ietf1024"). Empty when the library fails.
KeyPair newKeyPair();

// The 16-byte key both sides arrive at, from our secret number and the
// number the other side sent. Empty when `theirs` is no good, and also in
// the one case in 256 where the agreed number starts with a zero byte:
// implementations differ over that case, so the caller starts again.
QByteArray sessionKey(const QByteArray &secret, const QByteArray &theirs);

// AES-128 in CBC mode with PKCS#7 padding, as the standard asks. `iv`
// receives a fresh initial value when encrypting.
QByteArray encrypt(const QByteArray &key, const QByteArray &plain, QByteArray *iv);
QByteArray decrypt(const QByteArray &key, const QByteArray &iv, const QByteArray &cipher, bool *ok);

// What KDE Wallet opens a wallet with instead of the password itself:
// PBKDF2 with SHA-512 over the password and the wallet's salt.
QByteArray walletHash(const QByteArray &password, const QByteArray &salt);
constexpr int walletSaltSize = 56;

QByteArray randomBytes(int count);
// Overwrites the bytes before they are given back to the allocator.
void wipe(QByteArray &bytes);

} // namespace SecretCrypto
