#include "secret_crypto.h"

#include <QCryptographicHash>
#include <QMessageAuthenticationCode>

#include <gcrypt.h>

#include <cstring>
#include <strings.h>

namespace {

// The 1024-bit prime of the Second Oakley Group (RFC 2409, section 6.2);
// the generator is 2.
const unsigned char groupPrime[] = {
    0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xC9, 0x0F, 0xDA, 0xA2, 0x21, 0x68, 0xC2, 0x34,
    0xC4, 0xC6, 0x62, 0x8B, 0x80, 0xDC, 0x1C, 0xD1, 0x29, 0x02, 0x4E, 0x08, 0x8A, 0x67, 0xCC, 0x74,
    0x02, 0x0B, 0xBE, 0xA6, 0x3B, 0x13, 0x9B, 0x22, 0x51, 0x4A, 0x08, 0x79, 0x8E, 0x34, 0x04, 0xDD,
    0xEF, 0x95, 0x19, 0xB3, 0xCD, 0x3A, 0x43, 0x1B, 0x30, 0x2B, 0x0A, 0x6D, 0xF2, 0x5F, 0x14, 0x37,
    0x4F, 0xE1, 0x35, 0x6D, 0x6D, 0x51, 0xC2, 0x45, 0xE4, 0x85, 0xB5, 0x76, 0x62, 0x5E, 0x7E, 0xC6,
    0xF4, 0x4C, 0x42, 0xE9, 0xA6, 0x37, 0xED, 0x6B, 0x0B, 0xFF, 0x5C, 0xB6, 0xF4, 0x06, 0xB7, 0xED,
    0xEE, 0x38, 0x6B, 0xFB, 0x5A, 0x89, 0x9F, 0xA5, 0xAE, 0x9F, 0x24, 0x11, 0x7C, 0x4B, 0x1F, 0xE6,
    0x49, 0x28, 0x66, 0x51, 0xEC, 0xE6, 0x53, 0x81, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF,
};
constexpr int groupBytes = sizeof groupPrime;
constexpr int blockSize = 16;

void prepare()
{
    if (gcry_control(GCRYCTL_INITIALIZATION_FINISHED_P))
        return;
    gcry_check_version(nullptr);
    gcry_control(GCRYCTL_INIT_SECMEM, 32768, 0);
    gcry_control(GCRYCTL_INITIALIZATION_FINISHED, 0);
}

gcry_mpi_t number(const unsigned char *bytes, size_t size)
{
    gcry_mpi_t value = nullptr;
    if (gcry_mpi_scan(&value, GCRYMPI_FMT_USG, bytes, size, nullptr) != 0)
        return nullptr;
    return value;
}

// The number as exactly `size` bytes, zeros in front.
QByteArray bytesOf(gcry_mpi_t value, int size)
{
    QByteArray bytes(size, '\0');
    size_t written = 0;
    const int used = int((gcry_mpi_get_nbits(value) + 7) / 8);
    if (used > size)
        return {};
    if (used > 0
        && gcry_mpi_print(GCRYMPI_FMT_USG, reinterpret_cast<unsigned char *>(bytes.data()) + (size - used),
                          size_t(used), &written, value) != 0) {
        return {};
    }
    return bytes;
}

} // namespace

