# Builds https://openthinrdp.com/ from the documents published on GitHub, so the site is never a second copy
# of the documentation: the text rendered by GitHub itself, links pointing to the pages of the site or to GitHub.
# The pages are listed in $site_pages below. English only (decided 13/10; the Italian pages were removed on 20/10), because a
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
# devices fetch by themselves), rounded down to the hundred; the models from the one sentence of docs/hardware.md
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
$hwDoc = (& $gh api "repos/$repo/contents/docs/hardware.md" -H 'Accept: application/vnd.github.raw') -join "`n"
if ($hwDoc -notmatch 'already runs on (\d+) different models') { throw 'docs/hardware.md: the sentence with the number of models is gone' }
$models = $Matches[1]
$today = Get-Date -Format 'yyyy-MM-dd'
$dash = '&#8211;'   # PowerShell 5.1 reads this file as ANSI: no non-ASCII characters in it

# Doc = file of the repository; Url = its address on the site ('' = home, a folder ends with /); Alt = the same page in
# the other language; Faq = FAQPage structured data from its "### question" sections
$site_pages = @(
  @{ Doc = 'README.md'; Url = ''; Lang = 'en'
     Title = "Free thin client OS for RDP, open source $dash OpenThinRDP"; Name = "OpenThinRDP"
     Desc = 'Free, open source thin client OS for Windows Remote Desktop: RDP over UDP, a locked kiosk and a free manager. For old PCs and used thin clients.' }
  @{ Doc = 'docs/guides/getting-started.md'; Url = 'getting-started.html'; Lang = 'en'
     Title = "Getting started with OpenThinRDP: USB stick to fleet"; Name = "Getting started with OpenThinRDP"
     Desc = 'Try OpenThinRDP live from a USB stick, install it, set up the shared folder and the free Windows manager, then add thin clients with a domain account.' }
  @{ Doc = 'docs/guides/home.md'; Url = 'home.html'; Lang = 'en'
     Title = "Old laptop as a Remote Desktop terminal $dash OpenThinRDP"; Name = "OpenThinRDP at home"
     Desc = 'Reach your Windows PC from an old laptop, mini PC or Raspberry Pi, at home or away with Tailscale. Free, no domain, no server: two fields to fill in.' }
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
  @{ Doc = 'docs/manager.md'; Url = 'manager-guide.html'; Lang = 'en'
     Title = "OpenThinRDP Manager guide: Health Center and fleet"; Name = "OpenThinRDP Manager guide"
     Desc = 'The free OpenThinRDP Manager in full: Health Center for Hyper-V, Proxmox, vSphere, RDS and SQL, certificates, thin client updates, jobs and the vault.' }
  @{ Doc = 'docs/guides/hyper-v-rds-health-check.md'; Url = 'hyper-v-rds-health-check.html'; Lang = 'en'
     Title = "Hyper-V cluster and S2D health check, free"; Name = "Free Hyper-V cluster and Remote Desktop health check"
     Desc = 'Free health check for Hyper-V hosts, failover clusters and S2D, RDS brokers, Active Directory, SQL AlwaysOn and VM backups. No agent, no server.' }
  @{ Doc = 'docs/faq.md'; Url = 'faq.html'; Lang = 'en'; Faq = $true
     Title = "Thin client FAQ: IGEL alternative, used devices, slow RDP"; Name = "Thin client FAQ"
     Desc = 'Free IGEL or Dell ThinOS alternative? Which OS for a used Wyse 5070 or HP t630? Old PCs after Windows 10, slow RDP, Remmina or FreeRDP: answered.' }
  @{ Doc = 'docs/alternatives.md'; Url = 'alternatives.html'; Lang = 'en'
     Title = "Thin client OS alternatives compared $dash OpenThinRDP"; Name = "Thin client OS alternatives compared"
     Desc = 'OpenThinRDP next to IGEL OS, Dell ThinOS, Stratodesk, ThinStation, openthinclient and Linux with Remmina: protocol, kiosk, management, licences.' }
  @{ Doc = 'docs/hardware.md'; Url = 'hardware.html'; Lang = 'en'
     Title = "Thin client hardware: Wyse 5070, HP t630, Futro S740"; Name = "Which PCs and thin clients run OpenThinRDP"
     Desc = 'Runs on any 64-bit x86 PC or thin client, UEFI or BIOS: ' + $models + ' models already run it, used Dell Wyse, HP and Fujitsu Futro that fit, BIOS settings.' }
  @{ Doc = 'docs/maturity.md'; Url = 'maturity.html'; Lang = 'en'
     Title = "Is OpenThinRDP production ready? Security and tests"; Name = "Is OpenThinRDP production ready?"
     Desc = 'Production readiness area by area: signed updates, automated tests, rollback in 30 s, updates that resume, network cuts, zero-touch and field data.' }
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
     Title = "Turn an old PC into a thin client $dash OpenThinRDP"; Name = "Turn an old PC into a thin client for Windows Remote Desktop"
     Desc = 'Make an old office PC a free Remote Desktop thin client for a Windows PC, RDS or VDI: requirements, USB stick install, power schedule, USB, 802.1X.' }
  @{ Doc = 'docs/guides/used-thin-client.md'; Url = 'used-thin-client.html'; Lang = 'en'
     Title = "OS for used thin clients: Wyse 5070, HP t630, S740"; Name = "Which OS for a used thin client? Dell Wyse 5070, HP t630, t640, Fujitsu Futro S740"
     Desc = 'Free OS for used Dell Wyse 5070, 5060, 3040, HP t630, t640, t620 and Fujitsu Futro S740: model by model, USB install, and which to buy for RDP.' }
  @{ Doc = 'docs/guides/windows-10-end-of-support.md'; Url = 'windows-10-end-of-support.html'; Lang = 'en'
     Title = "Windows 10 end of support: reuse old PCs for RDP"; Name = "Windows 10 end of support: keep old PCs as Remote Desktop terminals"
     Desc = 'PCs that cannot run Windows 11 need not be scrapped: make them free, self-updating Remote Desktop terminals for a Windows 11 PC, a server or VDI.' }
  @{ Doc = 'docs/guides/linux-rdp-client.md'; Url = 'linux-rdp-client.html'; Lang = 'en'
     Title = "Remote Desktop from Linux: FreeRDP or Remmina?"; Name = "Remote Desktop from Linux to Windows"
     Desc = 'FreeRDP, Remmina or a thin client OS to reach Windows from Linux: which to use, why RDP from Linux feels slow and how UDP fixes it, webcam, USB.' }
  @{ Doc = 'docs/guides/raspberry-pi-thin-client.md'; Url = 'raspberry-pi-thin-client.html'; Lang = 'en'
     Title = "Raspberry Pi thin client for Windows RDP $dash OpenThinRDP"; Name = "Raspberry Pi as a Remote Desktop thin client for Windows"
     Desc = 'A Raspberry Pi 4 as an RDP thin client for Windows, RDS and VDI: the same system as on PCs, an SD card image, and a Pi next to a used x86 thin client.' }
  @{ Doc = 'docs/guides/proxmox-vmware-thin-client.md'; Url = 'proxmox-vmware-thin-client.html'; Lang = 'en'
     Title = "Free thin client for Proxmox, VMware and Nutanix VMs"
     Desc = 'Free thin client OS for Windows VMs on Proxmox VE, VMware ESXi, Nutanix AHV, XCP-ng and KVM: RDP over UDP, USB, webcams, fleet management, no fees.' }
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
$section = @{ 'home.html' = 'At home'; 'business.html' = 'For companies'; 'getting-started.html' = 'For companies'; 'replace-dell-thinos.html' = 'For companies'
  'proxmox-vmware-thin-client.html' = 'For companies'; 'used-thin-client.html' = 'For companies'; 'old-pc-thin-client.html' = 'For companies'; 'windows-10-end-of-support.html' = 'At home'
  'linux-rdp-client.html' = 'At home'; 'raspberry-pi-thin-client.html' = 'At home'; 'manager.html' = 'Manager'; 'manager-guide.html' = 'Manager'; 'hyper-v-rds-health-check.html' = 'Manager'
  'settings.html' = 'Guides'; 'management.html' = 'Guides'; 'cant-connect.html' = 'At home'; 'pc.html' = 'At home'
  'igel-alternative.html' = 'For companies'; 'hp-thinpro-alternative.html' = 'For companies'; 'linux-thin-client.html' = 'For companies'; 'rdp-thin-client.html' = 'For companies'
  'freerdp-kiosk.html' = 'For companies'; 'zero-client.html' = 'For companies' }
