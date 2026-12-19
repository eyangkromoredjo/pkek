# Server lokal sederhana untuk menjalankan aplikasi PKEK.
# Double-click file "Buka Aplikasi PKEK.bat" — jangan tutup jendela hitam ini
# selama aplikasi dipakai. Tutup jendela = aplikasi mati.

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootFull = [IO.Path]::GetFullPath($root)
$port = 8080

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
$listener.Prefixes.Add("http://127.0.0.1:$port/")

try {
  $listener.Start()
} catch {
  Write-Host "Gagal menjalankan server di port $port. Mungkin sudah dipakai program lain." -ForegroundColor Red
  Write-Host $_.Exception.Message
  Read-Host "Tekan Enter untuk keluar"
  exit 1
}

Write-Host ""
Write-Host "===============================================" -ForegroundColor Cyan
Write-Host "  APLIKASI PKEK SEDANG BERJALAN" -ForegroundColor Green
Write-Host "===============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Buka di browser:  http://localhost:$port" -ForegroundColor Yellow
Write-Host ""
Write-Host "  Jangan tutup jendela ini. Untuk berhenti," -ForegroundColor Gray
Write-Host "  tutup jendela ini atau tekan Ctrl+C." -ForegroundColor Gray
Write-Host ""

Start-Process "http://localhost:$port"

$mime = @{
  '.html' = 'text/html; charset=utf-8'
  '.htm'  = 'text/html; charset=utf-8'
  '.png'  = 'image/png'
  '.jpg'  = 'image/jpeg'
  '.jpeg' = 'image/jpeg'
  '.svg'  = 'image/svg+xml'
  '.ico'  = 'image/x-icon'
  '.js'   = 'application/javascript; charset=utf-8'
  '.css'  = 'text/css; charset=utf-8'
  '.json' = 'application/json; charset=utf-8'
  '.txt'  = 'text/plain; charset=utf-8'
  '.md'   = 'text/plain; charset=utf-8'
  '.webmanifest' = 'application/manifest+json'
}

while ($listener.IsListening) {
  try {
    $ctx = $listener.GetContext()
    $rel = $ctx.Request.Url.LocalPath
    if ($rel -eq '/' -or $rel -eq '') { $rel = '/index.html' }
    $rel = [Uri]::UnescapeDataString($rel)
    $file = [IO.Path]::GetFullPath((Join-Path $rootFull ($rel.TrimStart('/') -replace '/', '\')))

    if (-not $file.StartsWith($rootFull, [StringComparison]::OrdinalIgnoreCase)) {
      $ctx.Response.StatusCode = 403
      $ctx.Response.Close()
      continue
    }

    if (Test-Path -LiteralPath $file -PathType Leaf) {
      $bytes = [IO.File]::ReadAllBytes($file)
      $ext = [IO.Path]::GetExtension($file).ToLower()
      $ctx.Response.ContentType = $mime[$ext]
      if (-not $ctx.Response.ContentType) { $ctx.Response.ContentType = 'application/octet-stream' }
      $ctx.Response.ContentLength64 = $bytes.Length
      $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    } else {
      $ctx.Response.StatusCode = 404
      $body = [Text.Encoding]::UTF8.GetBytes('404 - File tidak ditemukan')
      $ctx.Response.OutputStream.Write($body, 0, $body.Length)
    }
    $ctx.Response.Close()
  } catch {
    # abaikan error per-request, server tetap jalan
  }
}
