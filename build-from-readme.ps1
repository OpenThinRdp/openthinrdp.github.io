# Builds https://openthinrdp.com/ from the documents published on GitHub, so the site is never a second copy
# of the documentation: the text rendered by GitHub itself, links pointing to the pages of the site or to GitHub.
# The pages are listed in $site_pages below (badge-login.template and android.template are written by hand). English only (decided 13/10; the Italian pages were removed on 20/10), because a
# translation lags behind and says wrong things. Then llms-full.txt (the main documents whole, for AI assistants) and sitemap.xml.
# Run it after every release (or change of those documents), then commit and push this folder.
#   powershell -ExecutionPolicy Bypass -File build-from-readme.ps1
$ErrorActionPreference = 'Stop'
# the output of gh is UTF-8: read with the console code page (850, 437...) every accented letter, dash, x and arrow came out garbled
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$utf8 = New-Object Text.UTF8Encoding $false
$gh = 'C:\Program Files\GitHub CLI\gh.exe'
if (-not (Test-Path -LiteralPath $gh)) { $gh = 'gh' }   # the GitHub runner of .github/workflows/build.yml: gh on the PATH
$repo = 'OpenThinRdp/openthinrdp'; $blob = "https://github.com/$repo/blob/main"; $raw = "https://raw.githubusercontent.com/$repo/main"
$site = 'https://openthinrdp.com/'
# the state and the price of the two paid features, said here and nowhere else: the pages, the boxes and the home take
# them from these lines. When the sign-in leaves the beta, change $pinStatus and $pinPrice
$pinStatus = 'Beta'
$pinPrice = 'Annual subscription per site: it unlocks the feature for the whole site. Free during the beta, until the end of February 2027.'
$appPrice = 'Annual subscription per site.'
$pinPage = 'thin-client-badge-login.html'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$ver = (& $gh api "repos/$repo/releases/latest" --jq .tag_name) -replace '^v', ''
$otrVer = $ver
# the ISO: in the newest release that has one (not every release is built again as an ISO: an installed device
# updates itself), else the latest release
$iso = try { @((@(& $gh api "repos/$repo/releases?per_page=50") -join "`n" | ConvertFrom-Json) | Where-Object { @($_.assets | Where-Object { $_.name -like '*.iso' }).Count })[0].html_url } catch { $null }
if (-not $iso) { $iso = "https://github.com/$repo/releases/latest" }
# the tools that write the stick, the first download offered (0.4.5): the manager, and the Assistant in its own release
# of the manager repository (assistant-v<version>)
$mrepo = 'OpenThinRdp/openthinrdp-manager'
$mgr = "https://github.com/$mrepo/releases/latest"
$asst = try { @((@(& $gh api "repos/$mrepo/releases?per_page=50") -join "`n" | ConvertFrom-Json) | Where-Object { $_.tag_name -like 'assistant-v*' })[0].html_url } catch { $null }
if (-not $asst) { $asst = "https://github.com/$mrepo/releases" }
# the figures of the home, from where they are true, so no page says one and another page another: the downloads that
# GitHub counts for the image, the manager and the Assistant (not LATEST.txt and the update packages, which installed
# devices fetch by themselves), rounded down to the hundred; the models as counted below
# 211: what the releases taken off GitHub on 2026-12-17 had been downloaded (zip and .exe, counted as below): 197 the
# manager before 1.3.0 (only the manager on the engine in C# kept), 14 Prepare the PC 1.0.0 (the Assistant before it)
$dlCount = 211
foreach ($r in $repo, $mrepo) {
  # the filter here and not in --jq: PowerShell 5.1 drops the double quotes inside an argument of a program
  foreach ($line in @(& $gh api --paginate "repos/$r/releases" --jq '.[].assets[] | [.name, .download_count] | @tsv')) {
    $name, $count = $line -split "`t"
    if ($name -match '\.iso$|^openthinrdp-manager-[0-9.]+\.zip$|\.exe$') { $dlCount += [int]$count }
  }
}
$downloads = if ($dlCount -ge 100) { ([math]::Floor($dlCount / 100) * 100).ToString('N0', [Globalization.CultureInfo]::InvariantCulture) + '+' } else { [string]$dlCount }
# The models (19/12/2026): the tables of "## Models by brand" in docs/hardware.md hold what is written by hand (the
# reports of users, our fleet, the virtual machines); models-seen.txt adds every other model, each under its brand.
# The workflow keeps that file from the anonymous counts in PostHog (model names only; a model once seen stays), so the
# page, its number and the number of the home grow by themselves. The names below were checked one by one (Lenovo by
# its machine type); a model not in the list gets its brand from the maker's name and shows as the device reports it.
$modelMap = @{}
foreach ($l in (@'
Dell Inc. OptiPlex 3000 Thin Client|Dell|Dell OptiPlex 3000 Thin Client|thin client
Dell Inc. Wyse 5070 Thin Client|Dell|Dell Wyse 5070 Thin Client|thin client
Dell Inc. Wyse 3040 Thin Client|Dell|Dell Wyse 3040 Thin Client|thin client
WYSE Dell Wyse Thin Client AIO 5212|Dell|Dell Wyse 5212 all-in-one thin client|all-in-one
WYSE D CLASS|Dell|Dell Wyse D class|thin client
WYSE Z CLASS|Dell|Dell Wyse Z class|thin client
Dell Inc. OptiPlex 3050|Dell|Dell OptiPlex 3050|desktop
Dell Inc. OptiPlex 9020M|Dell|Dell OptiPlex 9020M|mini PC
Dell Inc. OptiPlex Micro 7020|Dell|Dell OptiPlex Micro 7020|mini PC
Dell Inc. Vostro 260s|Dell|Dell Vostro 260s|desktop
Dell Inc. Inspiron 5770|Dell|Dell Inspiron 5770|laptop
Dell Inc. Latitude 7380|Dell|Dell Latitude 7380|laptop
HP t520|HP|HP t520|thin client
HP t530|HP|HP t530|thin client
HP HP Elite t655 Thin Client|HP|HP Elite t655|thin client
HP HP Pro Mini 260 G9 Desktop PC|HP|HP Pro Mini 260 G9|mini PC
HP HP ProDesk 400 G4 DM|HP|HP ProDesk 400 G4 DM|mini PC
HP HP ProDesk 400 G3 MT|HP|HP ProDesk 400 G3 MT|desktop
HP HP ProDesk 400 G6 SFF|HP|HP ProDesk 400 G6 SFF|desktop
HP HP 290 G3 MT Business PC|HP|HP 290 G3 MT|desktop
HP HP ProOne 440 23.8 inch G9 All-in-One Desktop PC|HP|HP ProOne 440 G9 23.8 inch|all-in-one
HP HP EliteBook x360 1030 G2|HP|HP EliteBook x360 1030 G2|laptop
HP HP Pro x360 435 13.3 inch G10 Notebook PC|HP|HP Pro x360 435 G10|laptop
HP HP ZBook Firefly 16 inch G9 Mobile Workstation PC|HP|HP ZBook Firefly 16 G9|laptop
LENOVO 10BV000CFN|Lenovo|Lenovo ThinkCentre M32 (type 10BV)|thin client
LENOVO 10YM004QUS|Lenovo|Lenovo ThinkCentre M630e (type 10YM)|mini PC
LENOVO 20F9003VPB|Lenovo|Lenovo ThinkPad T460s (type 20F9)|laptop
LENOVO 20L8S4NH00|Lenovo|Lenovo ThinkPad T480s (type 20L8)|laptop
LENOVO 20FJS05D00|Lenovo|Lenovo ThinkPad T560 (type 20FJ)|laptop
LENOVO 20U2A0B5CD|Lenovo|Lenovo ThinkPad L14 (type 20U2)|laptop
LENOVO 81A5|Lenovo|Lenovo IdeaPad 120S-14IAP (type 81A5)|laptop
FUJITSU FUTRO S700|Fujitsu|Fujitsu FUTRO S700|thin client
FUJITSU ESPRIMO Q558|Fujitsu|Fujitsu ESPRIMO Q558|mini PC
IGEL Technology GmbH M340C|IGEL|IGEL M340C|thin client
IGEL Technology GmbH M250C|IGEL|IGEL M250C|thin client
IGEL Technology GmbH IGEL-D220|IGEL|IGEL D220|thin client
Centerm C92|Other thin clients|Centerm C92|thin client
Centerm GA690-2|Other thin clients|Centerm GA690-2|thin client
H3C C101|Other thin clients|H3C C101|thin client
WINCOR NIXDORF BEETLE|Other thin clients|Wincor Nixdorf BEETLE|point of sale
ASUSTeK COMPUTER INC. PN41|Mini PCs|ASUS PN41|mini PC
ASUSTeK COMPUTER INC. VM42|Mini PCs|ASUS VM42|mini PC
Intel(R) Client Systems NUC8CCHK|Mini PCs|Intel NUC8CCHK|mini PC
ZOTAC ZBOX-CI323NANO|Mini PCs|ZOTAC ZBOX CI323 nano|mini PC
NA ZBOX-CI327NANO-GS-01|Mini PCs|ZOTAC ZBOX CI327 nano|mini PC
Maxtang EHL30|Mini PCs|Maxtang EHL30|mini PC
Acer Aspire 5552|Other brands|Acer Aspire 5552|laptop
Acer Aspire 5749|Other brands|Acer Aspire 5749|laptop
Acer Aspire ES1-431|Other brands|Acer Aspire ES1-431|laptop
Acer TravelMate B311-32|Other brands|Acer TravelMate B311-32|laptop
ASUSTeK COMPUTER INC. X541UJ|Other brands|ASUS X541UJ|laptop
HUAWEI BOM-WXX9|Other brands|Huawei BOM-WXX9|laptop
Medion P6634|Other brands|Medion P6634|laptop
NEC PC-GN276U1GA|Other brands|NEC PC-GN276U1GA|laptop
Sony Corporation SVF1421L1EW|Other brands|Sony VAIO SVF1421L1EW|laptop
TOSHIBA SATELLITE C50-A-19U|Other brands|Toshiba Satellite C50-A|laptop
TOSHIBA Satellite L300|Other brands|Toshiba Satellite L300|laptop
Wortmann_AG TERRA_PC|Other brands|Wortmann TERRA PC|desktop
Gigabyte Technology Co. Ltd. H110N|Other brands|Gigabyte H110N|self-built PC
Gigabyte Technology Co. Ltd. H97-HD3|Other brands|Gigabyte H97-HD3|self-built PC
ASUS All Series|Other brands|ASUS boards (self-built)|self-built PC
ASUS System Product Name|Other brands|ASUS boards (self-built)|self-built PC
'@ -split "`r?`n")) { $f = $l -split '\|'; if ($f.Count -eq 4) { $modelMap[$f[0]] = $f[1..3] } }

function Get-ModelRow([string]$raw) {
  if ($modelMap.ContainsKey($raw)) { return ,$modelMap[$raw] }
  # hypervisors: one row each, written in the doc
  if ($raw -match 'Virtual|VMware|QEMU|VirtualBox|Parallels|KVM|Xen|Bochs') { return $null }
  # the same check as the workflow, for a name put in models-seen.txt by hand: plain names only
  if ($raw -cnotmatch '^[A-Za-z0-9][A-Za-z0-9 ._()/+,-]{1,59}$' -or $raw -match 'http|www\.') { return $null }
  $brand = 'Other brands'; $name = $raw
  if ($raw -match '^(Dell Inc\.|WYSE) ') { $brand = 'Dell'; $name = 'Dell ' + ($raw -replace '^(Dell Inc\.|WYSE) (Dell )?', '') }
  elseif ($raw -match '^(HP|Hewlett-Packard) ') { $brand = 'HP'; $name = 'HP ' + ($raw -replace '^(HP|Hewlett-Packard) (HP )?', '') }
  elseif ($raw -match '^LENOVO (.+)$') { $brand = 'Lenovo'; $n = $Matches[1]; $name = if ($n -match '^[0-9A-Z]{4,10}$') { 'Lenovo type ' + $n.Substring(0, 4) } else { 'Lenovo ' + $n } }
  elseif ($raw -match '^FUJITSU') { $brand = 'Fujitsu'; $name = 'Fujitsu ' + ($raw -replace '^FUJITSU( CLIENT COMPUTING LIMITED)? ', '') }
  elseif ($raw -match '^IGEL') { $brand = 'IGEL'; $name = 'IGEL ' + ($raw -replace '^IGEL Technology GmbH (IGEL-)?', '') }
  $kind = if ($raw -match 'Thin Client|\bt\d{3}\b|FUTRO|IGEL') { 'thin client' } elseif ($raw -match 'All-in-One|\bAIO\b|ProOne') { 'all-in-one' }
    elseif ($raw -match 'Notebook|Book|ThinkPad|Latitude|Inspiron|Satellite|Aspire|TravelMate|Laptop|IdeaPad') { 'laptop' }
    elseif ($raw -match 'Mini|Micro|\bNUC|ZBOX|\bDM\b|Tiny|\bPN\d') { 'mini PC' } else { '' }
  return ,@($brand, $name, $kind)
}

# what the anonymous counts of a model show (models-status.tsv): a Windows desktop reached, Wi-Fi, the most monitors
function Get-ModelStatus([int[]]$st) {
  if (-not $st[3]) { return 'seen in the anonymous counts' }
  if (-not $st[0]) { return 'starts and gets a network; no session yet' }
  $more = @(); if ($st[1]) { $more += 'Wi-Fi' }; if ($st[2] -ge 2) { $more += "$($st[2]) monitors" }
  '&#9989; works: Windows desktop reached' + $(if ($more) { ', ' + ($more -join ', ') } else { '' })
}

# "## Models by brand" of the doc with the rows of models-seen.txt added; the number of models (the virtual machines
# not counted) put into its first sentence. Returns the doc and the number.
function Merge-Models([string]$doc, [string[]]$seen, [hashtable]$status = @{}) {
  $lines = $doc -split "`r?`n"
  $s = [array]::IndexOf($lines, '## Models by brand')
  if ($s -lt 0) { throw 'docs/hardware.md: the section "## Models by brand" is gone' }
  $e = $s + 1; while ($e -lt $lines.Count -and -not $lines[$e].StartsWith('## ')) { $e++ }
  $intro = @(); $rows = [ordered]@{}; $brand = $null
  for ($i = $s + 1; $i -lt $e; $i++) {
    $l = $lines[$i]
    if ($l.StartsWith('### ')) { $brand = $l.Substring(4).Trim(); if (-not $rows.Contains($brand)) { $rows[$brand] = New-Object Collections.ArrayList } }
    elseif (-not $brand) { $intro += $l }
    elseif ($l -match '^\| ' -and $l -notmatch '^\| (Model|Platform) \|') { [void]$rows[$brand].Add($l) }
  }
  $key = { param($n) ($n -replace '[^A-Za-z0-9]', '').ToLowerInvariant() }
  $have = @{}
  foreach ($b in $rows.Keys) { foreach ($l in $rows[$b]) { $have[(& $key ($l -split '\|')[1])] = 1 } }
  $rank = @{ 'thin client' = 0; 'all-in-one' = 1; 'mini PC' = 2; 'desktop' = 3; 'laptop' = 4; 'point of sale' = 5; 'self-built PC' = 6 }
  # one row a model; names that come out the same (two ASUS boards) take the best of their status
  $auto = @{}; $byKey = @{}
  foreach ($raw in $seen) {
    $r = Get-ModelRow $raw
    if (-not $r) { continue }
    $k = & $key $r[1]
    if ($have[$k]) { continue }
    $st = if ($status.ContainsKey($raw)) { $status[$raw] } else { @(0, 0, 0, 0) }
    if ($byKey.ContainsKey($k)) { $o = $byKey[$k]; $o.St = @(0..2 | ForEach-Object { [Math]::Max($o.St[$_], $st[$_]) }) + [Math]::Max($o.St[3], [int]$status.ContainsKey($raw)); continue }
    $o = [pscustomobject]@{ Brand = $r[0]; Name = $r[1]; Kind = $r[2]; St = @($st[0], $st[1], $st[2], [int]$status.ContainsKey($raw)) }
    $byKey[$k] = $o
    if (-not $auto.ContainsKey($r[0])) { $auto[$r[0]] = New-Object Collections.ArrayList }
    [void]$auto[$r[0]].Add($o)
  }
  $order = @('Dell', 'HP', 'Lenovo', 'Fujitsu', 'IGEL', 'Other thin clients', 'Mini PCs', 'Other brands')
  $order += @($rows.Keys + $auto.Keys | Where-Object { $order -notcontains $_ -and $_ -ne 'Virtual machines' } | Sort-Object -Unique)
  $order += 'Virtual machines'
  $out = New-Object Collections.ArrayList; $n = 0
  foreach ($b in $order) {
    $mine = @(if ($rows.Contains($b)) { $rows[$b] })
    $more = @(if ($auto.ContainsKey($b)) { $auto[$b] | Sort-Object { $(if ($rank.ContainsKey($_.Kind)) { $rank[$_.Kind] } else { 9 }) }, { $_.Name } | ForEach-Object { "| $($_.Name) | $($_.Kind) | $(Get-ModelStatus $_.St) |" } })
    if (-not ($mine + $more)) { continue }
    $head = if ($b -eq 'Virtual machines') { '| Platform | Kind | Status |' } else { '| Model | Kind | Status |' }
    [void]$out.Add("### $b"); [void]$out.Add(''); [void]$out.Add($head); [void]$out.Add('|---|---|---|')
    foreach ($l in $mine + $more) { [void]$out.Add($l) }
    [void]$out.Add('')
    if ($b -ne 'Virtual machines') { $n += $mine.Count + $more.Count }
  }
  # on the site the list is whole: the sentence pointing at the site (for the readers on GitHub) goes
  $text = ($intro -join "`n") -replace '(?s)\nThe tables below hold the reports;.*?grow by themselves\.\n', "`n"
  if ($text -notmatch 'already runs on \d+ different models') { throw 'docs/hardware.md: the sentence with the number of models is gone' }
  $text = $text -replace 'already runs on \d+ different models', "already runs on $n different models"
  $merged = (@($lines[0..$s]) -join "`n") + "`n" + $text.TrimEnd() + "`n`n" + ($out -join "`n") + "`n" + (@($lines[$e..($lines.Count - 1)]) -join "`n")
  return @($merged, $n)
}
$hwRef = if ($env:OTR_DOCS_REF) { "?ref=$($env:OTR_DOCS_REF)" } else { '' }
$hwDoc = if ($env:OTR_HARDWARE_MD) { [IO.File]::ReadAllText($env:OTR_HARDWARE_MD) } else { (& $gh api "repos/$repo/contents/docs/hardware.md$hwRef" -H 'Accept: application/vnd.github.raw') -join "`n" }
$seenModels = @([IO.File]::ReadAllLines((Join-Path $here 'models-seen.txt')) | Where-Object { $_.Trim() })
$modelStatus = @{}
$stFile = Join-Path $here 'models-status.tsv'
if (Test-Path $stFile) { foreach ($l in [IO.File]::ReadAllLines($stFile)) { $f = $l -split "`t"; if ($f.Count -eq 4) { $modelStatus[$f[0]] = @([int]$f[1], [int]$f[2], [int]$f[3]) } } }
$hwMerged, $models = Merge-Models $hwDoc $seenModels $modelStatus
"models: $models ($($seenModels.Count) names seen)"
$today = Get-Date -Format 'yyyy-MM-dd'
$dash = '&#8211;'   # PowerShell 5.1 reads this file as ANSI: no non-ASCII characters in it

# Doc = file of the repository; Url = its address on the site ('' = home, a folder ends with /); Alt = the same page in
# the other language; Faq = FAQPage structured data from its "### question" sections
$site_pages = @(
  @{ Doc = 'README.md'; Url = ''; Lang = 'en'
     Title = "Free thin client OS for RDP, open source $dash OpenThinRDP"; Name = "OpenThinRDP"
     Desc = 'Free, open source thin client OS for Windows Remote Desktop: RDP over UDP, a locked kiosk and a free manager. For any PC, old or new, or thin client.' }
  @{ Doc = 'docs/guides/getting-started.md'; Url = 'getting-started.html'; Lang = 'en'
     Title = "Getting started with OpenThinRDP: USB stick to fleet"; Name = "Getting started with OpenThinRDP"
     Desc = 'Set up the shared folder and the free Windows manager, let it write the USB stick, try a device live, install it and roll out your thin clients.' }
  @{ Doc = 'docs/guides/home.md'; Url = 'home.html'; Lang = 'en'
     Title = "Any PC as a Remote Desktop terminal $dash OpenThinRDP"; Name = "OpenThinRDP at home"
     Desc = 'Reach your Windows PC from any PC, old or new, a thin client or a Raspberry Pi, at home or away with Tailscale. Free, no domain, no server.' }
  # the help to connect (0.3.7): the QR codes of the devices open it at its cases (#name, #remote-desktop-off...)
  @{ Doc = 'docs/guides/cant-connect.md'; Url = 'cant-connect.html'; Lang = 'en'
     Title = "Remote Desktop can't connect? Fix it step by step"; Name = "Can't connect to your Windows PC with Remote Desktop? Step by step"
     Desc = 'Remote Desktop to your PC fails? Name not found, no answer, RDP off, Windows Home, a Microsoft account or Windows Hello PIN: each case, each fix.' }
  # OpenThinRDP Assistant: the short address the devices show (openthinrdp.com/pc)
  @{ Doc = 'docs/guides/pc-setup.md'; Url = 'pc.html'; Lang = 'en'
     Title = "OpenThinRDP Assistant: a Windows PC ready for RDP"; Name = "OpenThinRDP Assistant"
     Desc = 'Free Windows app: one button turns on Remote Desktop and fixes firewall, account, Windows Hello and sleep; one more writes the device''s USB stick.' }
  # the page that sells the manager: the page of its own project (Repo), its questions as FAQPage
  @{ Doc = 'README.md'; Repo = 'OpenThinRdp/openthinrdp-manager'; Url = 'manager.html'; Lang = 'en'; Faq = $true
     Title = "Free RDS, Hyper-V and Proxmox health check tool"; Name = "Free Hyper-V, Proxmox and Remote Desktop health check"
     Desc = 'Find what is broken in Hyper-V, Proxmox, vSphere, Remote Desktop, Citrix, Veeam and certificates before users call. Free, no agent, no server.' }
  @{ Doc = 'badge-login.template'; Url = 'thin-client-badge-login.html'; Lang = 'en'; Local = $true; Faq = $true
     Title = 'Thin client badge, PIN and QR card login &#8211; OpenThinRDP'; Name = 'Badge, PIN and QR card login'
     Desc = 'RFID badge, PIN or QR card login for shared RDP thin clients and workstations: fast user switching, no password typed in front of others.' }
  @{ Doc = 'android.template'; Url = 'android.html'; Lang = 'en'; Local = $true; Faq = $true
     Title = 'Android RDP app with WireGuard VPN built in &#8211; OpenThinRDP'; Name = 'Android app'
     Desc = 'Windows Remote Desktop on Android, coming soon: set up by one QR code, WireGuard inside the app, RDP over UDP, files and printing.' }
  @{ Doc = 'docs/manager.md'; Url = 'manager-guide.html'; Lang = 'en'
     Title = "OpenThinRDP Manager guide: Health Center and fleet"; Name = "OpenThinRDP Manager guide"
     Desc = 'The free OpenThinRDP Manager in full: Health Center for Hyper-V, Proxmox, vSphere, RDS and SQL, certificates, thin client updates, jobs and the vault.' }
  @{ Doc = 'docs/faq.md'; Url = 'faq.html'; Lang = 'en'; Faq = $true
     Title = "Thin client FAQ: IGEL alternative, used devices, slow RDP"; Name = "Thin client FAQ"
     Desc = 'Free IGEL or Dell ThinOS alternative? Which OS for a used Wyse 5070 or HP t630? Old PCs after Windows 10, slow RDP, Remmina or FreeRDP: answered.' }
  @{ Doc = 'docs/alternatives.md'; Url = 'alternatives.html'; Lang = 'en'
     Title = "Thin client OS alternatives compared $dash OpenThinRDP"; Name = "Thin client OS alternatives compared"
     Desc = 'OpenThinRDP next to IGEL OS, Dell ThinOS, Stratodesk, ThinStation, openthinclient and Linux with Remmina: protocol, kiosk, management, licences.' }
  @{ Doc = 'docs/hardware.md'; Url = 'hardware.html'; Lang = 'en'
     Title = "Thin client hardware: Wyse 5070, HP t630, Futro S740"; Name = "Which PCs and thin clients run OpenThinRDP"
     Desc = 'Runs on any 64-bit x86 PC or thin client, UEFI or BIOS: ' + $models + ' models already run it, used Dell Wyse, HP and Fujitsu Futro that fit, BIOS settings.' }
  @{ Doc = 'docs/udp.md'; Url = 'udp.html'; Lang = 'en'
     Title = "RDP over UDP on Linux: fix slow Remote Desktop"; Name = "Remote Desktop slow on Wi-Fi or VPN? RDP over UDP on Linux"
     Desc = 'Remote Desktop laggy on Wi-Fi or VPN? RDP over UDP on Linux with FreeRDP (MS-RDPEUDP), shipped by OpenThinRDP and measured against TCP with loss.' }
  @{ Doc = 'docs/post-quantum.md'; Url = 'post-quantum.html'; Lang = 'en'
     Title = "Post-quantum Remote Desktop: ML-KEM and ML-DSA"; Name = "Post-quantum Remote Desktop: ML-KEM and ML-DSA in a thin client"
     Desc = 'Hybrid X25519MLKEM768 TLS for RDP to Windows 11 and Server 2025, post-quantum SSH, WireGuard PSK, ML-DSA-65 signed updates, and how to turn it on.' }
  @{ Doc = 'docs/guides/replace-dell-thinos.md'; Url = 'replace-dell-thinos.html'; Lang = 'en'
     Title = "Free Dell ThinOS alternative for Wyse and OptiPlex"; Name = "Dell ThinOS alternative"
     Desc = 'Replace Dell ThinOS on Wyse and OptiPlex thin clients with free OpenThinRDP: settings to copy, BIOS, live trial, install, no Wyse Management Suite.' }
  @{ Doc = 'docs/guides/old-pc-thin-client.md'; Url = 'old-pc-thin-client.html'; Lang = 'en'
     Title = "Old PC to thin client after Windows 10 end of support"; Name = "Old PC as a thin client"
     Desc = 'PCs that cannot run Windows 11: make them free, self-updating Remote Desktop thin clients for a Windows PC, RDS or VDI. Requirements, step by step.' }
  @{ Doc = 'docs/guides/used-thin-client.md'; Url = 'used-thin-client.html'; Lang = 'en'
     Title = "OS for used thin clients: Wyse 5070, HP t630, S740"; Name = "Which OS for a used thin client? Dell Wyse 5070, HP t630, t640, Fujitsu Futro S740"
     Desc = 'Free OS for used Dell Wyse 5070, 5060, 3040, HP t630, t640, t620 and Fujitsu Futro S740: model by model, USB install, and which to buy for RDP.' }
  @{ Doc = 'docs/guides/raspberry-pi-thin-client.md'; Url = 'raspberry-pi-thin-client.html'; Lang = 'en'
     Title = "Raspberry Pi thin client for Windows RDP $dash OpenThinRDP"; Name = "Raspberry Pi as a Remote Desktop thin client for Windows"
     Desc = 'A Raspberry Pi 4 as an RDP thin client for Windows, RDS and VDI: the same system as on PCs, an SD card image, and a Pi next to a used x86 thin client.' }
  @{ Doc = 'docs/guides/proxmox-vmware-thin-client.md'; Url = 'proxmox-vmware-thin-client.html'; Lang = 'en'
     Title = "Free thin client for Proxmox, VMware and Nutanix VMs"
     Desc = 'Free thin client OS for Windows VMs on Proxmox VE, VMware ESXi, Nutanix AHV, XCP-ng and KVM: RDP over UDP, USB, webcams, fleet management, no fees.' }
  @{ Doc = 'docs/stories.md'; Url = 'stories.html'; Lang = 'en'
     Title = "OpenThinRDP stories: who runs it, and how it went"; Name = "Stories"
     Desc = 'Who runs OpenThinRDP and how it went, in their own words: the fleet where it started, and yours. Tell your story in a few lines, no account needed.' }
  @{ Doc = 'docs/privacy.md'; Url = 'privacy.html'; Lang = 'en'
     Title = "OpenThinRDP privacy: the anonymous data, and opt-out"; Name = "OpenThinRDP privacy"
     Desc = 'What OpenThinRDP and its manager send: anonymous data at three levels (full, errors, off), never names or users, PostHog EU, no IP kept. Your choice.' }
  @{ Doc = 'CHANGELOG.md'; Url = 'changelog.html'; Lang = 'en'
     Title = "OpenThinRDP changelog: every release"; Name = "OpenThinRDP changelog"
     Desc = 'Every release of OpenThinRDP, newest first: new features, fixes, security updates and major updates of the thin client OS and of its Windows manager.' }
  @{ Doc = 'docs/guides/business.md'; Url = 'business.html'; Lang = 'en'
     Title = "Free thin clients for RDS and VDI $dash OpenThinRDP"; Name = "Free thin clients for Remote Desktop Services and VDI"
     Desc = 'Free thin client OS for RDS, VDI behind an RD Connection Broker and Windows VMs on Hyper-V, Proxmox or VMware: zero-touch, signed updates, no fees.' }
  @{ Doc = 'docs/features.md'; Url = 'features.html'; Lang = 'en'
     Title = "OpenThinRDP features: RDP over UDP, USB, kiosk"; Name = "OpenThinRDP features"
     Desc = 'RDP over UDP, sign-in kiosk, reconnection, USB, webcams and smart cards, shared-folder management, signed updates with rollback, web page screens.' }
  @{ Doc = 'docs/guides.md'; Url = 'guides.html'; Lang = 'en'
     Title = "OpenThinRDP guides: step-by-step how-tos"; Name = "OpenThinRDP guides"
     Desc = 'Every guide by goal: get started, remote desktop, USB and webcams, Wi-Fi, VPN, 802.1X with NPS or FreeRADIUS, RD Gateway, kiosk screens, updates.' }
  @{ Doc = 'docs/configuration.md'; Url = 'settings.html'; Lang = 'en'
     Title = "OpenThinRDP settings: RDP, USB, Wi-Fi, VPN, 802.1X"; Name = "Every OpenThinRDP setting"
     Desc = 'Every thin client setting with its default: brokers, RDP over UDP, RD Gateway, USB and webcams, Wi-Fi, VPN, 802.1X, cloud desktops, kiosk page, logo.' }
  @{ Doc = 'docs/management.md'; Url = 'management.html'; Lang = 'en'
     Title = "Thin client fleet management from a shared folder"; Name = "Managing an OpenThinRDP fleet"
     Desc = 'One shared folder runs the whole thin client fleet: settings per device or group, your logo, remote screen, signed updates with pilots and rollback.' }
  @{ Doc = 'docs/guides/igel-alternative.md'; Url = 'igel-alternative.html'; Lang = 'en'
     Title = "Free IGEL OS alternative for Remote Desktop"; Name = "IGEL OS alternative"
     Desc = 'IGEL is subscription-only since 2026 and OS 11 lost its updates. OpenThinRDP runs on the same x86 devices for free, with RDP over UDP and no server.' }
  @{ Doc = 'docs/guides/hp-thinpro-alternative.md'; Url = 'hp-thinpro-alternative.html'; Lang = 'en'
     Title = "Free HP ThinPro alternative for HP t620, t630, t730"; Name = "HP ThinPro alternative"
     Desc = 'Free open source OS for HP t-series thin clients, tested on t620, t630 and t730: RDP over UDP, two monitors, webcams, Jabra headsets, a free manager.' }
  @{ Doc = 'docs/guides/linux-thin-client.md'; Url = 'linux-thin-client.html'; Lang = 'en'
     Title = "Linux thin client OS: the free options compared"; Name = "Linux thin client OS"
     Desc = 'OpenThinRDP, openthinclient, IGEL OS, ThinStation, Porteus Kiosk and Remmina compared: cost, protocols, management and status in December 2026.' }
  @{ Doc = 'docs/guides/rdp-thin-client.md'; Url = 'rdp-thin-client.html'; Lang = 'en'
     Title = "RDP thin client: free OS for Windows Remote Desktop"; Name = "RDP thin client"
     Desc = 'Turn any PC or used thin client into an RDP thin client for RDS, VDI or a Windows PC: free, open source, RDP over UDP, central management, no fees.' }
  @{ Doc = 'docs/guides/freerdp-kiosk.md'; Url = 'freerdp-kiosk.html'; Lang = 'en'
     Title = "FreeRDP kiosk: a Linux RDP kiosk, ready to use"; Name = "FreeRDP kiosk"
     Desc = 'Build a FreeRDP kiosk by hand, or take one ready: OpenThinRDP boots Linux straight into Windows Remote Desktop, with RDP over UDP and reconnection.' }
  @{ Doc = 'docs/guides/zero-client.md'; Url = 'zero-client.html'; Lang = 'en'
     Title = "Zero client vs thin client: replacing zero clients"; Name = "Zero client or thin client"
     Desc = 'HP ended sales of PCoIP zero clients in May 2026. A free RDP thin client OS gives the same zero-client feel on hardware you can still buy, with UDP.' }
)
# what search engines show of a page: up to about 60 characters of its title and 150 of its description; longer, the
# result is cut in the middle of a word and the words that bring people are lost (19/12/2026). The build stops on one too long
function Get-Shown([string]$s) { [Net.WebUtility]::HtmlDecode($s) }
foreach ($p in $site_pages) {
  if ((Get-Shown $p.Title).Length -gt 60) { throw "title over 60 characters ($((Get-Shown $p.Title).Length)): $($p.Url) $($p.Title)" }
  if ((Get-Shown $p.Desc).Length -gt 150) { throw "description over 150 characters ($((Get-Shown $p.Desc).Length)): $($p.Url)" }
}
# the name of a page in the breadcrumb and in "Read next": its Name, else its title up to the dash
function Get-PageName($p) { if ($p.Name) { $p.Name } else { ($p.Title -split ' &#8211; ')[0] } }
# where each page sits on the site (the breadcrumb) and the pages offered at its end
$section = @{ 'thin-client-badge-login.html' = 'For companies'; 'android.html' = 'Manager'; 'home.html' = 'At home'; 'business.html' = 'For companies'; 'getting-started.html' = 'For companies'; 'replace-dell-thinos.html' = 'For companies'
  'proxmox-vmware-thin-client.html' = 'For companies'; 'used-thin-client.html' = 'For companies'; 'old-pc-thin-client.html' = 'For companies'
  'raspberry-pi-thin-client.html' = 'At home'; 'manager.html' = 'Manager'; 'manager-guide.html' = 'Manager'
  'settings.html' = 'Guides'; 'management.html' = 'Guides'; 'cant-connect.html' = 'At home'; 'pc.html' = 'At home'
  'igel-alternative.html' = 'For companies'; 'hp-thinpro-alternative.html' = 'For companies'; 'linux-thin-client.html' = 'For companies'; 'rdp-thin-client.html' = 'For companies'
  'freerdp-kiosk.html' = 'For companies'; 'zero-client.html' = 'For companies' }
$related = @{
  'thin-client-badge-login.html' = 'business.html', 'manager-guide.html', 'android.html'
  'android.html' = 'manager.html', 'thin-client-badge-login.html', 'business.html'
  'home.html' = 'pc.html', 'cant-connect.html', 'raspberry-pi-thin-client.html'
  'cant-connect.html' = 'pc.html', 'home.html', 'faq.html'
  'pc.html' = 'cant-connect.html', 'home.html', 'privacy.html'
  'business.html' = 'thin-client-badge-login.html', 'getting-started.html', 'manager.html'
  'getting-started.html' = 'business.html', 'manager-guide.html', 'hardware.html'
  'used-thin-client.html' = 'hardware.html', 'replace-dell-thinos.html', 'old-pc-thin-client.html'
  'old-pc-thin-client.html' = 'used-thin-client.html', 'home.html', 'getting-started.html'
  'raspberry-pi-thin-client.html' = 'used-thin-client.html', 'hardware.html', 'home.html'
  'faq.html' = 'home.html', 'business.html', 'used-thin-client.html'
  'alternatives.html' = 'igel-alternative.html', 'replace-dell-thinos.html', 'hp-thinpro-alternative.html'
  'igel-alternative.html' = 'replace-dell-thinos.html', 'hp-thinpro-alternative.html', 'getting-started.html'
  'hp-thinpro-alternative.html' = 'igel-alternative.html', 'used-thin-client.html', 'getting-started.html'
  'linux-thin-client.html' = 'freerdp-kiosk.html', 'igel-alternative.html', 'udp.html'
  'rdp-thin-client.html' = 'used-thin-client.html', 'udp.html', 'getting-started.html'
  'freerdp-kiosk.html' = 'linux-thin-client.html', 'udp.html', 'getting-started.html'
  'zero-client.html' = 'rdp-thin-client.html', 'used-thin-client.html', 'igel-alternative.html'
  'hardware.html' = 'used-thin-client.html', 'old-pc-thin-client.html', 'raspberry-pi-thin-client.html'
  'udp.html' = 'linux-thin-client.html', 'features.html', 'freerdp-kiosk.html'
  'features.html' = 'thin-client-badge-login.html', 'udp.html', 'manager.html'
  'replace-dell-thinos.html' = 'igel-alternative.html', 'hp-thinpro-alternative.html', 'used-thin-client.html'
  'proxmox-vmware-thin-client.html' = 'business.html', 'manager.html', 'getting-started.html'
  'manager.html' = 'manager-guide.html', 'thin-client-badge-login.html', 'android.html'
  'manager-guide.html' = 'manager.html', 'getting-started.html', 'business.html'
  'privacy.html' = 'faq.html', 'features.html', 'business.html'
  'stories.html' = 'igel-alternative.html', 'hardware.html', 'business.html'
  'changelog.html' = 'features.html', 'faq.html', 'getting-started.html'
  'guides.html' = 'getting-started.html', 'settings.html', 'management.html'
  'settings.html' = 'management.html', 'getting-started.html', 'guides.html'
  'management.html' = 'settings.html', 'manager-guide.html', 'guides.html'
}
# the same menu and footer on the home page and on every other page
$navLinks = '<a href="{0}home.html">At home</a><a href="{0}business.html">For companies</a><a href="{0}manager.html">Free manager</a><a href="{0}thin-client-badge-login.html">Badge login</a><a href="{0}android.html">Android app</a><a href="{0}guides.html">Guides</a><a href="{0}features.html">Features</a><a href="{0}faq.html">FAQ</a><a href="https://github.com/OpenThinRdp/openthinrdp">GitHub</a>' -f $site
function Get-Nav([string]$iso) {
@"
<header class="nav">
  <div class="wrap nav-in">
    <a class="brand" href="$site"><img src="${site}img/icon.png" alt="" width="32" height="32"><span>OpenThin<b>RDP</b></span></a>
    <nav aria-label="Main">$navLinks</nav>
    <a class="btn btn-sm" href="${site}#download">Download</a>
    <details class="menu"><summary aria-label="Menu">&#9776;</summary><nav aria-label="Main">$navLinks<a href="${site}#download">Download</a></nav></details>
  </div>
</header>
"@
}
$footHtml = @"
<footer class="foot">
  <div class="wrap foot-in">
    <div><a class="brand" href="$site"><img src="${site}img/icon.png" alt="" width="24" height="24"><span>OpenThin<b>RDP</b></span></a>
      <p>The first open source thin client with RDP over UDP, and a free manager for the servers behind it. Release $ver.</p></div>
    <div class="foot-cols">
      <nav aria-label="For you"><b>For you</b><a href="${site}home.html">At home</a><a href="${site}business.html">For companies</a><a href="${site}stories.html">Stories</a><a href="${site}used-thin-client.html">Used thin clients</a><a href="${site}old-pc-thin-client.html">After Windows 10</a><a href="${site}raspberry-pi-thin-client.html">Raspberry Pi</a><a href="${site}android.html">Android app (coming soon)</a></nav>
      <nav aria-label="Product"><b>Product</b><a href="${site}features.html">Features</a><a href="${site}thin-client-badge-login.html">Badge and PIN login</a><a href="${site}udp.html">RDP over UDP</a><a href="${site}hardware.html">Hardware</a><a href="${site}proxmox-vmware-thin-client.html">Proxmox and VMware</a></nav>
      <nav aria-label="Alternatives"><b>Alternatives</b><a href="${site}alternatives.html">Compare</a><a href="${site}igel-alternative.html">IGEL OS alternative</a><a href="${site}replace-dell-thinos.html">Dell ThinOS alternative</a><a href="${site}hp-thinpro-alternative.html">HP ThinPro alternative</a><a href="${site}linux-thin-client.html">Linux thin client</a><a href="${site}rdp-thin-client.html">RDP thin client</a><a href="${site}freerdp-kiosk.html">FreeRDP kiosk</a><a href="${site}zero-client.html">Zero client</a></nav>
      <nav aria-label="Manager"><b>Manager</b><a href="${site}manager.html">The manager</a><a href="${site}manager-guide.html">Manager guide</a></nav>
      <nav aria-label="Resources"><b>Resources</b><a href="${site}guides.html">Guides</a><a href="${site}getting-started.html">Getting started</a><a href="${site}settings.html">Every setting</a><a href="${site}management.html">Managing the fleet</a><a href="${site}faq.html">FAQ</a><a href="${site}privacy.html">Privacy</a><a href="${site}changelog.html">Changelog</a></nav>
      <nav aria-label="Contact"><b>Contact</b><a href="https://github.com/OpenThinRdp/openthinrdp/discussions">Discussions</a><a href="https://github.com/OpenThinRdp/openthinrdp/issues">Report a problem</a><a href="mailto:info@openthinrdp.com">info@openthinrdp.com</a><a href="https://liberapay.com/Ceschi-Ops">Liberapay</a><a href="https://paypal.me/openthinrdp">PayPal</a></nav>
    </div>
    <p class="fine">Windows and Remote Desktop are trademarks of Microsoft. OpenThinRDP is not affiliated with Microsoft, with openthinclient or with any vendor named here.</p>
  </div>
</footer>
"@
$pages = @{}; foreach ($p in $site_pages) { if (-not $p.ContainsKey('Repo')) { $pages[$p.Doc] = $p.Url } }
$byUrl = @{}; foreach ($p in $site_pages) { $byUrl[$p.Url] = $p }
# the documents an AI assistant should read whole, in llms-full.txt, in this order
$fullDocs = 'README.md', 'docs/guides.md', 'docs/guides/business.md', 'docs/guides/home.md', 'docs/features.md', 'docs/guides/getting-started.md', 'docs/faq.md', 'docs/alternatives.md', 'docs/hardware.md', 'docs/status.md', 'docs/manager.md',
  'docs/guides/igel-alternative.md', 'docs/guides/replace-dell-thinos.md', 'docs/guides/hp-thinpro-alternative.md', 'docs/guides/zero-client.md',
  'docs/guides/linux-thin-client.md', 'docs/guides/rdp-thin-client.md', 'docs/guides/freerdp-kiosk.md',
  'docs/guides/old-pc-thin-client.md', 'docs/guides/used-thin-client.md', 'docs/guides/raspberry-pi-thin-client.md','docs/guides/proxmox-vmware-thin-client.md', 'docs/configuration.md', 'docs/management.md',
  'docs/udp.md', 'docs/post-quantum.md', 'docs/security.md', 'docs/privacy.md', 'docs/stories.md', 'docs/maturity.md'
# the texts of the page around the document
$ui = @{
  en = @{ Download = "Download $ver"; Manager = 'Manager'; Hardware = 'Hardware'; Compare = 'Compare'; Faq = 'FAQ'; FaqUrl = 'faq.html'; Changelog = 'Changelog'
          Other = 'Italiano'; Footer = 'This page is {0} as published on <a href="https://github.com/{1}">GitHub</a>, where the documentation, the releases and the discussions are.' }
  it = @{ Download = "Scarica $ver"; Manager = 'Gestore'; Hardware = 'Hardware'; Compare = 'Confronto'; Faq = 'Domande'; FaqUrl = 'it/faq.html'; Changelog = 'Novit&#224;'
          Other = 'English'; Footer = 'Questa pagina &#232; {0} come pubblicato su <a href="https://github.com/{1}">GitHub</a>, dove ci sono la documentazione, le release e le discussioni.' }
}

# OTR_DOCS_REF=<branch>: a preview built from the documents of a branch not merged yet (never pushed as the site)
$ref = if ($env:OTR_DOCS_REF) { $env:OTR_DOCS_REF } else { '' }
function Get-Doc([string]$doc) { if ($doc -eq 'docs/hardware.md' -and -not $script:otherRepo) { return $hwMerged }; $q = if ($ref -and -not $script:otherRepo) { "?ref=$ref" } else { '' }; (& $gh api "repos/$repo/contents/$doc$q" -H 'Accept: application/vnd.github.raw') -join "`n" }

# a path relative to the folder of the document, as a path of the repository
function Resolve-RepoPath([string]$dir, [string]$p) {
  $parts = [System.Collections.Generic.List[string]]::new()
  foreach ($s in (($(if ($dir) { "$dir/" } else { '' }) + $p) -split '/')) {
    if ($s -eq '..') { if ($parts.Count) { $parts.RemoveAt($parts.Count - 1) } } elseif ($s -and $s -ne '.') { $parts.Add($s) }
  }
  $parts -join '/'
}

# FAQPage structured data from a document made of "### question" and its answer: the answer as plain text
function Get-FaqJson([string]$md) {
  $items = foreach ($m in [regex]::Matches($md, '(?ms)^### (.+?)\r?\n(.+?)(?=^#{1,3} |\z)')) {
    $a = (($m.Groups[2].Value -replace '\[([^\]]+)\]\([^)]+\)', '$1') -replace '[`*]', '') -replace '\s+', ' '
    [ordered]@{ '@type' = 'Question'; name = $m.Groups[1].Value.Trim(); acceptedAnswer = [ordered]@{ '@type' = 'Answer'; text = $a.Trim() } }
  }
  ConvertTo-Json ([ordered]@{ '@context' = 'https://schema.org'; '@type' = 'FAQPage'; mainEntity = @($items) }) -Depth 6 -Compress
}

# the form of the stories (stories.html): sent only by its button, as one event of the website (count.js) to PostHog,
# where we read them; published by hand, and only with the yes of the box. No account and no e-mail asked. A field
# no person sees and a send in less than 5 s after the page opened are taken for a robot: thanked, never sent.
$storyHtml = @'
<form class="story" id="story" autocomplete="off">
<label>Your story <span class="need">*</span><textarea name="story" required minlength="30" maxlength="3000" rows="7" placeholder="What you run it on, what for, how it went, what you would change"></textarea></label>
<div class="row2">
<label>Name, if you want it shown<input name="name" maxlength="60"></label>
<label>Company or role, if you want it shown<input name="company" maxlength="80"></label>
</div>
<div class="row2">
<label>How many devices<select name="devices"><option value="">-</option><option>1</option><option>2-10</option><option>11-50</option><option>51-200</option><option>more than 200</option></select></label>
<label>What they replace<select name="replacing"><option value="">-</option><option>IGEL OS</option><option>Dell ThinOS</option><option>HP ThinPro</option><option>Windows on the PC</option><option>another thin client OS</option><option>nothing, new devices</option></select></label>
</div>
<label class="hp" aria-hidden="true">Leave this empty<input name="website" tabindex="-1"></label>
<label class="check"><input type="checkbox" name="publish"> You may publish it on this page, with the name and company I wrote</label>
<button class="btn" type="submit">Send the story</button>
<p class="fine" id="story-note"></p>
</form>
<script>
document.getElementById('story').addEventListener('submit', function (e) {
  e.preventDefault();
  var f = e.target, note = document.getElementById('story-note'), v = function (n) { return (f.elements[n].value || '').trim(); };
  if (v('story').length < 30) { note.textContent = 'A few more words, please (30 characters at least).'; return; }
  var done = function () { f.innerHTML = '<p class="thanks">Thank you: your story reached us. We read every one; it appears here only if you ticked the box.</p>'; };
  if (v('website') || performance.now() < 5000) { done(); return; }
  var p = { $lib: 'openthinrdp-site', $process_person_profile: false, $current_url: location.origin + location.pathname,
    story: v('story'), name: v('name'), company: v('company'), devices: v('devices'), replacing: v('replacing'),
    publish: f.elements.publish.checked ? 'yes' : 'no' };
  if (location.hostname !== 'openthinrdp.com') { note.textContent = 'Not sent: this copy is not the website.'; return; }
  f.querySelector('button').disabled = true;
  fetch('https://eu.i.posthog.com/i/v0/e/', { method: 'POST', headers: { 'Content-Type': 'text/plain' },
    body: JSON.stringify({ api_key: 'phc_BEG5o8qxzJmJpuRfKbA9EZ6TvTy35NeDUFGWfbQx2cFx', event: 'site_story', distinct_id: (crypto.randomUUID ? crypto.randomUUID() : String(Date.now())), properties: p, timestamp: new Date().toISOString() }) })
    .then(function (r) { if (!r.ok) throw r; done(); })
    .catch(function () { f.querySelector('button').disabled = false; note.textContent = 'It did not go through: try again in a moment, or write it in the discussions on GitHub.'; });
});
</script>
'@

# the search box of the models (hardware.html): every word typed must be in the row or in its brand; brands with no row
# left are hidden, and how many rows are shown is said
$findHtml = @'
<div class="find"><input type="search" id="find" placeholder="Search a model: Wyse 5070, t630, ThinkPad, laptop..." aria-label="Search the models" autocomplete="off"><span id="find-n" aria-live="polite"></span></div>
<script>
// after the whole page is read: this script comes before the tables it searches
document.addEventListener('DOMContentLoaded', function () {
  var box = document.getElementById('find'), out = document.getElementById('find-n'), groups = [], g = null;
  for (var el = box.parentNode.nextElementSibling; el; el = el.nextElementSibling) {
    if (el.querySelector('h2')) break;
    if (el.querySelector('h3')) { g = { head: el, parts: [], rows: [] }; groups.push(g); continue; }
    if (!g) continue;
    g.parts.push(el);
    var rs = el.querySelectorAll('tbody tr');
    for (var i = 0; i < rs.length; i++) g.rows.push({ tr: rs[i], text: (g.head.textContent + ' ' + rs[i].textContent).toLowerCase() });
  }
  box.addEventListener('input', function () {
    var words = box.value.toLowerCase().split(/\s+/).filter(Boolean), shown = 0, total = 0;
    groups.forEach(function (g) {
      var any = 0;
      g.rows.forEach(function (r) {
        var ok = words.every(function (w) { return r.text.indexOf(w) >= 0; });
        r.tr.hidden = !ok; if (ok) any++;
      });
      shown += any; total += g.rows.length;
      g.head.hidden = !any; g.parts.forEach(function (p) { p.hidden = !any; });
    });
    out.textContent = words.length ? (shown ? shown + ' of ' + total : 'Not in the list yet: tell us how it went in the discussions') : '';
  });
});
</script>
'@

# the words of the two paid features and the downloads, into a page written here
function Set-Words([string]$html) {
  $html = $html.Replace('{{SITE}}', $site).Replace('{{MGR}}', $mgr).Replace('{{THIN}}', $thin)
  $html = $html.Replace('{{PIN_STATUS}}', $pinStatus).Replace('{{PIN_PRICE}}', $pinPrice).Replace('{{APP_PRICE}}', $appPrice)
  if ($html -match '\{\{[A-Z_]+\}\}') { throw "a {{...}} left: $($Matches[0])" }
  $html
}
# FAQPage structured data of a page written here: the questions of <div id="faq-list">
function Get-HtmlFaqJson([string]$html) {
  $list = [regex]::Match($html, '(?s)<div id="faq-list">(.*?)</div>').Groups[1].Value
  $items = foreach ($m in [regex]::Matches($list, '(?s)<h3[^>]*>(.+?)</h3>\s*<p>(.+?)</p>')) {
    [ordered]@{ '@type' = 'Question'; name = [Net.WebUtility]::HtmlDecode($m.Groups[1].Value)
      acceptedAnswer = [ordered]@{ '@type' = 'Answer'; text = [Net.WebUtility]::HtmlDecode(($m.Groups[2].Value -replace '<[^>]+>', '')) } }
  }
  if (-not @($items).Count) { throw 'no question in faq-list' }
  ConvertTo-Json ([ordered]@{ '@context' = 'https://schema.org'; '@type' = 'FAQPage'; mainEntity = @($items) }) -Depth 6 -Compress
}
$thin = "https://github.com/$repo/releases"
$promoHtml = "<div class=`"promo`"><p><strong><a href=`"$site$pinPage`">Shared workstations: sign in with a badge, a PIN or a QR card</a></strong></p><p>$pinPrice</p><p><a href=`"${site}android.html`">OpenThinRDP for Android, the RDP app with the VPN inside: coming soon</a></p></div>"

function Build-Page($p) {
  $t = $ui[$p.Lang]
  $file = if ($p.Url -eq '' -or $p.Url.EndsWith('/')) { $p.Url + 'index.html' } else { $p.Url }
  if ($p.Local) {
    $md = ''
    $body = Set-Words ([IO.File]::ReadAllText((Join-Path $here $p.Doc), $utf8))
  } else {
  $md = Get-Doc $p.Doc
  $tmp = [IO.Path]::GetTempFileName(); [IO.File]::WriteAllText($tmp, $md, $utf8)
  # mode=markdown, not gfm: gfm (the mode of issue comments) turns every line break of the source into <br>, cutting
  # the paragraphs in the middle of a sentence
  $body = (& $gh api markdown -f mode=markdown -F "text=@$tmp") -join "`n"
  Remove-Item $tmp
  $doc = $p.Doc; $dir = if ($doc.Contains('/')) { $doc.Substring(0, $doc.LastIndexOf('/')) } else { '' }
  # relative links -> the page of the site when there is one, else the repository on GitHub (anchors inside stay); the
  # files of another repository (the manager) stay there: its CHANGELOG.md is not the one of changelog.html
  $body = [regex]::Replace($body, 'href="(?!https?:|#|mailto:)([^"#]*)(#[^"]*)?"', {
    param($m) $r = Resolve-RepoPath $dir $m.Groups[1].Value; $a = $m.Groups[2].Value
    if (-not $script:otherRepo -and $pages.ContainsKey($r)) { 'href="' + $site + $pages[$r] + $a + '"' }
    elseif ($r -match '\.(png|jpe?g|webp|gif)$') { 'href="' + "$raw/$r" + '"' }   # a click on a screenshot: the picture, not its page on GitHub
    else { 'href="' + "$blob/$r$a" + '"' } })
  # ?from=readme... marks the visits a README sends from GitHub (count.js): inside the site the tag must go
  $body = [regex]::Replace($body, '(href="https://openthinrdp\.(?:com|github\.io)/[^"?#]*)\?from=[^"#]*', '$1')
  $body = [regex]::Replace($body, 'src="(?!https?:|data:)([^"]+)"', { param($m) 'src="' + "$raw/" + (Resolve-RepoPath $dir $m.Groups[1].Value) + '"' })
  # the API gives the headings no id (GitHub's own page adds them with a script): the same ids as on GitHub, so
  # that #anchors inside the page and from other pages work
  # in markdown mode the anchors come as id="user-content-..." (GitHub's own script maps #x to them): the plain id
  $body = $body -replace 'id="user-content-', 'id="'
  $seen = @{}
  $body = [regex]::Replace($body, '<h([1-6]) dir="auto">(.*?)</h\1>', {
    param($m) $s0 = [Net.WebUtility]::HtmlDecode(($m.Groups[2].Value -replace '<[^>]+>', '')).Trim().ToLowerInvariant()
    $s = (($s0 -replace '[^\p{L}\p{Nd}\s_-]', '') -replace '\s', '-')
    if ($seen.ContainsKey($s)) { $seen[$s]++; $s = "$s-$($seen[$s])" } else { $seen[$s] = 0 }
    "<h$($m.Groups[1].Value) id=`"$s`" dir=`"auto`">$($m.Groups[2].Value)</h$($m.Groups[1].Value)>" }, 'Singleline')
  }
  # the models by brand: a search box over every table of the section, before its first brand
  # the stories: their form under "Tell your story"
  if ($p.Url -eq 'stories.html') {
    $re = [regex]'(id="tell-your-story"[\s\S]*?</div>[\s\S]*?</p>)'
    if (-not $re.IsMatch($body)) { throw 'stories.html: no "Tell your story" section with its paragraph' }
    $body = $re.Replace($body, { param($m) $m.Groups[1].Value + $storyHtml }, 1)
  }
  if ($p.Url -eq 'hardware.html') {
    $re = [regex]'(id="models-by-brand"[\s\S]*?)(<div class="markdown-heading"><h3)'
    if (-not $re.IsMatch($body)) { throw 'hardware.html: no brand table after "Models by brand"' }
    $body = $re.Replace($body, { param($m) $m.Groups[1].Value + $findHtml + $m.Groups[2].Value }, 1)
  }
  # At home and For companies: the download right under the title, not only at the bottom of the page
  $top = @{ 'home.html' = @($asst, 'Download the Assistant', 'set-up-in-two-minutes'); 'business.html' = @($mgr, 'Download the manager', 'rolling-it-out') }[$p.Url]
  if ($top) {
    $re = [regex]'</h1>[\s\S]*?</div>'
    if (-not $re.IsMatch($body)) { throw "$($p.Url): no title to put the buttons under" }
    $buttons = "<div class=`"ctas`"><a class=`"btn`" href=`"$($top[0])`">&#11015; $($top[1])</a><a class=`"btn btn-ghost`" href=`"#$($top[2])`">How it works</a></div>"
    $body = $re.Replace($body, { param($m) $m.Value + "`n" + $buttons }, 1)
  }
  # the boxes that lead to the pages of the two paid features, under the title (and the download) of the main pages
  if ($p.Url -in 'business.html', 'features.html', 'manager.html', 'manager-guide.html') {
    $re = [regex]$(if ($top) { '</h1>[\s\S]*?</div>\s*<div class="ctas">[\s\S]*?</div>' } else { '</h1>[\s\S]*?</div>' })
    if (-not $re.IsMatch($body)) { throw "$($p.Url): no title to put the box under" }
    $body = $re.Replace($body, { param($m) $m.Value + "`n" + $promoHtml }, 1)
  }
  $url = $site + $p.Url
  $alt = ''; $other = ''
  if ($p.ContainsKey('Alt') -and ($site_pages | Where-Object { $_.Url -eq $p.Alt -and $_.Doc -ne $p.Doc })) {
    $o = $site_pages | Where-Object { $_.Url -eq $p.Alt } | Select-Object -First 1
    $alt = "<link rel=`"alternate`" hreflang=`"$($p.Lang)`" href=`"$url`">`n<link rel=`"alternate`" hreflang=`"$($o.Lang)`" href=`"$site$($o.Url)`">"
    if ($p.Lang -eq 'en') { $alt += "`n<link rel=`"alternate`" hreflang=`"x-default`" href=`"$url`">" } else { $alt += "`n<link rel=`"alternate`" hreflang=`"x-default`" href=`"$site$($o.Url)`">" }
    $other = "<a href=`"$site$($o.Url)`" hreflang=`"$($o.Lang)`">$($t.Other)</a>"
  } elseif ($p.Lang -eq 'it') {
    $other = "<a href=`"$site`" hreflang=`"en`">$($t.Other)</a>"
  }
  $faqLd = if ($p.Faq) { "<script type=`"application/ld+json`">" + $(if ($p.Local) { Get-HtmlFaqJson $body } else { Get-FaqJson $md }) + "</script>" } else { '' }
  $footer = if ($p.Local) { "Questions and ideas: <a href=`"https://github.com/$repo/discussions`">discussions on GitHub</a> or <a href=`"mailto:info@openthinrdp.com`">info@openthinrdp.com</a>." }
    else { $t.Footer -f "<a href=`"$blob/$doc`">$doc</a>", $repo }
  # breadcrumb: Home > the part of the site > this page, on the page and as BreadcrumbList for search engines
  $name = Get-PageName $p
  $crumbs = @(@{ n = 'Home'; u = $site })
  $sec = $section[$p.Url]
  if ($sec) { $su = $site + @{ 'At home' = 'home.html'; 'For companies' = 'business.html'; 'Manager' = 'manager.html'; 'Guides' = 'guides.html' }[$sec]; if ($su -ne $url) { $crumbs += @{ n = $sec; u = $su } } }
  $crumbs += @{ n = $name; u = $url }
  $crumbHtml = ($crumbs | Select-Object -SkipLast 1 | ForEach-Object { "<a href=`"$($_.u)`">$($_.n)</a>" }) -join ' <span>&#8250;</span> '
  $crumbHtml = "<nav class=`"crumbs`" aria-label=`"Breadcrumb`">$crumbHtml <span>&#8250;</span> <span>$name</span></nav>"
  $i = 0; $crumbLd = ConvertTo-Json ([ordered]@{ '@context' = 'https://schema.org'; '@type' = 'BreadcrumbList'
    itemListElement = @($crumbs | ForEach-Object { $i++; [ordered]@{ '@type' = 'ListItem'; position = $i; name = [Net.WebUtility]::HtmlDecode($_.n); item = $_.u } }) }) -Depth 5 -Compress
  # the pages offered at the end
  $rel = foreach ($r in @($related[$p.Url] | Where-Object { $_ })) { $q = $byUrl[$r]; if ($q) {
    $d = $q.Desc   # whole: every description is within 150 characters (checked above)
    "<a href=`"$site$r`"><b>$(Get-PageName $q)</b><span>$d</span></a>" } }
  $relHtml = if ($rel) { "<section class=`"related`"><div class=`"wrap`"><p class=`"eyebrow`">Read next</p><div class=`"rel`">$($rel -join '')</div></div></section>" } else { '' }
  $cta = if ($p.ContainsKey('Repo')) { "<h2>Know what is broken before your users call.</h2><p class=`"fine`">Free, nothing to install, no agent: download, extract, run.</p><div class=`"ctas center`"><a class=`"btn`" href=`"https://github.com/$repo/releases/latest`">&#11015; Download the manager</a><a class=`"btn btn-ghost`" href=`"${site}manager-guide.html`">The guide</a></div>" } else { "<h2>Your thin client, set up by itself.</h2><p class=`"fine`">Free. The tool writes the USB stick already pointed at your PC or your broker: boot, sign in, your Windows desktop.</p><div class=`"ctas center`"><a class=`"btn`" href=`"$asst`">&#11015; At home: the Assistant</a><a class=`"btn`" href=`"$mgr`">&#11015; For a company: the manager</a><a class=`"btn btn-ghost`" href=`"$iso`">Just the ISO</a></div>" }
  # what search engines read of the program of the page; not for a page written here: neither a free program nor one to
  # download yet
  $swLd = if ($p.Local) { '' } else { @"
<script type="application/ld+json">
{"@context":"https://schema.org","@type":"SoftwareApplication","name":"$(if ($p.ContainsKey('Repo')) { 'OpenThinRDP Manager' } else { 'OpenThinRDP' })","applicationCategory":"$(if ($p.ContainsKey('Repo')) { 'UtilitiesApplication' } else { 'OperatingSystem' })",
 "operatingSystem":"$(if ($p.ContainsKey('Repo')) { 'Windows' } else { 'Debian 13 (Linux)' })","softwareVersion":"$ver","license":"https://github.com/$repo/blob/main/$(if ($p.ContainsKey('Repo')) { 'LICENSE.md' } else { 'LICENSE' })",
 "offers":{"@type":"Offer","price":"0","priceCurrency":"EUR"},"url":"$site",
 "downloadUrl":"https://github.com/$repo/releases/latest","codeRepository":"https://github.com/$repo"}
</script>
"@ }
  if ($p.Url -eq $pinPage) { $cta = "<h2>Give your people a badge instead of a password.</h2><p class=`"fine`">$pinPrice</p><div class=`"ctas center`"><a class=`"btn`" href=`"$thin`">&#11015; The thin client</a><a class=`"btn btn-ghost`" href=`"$mgr`">&#11015; The manager</a></div>" }
  if ($p.Url -eq 'android.html') { $cta = "<h2>Coming soon. Get your site ready.</h2><p class=`"fine`">$appPrice</p><div class=`"ctas center`"><a class=`"btn`" href=`"$mgr`">&#11015; The manager</a><a class=`"btn btn-ghost`" href=`"$thin`">The thin client</a></div>" }
  $html = @"
<!doctype html>
<html lang="$($p.Lang)">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$($p.Title)</title>
<meta name="description" content="$($p.Desc)">
<link rel="canonical" href="$url">
$alt
<link rel="icon" href="${site}img/icon.png">
<link rel="alternate" type="text/plain" href="${site}llms-full.txt" title="The documentation in one text file">
<link rel="alternate" type="application/atom+xml" href="${site}feed.xml" title="OpenThinRDP: releases and pages">
<meta property="og:type" content="website">
<meta property="og:site_name" content="OpenThinRDP">
<meta property="og:locale" content="$(if ($p.Lang -eq 'it') { 'it_IT' } else { 'en_US' })">
<meta property="og:title" content="$($p.Title)">
<meta property="og:description" content="$($p.Desc)">
<meta property="og:url" content="$url">
<meta property="og:image" content="${site}img/social.png">
<meta name="twitter:card" content="summary_large_image">
<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/github-markdown-css/5.8.1/github-markdown-dark.min.css">
<link rel="preload" href="${site}fonts/inter-latin.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="${site}landing.css">
<link rel="stylesheet" href="${site}style.css">
<script type="application/ld+json">$crumbLd</script>
$swLd
$faqLd
</head>
<body class="doc">
$(Get-Nav $iso)
<div class="wrap">$crumbHtml</div>
<main class="markdown-body">
$body
<p class="source">$footer</p>
</main>
$relHtml
<section class="final"><div class="wrap center">$cta</div></section>
$footHtml
<script async src="/count.js"></script>
</body>
</html>
"@
  $path = Join-Path $here ($file -replace '/', '\')
  New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
  [IO.File]::WriteAllText($path, $html, $utf8)
  "${file}: $doc, release $ver, $([math]::Round($html.Length/1KB)) KB"
}

foreach ($p in $site_pages) {
  # a page of another repository (the manager): its text, links, downloads and version from there
  $script:otherRepo = $p.ContainsKey('Repo')
  if ($p.ContainsKey('Repo')) { $keep = $repo, $blob, $raw, $ver; $script:repo = $p.Repo; $script:blob = "https://github.com/$($p.Repo)/blob/main"; $script:raw = "https://raw.githubusercontent.com/$($p.Repo)/main"; $script:ver = (& $gh api "repos/$($p.Repo)/releases/latest" --jq .tag_name) -replace '^v', '' }
  Build-Page $p
  if ($p.ContainsKey('Repo')) { $script:repo, $script:blob, $script:raw, $script:ver = $keep }
}
# the home page is the designed landing (landing.template + landing.css), with the facts of the README; the README itself
# stays the source of every other page
$script:otherRepo = $false
# not named .html: GitHub Pages would serve it as a second home page full of {{...}}. Its title and description are
# those of the README in $site_pages
$homePage = $site_pages | Where-Object { $_.Url -eq '' }
# the banner of the home: to the 0.5.0 in the changelog once it is there, else to the top of the page
$news = if ([IO.File]::ReadAllText((Join-Path $here 'changelog.html')) -match 'id="(050-[^"]*)"') { '#' + $Matches[1] } else { '' }
$land = [IO.File]::ReadAllText((Join-Path $here 'landing.template')).Replace('{{TITLE}}', $homePage.Title).Replace('{{DESC}}', $homePage.Desc).Replace('{{NAV}}', (Get-Nav $iso)).Replace('{{NEWS}}', $news).Replace('{{FOOT}}', $footHtml).Replace('{{SITE}}', $site).Replace('{{VER}}', $ver).Replace('{{ISO}}', $iso).Replace('{{MGR}}', $mgr).Replace('{{ASSIST}}', $asst).Replace('{{PIN_PRICE}}', $pinPrice).Replace('{{APP_PRICE}}', $appPrice).Replace('{{PIN_STATUS}}', $pinStatus).Replace('{{DOWNLOADS}}', $downloads).Replace('{{MODELS}}', $models)
if ($land -match 'noindex|\{\{[A-Z_]+\}\}') { throw "index.html: noindex or a {{...}} left: $($Matches[0])" }
[IO.File]::WriteAllText((Join-Path $here 'index.html'), $land, $utf8); "index.html: landing, release $ver"
# 404.html: GitHub Pages shows it for any address that does not exist; the menu and the ways in, not a dead end
$nf = @"
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Page not found $dash OpenThinRDP</title>
<meta name="robots" content="noindex">
<link rel="icon" href="${site}img/icon.png">
<link rel="preload" href="${site}fonts/inter-latin.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="${site}landing.css">
<link rel="stylesheet" href="${site}style.css">
</head>
<body class="doc">
$(Get-Nav $iso)
<section><div class="wrap center"><p class="eyebrow">404</p><h1>This page does not exist (any more).</h1>
<p class="lead center">The documentation moves now and then. One of these is probably what you were looking for:</p>
<div class="ctas center"><a class="btn" href="$site">Home</a><a class="btn btn-ghost" href="${site}home.html">At home</a><a class="btn btn-ghost" href="${site}business.html">For companies</a><a class="btn btn-ghost" href="${site}faq.html">FAQ</a></div></div></section>
$footHtml
</body>
</html>
"@
[IO.File]::WriteAllText((Join-Path $here '404.html'), $nf, $utf8); '404.html written'

# llms-full.txt: the documents whole (llmstxt.org), for assistants that read one file instead of crawling
$full = "# OpenThinRDP: the documentation in one file`n`nSource: https://github.com/$repo (main), release $ver, built $today. Every section below is one file of the repository.`n"
foreach ($d in $fullDocs) { $full += "`n`n---`n`n<!-- $blob/$d -->`n`n" + (Get-Doc $d) }
[IO.File]::WriteAllText((Join-Path $here 'llms-full.txt'), $full, $utf8)
"llms-full.txt: $($fullDocs.Count) documents, $([math]::Round($full.Length/1KB)) KB"

# sitemap.xml: every page with the day its document last changed on GitHub (today on every page at every build told
# Google the dates mean nothing), with its other language
function Get-DocDate($p) {
  # a page written here: the day of its last commit, today when not committed yet
  if ($p.Local) { $d = [string](& git -C $here log -1 --format=%cs -- $p.Doc); if ($d -match '^\d{4}-\d\d-\d\d$') { return $d }; return $today }
  $r = if ($p.ContainsKey('Repo')) { $p.Repo } else { 'OpenThinRdp/openthinrdp' }
  $d = try { [string](& $gh api "repos/$r/commits?path=$($p.Doc)&per_page=1" --jq '.[0].commit.committer.date') } catch { '' }
  $d = if ($d -match '^\d{4}-\d\d-\d\d') { $Matches[0] } else { $today }
  # the home page shows the download of the latest release: it changes with every release, not only with README.md
  if ($p.Url -eq '') { $rd = try { [string](& $gh api "repos/$repo/releases/latest" --jq '.published_at') } catch { '' }
    if ($rd -match '^\d{4}-\d\d-\d\d' -and $Matches[0] -gt $d) { $d = $Matches[0] } }
  $d
}
# the day the page AS PUBLISHED last changed: every page shows the release (download, footer), so a release changes
# all of them while their documents stay as they were (manager.html said 1.2.3 with a date of four days before, and
# Google, reading the old copy, kept showing 0.4.2). Changed by this build = today; else the day git last committed
# the page (the workflow checks out the whole history for it); never before its document
function Get-PageDate($p) {
  $d = Get-DocDate $p
  $file = if ($p.Url -eq '' -or $p.Url.EndsWith('/')) { $p.Url + 'index.html' } else { $p.Url }
  # (git's notes on stderr, such as the line endings on Windows, are not errors: PowerShell 5.1 with Stop takes them
  # for one; safecrlf off keeps them away)
  $ErrorActionPreference = 'Continue'
  $known = [string](& git -C $here ls-files -- $file)
  & git -C $here -c core.safecrlf=false diff --quiet -- $file 2>$null | Out-Null
  $pd = if (-not $known -or $LASTEXITCODE -ne 0) { $today } else { [string](& git -C $here log -1 --format=%cs -- $file) }
  if ($pd -match '^\d{4}-\d\d-\d\d$' -and $pd -gt $d) { $pd } else { $d }
}
$pageDate = @{}; foreach ($p in $site_pages) { $pageDate[$p.Url] = Get-PageDate $p }
$urls = foreach ($p in $site_pages) {
  $pr = if ($p.Url -eq '' -or $p.Url -eq 'manager.html') { '1.0' } else { '0.8' }
  $x = ''; if ($p.ContainsKey('Alt')) { $o = $site_pages | Where-Object { $_.Url -eq $p.Alt } | Select-Object -First 1
    if ($o) { $x = "<xhtml:link rel=`"alternate`" hreflang=`"$($p.Lang)`" href=`"$site$($p.Url)`"/><xhtml:link rel=`"alternate`" hreflang=`"$($o.Lang)`" href=`"$site$($o.Url)`"/>" } }
  # the video of the home (Google's video sitemap): the start of an installed device at real speed, 10 seconds
  $v = if ($p.Url -eq '') { "<video:video><video:thumbnail_loc>${site}img/start-installed.jpg</video:thumbnail_loc><video:title>OpenThinRDP starting on an installed thin client, at real speed</video:title><video:description>An installed OpenThinRDP thin client from its boot logo to the Windows Remote Desktop sign-in form, at real speed, not sped up.</video:description><video:content_loc>${site}img/start-installed.mp4</video:content_loc><video:duration>10</video:duration><video:publication_date>2026-12-19T12:00:00+01:00</video:publication_date><video:family_friendly>yes</video:family_friendly></video:video>" } else { '' }
  "  <url><loc>$site$($p.Url)</loc>$x<lastmod>$($pageDate[$p.Url])</lastmod><priority>$pr</priority>$v</url>"
}
$sm = "<?xml version=`"1.0`" encoding=`"UTF-8`"?>`n<urlset xmlns=`"http://www.sitemaps.org/schemas/sitemap/0.9`" xmlns:xhtml=`"http://www.w3.org/1999/xhtml`" xmlns:video=`"http://www.google.com/schemas/sitemap-video/1.1`">`n" + ($urls -join "`n") + "`n</urlset>`n"
# addresses that moved (pages merged on 19/12/2026, compare.html before): a page that sends there at once, which Google
# reads as a permanent redirect. No noindex: beside a canonical it says the opposite, and the new page gets nothing
$moved = [ordered]@{ 'compare.html' = 'alternatives.html'; 'hyper-v-rds-health-check.html' = 'manager.html'
  'windows-10-end-of-support.html' = 'old-pc-thin-client.html#windows-10-end-of-support'; 'linux-rdp-client.html' = 'linux-thin-client.html'
  'maturity.html' = 'business.html' }
foreach ($m in $moved.Keys) {
  $to = $site + $moved[$m]
  $stub = "<!doctype html>`n<html lang=`"en`">`n<head>`n<meta charset=`"utf-8`">`n<title>OpenThinRDP</title>`n<link rel=`"canonical`" href=`"$($to -replace '#.*$', '')`">`n<meta http-equiv=`"refresh`" content=`"0; url=$to`">`n</head>`n<body><p><a href=`"$to`">This page has moved</a></p></body>`n</html>`n"
  [IO.File]::WriteAllText((Join-Path $here $m), $stub, $utf8)
}
"moved: $($moved.Count) addresses send to their new page"
# one sitemap: sitemap-pages.xml and sitemap.txt were second tries while the site was on github.io, whose sitemap Search
# Console could not fetch; on openthinrdp.com one is enough (19/12/2026)
[IO.File]::WriteAllText((Join-Path $here 'sitemap.xml'), $sm, $utf8)
'sitemap.xml written'
# feed.xml (Atom): the pages with the day they changed and the latest releases. Google takes a feed where it cannot fetch
# the sitemap of a site on GitHub Pages, and the workflow tells Google's WebSub hub each time it changes, so Googlebot
# comes to read it instead of waiting for Search Console (it showed 0.4.2 and an old release page a day after 0.4.3)
$xe = { param($s) [Security.SecurityElement]::Escape([Net.WebUtility]::HtmlDecode([string]$s)) }
$entries = @(foreach ($p in $site_pages) {
  [pscustomobject]@{ Title = $p.Title; Url = "$site$($p.Url)"; Id = "$site$($p.Url)"; Day = $pageDate[$p.Url]; Summary = $p.Desc } })
foreach ($r in 'OpenThinRdp/openthinrdp', 'OpenThinRdp/openthinrdp-manager') {
  $rels = @((@(& $gh api "repos/$r/releases?per_page=5") -join "`n" | ConvertFrom-Json) | Where-Object { -not $_.draft -and -not $_.prerelease })
  foreach ($rel in $rels) {
    $first = (([string]$rel.body) -split "`n" | Where-Object { $_.Trim() } | Select-Object -First 1) -replace '\[([^\]]+)\]\([^)]+\)', '$1' -replace '[*`#]', ''
    $entries += [pscustomobject]@{ Title = "$($rel.name) released"; Url = $rel.html_url; Id = $rel.html_url
      Day = ([string]$rel.published_at).Substring(0, 10); Summary = $first.Trim() } } }
$entries = @($entries | Sort-Object Day -Descending)
$feedDay = ($entries | Select-Object -First 1).Day
$fx = @("<?xml version=`"1.0`" encoding=`"utf-8`"?>", "<feed xmlns=`"http://www.w3.org/2005/Atom`">",
  "  <title>OpenThinRDP: releases and pages</title>", "  <id>${site}feed.xml</id>", "  <updated>${feedDay}T00:00:00Z</updated>",
  "  <link rel=`"self`" href=`"${site}feed.xml`"/>", "  <link rel=`"hub`" href=`"https://pubsubhubbub.appspot.com/`"/>",
  "  <link rel=`"alternate`" type=`"text/html`" href=`"$site`"/>", "  <author><name>OpenThinRDP</name><uri>https://github.com/$repo</uri></author>")
foreach ($e in $entries) {
  $fx += "  <entry><title>$(& $xe $e.Title)</title><link href=`"$(& $xe $e.Url)`"/><id>$(& $xe $e.Id)</id><updated>$($e.Day)T00:00:00Z</updated><summary>$(& $xe $e.Summary)</summary></entry>" }
$fx += '</feed>'
[IO.File]::WriteAllText((Join-Path $here 'feed.xml'), ($fx -join "`n") + "`n", $utf8)
"feed.xml: $($entries.Count) entries, updated $feedDay"
# llms.txt (llmstxt.org): written by hand, what an assistant should know, but its current release and its list of
# pages come from here, so they are never behind the site (it said 0.3.1 for five weeks, 01/11-09/12/2026). Its lines
# "Current release:" and "## Pages" must be there: a build that cannot keep it right stops
$llms = Join-Path $here 'llms.txt'
$lt = [IO.File]::ReadAllText($llms, $utf8).Replace("`r`n", "`n")
# (two lines from gh, not one joined by jq: PowerShell 5.1 breaks the double quotes of an argument to a program)
$relOf = { param($r) $t = @(& $gh api "repos/$r/releases/latest" --jq '.tag_name, .published_at') -join ' '
  if ($t -notmatch '^v?(\S+) (\d{4}-\d{2}-\d{2})T') { throw "the latest release of $r not read: $t" }; "$($Matches[1]) of $($Matches[2])" }
$cur = "Current release: OpenThinRDP $(& $relOf 'OpenThinRdp/openthinrdp'), OpenThinRDP Manager $(& $relOf 'OpenThinRdp/openthinrdp-manager') (read from GitHub when the site was built, $today)."
if ($lt -notmatch '(?m)^Current release: .*$') { throw 'llms.txt: the line "Current release: ..." is missing' }
$lt = [regex]::Replace($lt, '(?m)^Current release: .*$', $cur.Replace('$', '$$'))
$plain = { param($s) [Net.WebUtility]::HtmlDecode($s).Replace([string][char]0x2013, '-') }
$plist = @($site_pages | ForEach-Object { "- [$(& $plain $_.Title)]($site$($_.Url)): $(& $plain $_.Desc)" }) + "- [Everything in one file]($($site)llms-full.txt)"
if ($lt -notmatch '(?s)\n## Pages\n.*?\n\n## ') { throw 'llms.txt: the section "## Pages" (followed by another section) is missing' }
$lt = [regex]::Replace($lt, '(?s)(\n## Pages\n).*?(\n\n## )', { param($m) $m.Groups[1].Value + ($plist -join "`n") + $m.Groups[2].Value })
[IO.File]::WriteAllText($llms, $lt, $utf8)
"llms.txt: $cur, $($plist.Count) pages"