$related = @{
  'home.html' = 'pc.html', 'cant-connect.html', 'windows-10-end-of-support.html'
  'cant-connect.html' = 'pc.html', 'home.html', 'faq.html'
  'pc.html' = 'cant-connect.html', 'home.html', 'privacy.html'
  'business.html' = 'getting-started.html', 'manager.html', 'maturity.html'
  'getting-started.html' = 'business.html', 'manager-guide.html', 'hardware.html'
  'used-thin-client.html' = 'hardware.html', 'replace-dell-thinos.html', 'old-pc-thin-client.html'
  'old-pc-thin-client.html' = 'used-thin-client.html', 'windows-10-end-of-support.html', 'getting-started.html'
  'windows-10-end-of-support.html' = 'old-pc-thin-client.html', 'home.html', 'used-thin-client.html'
  'linux-rdp-client.html' = 'udp.html', 'alternatives.html', 'home.html'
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
  'udp.html' = 'linux-rdp-client.html', 'features.html', 'maturity.html'
  'features.html' = 'udp.html', 'manager.html', 'business.html'
  'replace-dell-thinos.html' = 'igel-alternative.html', 'hp-thinpro-alternative.html', 'used-thin-client.html'
  'proxmox-vmware-thin-client.html' = 'business.html', 'manager.html', 'getting-started.html'
  'maturity.html' = 'business.html', 'features.html', 'changelog.html'
  'manager.html' = 'hyper-v-rds-health-check.html', 'manager-guide.html', 'business.html'
  'manager-guide.html' = 'manager.html', 'hyper-v-rds-health-check.html', 'getting-started.html'
  'hyper-v-rds-health-check.html' = 'manager.html', 'manager-guide.html', 'business.html'
  'privacy.html' = 'maturity.html', 'faq.html', 'features.html'
  'changelog.html' = 'maturity.html', 'features.html', 'faq.html'
  'guides.html' = 'getting-started.html', 'settings.html', 'management.html'
  'settings.html' = 'management.html', 'getting-started.html', 'guides.html'
  'management.html' = 'settings.html', 'manager-guide.html', 'guides.html'
}
# the same menu and footer on the home page and on every other page
$navLinks = '<a href="{0}home.html">At home</a><a href="{0}business.html">For companies</a><a href="{0}manager.html">Free manager</a><a href="{0}guides.html">Guides</a><a href="{0}features.html">Features</a><a href="{0}faq.html">FAQ</a><a href="https://github.com/OpenThinRdp/openthinrdp">GitHub</a>' -f $site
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
      <p>The first open source thin client with RDP over UDP, and a free manager for the servers behind it. GPLv3 &middot; release $ver.</p></div>
    <div class="foot-cols">
      <nav aria-label="For you"><b>For you</b><a href="${site}home.html">At home</a><a href="${site}business.html">For companies</a><a href="${site}windows-10-end-of-support.html">Windows 10 end of support</a><a href="${site}used-thin-client.html">Used thin clients</a><a href="${site}old-pc-thin-client.html">Old PC as a thin client</a><a href="${site}raspberry-pi-thin-client.html">Raspberry Pi</a></nav>
      <nav aria-label="Product"><b>Product</b><a href="${site}features.html">Features</a><a href="${site}udp.html">RDP over UDP</a><a href="${site}hardware.html">Hardware</a><a href="${site}alternatives.html">Compare</a><a href="${site}linux-rdp-client.html">RDP from Linux</a><a href="${site}proxmox-vmware-thin-client.html">Proxmox and VMware</a></nav>
      <nav aria-label="Alternatives"><b>Alternatives</b><a href="${site}alternatives.html">Compare</a><a href="${site}igel-alternative.html">IGEL OS alternative</a><a href="${site}replace-dell-thinos.html">Dell ThinOS alternative</a><a href="${site}hp-thinpro-alternative.html">HP ThinPro alternative</a><a href="${site}linux-thin-client.html">Linux thin client</a><a href="${site}rdp-thin-client.html">RDP thin client</a><a href="${site}freerdp-kiosk.html">FreeRDP kiosk</a><a href="${site}zero-client.html">Zero client</a></nav>
      <nav aria-label="Manager"><b>Manager</b><a href="${site}manager.html">The manager</a><a href="${site}hyper-v-rds-health-check.html">Hyper-V and RDS health check</a><a href="${site}manager-guide.html">Manager guide</a></nav>
      <nav aria-label="Resources"><b>Resources</b><a href="${site}guides.html">Guides</a><a href="${site}getting-started.html">Getting started</a><a href="${site}settings.html">Every setting</a><a href="${site}management.html">Managing the fleet</a><a href="${site}faq.html">FAQ</a><a href="${site}maturity.html">Production readiness</a><a href="${site}privacy.html">Privacy</a><a href="${site}changelog.html">Changelog</a></nav>
      <nav aria-label="Contact"><b>Contact</b><a href="https://github.com/OpenThinRdp/openthinrdp/discussions">Discussions</a><a href="https://github.com/OpenThinRdp/openthinrdp/issues">Report a problem</a><a href="mailto:openthinrdp@gmail.com">openthinrdp@gmail.com</a><a href="https://liberapay.com/Ceschi-Ops">Liberapay</a><a href="https://paypal.me/openthinrdp">PayPal</a></nav>
    </div>
    <p class="fine">Windows and Remote Desktop are trademarks of Microsoft. OpenThinRDP is not affiliated with Microsoft, with openthinclient or with any vendor named here.</p>
  </div>
