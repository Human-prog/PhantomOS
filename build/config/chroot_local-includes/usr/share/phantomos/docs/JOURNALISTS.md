# PhantomOS for Journalists

A privacy-first operating system built for journalists, researchers, and anyone
working with sensitive information. No technical background required.

---

## What PhantomOS does for you

PhantomOS is a live operating system that runs from a USB stick. It leaves no
trace on the computer you use it on — nothing is written to the hard drive,
and everything disappears when you shut down.

### Built-in protections for journalistic work

| Feature | What it does | Why it matters for journalists |
|---------|-------------|-------------------------------|
| **Tor** | Routes your internet traffic through the Tor network | Hides your location and identity from websites and your ISP |
| **USB Kill Switch** | Instantly shuts down the system if the USB is removed | Protects your data if your computer is seized unexpectedly |
| **MAC Spoofing** | Randomizes your WiFi/MAC address on each boot | Prevents tracking of your device across networks |
| **Secure Delete** | Overwrites files so they cannot be recovered | Permanently deletes sensitive drafts, notes, and sources |
| **Encrypted Persistence** | Optional LUKS2-encrypted storage on your USB | Saves your work across reboots, protected by a passphrase |
| **Zero Logging** | No system logs are written to disk | Nothing survives a reboot — no forensic trail |

---

## First boot: setting your password

When you start PhantomOS for the first time, a welcome wizard will ask you to
set a password. **You must set one before you can use the system.** This
password protects your administrator access and your encrypted persistence
(if you enable it).

Choose a strong, memorable passphrase. Write it down and keep it somewhere
safe — there is no password recovery.

---

## Secure communication

### Signal Desktop (encrypted messaging)

Send end-to-end encrypted messages and make encrypted voice/video calls.
Signal is the recommended tool for communicating with sources.

1. Open Signal Desktop from the applications menu or panel.
2. Register with your phone number (use a dedicated number if possible).
3. Enable "Disappearing Messages" in Settings → Privacy for sensitive chats.

### Thunderbird (encrypted email)

Send and receive PGP-encrypted email.

1. Open Thunderbird from the applications menu or panel.
2. Set up your email account.
3. Enable OpenPGP encryption in Account Settings → End-to-End Encryption.
4. Exchange PGP keys with your contacts to encrypt messages.

### OnionShare (anonymous file sharing)

Share files and receive documents anonymously over Tor without a third-party
server.

1. Open OnionShare from the applications menu.
2. Drag a file into the window to share it, or set up a receive box.
3. Send the generated .onion address to your recipient over a secure channel.

---

## Anonymous browsing

### Tor Browser

Browse the web without revealing your IP address or location.

1. Open Tor Browser from the applications menu or panel.
2. Wait for it to connect to the Tor network (a window will show progress).
3. Browse normally — your traffic is routed through three Tor relays.

**Important:** Do not log into personal accounts (Gmail, Facebook, etc.) in
Tor Browser if you want to stay anonymous. Logging in links your identity to
your Tor session.

---

## Handling documents and photos safely

### Remove metadata before sharing (mat2)

Photos, documents, and audio files contain hidden metadata — location,
camera serial number, author name, creation date, and more. Strip this before
sharing any file.

```bash
mat2 filename.jpg
mat2 document.pdf
mat2 recording.mp3
```

This cleans the file in place. Always verify the cleaned file before sharing.

### Viewing PDFs

Use Atril (PDF viewer) from the applications menu. It is lightweight and
does not execute embedded scripts.

---

## Managing passwords

### KeePassXC

Store all your passwords in one encrypted database protected by a single
master password.

1. Open KeePassXC from the applications menu.
2. Create a new database and set a strong master password.
3. Save the database file to your encrypted persistence (if enabled) or to a
   separate encrypted USB stick.
4. Use the built-in password generator for strong, unique passwords.

---

## Encrypted persistence (optional)

By default, PhantomOS forgets everything when you shut down. If you need to
save work across sessions (notes, drafts, source contacts), enable encrypted
persistence:

```bash
phantomos-persistence-setup --device /dev/sdX
```

Replace `/dev/sdX` with your USB device. This creates a LUKS2-encrypted
partition on the USB stick. On future boots, select "PhantomOS (Encrypted
Persistence)" from the GRUB menu and enter your passphrase.

**Warning:** If you lose your persistence passphrase, your saved data is
gone forever. There is no recovery.

---

## Secure deletion

When you are finished with a sensitive file, delete it securely so it cannot
be recovered:

```bash
phantomos-secure-delete filename
```

Or right-click a file in the file manager and select "Secure Delete" from the
context menu.

---

## Quick safety checklist

Before starting sensitive work:

- [ ] Set a strong password on first boot
- [ ] Enable encrypted persistence if you need to save work
- [ ] Use Signal or Thunderbird with PGP for source communication
- [ ] Use Tor Browser for anonymous research
- [ ] Strip metadata from all files before sharing (`mat2`)
- [ ] Use Secure Delete for sensitive files you no longer need
- [ ] Remove the USB and shut down when finished — nothing survives reboot

---

## Support

- System settings: `phantomos-settings` (applications menu)
- Privacy audit: `phantomos-privacy-guard` (terminal)
- Network/tor status: `phantomos-tor-proxy` (applications menu)
- USB kill switch: `phantomos-usb-kill-switch` (applications menu)

All PhantomOS tools are documented in `/usr/share/phantomos/docs/`.