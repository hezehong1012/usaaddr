# 全量聚合 Boston ZIP <-> planning_neighborhood 双向映射（SAM 官方数据，可回溯）
$ErrorActionPreference = 'Continue'
$outDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$apiBase = 'https://api.sam.boston.gov/addresses_by_zip'
$retrievedAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')

# 读取已验证的活跃 ZIP（sam_address_count > 0）
$ver = Import-Csv (Join-Path $outDir 'zip_verification.csv')
$active = $ver | Where-Object { [int]$_.sam_address_count -gt 0 } | Sort-Object { [int]$_.zip }

function Invoke-WithRetry($url) {
  $attempt = 0
  while ($attempt -lt 5) {
    $attempt++
    try {
      return Invoke-RestMethod -Uri $url -TimeoutSec 40
    } catch {
      $wait = [Math]::Min([int][Math]::Pow(2, $attempt), 20)
      Write-Output "  retry $attempt after ${wait}s : $($_.Exception.Message)"
      Start-Sleep -Seconds $wait
    }
  }
  throw "persistent failure: $url"
}

$zipToNb = @{}
$manifest = @()
$n = 0
foreach ($row in $active) {
  $zip = $row.zip
  $n++
  $total = [int]$row.sam_address_count
  $pages = [Math]::Ceiling($total / 1000)
  $nbCounts = @{}
  $unknownCount = 0
  $pageUrls = @()
  Write-Output "[$n/$($active.Count)] $zip  total=$total pages=$pages"
  for ($p = 1; $p -le $pages; $p++) {
    $u = "${apiBase}?zip_code=${zip}&page=${p}&page_size=1000"
    $pageUrls += $u
    $resp = Invoke-WithRetry $u
    foreach ($a in $resp.addresses) {
      $nb = $a.planning_neighborhood
      if (-not $nb -or $nb -eq '(unknown)') { $unknownCount++; continue }
      if ($nbCounts.ContainsKey($nb)) { $nbCounts[$nb]++ } else { $nbCounts[$nb] = 1 }
    }
    Start-Sleep -Milliseconds 120
  }
  $check = ($nbCounts.Values | Measure-Object -Sum).Sum + $unknownCount
  if ($check -ne $total) { Write-Output "  WARN count mismatch $zip got=$check expected=$total" }
  if ($unknownCount -gt 0) { Write-Output "  INFO $zip addresses without planning neighborhood: $unknownCount (excluded from neighborhood map)" }
  $zipToNb[$zip] = $nbCounts
  $manifest += [pscustomobject][ordered]@{
    zip = $zip; total = $total; pages = $pages; page_urls = ($pageUrls -join ' | '); retrieved_at = $retrievedAt
  }
}

# 反向映射 neighborhood -> {zip: count}
$nbToZip = @{}
foreach ($zip in $zipToNb.Keys) {
  foreach ($nb in $zipToNb[$zip].Keys) {
    if (-not $nbToZip.ContainsKey($nb)) { $nbToZip[$nb] = @{} }
    $nbToZip[$nb][$zip] = $zipToNb[$zip][$nb]
  }
}

$zipToNb | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $outDir 'zip_neighborhood_map.json') -Encoding UTF8
$nbToZip | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $outDir 'neighborhood_zip_map.json') -Encoding UTF8
$manifest | Export-Csv (Join-Path $outDir 'neighborhood_request_manifest.csv') -NoTypeInformation -Encoding UTF8
Write-Output "ALL DONE. zips=$($zipToNb.Keys.Count), neighborhoods=$($nbToZip.Keys.Count)"
