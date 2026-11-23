#!/usr/bin/env python3
#
# phantomos-custom-hash — Custom cipher hash security module for PhantomOS
#
# This module provides your custom cipher hash as a security layer.
# It runs alongside (not instead of) the established SHA-256 / PBKDF2
# crypto in phantomos-crypto, respecting PhantomOS's "no custom crypto"
# rule for the OS core while giving your hash a home as an additional
# integrity / authentication mechanism.
#
# Zero logging: no passwords, hashes, or keys are written to any file.
# Pure functions: no side effects except what the caller requests.
#
# TODO: Replace the stub cipher_hash() below with your actual cipher hash.
# Your function must accept bytes and return a hex digest string.
#
# Security warning: This is custom cryptography. Use it as an ADDITIONAL
# layer, not as the sole protector of sensitive data.

import hashlib
import hmac
import os
import secrets
import sys

# ---------------------------------------------------------------------------
# CONFIGURATION
# ---------------------------------------------------------------------------

SALT_LENGTH = 16              # 128-bit random salt
MANIFEST_VERSION = 2          # v2 = SHA-256 + custom cipher hash
CUSTOM_HASH_NAME = "custom-cipher"

# ---------------------------------------------------------------------------
# ESTABLISHED CRYPTO (SHA-256) — imported at module level so both
# generate_dual_manifest and verify_dual_manifest can use it. May be None
# if phantomos_crypto is not on the path (e.g. outside the built ISO).
# ---------------------------------------------------------------------------
try:
    sys.path.insert(0, "/usr/share/phantomos-crypto")
    from phantomos_crypto import hash_file as _sha256_hash_file
    from phantomos_crypto import verify_file_hash as _sha256_verify_file
except ImportError:
    _sha256_hash_file = None
    _sha256_verify_file = None


# ---------------------------------------------------------------------------
# YOUR CIPHER HASH — REPLACE THIS STUB
# ---------------------------------------------------------------------------

def cipher_hash(data: bytes) -> str:
    """
    Custom cipher-based hash (PROTOTYPE / LEARNING ONLY — not production-grade crypto).

    Feistel-network construction using SHA-256 as the round function primitive.
    Layered on top of SHA-256 / PBKDF2 / LUKS2, not replacing them.
    Per PhantomOS policy, this is an optional additional integrity layer only.

    Args:
        data: raw bytes to hash

    Returns:
        Hex digest string (64 hex chars = 256 bits).

    Security: Deterministic (same input -> same output). Pure function — no
    logging, no side effects, no file writes. Do not trust for real security
    without expert cryptographic review.
    """
    ROUNDS = 16
    BLOCK_SIZE = 32  # 256 bits

    # Pad: append 0x80 then zeros to a multiple of BLOCK_SIZE, then an 8-byte
    # big-endian length suffix so different-length inputs never collide.
    padded = data + b"\x80"
    while len(padded) % BLOCK_SIZE != 0:
        padded += b"\x00"
    padded += len(data).to_bytes(8, "big")

    # Deterministic round keys from SHA-256 (no secret key — this is a hash,
    # not a MAC; the same input must always produce the same output).
    round_keys = [
        hashlib.sha256(i.to_bytes(4, "big")).digest()[:BLOCK_SIZE]
        for i in range(ROUNDS)
    ]

    def feistel(left: bytes, right: bytes, round_key: bytes) -> tuple[bytes, bytes]:
        # f(R, K) = SHA-256(R || K), truncated to block size.
        f_out = hashlib.sha256(right + round_key).digest()[:BLOCK_SIZE]
        new_left = right
        new_right = bytes(a ^ b for a, b in zip(left, f_out))
        return new_left, new_right

    blocks = [padded[i:i + BLOCK_SIZE]
              for i in range(0, len(padded), BLOCK_SIZE)]

    # Initial chaining state from first and last blocks.
    left = hashlib.sha256(blocks[0]).digest()
    right = (hashlib.sha256(blocks[-1]).digest()
             if len(blocks) > 1 else b"\x00" * BLOCK_SIZE)

    # Fold every block through the Feistel network.
    for block in blocks:
        left = bytes(a ^ b for a, b in zip(left, block))
        for r in range(ROUNDS):
            left, right = feistel(left, right, round_keys[r])

    # Final output compression.
    digest = hashlib.sha256(left + right).digest()
    return digest.hex()


