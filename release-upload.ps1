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
$bodyText = @"
## 1.6.0 iPad 适配与数据打通

- 知识树画布支持滚轮/触控板双指与双指捏合整体缩放（50%–200%）
- 知识树任务纳入统一任务系统：新建任务写入笔记、完成勾选双向回写，其余页面同步可见
- 各弹窗/抽屉提到整页顶层居中弹出，半透明遮罩，点击遮罩外部关闭
- 昨日复盘三句与习惯小结并入今日页「昨日复盘」区
- 修复任务新建后同步慢/不出现、完成态回写不及时（索引重建后刷新视图）
- 修复知识树部分按钮点击无响应（内联脚本重复声明导致监听未绑定）
- 今日页/右栏卡片铺满与间距微调
"@
if (-not $rel) {
  $body = @{ tag_name = $tag; name = $tag; draft = $false; body = $bodyText } | ConvertTo-Json
  $rel = Invoke-RestMethod -Method Post -Uri "https://api.github.com/repos/$repo/releases" -Headers $auth -ContentType 'application/json' -Body $body
  Write-Output "已建 release id=$($rel.id)"
} else {
  $body = @{ body = $bodyText } | ConvertTo-Json
  Invoke-RestMethod -Method Patch -Uri "https://api.github.com/repos/$repo/releases/$($rel.id)" -Headers $auth -ContentType 'application/json' -Body $body | Out-Null
  Write-Output "release 已存在 id=$($rel.id)，说明已更新"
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
