$ErrorActionPreference = 'Stop'
$repo = 'yuyu1129/tideline'
$tag  = '1.6.0'
$repoDir = 'C:\Users\张海川\Documents\deepseek-harness\default-workspace\tideline-release'

# 取 git 凭据（token 不回显）
$in = "host=github.com`nprotocol=https`n`n"
$cred = ($in | git credential fill) -split "`n"
$token = ($cred | Where-Object { $_ -match '^password=' }) -replace '^password=', ''
$auth = @{ Authorization = "Bearer $token"; 'User-Agent' = 'ps' }

# 已存在则不重复建
$existing = Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases?per_page=20" -Headers $auth
$rel = $existing | Where-Object { $_.tag_name -eq $tag } | Select-Object -First 1
if (-not $rel) {
  $body = @{
    tag_name = $tag
    name     = $tag
    draft    = $false
    body     = @"
## 1.6.0 iPad 适配

- 0–10 评分改为连续分段进度条（点亮到所选分值，点段即打分）
- 新建表单 / ＋菜单 / 任务详情抽屉提到整页顶层，居中弹出 + 半透明遮罩，点遮罩关闭，不再被左栏裁切
- 左右栏边界可拖拽调宽，松手后记忆宽度，下次沿用
- 今日闭环页高度链铺满，右栏列拿满整屏高度、内部滚动
"@
  } | ConvertTo-Json
  $rel = Invoke-RestMethod -Method Post -Uri "https://api.github.com/repos/$repo/releases" -Headers $auth -ContentType 'application/json' -Body $body
  Write-Output "已建 release id=$($rel.id)"
} else {
  Write-Output "release 已存在 id=$($rel.id)"
}

# 上传三件套（已存在同名资产则先删）
$assets = @('main.js', 'styles.css', 'manifest.json')
foreach ($a in $assets) {
  $path = Join-Path $repoDir $a
  $have = $rel.assets | Where-Object { $_.name -eq $a }
  if ($have) {
    Invoke-RestMethod -Method Delete -Uri "https://api.github.com/repos/$repo/releases/assets/$($have.id)" -Headers $auth | Out-Null
  }
  $bytes = [IO.File]::ReadAllBytes($path)
  $uri = "https://uploads.github.com/repos/$repo/releases/$($rel.id)/assets?name=$a"
  $up = Invoke-RestMethod -Method Post -Uri $uri -Headers $auth -ContentType 'application/octet-stream' -Body $bytes
  Write-Output "上传 $a ($($up.size) bytes)"
}
Write-Output '完成'