# ---------------------------------------------------------------------------
# SALTED CUSTOM HASH UTILITIES (PURE FUNCTIONS, NO LOGGING)
# ---------------------------------------------------------------------------

def generate_salt(length: int = SALT_LENGTH) -> bytes:
    """Generate a cryptographically random salt using the OS CSPRNG."""
    return secrets.token_bytes(length)


def hash_password(password: str, salt: bytes = None) -> str:
    """
    Hash a password using your custom cipher hash with a random salt.

    Returns: $custom-cipher$salt_hex$hash_hex
    Never logs the password or hash.
    """
    if salt is None:
        salt = generate_salt()
    digest = cipher_hash(salt + password.encode("utf-8"))
    return f"${CUSTOM_HASH_NAME}${salt.hex()}${digest}"


def verify_password(password: str, stored_hash: str) -> bool:
    """
    Verify a password against a stored custom-cipher hash.
    Constant-time comparison.
    """
    try:
        parts = stored_hash.split("$")
        if len(parts) != 4 or parts[0] != "" or parts[1] != CUSTOM_HASH_NAME:
            return False
        salt = bytes.fromhex(parts[2])
        stored_digest = parts[3]
    except (ValueError, IndexError):
        return False

    computed = cipher_hash(salt + password.encode("utf-8"))
    return secrets.compare_digest(computed, stored_digest)


def hash_file(filepath: str, salt: bytes = None) -> str:
    """
    Compute a salted custom-cipher hash of a file.

    Returns: $custom-cipher$salt_hex$hash_hex
    Never logs file contents or the hash.
    """
    if salt is None:
        salt = generate_salt()

    h = cipher_hash(salt)  # start with salt mixed in
    # cipher_hash operates on whole bytes; for streaming we hash chunks
    # concatenated with the salt. If your cipher hash supports streaming,
    # replace this with chunked updates.
    try:
        with open(filepath, "rb") as f:
            data = f.read()
    except (OSError, IOError):
        return ""

    digest = cipher_hash(salt + data)
    return f"${CUSTOM_HASH_NAME}${salt.hex()}${digest}"


def verify_file(filepath: str, stored_hash: str) -> bool:
    """Verify a file against a stored custom-cipher hash."""
    try:
        parts = stored_hash.split("$")
        if len(parts) != 4 or parts[0] != "" or parts[1] != CUSTOM_HASH_NAME:
            return False
        salt = bytes.fromhex(parts[2])
        stored_digest = parts[3]
    except (ValueError, IndexError):
        return False

    computed = hash_file(filepath, salt)
    if not computed:
        return False
    computed_digest = computed.split("$")[3]
    return secrets.compare_digest(computed_digest, stored_digest)


# ---------------------------------------------------------------------------
# DUAL INTEGRITY MANIFEST — SHA-256 + CUSTOM CIPHER HASH
# ---------------------------------------------------------------------------

def generate_dual_manifest(file_paths: list) -> str:
    """
    Generate an integrity manifest containing both SHA-256 and custom
    cipher hash for each file. Returns a string; caller decides where
    to write it (never auto-written by this module).

    Format per line:
      $sha256-salted$salt_hex$hash_hex  $custom-cipher$salt_hex$hash_hex  filepath
    """
    lines = [
        f"phantomos-dual-integrity-manifest v{MANIFEST_VERSION}",
        f"# SHA-256 + {CUSTOM_HASH_NAME} — zero logging",
        "# Format: $sha256-salted$salt_hex$hash_hex  $custom-cipher$salt_hex$hash_hex  filepath",
        "",
    ]

    for filepath in file_paths:
        if not os.path.exists(filepath):
            lines.append(f"# MISSING: {filepath}")
            continue

        # Custom cipher hash
        custom_hash = hash_file(filepath)
        if not custom_hash:
            lines.append(f"# ERROR: could not custom-hash {filepath}")
            continue

        # SHA-256 hash (if module available)
        sha256_hash = ""
        if _sha256_hash_file:
            sha256_hash = _sha256_hash_file(filepath)
            # phantomos_crypto.hash_file returns None on error
            if sha256_hash is None:
                sha256_hash = "# ERROR: could not sha256-hash"
        else:
            # Fallback: plain SHA-256 without salt
            try:
                with open(filepath, "rb") as f:
                    sha256_hash = "$sha256-plain$$" + hashlib.sha256(f.read()).hexdigest()
            except (OSError, IOError):
                sha256_hash = "# ERROR: could not sha256-hash"

        lines.append(f"{sha256_hash}  {custom_hash}  {filepath}")

    return "\n".join(lines) + "\n"


