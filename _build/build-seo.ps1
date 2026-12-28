# SEO helper: injects JSON-LD (Article + BreadcrumbList) into guide pages and builds rss.xml
# from guide/*.html, subjects/*.html and news.html (dates come from sitemap.xml lastmod).
# Usage (from repo root):  powershell -File _build/build-seo.ps1
# NOTE: this file is saved as UTF-8 *with BOM* so Windows PowerShell 5.1 reads the Korean literals correctly.
param([string]$Root = (Split-Path -Parent $PSScriptRoot))
$utf8 = New-Object System.Text.UTF8Encoding($false)
$site = 'https://tutorlove.co.kr'
$brand = '튜터러브'
$inv = [Globalization.CultureInfo]::InvariantCulture

function J([string]$s) { return $s.Replace('\', '\\').Replace('"', '\"') }
function X([string]$s) { return $s.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;') }
function Dec([string]$s) { return [Net.WebUtility]::HtmlDecode($s) }
function Get-Meta([string]$html) {
  $t = [regex]::Match($html, '<title>([^<]*)</title>').Groups[1].Value
  $t = Dec (($t -split ' \| ')[0]).Trim()
  $d = Dec ([regex]::Match($html, '<meta name="description" content="([^"]*)"').Groups[1].Value)
  return @{ title = $t; desc = $d }
}
function Set-Block([string]$html, [string]$block) {
  $html = [regex]::Replace($html, '(?s)\r?\n?<!--SEO:START-->.*?<!--SEO:END-->', '')
  return $html.Replace('</head>', $block + "`n</head>")
}
function Crumbs($pairs) {
  $i = 0
  $els = foreach ($p in $pairs) { $i++; '{"@type":"ListItem","position":' + $i + ',"name":"' + (J $p[0]) + '","item":"' + $p[1] + '"}' }
  return '{"@type":"BreadcrumbList","itemListElement":[' + ($els -join ',') + ']}'
}
$rssLink = '<link rel="alternate" type="application/rss+xml" title="' + $brand + ' RSS" href="/rss.xml">'

# lastmod per URL from sitemap
$sm = [IO.File]::ReadAllText((Join-Path $Root 'sitemap.xml'), $utf8)
$lastmod = @{}
foreach ($m in [regex]::Matches($sm, '<loc>([^<]+)</loc><lastmod>([0-9-]+)</lastmod>')) { $lastmod[$m.Groups[1].Value] = $m.Groups[2].Value }

$items = New-Object System.Collections.ArrayList

# ---- guide pages
foreach ($f in Get-ChildItem (Join-Path $Root 'guide') -Filter *.html) {
  $html = [IO.File]::ReadAllText($f.FullName, $utf8)
  $meta = Get-Meta $html
  if ($f.Name -eq 'index.html') {
    $url = "$site/guide/"
    $ld = '{"@context":"https://schema.org",' + (Crumbs @(@('홈', "$site/"), @('학부모 가이드', $url))).Substring(1)
  } else {
    $url = "$site/guide/" + $f.Name
    $dm = [regex]::Match($html, 'meta-line">[^<]*?(\d{4})\.(\d{2})\.(\d{2})')
    $pub = if ($dm.Success) { $dm.Groups[1].Value + '-' + $dm.Groups[2].Value + '-' + $dm.Groups[3].Value } else { $lastmod[$url] }
    $mod = if ($lastmod[$url]) { $lastmod[$url] } else { $pub }
    $org = '{"@type":"Organization","name":"' + $brand + '","url":"' + $site + '/"'
    $article = '{"@type":"Article","headline":"' + (J $meta.title) + '","description":"' + (J $meta.desc) + '","image":"' + $site + '/og-image.png","datePublished":"' + $pub + 'T09:00:00+09:00","dateModified":"' + $mod + 'T09:00:00+09:00","inLanguage":"ko-KR","mainEntityOfPage":"' + $url + '","author":' + $org + '},"publisher":' + $org + ',"logo":{"@type":"ImageObject","url":"' + $site + '/apple-touch-icon.png"}}}'
    $ld = '{"@context":"https://schema.org","@graph":[' + $article + ',' + (Crumbs @(@('홈', "$site/"), @('학부모 가이드', "$site/guide/"), @($meta.title, $url))) + ']}'
    [void]$items.Add(@{ title = $meta.title; desc = $meta.desc; url = $url; date = $pub; cat = '학부모 가이드' })
  }
  $block = "<!--SEO:START-->`n" + $rssLink + "`n<script type=""application/ld+json"">" + $ld + "</script>`n<!--SEO:END-->"
  [IO.File]::WriteAllText($f.FullName, (Set-Block $html $block), $utf8)
}

# ---- school + program pages
foreach ($dir in @('schools', 'programs')) { if (-not (Test-Path (Join-Path $Root $dir))) { continue }
foreach ($f in Get-ChildItem (Join-Path $Root $dir) -Filter *.html) {
  $html = [IO.File]::ReadAllText($f.FullName, $utf8)
  $meta = Get-Meta $html
  $url = "$site/$dir/" + $f.Name
  $svc = '{"@type":"Service","name":"' + (J $meta.title) + '","serviceType":"1:1 온라인 과외 (Zoom)","description":"' + (J $meta.desc) + '","url":"' + $url + '","areaServed":"KR","provider":{"@type":"EducationalOrganization","name":"' + $brand + '","url":"' + $site + '/"}}'
  $ld = '{"@context":"https://schema.org","@graph":[' + $svc + ',' + (Crumbs @(@('홈', "$site/"), @($meta.title, $url))) + ']}'
  $block = "<!--SEO:START-->`n" + $rssLink + "`n<script type=""application/ld+json"">" + $ld + "</script>`n<!--SEO:END-->"
  [IO.File]::WriteAllText($f.FullName, (Set-Block $html $block), $utf8)
  [void]$items.Add(@{ title = $meta.title; desc = $meta.desc; url = $url; date = $lastmod[$url]; cat = $(if ($dir -eq 'programs') { '프로그램' } else { '학교별 과외' }) })
}
}

# ---- subject pages (JSON-LD lives in _build/template.html; only feed items here)
foreach ($f in Get-ChildItem (Join-Path $Root 'subjects') -Filter *.html) {
  $html = [IO.File]::ReadAllText($f.FullName, $utf8)
  $meta = Get-Meta $html
  $url = "$site/subjects/" + $f.Name
  $d = if ($lastmod[$url]) { $lastmod[$url] } else { '2026-11-19' }
  [void]$items.Add(@{ title = $meta.title; desc = $meta.desc; url = $url; date = $d; cat = '과목 · 시험' })
}

# ---- news page (one item; refreshed with every news update)
$newsJson = [IO.File]::ReadAllText((Join-Path $Root '_build/news.json'), $utf8) | ConvertFrom-Json
$newsJson = @($newsJson | Sort-Object { $_.date } -Descending)
$nd = $newsJson[0].date
$ntitle = '오늘의 뉴스 ' + $nd.Replace('-', '.') + ' 업데이트: ' + $newsJson[0].title
$ndesc = (($newsJson | Where-Object { $_.date -eq $nd } | ForEach-Object { '[' + $_.tag + '] ' + $_.title }) -join ' / ')
[void]$items.Add(@{ title = $ntitle; desc = $ndesc; url = "$site/news.html"; date = $nd; cat = '오늘의 뉴스' })

# ---- rss.xml
$sorted = @($items | Sort-Object @{ Expression = { $_.date }; Descending = $true }, @{ Expression = { $_.url } })
function Rfc([string]$d) { return [datetime]::ParseExact($d, 'yyyy-MM-dd', $inv).AddHours(9).ToString('ddd, dd MMM yyyy HH:mm:ss +0900', $inv) }
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('<?xml version="1.0" encoding="UTF-8"?>')
[void]$sb.AppendLine('<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom">')
[void]$sb.AppendLine('<channel>')
[void]$sb.AppendLine('  <title>' + $brand + ' | 국제학교 · 특목고 입시 가이드와 오늘의 뉴스</title>')
[void]$sb.AppendLine('  <link>' + $site + '/</link>')
[void]$sb.AppendLine('  <description>국제학교 · 외국인학교 · 국제중 · 국제고 · 외고 · 과학고 · 영재학교 · 마이스터고 학생과 학부모를 위한 입시 가이드, 과목별 1:1 온라인 과외 안내, 최신 입시 뉴스</description>')
[void]$sb.AppendLine('  <language>ko</language>')
[void]$sb.AppendLine('  <lastBuildDate>' + (Rfc $sorted[0].date) + '</lastBuildDate>')
[void]$sb.AppendLine('  <atom:link href="' + $site + '/rss.xml" rel="self" type="application/rss+xml"/>')
foreach ($it in $sorted) {
  [void]$sb.AppendLine('  <item>')
  [void]$sb.AppendLine('    <title>' + (X $it.title) + '</title>')
  [void]$sb.AppendLine('    <link>' + $it.url + '</link>')
  [void]$sb.AppendLine('    <guid isPermaLink="' + $(if ($it.cat -eq '오늘의 뉴스') { 'false">' + $it.url + '#' + $it.date } else { 'true">' + $it.url }) + '</guid>')
  [void]$sb.AppendLine('    <category>' + $it.cat + '</category>')
  [void]$sb.AppendLine('    <description>' + (X $it.desc) + '</description>')
  [void]$sb.AppendLine('    <pubDate>' + (Rfc $it.date) + '</pubDate>')
  [void]$sb.AppendLine('  </item>')
}
[void]$sb.AppendLine('</channel>')
[void]$sb.Append('</rss>')
[IO.File]::WriteAllText((Join-Path $Root 'rss.xml'), $sb.ToString().Replace("`r`n", "`n") + "`n", $utf8)
"seo: guides=" + (@($items | Where-Object { $_.cat -eq '학부모 가이드' }).Count) + " rss items=" + $sorted.Count
