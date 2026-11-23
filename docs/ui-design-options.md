# PhantomOS UI Design Options
#
# Three tiered directions for the settings UI and first-boot installer.
# Each tier lists: palette, typography, layout principles, chrome density,
# and where it sits on the minimal → feature-rich range.
#
# Brand assets: /usr/share/phantomos/branding/logos/
#   - phantomos-shield.svg        (Concept 1: shield + ghost eye)
#   - phantomos-circuit-ghost.svg (Concept 2: circuit-trace ghost)
#   - phantomos-seal.svg          (Concept 3: seal + wordmark)

================================================================================
OPTION A — "Ghost Minimal"  (range: minimal)
================================================================================

Goal: Invisible UI. The OS should feel like it isn't there. For users who
want privacy without friction. Lowest cognitive load.

Palette:
  - Background: #0b0d12 (near-black)
  - Surface:    #141822 (cards/panels)
  - Primary:    #22d3ee (cyan accent — actions, links, active states)
  - Secondary:  #64748b (muted text, borders)
  - Success:    #22c55e (green)
  - Warning:    #f59e0b (amber)
  - Danger:     #ef4444 (red — wipe, nuke)
  - Text:       #f8fafc (near-white)
  - Text dim:   #94a3b8

Typography:
  - Headings: Inter, 700, 16–20px, tracking-tight
  - Body:     Inter, 400, 14px, leading-relaxed
  - Mono (status/values): JetBrains Mono, 400, 13px

Layout:
  - Single-column settings list, no sidebar
  - Cards with 1px #1e293b border, 8px radius, 16px padding
  - Floating action button for primary action (Emergency Wipe, Start Kill Switch)
  - No chrome on header — just logo + title
  - 24px vertical spacing between sections

Chrome density: Very low. One font, one accent color, no gradients, no
shadows beyond a subtle 1px border.

Best for: Journalist field use, high-stress situations, low-literacy users.

================================================================================
OPTION B — "Privacy Terminal"  (range: mid)
================================================================================

Goal: Polished hacker aesthetic. Signals security without looking broken.
For power users who want to see what the OS is doing.

Palette:
  - Background: #020617 (deep navy-black)
  - Surface:    #0f172a
  - Primary:    #22d3ee (cyan)
  - Accent 2:   #818cf8 (indigo — secondary actions)
  - Secondary:  #334155
  - Success:    #4ade80
  - Warning:    #fbbf24
  - Danger:     #f87171
  - Text:       #e2e8f0
  - Text dim:   #94a3b8

Typography:
  - Headings: JetBrains Mono, 700, 14–18px, letter-spacing 0.05em
  - Body:     Inter, 400, 14px
  - Data:     JetBrains Mono, 400, 13px

Layout:
  - Left sidebar nav (Storage, Network, WiFi, Security, Power, About)
  - Main content area with section cards
  - Monospace headers give a "terminal" feel but with rounded cards
  - Subtle inner glow on active buttons (feGaussianBlur)
  - 20px gutter, 12px card padding

Chrome density: Mid. Two font families, subtle glow effects, sidebar
navigation, status badges.

Best for: Technical journalists, researchers, power users.

================================================================================
OPTION C — "Journalist Suite"  (range: feature-rich / comprehensive)
========================================================

Goal: Approachable, trustworthy, institutional. Like a secure messaging app
meets system settings. For users who need hand-holding through security
choices (nuke password, persistence, kill switch).

Palette:
  - Background: #f8fafc (light slate — light mode default)
  - Surface:    #ffffff
  - Primary:    #0f172a (deep navy — brand)
  - Primary 2:  #22d3ee (cyan — accents)
  - Secondary:  #cbd5e1
  - Success:    #15803d
  - Warning:    #b45309
  - Danger:     #b91c1c
  - Text:       #0f172a
  - Text dim:   #475569

Typography:
  - Headings: Inter, 700, 18–24px
  - Body:     Inter, 400, 15px, leading-relaxed
  - Mono:     JetBrains Mono, 400, 13px

Layout:
  - Top app bar: logo + user avatar + settings menu
  - Left navigation rail with icons + labels
  - Content cards with soft shadow, 12px radius
  - Stepper wizard for first-boot install (1–7 progress dots)
  - Confirmation dialogs with danger styling for wipe actions
  - 32px section spacing, 24px card padding

Chrome density: High. Shadows, icons, avatars, progress steppers, two
color modes (light/dark toggle).

Best for: General journalists, NGOs, users new to privacy OSes.

================================================================================
RECOMMENDATION
================================================================================

Start with Option B (Privacy Terminal) for the first v1 release:
- It reads as "security software" immediately
- Dark by default (matches privacy OS expectations)
- Mid chrome density gives enough affordance for nuke/wipe/kill-switch
  without overwhelming
- Easy to strip down to Option A or build up to Option C later

Apply Option B to both the settings app and the first-boot installer so
the brand is consistent from first boot to daily use.
