# Boston ZIP 官方 SAM API 批量核验脚本（可复现 / 可抽检）
# 数据源: City of Boston SAM API  https://api.sam.boston.gov/addresses_by_zip
# 输出: data/zip_verification.csv  + data/zip_verification_raw.json

$ErrorActionPreference = 'Continue'
$outDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$apiBase = 'https://api.sam.boston.gov/addresses_by_zip'
$retrievedAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')

# 候选 ZIP：合并 Wikipedia(53)、zip-codes.com(50)、mass.gov、ciclt、USPS FAST 提及的全部编码
$candidates = @()
$candidates += 02101..02137
$candidates += 02163, 02196, 02199
$candidates += 02201, 02203, 02204, 02205, 02206, 02208, 02209
$candidates += 02210, 02211, 02212, 02215, 02217, 02222, 02228
$candidates += 02241, 02266, 02283, 02284, 02293, 02295, 02297, 02298
$candidates += 02455, 02467
$candidates = $candidates | ForEach-Object { '{0:D5}' -f [int]$_ } | Sort-Object -Unique

$rows = @()
$raw = @{}
$i = 0
foreach ($zip in $candidates) {
  $i++
  $url = "${apiBase}?zip_code=${zip}&page=1&page_size=1"
  $row = [ordered]@{
    zip = $zip
    sam_address_count = ''
    sample_address = ''
    sample_neighborhood = ''
    api_url = $url
    http_status = ''
    retrieved_at = $retrievedAt
  }
  try {
    $resp = Invoke-RestMethod -Uri $url -TimeoutSec 30
    $row.http_status = 200
    $cnt = [int]$resp.pagination.total_count
    $row.sam_address_count = $cnt
    if ($cnt -gt 0 -and $resp.addresses.Count -gt 0) {
      $a = $resp.addresses[0]
      $row.sample_address = $a.primary_sam_address
      $row.sample_neighborhood = $a.planning_neighborhood
    }
    $raw[$zip] = $resp.pagination
  } catch {
    $row.http_status = "ERROR: $($_.Exception.Message)"
    $raw[$zip] = $null
  }
  $rows += [pscustomobject]$row
  Write-Output ("[{0}/{1}] {2} -> count={3} ({4})" -f $i, $candidates.Count, $zip, $row.sam_address_count, $row.http_status)
  Start-Sleep -Milliseconds 150
}

$csvPath = Join-Path $outDir 'zip_verification.csv'
$jsonPath = Join-Path $outDir 'zip_verification_raw.json'
$rows | Export-Csv -Path $csvPath -NoTypeInformation -Encoding UTF8
$raw | ConvertTo-Json -Depth 5 | Set-Content -Path $jsonPath -Encoding UTF8

$active = ($rows | Where-Object { [int]$_.sam_address_count -gt 0 }).Count
Write-Output "DONE. candidates=$($rows.Count), active_with_addresses=$active"
Write-Output "CSV: $csvPath"
