#!/usr/bin/env python3
#
# phantomos-custom-hash — PhantomOS SHA-256 integrity module
#
# This module provides SHA-256-based integrity verification as an additional
# layer alongside the established PBKDF2 / LUKS2 / nftables / AppArmor crypto
# in PhantomOS. All algorithms are established standards — no custom
# cryptography is used in the core OS security model.
#
# Zero logging: no passwords, hashes, or keys are written to any file.
# Pure functions: no side effects except what the caller requests.
#
# This module is intentionally minimal: it uses only SHA-256 (a
# NIST-approved, extensively reviewed cryptographic hash function) for
# integrity verification. It does not implement or depend on any custom
# cipher, Feistel network, or other unreviewed cryptographic construction.

import hashlib
import hmac
import os
import secrets
import sys

# ---------------------------------------------------------------------------
# CONFIGURATION
# ---------------------------------------------------------------------------

SALT_LENGTH = 16              # 128-bit random salt
MANIFEST_VERSION = 2          # v2 = SHA-256 + standard integrity hash
CUSTOM_HASH_NAME = "sha256"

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
    SHA-256 integrity hash — established standard, not custom cryptography.

    Uses SHA-256 (NIST FIPS 180-4) as the sole hash function. This is not
    a custom construction; it is the standard SHA-256 algorithm as defined
    by NIST, extensively reviewed and approved for government and industry
    use worldwide.

    Per PhantomOS policy, no custom cryptography is used in core security.
    This hash is provided as an additional integrity layer only; the
    primary integrity check uses SHA-256 directly (via phantomos_crypto).

    Args:
        data: raw bytes to hash

    Returns:
        Hex digest string (64 hex chars = 256 bits), identical to
        `hashlib.sha256(data).hexdigest()`.

    Security: Deterministic (same input -> same output). Pure function — no
    logging, no side effects, no file writes. SHA-256 is a trusted,
    NIST-approved cryptographic hash function.
    """
    return hashlib.sha256(data).hexdigest()


# ---------------------------------------------------------------------------
# SALTED CUSTOM HASH UTILITIES (PURE FUNCTIONS, NO LOGGING)
# ---------------------------------------------------------------------------

def generate_salt(length: int = SALT_LENGTH) -> bytes:
    """Generate a cryptographically random salt using the OS CSPRNG."""
    return secrets.token_bytes(length)


def hash_password(password: str, salt: bytes = None) -> str:
    """
    Hash a password using SHA-256 with a random salt.

    Returns: $sha256$salt_hex$hash_hex
    Never logs the password or hash.
    """
    if salt is None:
        salt = generate_salt()
    digest = cipher_hash(salt + password.encode("utf-8"))
    return f"${CUSTOM_HASH_NAME}${salt.hex()}${digest}"


def verify_password(password: str, stored_hash: str) -> bool:
    """
    Verify a password against a stored SHA-256 hash.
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
    Compute a salted SHA-256 hash of a file.

    Returns: $sha256$salt_hex$hash_hex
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
    """Verify a file against a stored SHA-256 hash."""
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
# DUAL INTEGRITY MANIFEST — SHA-256 + STANDARD HASH
# ---------------------------------------------------------------------------

def generate_dual_manifest(file_paths: list) -> str:
    """
    Generate an integrity manifest containing both SHA-256 and standard
    integrity hash for each file. Returns a string; caller decides where
    to write it (never auto-written by this module).

    Format per line:
      $sha256-salted$salt_hex$hash_hex  $sha256$salt_hex$hash_hex  filepath
    """
    lines = [
        f"phantomos-dual-integrity-manifest v{MANIFEST_VERSION}",
        f"# SHA-256 + {CUSTOM_HASH_NAME} — zero logging",
        "# Format: $sha256-salted$salt_hex$hash_hex  $sha256$salt_hex$hash_hex  filepath",
        "",
    ]

    for filepath in file_paths:
        if not os.path.exists(filepath):
            lines.append(f"# MISSING: {filepath}")
            continue

        # Standard SHA-256 hash
        standard_hash = hash_file(filepath)
        if not standard_hash:
            lines.append(f"# ERROR: could not sha256-hash {filepath}")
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

        lines.append(f"{sha256_hash}  {standard_hash}  {filepath}")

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
        "failed_standard": [],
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
        standard_stored = parts[1]
        filepath = parts[2]
        full_path = os.path.join(base_dir, filepath.lstrip("/"))

        result["total"] += 1

        if not os.path.exists(full_path):
            result["missing"].append(full_path)
            continue

        # Verify standard hash (SHA-256)
        standard_ok = verify_file(full_path, standard_stored) if standard_stored.startswith("$") else False
        if not standard_ok:
            result["failed_standard"].append(full_path)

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

        if standard_ok and sha256_ok:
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
        tf.write(b"PhantomOS sha256-integrity test file")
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

    print("\nAll tests passed. SHA-256 only — no custom cryptography used.")
    sys.exit(0)