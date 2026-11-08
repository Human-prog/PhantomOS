#!/usr/bin/env python3
#
# phantomos_crypto — PhantomOS cryptographic module
#
# Provides established-cryptography primitives for PhantomOS:
#   - PBKDF2-HMAC-SHA256 for password hashing (salted, 100000 iterations)
#   - Salted SHA-256 for file integrity manifests
#   - Manifest generation and verification
#
# No custom cryptography — all algorithms are established standards:
#   - PBKDF2 (RFC 2898 / PKCS#5 v2.0)
#   - HMAC-SHA256 (RFC 4231 / FIPS 198-1)
#   - SHA-256 (FIPS 180-4)
#   - os.urandom for salt generation (CSPRNG)
#

import os
import sys
import hashlib
import hmac
import base64
import json
import secrets

# PBKDF2 iteration count — established security baseline
PBKDF2_ITERATIONS = 100000
SALT_LENGTH = 16  # bytes
HASH_LENGTH = 32  # bytes (SHA-256 output)


# ---------------------------------------------------------------------------
# Password hashing (PBKDF2-HMAC-SHA256)
# ---------------------------------------------------------------------------

def hash_password(password: str, salt: bytes = None) -> str:
    """
    Hash a password using PBKDF2-HMAC-SHA256.

    Returns a string in the format:
        pbkdf2_sha256$iterations$salt$hash
    where salt and hash are base64-encoded.
    """
    if salt is None:
        salt = os.urandom(SALT_LENGTH)

    dk = hashlib.pbkdf2_hmac(
        "sha256",
        password.encode("utf-8"),
        salt,
        PBKDF2_ITERATIONS,
        dklen=HASH_LENGTH,
    )

    salt_b64 = base64.b64encode(salt).decode("ascii")
    hash_b64 = base64.b64encode(dk).decode("ascii")

    return f"pbkdf2_sha256${PBKDF2_ITERATIONS}${salt_b64}${hash_b64}"


def verify_password(password: str, stored_hash: str) -> bool:
    """
    Verify a password against a stored PBKDF2-HMAC-SHA256 hash.

    Returns True if the password matches, False otherwise.
    """
    try:
        parts = stored_hash.split("$")
        if len(parts) != 4:
            return False
        scheme, iterations, salt_b64, hash_b64 = parts

        if scheme != "pbkdf2_sha256":
            return False

        iterations = int(iterations)
        salt = base64.b64decode(salt_b64)
        expected_hash = base64.b64decode(hash_b64)

        dk = hashlib.pbkdf2_hmac(
            "sha256",
            password.encode("utf-8"),
            salt,
            iterations,
            dklen=len(expected_hash),
        )

        return hmac.compare_digest(dk, expected_hash)
    except Exception:
        return False


# ---------------------------------------------------------------------------
# Salted SHA-256 file hashing
# ---------------------------------------------------------------------------

def hash_file(filepath: str, salt: bytes = None) -> str:
    """
    Compute a salted SHA-256 hash of a file.

    Returns a string in the format:
        sha256$salt$hash
    where salt and hash are base64-encoded.
    """
    if salt is None:
        salt = os.urandom(SALT_LENGTH)

    h = hashlib.sha256(salt)  # Start with salt mixed in

    try:
        with open(filepath, "rb") as f:
            while True:
                chunk = f.read(65536)
                if not chunk:
                    break
                h.update(chunk)
    except (OSError, IOError):
        return None

    salt_b64 = base64.b64encode(salt).decode("ascii")
    hash_b64 = base64.b64encode(h.digest()).decode("ascii")

    return f"sha256$salt_b64${hash_b64}".replace("salt_b64", salt_b64)


def verify_file_hash(filepath: str, stored_hash: str) -> bool:
    """
    Verify a file's hash against a stored salted SHA-256 hash.

    Returns True if the hash matches, False otherwise.
    """
    try:
        parts = stored_hash.split("$")
        if len(parts) != 3:
            return False
        scheme, salt_b64, hash_b64 = parts

        if scheme != "sha256":
            return False

        salt = base64.b64decode(salt_b64)
        expected_hash = base64.b64decode(hash_b64)

        h = hashlib.sha256(salt)
        with open(filepath, "rb") as f:
            while True:
                chunk = f.read(65536)
                if not chunk:
                    break
                h.update(chunk)

        return hmac.compare_digest(h.digest(), expected_hash)
    except Exception:
        return False