</footer>
"@
$pages = @{}; foreach ($p in $site_pages) { if (-not $p.ContainsKey('Repo')) { $pages[$p.Doc] = $p.Url } }
$byUrl = @{}; foreach ($p in $site_pages) { $byUrl[$p.Url] = $p }
# the documents an AI assistant should read whole, in llms-full.txt, in this order
$fullDocs = 'README.md', 'docs/guides.md', 'docs/guides/business.md', 'docs/guides/home.md', 'docs/features.md', 'docs/guides/getting-started.md', 'docs/faq.md', 'docs/alternatives.md', 'docs/hardware.md', 'docs/status.md', 'docs/manager.md',
  'docs/guides/replace-dell-thinos.md', 'docs/guides/old-pc-thin-client.md', 'docs/guides/used-thin-client.md', 'docs/guides/windows-10-end-of-support.md',
  'docs/guides/linux-rdp-client.md', 'docs/guides/raspberry-pi-thin-client.md','docs/guides/proxmox-vmware-thin-client.md', 'docs/configuration.md', 'docs/management.md',
  'docs/udp.md', 'docs/post-quantum.md', 'docs/security.md', 'docs/privacy.md', 'docs/maturity.md'
# the texts of the page around the document
$ui = @{
  en = @{ Download = "Download $ver"; Manager = 'Manager'; Hardware = 'Hardware'; Compare = 'Compare'; Faq = 'FAQ'; FaqUrl = 'faq.html'; Changelog = 'Changelog'
          Other = 'Italiano'; Footer = 'This page is {0} as published on <a href="https://github.com/{1}">GitHub</a>, where the documentation, the releases and the discussions are.' }
  it = @{ Download = "Scarica $ver"; Manager = 'Gestore'; Hardware = 'Hardware'; Compare = 'Confronto'; Faq = 'Domande'; FaqUrl = 'it/faq.html'; Changelog = 'Novit&#224;'
          Other = 'English'; Footer = 'Questa pagina &#232; {0} come pubblicato su <a href="https://github.com/{1}">GitHub</a>, dove ci sono la documentazione, le release e le discussioni.' }
}