namespace SecretCrypto {

KeyPair newKeyPair()
{
    prepare();
    gcry_mpi_t prime = number(groupPrime, groupBytes);
    gcry_mpi_t base = gcry_mpi_set_ui(nullptr, 2);
    gcry_mpi_t secret = gcry_mpi_snew(groupBytes * 8);
    gcry_mpi_t shared = gcry_mpi_new(groupBytes * 8);
    KeyPair pair;
    if (prime && base && secret && shared) {
        // One bit short of the prime, so it is always below it.
        gcry_mpi_randomize(secret, groupBytes * 8 - 1, GCRY_STRONG_RANDOM);
        gcry_mpi_powm(shared, base, secret, prime);
        pair.secret = bytesOf(secret, groupBytes);
        pair.shared = bytesOf(shared, groupBytes);
    }
    gcry_mpi_release(prime);
    gcry_mpi_release(base);
    gcry_mpi_release(secret);
    gcry_mpi_release(shared);
    if (pair.secret.isEmpty() || pair.shared.isEmpty())
        return {};
    return pair;
}

QByteArray sessionKey(const QByteArray &secret, const QByteArray &theirs)
{
    prepare();
    if (secret.isEmpty() || theirs.isEmpty() || theirs.size() > groupBytes)
        return {};
    gcry_mpi_t prime = number(groupPrime, groupBytes);
    gcry_mpi_t mine = number(reinterpret_cast<const unsigned char *>(secret.constData()), size_t(secret.size()));
    gcry_mpi_t other = number(reinterpret_cast<const unsigned char *>(theirs.constData()), size_t(theirs.size()));
    gcry_mpi_t agreed = gcry_mpi_snew(groupBytes * 8);
    QByteArray material;
    // 0, 1 and the prime less one would give a key anybody can work out.
    if (prime && mine && other && agreed && gcry_mpi_cmp_ui(other, 1) > 0) {
        gcry_mpi_t limit = gcry_mpi_new(groupBytes * 8);
        gcry_mpi_sub_ui(limit, prime, 1);
        if (gcry_mpi_cmp(other, limit) < 0) {
            gcry_mpi_powm(agreed, other, mine, prime);
            material = bytesOf(agreed, groupBytes);
        }
        gcry_mpi_release(limit);
    }
    gcry_mpi_release(prime);
    gcry_mpi_release(mine);
    gcry_mpi_release(other);
    gcry_mpi_release(agreed);
    if (material.isEmpty() || material.at(0) == '\0') {
        wipe(material);
        return {};
    }

    // HKDF with SHA-256, no salt and no context, for 16 bytes: one round.
    const QByteArray salt(QCryptographicHash::hashLength(QCryptographicHash::Sha256), '\0');
    QByteArray extracted = QMessageAuthenticationCode::hash(material, salt, QCryptographicHash::Sha256);
    QByteArray expanded = QMessageAuthenticationCode::hash(QByteArray(1, '\x01'), extracted,
                                                           QCryptographicHash::Sha256);
    const QByteArray key = expanded.left(blockSize);
    wipe(material);
    wipe(extracted);
    wipe(expanded);
    return key;
}

QByteArray encrypt(const QByteArray &key, const QByteArray &plain, QByteArray *iv)
{
    prepare();
    if (key.size() != blockSize || !iv)
        return {};
    const int padding = blockSize - int(plain.size() % blockSize);
    QByteArray padded = plain + QByteArray(padding, char(padding));
    *iv = randomBytes(blockSize);

    QByteArray cipher(padded.size(), '\0');
    gcry_cipher_hd_t handle = nullptr;
    bool ok = gcry_cipher_open(&handle, GCRY_CIPHER_AES128, GCRY_CIPHER_MODE_CBC, 0) == 0;
    ok = ok && gcry_cipher_setkey(handle, key.constData(), size_t(key.size())) == 0;
    ok = ok && gcry_cipher_setiv(handle, iv->constData(), size_t(iv->size())) == 0;
    ok = ok && gcry_cipher_encrypt(handle, cipher.data(), size_t(cipher.size()), padded.constData(),
                                   size_t(padded.size())) == 0;
    if (handle)
        gcry_cipher_close(handle);
    wipe(padded);
    return ok ? cipher : QByteArray();
}

QByteArray decrypt(const QByteArray &key, const QByteArray &iv, const QByteArray &cipher, bool *ok)
{
    prepare();
    if (ok)
        *ok = false;
    if (key.size() != blockSize || iv.size() != blockSize || cipher.isEmpty() || cipher.size() % blockSize != 0)
        return {};
    QByteArray plain(cipher.size(), '\0');
    gcry_cipher_hd_t handle = nullptr;
    bool good = gcry_cipher_open(&handle, GCRY_CIPHER_AES128, GCRY_CIPHER_MODE_CBC, 0) == 0;
    good = good && gcry_cipher_setkey(handle, key.constData(), size_t(key.size())) == 0;
    good = good && gcry_cipher_setiv(handle, iv.constData(), size_t(iv.size())) == 0;
    good = good && gcry_cipher_decrypt(handle, plain.data(), size_t(plain.size()), cipher.constData(),
                                       size_t(cipher.size())) == 0;
    if (handle)
        gcry_cipher_close(handle);
    if (good) {
        const int padding = static_cast<unsigned char>(plain.at(plain.size() - 1));
        good = padding >= 1 && padding <= blockSize;
        for (int i = 1; good && i <= padding; ++i)
            good = static_cast<unsigned char>(plain.at(plain.size() - i)) == padding;
        if (good)
            plain.chop(padding);
    }
    if (!good) {
        wipe(plain);
        return {};
    }
    if (ok)
        *ok = true;
    return plain;
}

QByteArray walletHash(const QByteArray &password, const QByteArray &salt)
{
    prepare();
    if (salt.size() != walletSaltSize)
        return {};
    QByteArray hash(56, '\0');
    if (gcry_kdf_derive(password.constData(), size_t(password.size()), GCRY_KDF_PBKDF2, GCRY_MD_SHA512,
                        salt.constData(), size_t(salt.size()), 50000, size_t(hash.size()), hash.data()) != 0) {
        return {};
    }
    return hash;
}

QByteArray randomBytes(int count)
{
    prepare();
    QByteArray bytes(count, '\0');
    gcry_randomize(bytes.data(), size_t(count), GCRY_STRONG_RANDOM);
    return bytes;
}

void wipe(QByteArray &bytes)
{
    // explicit_bzero, because a plain memset before a free may be dropped.
    if (!bytes.isEmpty() && bytes.isDetached())
        explicit_bzero(bytes.data(), size_t(bytes.size()));
    bytes.clear();
}

} // namespace SecretCrypto
