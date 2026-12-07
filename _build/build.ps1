param([string]$Data, [string]$Template, [string]$OutDir)
$utf8 = New-Object System.Text.UTF8Encoding($false)
$subjects = [IO.File]::ReadAllText($Data, $utf8) | ConvertFrom-Json
$tpl = [IO.File]::ReadAllText($Template, $utf8)
$schools = [IO.File]::ReadAllText((Join-Path (Split-Path $Data) 'schools.json'), $utf8) | ConvertFrom-Json
function JE([string]$s) { return $s.Replace('\','\\').Replace('"','\"').Replace('<','\u003c') }
function Esc([string]$s) { return $s.Replace('&','&amp;').Replace('<','&lt;').Replace('>','&gt;').Replace('"','&quot;') }
New-Item -ItemType Directory -Force $OutDir | Out-Null

$idx = 0
foreach ($s in $subjects) {
  $C = @($schools.groupC); $D = @($schools.groupD)
  $oc = (0..3 | ForEach-Object { '<strong>' + (Esc $C[($idx * 3 + $_) % $C.Count]) + '</strong>' }) -join ', '
  $od = (0..2 | ForEach-Object { '<strong>' + (Esc $D[($idx * 2 + $_) % $D.Count]) + '</strong>' }) -join ', '
  $gc = ($C | ForEach-Object { '      <li>' + (Esc $_) + '</li>' }) -join "`n"
  $gd = ($D | ForEach-Object { '      <li>' + (Esc $_) + '</li>' }) -join "`n"
  $E = @($schools.groupE); $F = @($schools.groupF); $G = @($schools.groupG); $H = @($schools.groupH)
  $spE = '<strong>' + (Esc $E[$idx % $E.Count]) + '</strong>'
  $spF = '<strong>' + (Esc $F[$idx % $F.Count]) + '</strong>'
  $spG = (0..1 | ForEach-Object { '<strong>' + (Esc $G[($idx * 2 + $_) % $G.Count]) + '</strong>' }) -join ', '
  $spH = (0..1 | ForEach-Object { '<strong>' + (Esc $H[($idx * 2 + $_) % $H.Count]) + '</strong>' }) -join ', '
  $ge = ($E | ForEach-Object { '      <li>' + (Esc $_) + '</li>' }) -join "`n"
  $gf = ($F | ForEach-Object { '      <li>' + (Esc $_) + '</li>' }) -join "`n"
  $gg = ($G | ForEach-Object { '      <li>' + (Esc $_) + '</li>' }) -join "`n"
  $gh = ($H | ForEach-Object { '      <li>' + (Esc $_) + '</li>' }) -join "`n"
  $idx++
  $for = ($s.for | ForEach-Object { '      <div class="for-item"><span class="ck">&#10003;</span><div>' + (Esc $_) + '</div></div>' }) -join "`n"
  $topics = ($s.topics | ForEach-Object {
    $li = ($_.items | ForEach-Object { '<li>' + (Esc $_) + '</li>' }) -join ''
    '      <div class="topic"><h3>' + (Esc $_.h) + '</h3><ul>' + $li + '</ul></div>'
  }) -join "`n"
  $i = 0
  $faq = ($s.faq | ForEach-Object {
    $open = ''; if ($i -eq 0) { $open = ' open' }; $i++
    '      <details' + $open + '><summary>' + (Esc $_.q) + '</summary><p>' + (Esc $_.a) + '</p></details>'
  }) -join "`n"
  $ldfaq = ($s.faq | ForEach-Object { '{"@type":"Question","name":"' + (JE $_.q) + '","acceptedAnswer":{"@type":"Answer","text":"' + (JE $_.a) + '"}}' }) -join ','
  $same = @($subjects | Where-Object { $_.cat -eq $s.cat -and $_.slug -ne $s.slug })
  $rel = ($same | Select-Object -First 3 | ForEach-Object {
    '      <a class="rel" href="/subjects/' + $_.slug + '.html"><div class="ic">' + $_.icon + '</div><h4>' + (Esc $_.title) + '</h4><p>' + (Esc $_.card) + '</p></a>'
  }) -join "`n"
  $pg = $schools.pages.($s.slug)
  $hl = ($pg.h | ForEach-Object { '<strong>' + (Esc $_) + '</strong>' }) -join ', '
  $lead = (Esc $pg.lead).Replace('{S}', $hl)
  $ga = ($schools.groupA | ForEach-Object { '      <li>' + (Esc $_) + '</li>' }) -join "`n"
  $gb = ($schools.groupB | ForEach-Object { '      <li>' + (Esc $_) + '</li>' }) -join "`n"
  $desc =(Esc $s.tagline) + ' ' + [char]0xBB34 + [char]0xB8CC + ' ' + [char]0xC0C1 + [char]0xB2F4 + ' 010-2928-3614'
  $html = $tpl.Replace('{{TITLE}}', (Esc $s.title)).Replace('{{EN}}', (Esc $s.en)).Replace('{{ICON}}', $s.icon).Replace('{{CAT}}', (Esc $s.cat)).Replace('{{TAGLINE}}', (Esc $s.tagline)).Replace('{{INTRO}}', (Esc $s.intro)).Replace('{{FOR}}', $for).Replace('{{TOPICS}}', $topics).Replace('{{FAQ}}', $faq).Replace('{{RELATED}}', $rel).Replace('{{SLUG}}', $s.slug).Replace('{{TITLE_J}}', (JE $s.title)).Replace('{{TAGLINE_J}}', (JE $s.tagline)).Replace('{{LD_FAQ}}', $ldfaq).Replace('{{DESC}}', $desc).Replace('{{SCHOOL_LEAD}}', $lead).Replace('{{GROUP_A}}', $ga).Replace('{{GROUP_B}}', $gb).Replace('{{GROUP_C}}', $gc).Replace('{{GROUP_D}}', $gd).Replace('{{OVS_C}}', $oc).Replace('{{OVS_D}}', $od).Replace('{{GROUP_E}}', $ge).Replace('{{GROUP_F}}', $gf).Replace('{{GROUP_G}}', $gg).Replace('{{GROUP_H}}', $gh).Replace('{{SP_E}}', $spE).Replace('{{SP_F}}', $spF).Replace('{{SP_G}}', $spG).Replace('{{SP_H}}', $spH)
  [IO.File]::WriteAllText((Join-Path $OutDir ($s.slug + '.html')), $html, $utf8)
  "built " + $s.slug
}
