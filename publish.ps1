param(
  [string]$Ver = '',
  [string]$Msg = ''
)
# 发版：构建 → 拷三件套到发布仓库 → 提交 → 推送
# 用法： .\publish.ps1 -Ver 1.4.1 -Msg "修复xx"
$ErrorActionPreference = 'Stop'
$base = 'C:\Users\张海川\Documents\deepseek-harness\default-workspace'
$src  = Join-Path $base 'tideline-base'
$repo = Join-Path $base 'tideline-release'

Push-Location $src
try {
  Write-Output '— 1/4 类型检查'
  $tsc = & npx tsc --noEmit 2>&1
  if ($tsc) { Write-Output $tsc; throw 'tsc 有输出，先修类型错误' }

  Write-Output '— 2/4 自测 + 样式门禁'
  & node test/run.mjs | Select-Object -Last 2
  & node test/check-style-isolation.mjs | Select-Object -Last 2

  if ($Ver) {
    $m = Join-Path $src 'manifest.json'
    $t = [IO.File]::ReadAllText($m)
    $t = [regex]::Replace($t, '"version":\s*"[^"]+"', "`"version`": `"$Ver`"")
    [IO.File]::WriteAllText($m, $t, (New-Object Text.UTF8Encoding($false)))
    Write-Output "  版本 → $Ver"
  }

  Write-Output '— 3/4 构建'
  & npm run build | Select-Object -Last 1
} finally { Pop-Location }

Copy-Item (Join-Path $src 'dist\main.js')      $repo -Force
Copy-Item (Join-Path $src 'dist\styles.css')   $repo -Force
Copy-Item (Join-Path $src 'dist\manifest.json') $repo -Force

Push-Location $repo
try {
  $v = (Get-Content manifest.json -Raw | ConvertFrom-Json).version
  $vers = Join-Path $repo 'versions.json'
  $map = @{}
  if (Test-Path $vers) { (Get-Content $vers -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $map[$_.Name] = $_.Value } }
  $map[$v] = '1.15.0'
  ($map | ConvertTo-Json) | Set-Content $vers -Encoding utf8

  $msg = if ($Msg) { $Msg } else { "release: $v" }
  git add -A
  git commit -m $msg | Select-Object -Last 2

  # 打 tag 并推送（BRAT 依赖 release；tag 存在后才能网页一键发 Release）
  git tag -d $v 2>$null | Out-Null
  git tag -a $v -m "Tideline $v"
  git push origin main
  git push origin $v
  Write-Output "— 4/4 已推送 $v（含 tag）"

  # 同步一份到两个本地库（桌面端当场生效）
  foreach ($t in @('D:\OneDrive\考公人\.obsidian\plugins\tideline', 'C:\Users\张海川\OneDrive\obsidian\测试\.obsidian\plugins\tideline')) {
    if (Test-Path $t) {
      Copy-Item (Join-Path $repo 'main.js')      $t -Force
      Copy-Item (Join-Path $repo 'styles.css')   $t -Force
      Copy-Item (Join-Path $repo 'manifest.json') $t -Force
      Write-Output "  已同步到 $t"
    }
  }
} finally { Pop-Location }

Write-Output '完成：iPad 上执行 BRAT: Check for updates to all beta plugins'
