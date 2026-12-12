# Windows Utility Manager — Brand Kit

Official branding assets for **Windows Utility Manager** by **HELIX Origin**.

![Windows Utility Manager Banner](banners/readme-banner-1280x320.png)

## Mark

A custom-drawn toolbox glyph (handle, body, lid seam, latch) on the org-standard frame: rounded rect inset 40, radius 220, 28px gradient stroke at 1024. Each glyph element blends cyan `#38BDF8` → indigo `#818CF8` (52%) → crimson `#F43F5E` across its own bounding box (matching the SVG); the frame uses the full-frame blend.

## Regeneration

```powershell
node scripts/assets/generate-icons.mjs
node scripts/assets/generate-banners.mjs
node scripts/assets/generate-social-preview.mjs
```

All three require Windows (.NET System.Drawing) and the master icon produced by `generate-icons.mjs`.

## Asset Inventory

### Logos & Icons (`logo/`)

| File | Format / Sizes | Best Used For |
| --- | --- | --- |
| `logo/windows-utility-manager-logo.svg` | Scalable vector SVG (custom-drawn toolbox, `1024x1024` viewBox) | Web headers, docs favicons, embeds |
| `logo/windows-utility-manager-master.png` | Lossless PNG (`1024x1024`, dark card) | High-DPI press & showcase assets |
| `logo/windows-utility-manager.ico` & `logo/favicon.ico` | Multi-frame ICO (`16`–`256` px) | Windows shortcuts, browser favicons |
| `logo/png/windows-utility-manager-{N}x{N}.png` | `16`, `24`, `32`, `48`, `64`, `128`, `180`, `192`, `256`, `512`, `1024` px | App icons, Apple touch icons, web manifests |

### Banners (`banners/`)

Brand-only (toolbox mark, product name, timeless tagline — no UI screenshots, no version numbers). Regenerate with `node scripts/assets/generate-banners.mjs`.

| File | Dimensions | Platform |
| --- | --- | --- |
| `banners/readme-banner-1280x320.png` | `1280 x 320` | GitHub README hero header |
| `banners/twitter-x-header-1500x500.png` | `1500 x 500` | X / Twitter header |
| `banners/linkedin-banner-1584x396.png` | `1584 x 396` | LinkedIn cover banner |
| `banners/discord-banner-960x540.png` | `960 x 540` | Discord community banner |
| `banners/youtube-banner-2560x1440.png` | `2560 x 1440` | YouTube channel / showcase art |

### Social Previews & Avatars (`social/`)

Brand-only cards (logo, product name, feature panel — no UI screenshots or version numbers). Regenerate with `node scripts/assets/generate-social-preview.mjs`.

| File | Dimensions | Platform |
| --- | --- | --- |
| `social/github-social-preview-1280x640.png` | `1280 x 640` | GitHub repository social preview *(also at `.github/social-preview.png`)* |
| `social/og-card-1200x630.png` | `1200 x 630` | OpenGraph (`og:image`), Discord embeds, LinkedIn |
| `social/twitter-card-1200x675.png` | `1200 x 675` | X / Twitter `summary_large_image` share card |
| `social/avatar-512x512.png` & `social/avatar-1024x1024.png` | `512 x 512`, `1024 x 1024` | Circular-safe social & press avatars |
