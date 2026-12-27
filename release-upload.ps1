$ErrorActionPreference = 'Stop'
$repo = 'yuyu1129/tideline'
$tag  = '1.6.1'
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
## 1.6.1 知识树归属与画布平移、圆环彩点、闭环触屏拖拽

- 知识树：子节点新建任务默认归入所在树对应的项目；根节点还没有项目时自动新建项目笔记，任务与项目双向纳入统一系统
- 知识树画布补平移手势：触屏单指 / 鼠标 / 触控板在空白处拖拽即可平移，方向键也可平移；节点拖动与平移互不干扰
- 今日圆环外缘新增想法（蓝点）、情绪（绿 / 红点）分类彩点，沿弧标记当天记录
- 修复今日闭环卡片列在 iPad 上单指拖不动：补齐触屏 / 指针拖拽手势，按钮、输入框、标题条等可交互控件仍正常响应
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
