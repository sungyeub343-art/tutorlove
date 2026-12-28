# Builds schools/*.html from _build/schools-pages/*.txt (saved as UTF-8 with BOM). Then run build-seo.ps1.
param([string]$Root = (Split-Path -Parent $PSScriptRoot), [string]$Folder = 'schools', [string]$CrumbName = '학교별 과외', [string]$CrumbHref = '/#schools')
$u = New-Object System.Text.UTF8Encoding($false)
$base = [IO.File]::ReadAllText("$Root\guide\special-high-school-calendar.html", $u) -replace "`r`n", "`n"
$base = [regex]::Replace($base, '(?s)<!--SEO:START-->.*?<!--SEO:END-->\n', '')
$base = $base.Replace('<a href="/guide/" class="on">', '<a href="/guide/">').Replace('MORE GUIDES', 'RELATED').Replace('content="article"', 'content="website"').Replace('함께 읽으면 좋은 글', '함께 보면 좋은 페이지')
if ($Folder -eq 'schools') { $base = $base.Replace('<a href="/#schools">', '<a href="/#schools" class="on">') }
function Sub([string]$h, [string]$pat, [string]$val) { return [regex]::Replace($h, $pat, { param($m) $m.Groups[1].Value + $val + $m.Groups[2].Value }.GetNewClosure()) }
foreach ($f in Get-ChildItem "$Root\_build\$Folder-pages" -Filter *.txt) {
  $p = ([IO.File]::ReadAllText($f.FullName, $u) -replace "`r`n", "`n") -split "===ARTICLE===\n|===RELATED===\n"
  $m = @{}; foreach ($l in ($p[0].Trim() -split "\n")) { $i = $l.IndexOf(': '); $m[$l.Substring(0, $i)] = $l.Substring($i + 2) }
  $h = $base.Replace('/guide/special-high-school-calendar.html', "/$Folder/$($m.slug).html")
  $h = Sub $h '(<title>).*?(</title>)' $m.title
  $h = Sub $h '(<meta name="description" content=").*?(">)' $m.desc
  $h = Sub $h '(og:title" content=").*?(">)' $m.ogtitle
  $h = Sub $h '(og:description" content=").*?(">)' $m.ogdesc
  $h = Sub $h '(<div class="crumb">).*?(</div>)' ('<a href="/">홈</a> › <a href="' + $CrumbHref + '">' + $CrumbName + '</a> › ' + $m.crumb)
  $h = Sub $h '(<div class="hero-icon">).*?(</div>)' $m.icon
  $h = Sub $h '(<span class="chip">).*?(</span>)' $m.chip
  $h = Sub $h '(<h1>).*?(</h1>)' $m.h1
  $h = Sub $h '(<p class="en">).*?(</p>)' $m.en
  $h = Sub $h '(<p class="tagline">).*?(</p>)' $m.tagline
  $h = Sub $h '(?s)(<article class="article">\n).*?(\n    </article>)' $p[1].TrimEnd()
  $h = Sub $h '(<section class="cta">\s*<div class="wrap">\s*<h2 class="title">).*?(</h2>)' $m.cta_t
  $h = Sub $h '(<section class="cta">\s*<div class="wrap">\s*<h2 class="title">.*?</h2>\s*<p class="lead">).*?(</p>)' $m.cta_l
  $h = Sub $h '(?s)(<div class="related-grid">\n).*?(\n    </div>)' $p[2].TrimEnd()
  [IO.File]::WriteAllText("$Root\$Folder\$($m.slug).html", $h, $u); "wrote $($m.slug)"
}
