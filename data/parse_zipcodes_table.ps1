# 解析 zip-codes.com Boston 表格（Type / Population / Alias），保存原始快照并逐行回溯
$ErrorActionPreference = 'Stop'
$outDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$sourceUrl = 'https://www.zip-codes.com/city/ma-boston.asp'
$retrievedAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')

# 1. 抓取并保存原始 HTML 快照
$snapDir = Join-Path $outDir 'source_snapshots'
if (-not (Test-Path $snapDir)) { New-Item -ItemType Directory -Path $snapDir | Out-Null }
$snapPath = Join-Path $snapDir 'zip-codes_ma-boston.html'
$html = (Invoke-WebRequest -Uri $sourceUrl -TimeoutSec 40).Content
Set-Content -Path $snapPath -Value $html -Encoding UTF8

# 2. 定位 tblZIP 的 tbody
$m = [regex]::Match($html, '(?s)id="tblZIP".*?<tbody>(.*?)</tbody>')
if (-not $m.Success) { throw 'tblZIP tbody not found' }
$tbody = $m.Groups[1].Value
$tbodyStart = $m.Groups[1].Index

# 3. 逐行解析
$trs = [regex]::Matches($tbody, '(?s)<tr>(.*?)</tr>')
$rows = @()
$lineNo = 0
foreach ($tr in $trs) {
  $lineNo++
  $tds = [regex]::Matches($tr.Groups[1].Value, '(?s)<td[^>]*>(.*?)</td>') | ForEach-Object {
    ($_.Groups[1].Value -replace '<[^>]+>', '' -replace '&nbsp;', ' ' -replace '\s+', ' ').Trim()
  }
  if ($tds.Count -lt 4) { continue }
  $zip = $tds[0]
  $charOffset = $tbodyStart + $tr.Index
  $rows += [pscustomobject][ordered]@{
    zip = $zip
    type = $tds[1]
    population = ($tds[2] -replace ',', '')
    pct_of_pop = $tds[3]
    alias_names = if ($tds.Count -ge 5) { $tds[4] } else { '' }
    source_url = $sourceUrl
    source_snapshot = 'data/source_snapshots/zip-codes_ma-boston.html'
    source_row = $lineNo
    source_char_offset = $charOffset
    retrieved_at = $retrievedAt
  }
}

$outCsv = Join-Path $outDir 'zipcodes_type_population.csv'
$rows | Export-Csv -Path $outCsv -NoTypeInformation -Encoding UTF8
Write-Output "parsed rows: $($rows.Count)"
$rows | Group-Object type | Select-Object Name, Count | Format-Table -AutoSize
Write-Output "CSV: $outCsv"
Write-Output "snapshot: $snapPath"