# ---------------------------------------------------------------------------
# Integrity manifest generation and verification
# ---------------------------------------------------------------------------

def generate_manifest(files: list, manifest_path: str) -> bool:
    """
    Generate a salted SHA-256 integrity manifest for a list of files.

    Args:
        files: List of file paths to hash
        manifest_path: Path to write the manifest JSON

    Returns:
        True if all files were hashed successfully, False if any failed
    """
    manifest = {
        "version": 1,
        "algorithm": "sha256",
        "salt_length": SALT_LENGTH,
        "files": {},
    }

    all_success = True
    for filepath in files:
        if not os.path.isfile(filepath):
            manifest["files"][filepath] = {"status": "missing"}
            all_success = False
            continue

        file_hash = hash_file(filepath)
        if file_hash is None:
            manifest["files"][filepath] = {"status": "error"}
            all_success = False
            continue

        manifest["files"][filepath] = {
            "status": "ok",
            "hash": file_hash,
        }

    try:
        os.makedirs(os.path.dirname(manifest_path), exist_ok=True)
        with open(manifest_path, "w") as f:
            json.dump(manifest, f, indent=2)
    except OSError:
        return False

    return all_success


def verify_manifest(manifest_path: str) -> dict:
    """
    Verify an integrity manifest against current file state.

    Returns a dict with keys:
        total:   total files in manifest
        passed:  number of files that match
        failed:  list of file paths whose hash doesn't match
        missing: list of file paths that no longer exist
    """
    result = {
        "total": 0,
        "passed": 0,
        "failed": [],
        "missing": [],
    }

    try:
        with open(manifest_path, "r") as f:
            manifest = json.load(f)
    except (OSError, IOError, json.JSONDecodeError):
        return result

    files = manifest.get("files", {})
    result["total"] = len(files)

    for filepath, entry in files.items():
        status = entry.get("status", "unknown")

        if status == "missing":
            result["missing"].append(filepath)
            continue

        if not os.path.isfile(filepath):
            result["missing"].append(filepath)
            continue

        stored_hash = entry.get("hash", "")
        if not stored_hash:
            result["failed"].append(filepath)
            continue

        if verify_file_hash(filepath, stored_hash):
            result["passed"] += 1
        else:
            result["failed"].append(filepath)

    return result


# ---------------------------------------------------------------------------
# CLI interface
# ---------------------------------------------------------------------------

def main():
    if len(sys.argv) < 2:
        print("Usage: phantomos_crypto {hash|verify|manifest|verify-manifest} ...")
        sys.exit(1)

    command = sys.argv[1]

    if command == "hash":
        if len(sys.argv) < 3:
            print("Usage: phantomos_crypto hash <password>")
            sys.exit(1)
        print(hash_password(sys.argv[2]))

    elif command == "verify":
        if len(sys.argv) < 4:
            print("Usage: phantomos_crypto verify <password> <stored_hash>")
            sys.exit(1)
        if verify_password(sys.argv[2], sys.argv[3]):
            print("PASS: password matches")
            sys.exit(0)
        else:
            print("FAIL: password does not match")
            sys.exit(1)

    elif command == "manifest":
        if len(sys.argv) < 3:
            print("Usage: phantomos_crypto manifest <manifest_path> [file1] [file2] ...")
            sys.exit(1)
        manifest_path = sys.argv[2]
        files = sys.argv[3:]
        success = generate_manifest(files, manifest_path)
        if success:
            print(f"PASS: manifest generated at {manifest_path}")
        else:
            print(f"WARN: manifest generated at {manifest_path} with errors")
        sys.exit(0 if success else 1)

    elif command == "verify-manifest":
        if len(sys.argv) < 3:
            print("Usage: phantomos_crypto verify-manifest <manifest_path>")
            sys.exit(1)
        result = verify_manifest(sys.argv[2])
        print(f"Total:   {result['total']}")
        print(f"Passed:  {result['passed']}")
        print(f"Failed:  {len(result['failed'])}")
        print(f"Missing: {len(result['missing'])}")
        for f in result["failed"]:
            print(f"  FAILED: {f}")
        for f in result["missing"]:
            print(f"  MISSING: {f}")
        sys.exit(0 if not result["failed"] and not result["missing"] else 1)

    else:
        print(f"Unknown command: {command}")
        sys.exit(1)


if __name__ == "__main__":
    main()