def verify_dual_manifest(manifest_text: str, base_dir: str = "/") -> dict:
    """
    Verify files listed in a dual manifest.

    Returns: {"total": N, "passed_both": N, "failed_custom": [...],
              "failed_sha256": [...], "missing": [...]}
    """
    result = {
        "total": 0,
        "passed_both": 0,
        "failed_custom": [],
        "failed_sha256": [],
        "missing": [],
    }

    for line in manifest_text.splitlines():
        line = line.strip()
        if not line or line.startswith("#") or line.startswith("phantomos-dual"):
            continue

        parts = line.split("  ")
        if len(parts) < 3:
            continue

        sha256_stored = parts[0]
        custom_stored = parts[1]
        filepath = parts[2]
        full_path = os.path.join(base_dir, filepath.lstrip("/"))

        result["total"] += 1

        if not os.path.exists(full_path):
            result["missing"].append(full_path)
            continue

        # Verify custom cipher hash
        custom_ok = verify_file(full_path, custom_stored) if custom_stored.startswith("$") else False
        if not custom_ok:
            result["failed_custom"].append(full_path)

        # Verify SHA-256 hash
        sha256_ok = False
        if sha256_stored.startswith("sha256$"):
            # phantomos_crypto format: sha256$base64salt$base64hash
            if _sha256_verify_file:
                try:
                    sha256_ok = _sha256_verify_file(full_path, sha256_stored)
                except Exception:
                    sha256_ok = False
        elif sha256_stored.startswith("$sha256-plain"):
            try:
                algo, _, salt_hex, digest = sha256_stored.split("$")
                with open(full_path, "rb") as f:
                    computed = hashlib.sha256(f.read()).hexdigest()
                sha256_ok = secrets.compare_digest(computed, digest)
            except (OSError, IOError, ValueError):
                sha256_ok = False

        if not sha256_ok:
            result["failed_sha256"].append(full_path)

        if custom_ok and sha256_ok:
            result["passed_both"] += 1

    return result


# ---------------------------------------------------------------------------
# SELF-TEST — PURE, NO LOGGING, NO SIDE EFFECTS
# ---------------------------------------------------------------------------

if __name__ == "__main__":
    import tempfile

    print("=== phantomos-custom-hash self-test (ZERO LOGGING) ===")

    # Test 1: Password hashing
    pwd = "test-password-12345"
    hashed = hash_password(pwd)
    assert verify_password(pwd, hashed), "Password verification failed"
    assert not verify_password("wrong-password", hashed), "Wrong password accepted!"
    print("[PASS] Password hashing + verification (no logging)")

    # Test 2: Salt uniqueness
    h1 = hash_password(pwd)
    h2 = hash_password(pwd)
    assert h1 != h2, "Same password produced identical hashes"
    print("[PASS] Random salt uniqueness")

    # Test 3: File hashing + tamper detection
    with tempfile.NamedTemporaryFile(delete=False, suffix=".txt") as tf:
        tf.write(b"PhantomOS custom-hash test file")
        tmp_path = tf.name

    file_hash = hash_file(tmp_path)
    assert file_hash, "File hashing failed"
    assert verify_file(tmp_path, file_hash), "File verification failed"

    tampered = file_hash[:-1] + ("0" if file_hash[-1] != "0" else "1")
    assert not verify_file(tmp_path, tampered), "Tampered file accepted"
    print("[PASS] Salted file hashing + tamper detection")

    # Test 4: Dual manifest
    manifest = generate_dual_manifest([tmp_path, "/nonexistent/file"])
    assert "phantomos-dual-integrity-manifest" in manifest
    assert "# MISSING" in manifest
    print("[PASS] Dual manifest generation")

    os.unlink(tmp_path)

    print("\nAll tests passed. Zero data logged during testing.")
    sys.exit(0)