import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const IS_WIN = process.platform === 'win32';
const ROOT_DIR = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const log = { ok: (msg) => console.log('[ok] ' + msg), step: (msg) => console.log('.. ' + msg) };
const isDirectRun = (url) => Boolean(process.argv[1]) && path.resolve(process.argv[1]) === fileURLToPath(url);
const runScript = (title, fn) => {
  console.log('\n== ' + title + ' ==');
  try {
    fn();
  } catch (err) {
    console.error(err && err.message ? err.message : err);
    process.exit(1);
  }
};

const LOGO_DIR = path.join(ROOT_DIR, '.github', 'branding', 'logo');
const PNG_OUT_DIR = path.join(LOGO_DIR, 'png');
const SOCIAL_DIR = path.join(ROOT_DIR, '.github', 'branding', 'social');
const MASTER_PNG = path.join(LOGO_DIR, 'windows-utility-manager-master.png');
const ALL_SIZES = [16, 24, 32, 48, 64, 128, 180, 192, 256, 512, 1024];
const ICO_SIZES = [16, 24, 32, 48, 64, 128, 256];

// Custom-drawn toolbox glyph on the org-standard frame (inset 40, radius 220,
// 28px gradient stroke, full-frame blend). Toolbox: handle arc, body, lid seam.
const BRAND_SVG = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="bg" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#131627"/>
      <stop offset="100%" stop-color="#090B12"/>
    </linearGradient>
    <linearGradient id="accent" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#38BDF8"/>
      <stop offset="52%" stop-color="#818CF8"/>
      <stop offset="100%" stop-color="#F43F5E"/>
    </linearGradient>
  </defs>
  <rect x="40" y="40" width="944" height="944" rx="220" fill="url(#bg)" stroke="url(#accent)" stroke-width="28"/>
  <path d="M392 373 A120 85 0 0 1 632 373" fill="none" stroke="url(#accent)" stroke-width="36" stroke-linecap="round"/>
  <rect x="272" y="430" width="480" height="330" rx="40" fill="url(#accent)"/>
  <rect x="272" y="512" width="480" height="22" fill="#0D101B"/>
  <rect x="486" y="502" width="52" height="76" rx="8" fill="#0D101B" stroke="url(#accent)" stroke-width="6"/>
</svg>
`;

function generateMasterAndSizesWindows(outDir, masterPng, sizes) {
  fs.mkdirSync(outDir, { recursive: true });
  fs.mkdirSync(path.dirname(masterPng), { recursive: true });
  const sizeList = sizes.join(',');
  const psScript = `
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'
$master = New-Object System.Drawing.Bitmap(1024, 1024, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($master)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$g.Clear([System.Drawing.Color]::Transparent)

function New-RoundedRectPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = $r * 2
  $p.AddArc($x, $y, $d, $d, 180, 90)
  $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
  $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
  $p.CloseFigure()
  return $p
}

$rectPath = New-RoundedRectPath 40 40 944 944 220
$bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
  (New-Object System.Drawing.Rectangle(40, 40, 944, 944)),
  [System.Drawing.Color]::FromArgb(19, 22, 39),
  [System.Drawing.Color]::FromArgb(9, 11, 18),
  45
)
$g.FillPath($bgBrush, $rectPath)

$accentBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
  (New-Object System.Drawing.Rectangle(40, 40, 944, 944)),
  [System.Drawing.Color]::FromArgb(56, 189, 248),
  [System.Drawing.Color]::FromArgb(244, 63, 94),
  45
)
$blend = New-Object System.Drawing.Drawing2D.ColorBlend(3)
$blend.Colors = @(
  [System.Drawing.Color]::FromArgb(56, 189, 248),
  [System.Drawing.Color]::FromArgb(129, 140, 248),
  [System.Drawing.Color]::FromArgb(244, 63, 94)
)
$blend.Positions = @(0.0, 0.52, 1.0)
$accentBrush.InterpolationColors = $blend

# Per-element brushes matching the SVG (objectBoundingBox gradients): each
# glyph shape blends cyan -> indigo -> crimson across its own bounding box,
# so the toolbox body reaches full crimson at its bottom-right corner.
function New-BBoxAccentBrush([float]$x, [float]$y, [float]$w, [float]$h) {
  $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.RectangleF($x, $y, $w, $h)),
    [System.Drawing.Color]::FromArgb(56, 189, 248),
    [System.Drawing.Color]::FromArgb(244, 63, 94),
    45
  )
  $b = New-Object System.Drawing.Drawing2D.ColorBlend(3)
  $b.Colors = @(
    [System.Drawing.Color]::FromArgb(56, 189, 248),
    [System.Drawing.Color]::FromArgb(129, 140, 248),
    [System.Drawing.Color]::FromArgb(244, 63, 94)
  )
  $b.Positions = @(0.0, 0.52, 1.0)
  $brush.InterpolationColors = $b
  return $brush
}
$bodyBrush = New-BBoxAccentBrush 272 430 480 330
$handleBrush = New-BBoxAccentBrush 392 288 240 170