# OTR_DOCS_REF=<branch>: a preview built from the documents of a branch not merged yet (never pushed as the site)
$ref = if ($env:OTR_DOCS_REF) { $env:OTR_DOCS_REF } else { '' }
function Get-Doc([string]$doc) { $q = if ($ref -and -not $script:otherRepo) { "?ref=$ref" } else { '' }; (& $gh api "repos/$repo/contents/$doc$q" -H 'Accept: application/vnd.github.raw') -join "`n" }

# a path relative to the folder of the document, as a path of the repository
function Resolve-RepoPath([string]$dir, [string]$p) {
  $parts = [System.Collections.Generic.List[string]]::new()
  foreach ($s in (($(if ($dir) { "$dir/" } else { '' }) + $p.TrimStart('./')) -split '/')) {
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

function Build-Page($p) {
  $t = $ui[$p.Lang]
  $file = if ($p.Url -eq '' -or $p.Url.EndsWith('/')) { $p.Url + 'index.html' } else { $p.Url }
  $md = Get-Doc $p.Doc
  $tmp = [IO.Path]::GetTempFileName(); [IO.File]::WriteAllText($tmp, $md, $utf8)
  # mode=markdown, not gfm: gfm (the mode of issue comments) turns every line break of the source into <br>, cutting
  # the paragraphs in the middle of a sentence
  $body = (& $gh api markdown -f mode=markdown -F "text=@$tmp") -join "`n"
  Remove-Item $tmp
  $doc = $p.Doc; $dir = if ($doc.Contains('/')) { $doc.Substring(0, $doc.LastIndexOf('/')) } else { '' }
  # relative links -> the page of the site when there is one, else the repository on GitHub (anchors inside stay)
  $body = [regex]::Replace($body, 'href="(?!https?:|#|mailto:)([^"#]*)(#[^"]*)?"', {
    param($m) $r = Resolve-RepoPath $dir $m.Groups[1].Value; $a = $m.Groups[2].Value
    if ($pages.ContainsKey($r)) { 'href="' + $site + $pages[$r] + $a + '"' } else { 'href="' + "$blob/$r$a" + '"' } })
  # ?from=readme... marks the visits a README sends from GitHub (count.js): inside the site the tag must go
  $body = [regex]::Replace($body, '(href="https://openthinrdp\.github\.io/[^"?#]*)\?from=[^"#]*', '$1')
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
  $faqLd = if ($p.Faq) { "<script type=`"application/ld+json`">" + (Get-FaqJson $md) + "</script>" } else { '' }
  $footer = $t.Footer -f "<a href=`"$blob/$doc`">$doc</a>", $repo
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
<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/github-markdown-css/5.8.1/github-markdown.min.css">
<link rel="preload" href="${site}fonts/inter-latin.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="${site}landing.css">
<link rel="stylesheet" href="${site}style.css">
<script type="application/ld+json">$crumbLd</script>
<script type="application/ld+json">
{"@context":"https://schema.org","@type":"SoftwareApplication","name":"$(if ($p.ContainsKey('Repo')) { 'OpenThinRDP Manager' } else { 'OpenThinRDP' })","applicationCategory":"$(if ($p.ContainsKey('Repo')) { 'UtilitiesApplication' } else { 'OperatingSystem' })",
 "operatingSystem":"$(if ($p.ContainsKey('Repo')) { 'Windows' } else { 'Debian 13 (Linux)' })","softwareVersion":"$ver","license":"https://github.com/$repo/blob/main/$(if ($p.ContainsKey('Repo')) { 'LICENSE.md' } else { 'LICENSE' })",
 "offers":{"@type":"Offer","price":"0","priceCurrency":"EUR"},"url":"$site",
 "downloadUrl":"https://github.com/$repo/releases/latest","codeRepository":"https://github.com/$repo"}
</script>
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
# the home page is the designed landing (landing.html + landing.css), with the facts of the README; the README itself
# stays the source of every other page
$script:otherRepo = $false
# landing.html is served too, as it is: it says noindex, and only the home it becomes leaves that line out (with CRLF
# too: the checkout of the Windows runner); its title and description are those of the README in $site_pages
$homePage = $site_pages | Where-Object { $_.Url -eq '' }
$land = ([IO.File]::ReadAllText((Join-Path $here 'landing.html')) -replace '<meta name="robots" content="noindex">\r?\n', '').Replace('{{TITLE}}', $homePage.Title).Replace('{{DESC}}', $homePage.Desc).Replace('{{NAV}}', (Get-Nav $iso)).Replace('{{FOOT}}', $footHtml).Replace('{{SITE}}', $site).Replace('{{VER}}', $ver).Replace('{{ISO}}', $iso).Replace('{{MGR}}', $mgr).Replace('{{ASSIST}}', $asst).Replace('{{DOWNLOADS}}', $downloads).Replace('{{MODELS}}', $models)
if ($land -match 'noindex|\{\{[A-Z]+\}\}') { throw "index.html: noindex or a {{...}} left: $($Matches[0])" }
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
  "  <url><loc>$site$($p.Url)</loc>$x<lastmod>$($pageDate[$p.Url])</lastmod><priority>$pr</priority></url>"
}
$urls += "  <url><loc>${site}llms-full.txt</loc><lastmod>$today</lastmod><priority>0.3</priority></url>"
$sm = "<?xml version=`"1.0`" encoding=`"UTF-8`"?>`n<urlset xmlns=`"http://www.sitemaps.org/schemas/sitemap/0.9`" xmlns:xhtml=`"http://www.w3.org/1999/xhtml`">`n" + ($urls -join "`n") + "`n</urlset>`n"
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
