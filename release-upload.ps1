$ErrorActionPreference = 'Stop'
$repo = 'yuyu1129/tideline'
$tag  = '1.6.2'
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
## 1.6.2 知识树测试任务接入统一任务系统，页面间即时双向同步

- 知识树的测试任务（专项测试每 2 天、真题整卷每周）真正接入潮线任务系统：在「任务/」下生成统一任务笔记，今日页、任务页、项目库都能看到并勾选
- 今日页 / 任务页勾完成 → 知识树页立刻同步，并自动弹出「记录一次测试」反馈单，就地填题量、错题归属节点
- 知识树页勾完成 → 任务笔记 status 写回，今日页、任务页当场更新
- 循环任务改为复用同一条任务笔记（只挪 scheduled 日期），不再每轮新增一条，任务清单里也不重复出现
- 正在填表单 / 正在输入 / 窗口不在前台时不刷新页面，避免输入被打断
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