$borderPen = New-Object System.Drawing.Pen($accentBrush, 28)
$g.DrawPath($borderPen, $rectPath)

# Toolbox handle (top semicircle), body, lid seam, latch.
$handlePath = New-Object System.Drawing.Drawing2D.GraphicsPath
$handlePath.AddArc(392, 288, 240, 170, 180, 180)
$handlePen = New-Object System.Drawing.Pen($handleBrush, 36)
$handlePen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$handlePen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawPath($handlePen, $handlePath)

$bodyPath = New-RoundedRectPath 272 430 480 330 40
$g.FillPath($bodyBrush, $bodyPath)

$darkBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(13, 16, 27))
$g.FillRectangle($darkBrush, 272, 512, 480, 22)
$latchPen = New-Object System.Drawing.Pen($bodyBrush, 6)
$g.FillRectangle($darkBrush, 486, 502, 52, 76)
$g.DrawRectangle($latchPen, 486, 502, 52, 76)

$master.Save('${masterPng.replace(/'/g, "''")}', [System.Drawing.Imaging.ImageFormat]::Png)

foreach ($s in @(${sizeList})) {
  $bmp = New-Object System.Drawing.Bitmap($s, $s, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $sg = [System.Drawing.Graphics]::FromImage($bmp)
  $sg.Clear([System.Drawing.Color]::Transparent)
  $sg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $sg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $sg.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $sg.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
  $sg.DrawImage($master, 0, 0, $s, $s)
  $outFile = Join-Path '${outDir.replace(/'/g, "''")}' ("windows-utility-manager-{0}x{0}.png" -f $s)
  $bmp.Save($outFile, [System.Drawing.Imaging.ImageFormat]::Png)
  $sg.Dispose()
  $bmp.Dispose()
}

$latchPen.Dispose()
$darkBrush.Dispose()
$bodyPath.Dispose()
$handlePen.Dispose()
$handlePath.Dispose()
$borderPen.Dispose()
$handleBrush.Dispose()
$bodyBrush.Dispose()
$accentBrush.Dispose()
$bgBrush.Dispose()
$rectPath.Dispose()
$g.Dispose()
$master.Dispose()
`;
  execFileSync('powershell.exe', ['-NoProfile', '-NonInteractive', '-Command', psScript], {
    stdio: 'inherit',
  });
}

function buildIcoBuffer(pngEntries) {
  const header = Buffer.alloc(6);
  header.writeUInt16LE(0, 0);
  header.writeUInt16LE(1, 2);
  header.writeUInt16LE(pngEntries.length, 4);
  let offset = 6 + pngEntries.length * 16;
  const dirs = [];
  const datas = [];
  for (const { size, data } of pngEntries) {
    const entry = Buffer.alloc(16);
    entry.writeUInt8(size >= 256 ? 0 : size, 0);
    entry.writeUInt8(size >= 256 ? 0 : size, 1);
    entry.writeUInt32LE(data.length, 8);
    entry.writeUInt32LE(offset, 12);
    offset += data.length;
    dirs.push(entry);
    datas.push(data);
  }
  return Buffer.concat([header, ...dirs, ...datas]);
}

export function generateIcons() {
  if (!IS_WIN) throw new Error('Icon generator requires Windows (.NET System.Drawing).');
  fs.mkdirSync(PNG_OUT_DIR, { recursive: true });
  fs.mkdirSync(SOCIAL_DIR, { recursive: true });

  fs.writeFileSync(path.join(LOGO_DIR, 'windows-utility-manager-logo.svg'), BRAND_SVG, 'utf8');
  log.ok('Wrote SVG logo (.github/branding/logo/windows-utility-manager-logo.svg)');

  generateMasterAndSizesWindows(PNG_OUT_DIR, MASTER_PNG, ALL_SIZES);
  log.ok('Generated master and PNG set in .github/branding/logo/png/');

  const frames = ICO_SIZES.map((size) => ({ size, data: fs.readFileSync(path.join(PNG_OUT_DIR, 'windows-utility-manager-' + size + 'x' + size + '.png')) }));
  const ico = buildIcoBuffer(frames);
  fs.writeFileSync(path.join(LOGO_DIR, 'windows-utility-manager.ico'), ico);
  fs.writeFileSync(path.join(LOGO_DIR, 'favicon.ico'), ico);
  log.ok('Wrote windows-utility-manager.ico & favicon.ico');

  fs.copyFileSync(path.join(PNG_OUT_DIR, 'windows-utility-manager-512x512.png'), path.join(SOCIAL_DIR, 'avatar-512x512.png'));
  fs.copyFileSync(path.join(PNG_OUT_DIR, 'windows-utility-manager-1024x1024.png'), path.join(SOCIAL_DIR, 'avatar-1024x1024.png'));
  log.ok('Synced .github/branding/social/ avatars');
}

if (isDirectRun(import.meta.url)) {
  runScript('Assets :: Windows Utility Manager Icons', generateIcons);
}
