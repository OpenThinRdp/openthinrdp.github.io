# Builds https://openthinrdp.github.io/ from the documents published on GitHub, so the site is never a second copy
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
$site = 'https://openthinrdp.github.io/'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$ver = (& $gh api "repos/$repo/releases/latest" --jq .tag_name) -replace '^v', ''
$otrVer = $ver
# the ISO: in the newest release that has one (not every release is built again as an ISO: an installed device
# updates itself), else the latest release
$iso = try { @((@(& $gh api "repos/$repo/releases?per_page=50") -join "`n" | ConvertFrom-Json) | Where-Object { @($_.assets | Where-Object { $_.name -like '*.iso' }).Count })[0].html_url } catch { $null }
if (-not $iso) { $iso = "https://github.com/$repo/releases/latest" }
# the tools that write the stick, the first download offered (0.4.5): the manager, and the Assistant in its own release
# of the manager repository (assistant-v<version>, before pc-setup-v<version>)
$mrepo = 'OpenThinRdp/openthinrdp-manager'
$mgr = "https://github.com/$mrepo/releases/latest"
$asst = try { @((@(& $gh api "repos/$mrepo/releases?per_page=50") -join "`n" | ConvertFrom-Json) | Where-Object { $_.tag_name -like 'assistant-v*' -or $_.tag_name -like 'pc-setup-v*' })[0].html_url } catch { $null }
if (-not $asst) { $asst = "https://github.com/$mrepo/releases" }
# the figures of the home, from where they are true, so no page says one and another page another: the downloads that
# GitHub counts for the image, the manager and the Assistant (not LATEST.txt and the update packages, which installed
# devices fetch by themselves), rounded down to the hundred; the models from the one sentence of docs/hardware.md
# 197: what the releases of the manager before 1.3.0 had been downloaded (zip and .exe, counted as below) when they
# were taken off GitHub on 2026-12-17, only the manager on the engine in C# being kept
$dlCount = 197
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
     Title = "OpenThinRDP $dash the first open source thin client with RDP over UDP"
     Desc = 'OpenThinRDP: free, open source thin client operating system for Microsoft Remote Desktop (RDS and VDI) and Windows VMs on Hyper-V, Proxmox, VMware or any cloud. Debian 13 with FreeRDP and the RDP UDP transport, a kiosk sign-in, central management from a shared folder, signed updates with pilot devices and rollback.' }
  @{ Doc = 'docs/guides/getting-started.md'; Url = 'getting-started.html'; Lang = 'en'
     Title = "Getting started with OpenThinRDP $dash from a USB stick to a managed thin client fleet"
     Desc = 'Step by step: try OpenThinRDP live with its hardware test, install it, set up the management folder and the Windows manager, and set up every new thin client with only a domain account.' }
  @{ Doc = 'docs/guides/home.md'; Url = 'home.html'; Lang = 'en'
     Title = "OpenThinRDP at home $dash an old laptop as a Remote Desktop terminal for your Windows PC"
     Desc = 'Free and open source: sign in to your Windows PC or virtual machine from an old laptop, a mini PC or a Raspberry Pi, at home or from outside with Tailscale. No domain, no server: choose Workgroup and fill in two fields.' }
  # the help to connect (0.3.7): the QR codes of the devices open it at its cases (#name, #remote-desktop-off...)
  @{ Doc = 'docs/guides/cant-connect.md'; Url = 'cant-connect.html'; Lang = 'en'
     Title = "Can't connect to your Windows PC with Remote Desktop? Step by step $dash OpenThinRDP"
     Desc = 'Remote Desktop to your Windows PC does not connect: the name is not found, nothing answers, Remote Desktop is off or Windows Home, away from home, a Microsoft account and the Windows Hello PIN. Each case and how to fix it.' }
  # OpenThinRDP Assistant: the short address the devices show (openthinrdp.github.io/pc)
  @{ Doc = 'docs/guides/pc-setup.md'; Url = 'pc.html'; Lang = 'en'
     Title = "OpenThinRDP Assistant $dash your Windows PC ready for Remote Desktop and the stick, automatic and free"
     Desc = 'A free program for the Windows PC you want to reach from OpenThinRDP: one button turns on Remote Desktop and fixes the firewall, your account, the Windows Hello option and sleep; a second one writes the USB stick of the device, already set to connect to this PC.' }
  # the page that sells the manager: the page of its own project (Repo), its questions as FAQPage
  @{ Doc = 'README.md'; Repo = 'OpenThinRdp/openthinrdp-manager'; Url = 'manager.html'; Lang = 'en'; Faq = $true
     Title = "Free Hyper-V, Proxmox and Remote Desktop health check $dash OpenThinRDP Manager"
     Desc = 'Find what is broken in your Hyper-V cluster, Proxmox, vSphere, Remote Desktop, Citrix, Veeam and certificates before your users call. One free Windows app, no agent, no server: plain-English findings and repairs you confirm.' }
  @{ Doc = 'docs/manager.md'; Url = 'manager-guide.html'; Lang = 'en'
     Title = "OpenThinRDP Manager guide $dash the Health Center, certificates, platforms and the thin client fleet"
     Desc = 'The complete guide of the OpenThinRDP Manager: Home, the Health Center for Hyper-V, Proxmox, vSphere, RDS, Citrix, SQL and Veeam, certificates and the enterprise CA, updates of the thin clients, scheduled jobs, the vault and the command line.' }
  @{ Doc = 'docs/guides/hyper-v-rds-health-check.md'; Url = 'hyper-v-rds-health-check.html'; Lang = 'en'
     Title = "Free Hyper-V cluster and Remote Desktop health check $dash no agent, no server"
     Desc = 'A free health check for Hyper-V hosts, failover clusters and S2D, Remote Desktop Services brokers and session hosts, Active Directory, SQL AlwaysOn and VM backups: one window, no agent, no server, a repair you confirm for each problem.' }
  @{ Doc = 'docs/faq.md'; Url = 'faq.html'; Lang = 'en'; Faq = $true
     Title = "Thin client FAQ $dash free IGEL alternative, used thin clients, old PCs, slow RDP, licences"
     Desc = 'Free alternative to IGEL OS or Dell ThinOS? Which OS for a used Wyse 5070 or HP t630? What to do with a PC that cannot run Windows 11? Remote Desktop into Windows Home, slow RDP, Remmina or FreeRDP, RDS CALs: answered.' }
  @{ Doc = 'docs/alternatives.md'; Url = 'alternatives.html'; Lang = 'en'
     Title = "Free alternative to IGEL OS and Dell ThinOS $dash OpenThinRDP compared with Stratodesk, ThinStation, Remmina"
     Desc = 'A free alternative to IGEL OS, Dell ThinOS, Stratodesk NoTouch, ThinStation and openthinclient for Windows Remote Desktop, and why not just Linux Mint with Remmina: RDP over UDP, a locked kiosk, central management, signed updates with rollback.' }
  @{ Doc = 'docs/hardware.md'; Url = 'hardware.html'; Lang = 'en'
     Title = "Which PCs and thin clients run OpenThinRDP $dash Wyse 5070, HP t630, Futro S740, old PCs"
     Desc = 'Hardware for OpenThinRDP: any 64-bit x86 PC or thin client, UEFI or legacy BIOS, with the complete Debian 13 kernel and firmware. Tested devices, ' + $models + ' models already running it, used thin clients that meet the requirements (Dell Wyse, HP t-series, Fujitsu Futro), firmware settings.' }
  @{ Doc = 'docs/maturity.md'; Url = 'maturity.html'; Lang = 'en'
     Title = "Is OpenThinRDP production ready? $dash security, tests, rollback, field data"
     Desc = 'Production readiness of OpenThinRDP area by area: security and signed updates, automated tests, tests on a production device (rollback in 30 s, an interrupted update that installs again by itself, network cut, zero-touch), field data and what comes next.' }
  @{ Doc = 'docs/udp.md'; Url = 'udp.html'; Lang = 'en'
     Title = "Remote Desktop slow on Wi-Fi or VPN? RDP over UDP on Linux $dash OpenThinRDP"
     Desc = 'Remote Desktop laggy or freezing on Wi-Fi, a VPN or a busy line? RDP over UDP on Linux with FreeRDP:the UDP transport (MS-RDPEUDP, pull request 13608) built and shipped by OpenThinRDP, what travels over UDP, the fixes we found and the measurements with packet loss against TCP.' }
  @{ Doc = 'docs/post-quantum.md'; Url = 'post-quantum.html'; Lang = 'en'
     Title = "Post-quantum Remote Desktop: ML-KEM and ML-DSA in a thin client $dash OpenThinRDP"
     Desc = 'What OpenThinRDP protects against quantum computers today: hybrid X25519MLKEM768 TLS for the RDP session to Windows 11 and Windows Server 2025, post-quantum SSH for the management, a WireGuard pre-shared key, ML-DSA-65 signatures on every update. Measured on real desktops, and how to turn it on.' }
  @{ Doc = 'docs/guides/replace-dell-thinos.md'; Url = 'replace-dell-thinos.html'; Lang = 'en'
     Title = "Replacing Dell ThinOS with OpenThinRDP $dash Wyse and OptiPlex thin clients"
     Desc = 'How to replace Dell ThinOS on Dell OptiPlex Thin Clients and Wyse thin clients with OpenThinRDP for Windows Remote Desktop: settings to copy, firmware settings, trying it live, installing, managing many devices without Wyse Management Suite.' }
  @{ Doc = 'docs/guides/old-pc-thin-client.md'; Url = 'old-pc-thin-client.html'; Lang = 'en'
     Title = "Turn an old PC into a thin client for Windows Remote Desktop $dash OpenThinRDP"
     Desc = 'Turn an old office PC or a used thin client into a free Remote Desktop thin client for a Windows PC, RDS or VDI: requirements, step by step from a USB stick, power schedule, USB, 802.1X, and when it is not the right choice.' }
  @{ Doc = 'docs/guides/used-thin-client.md'; Url = 'used-thin-client.html'; Lang = 'en'
     Title = "Which OS for a used thin client? Dell Wyse 5070, HP t630, t640, Fujitsu Futro S740"
     Desc = 'A free thin client OS for used Dell Wyse 5070, 5060, 3040, HP t630, t640, t620 and Fujitsu Futro S740: will it run, model by model, how to install it from a USB stick, and which one to buy for Windows Remote Desktop.' }
  @{ Doc = 'docs/guides/windows-10-end-of-support.md'; Url = 'windows-10-end-of-support.html'; Lang = 'en'
     Title = "Windows 10 end of support: keep old PCs as Remote Desktop terminals $dash OpenThinRDP"
     Desc = 'PCs that cannot run Windows 11 do not have to be thrown away or left unpatched: turn them into free, self-updating terminals for an up-to-date Windows 11 PC, Windows Server or virtual desktop, at home or in the office.' }
  @{ Doc = 'docs/guides/linux-rdp-client.md'; Url = 'linux-rdp-client.html'; Lang = 'en'
     Title = "Remote Desktop from Linux to Windows $dash FreeRDP, Remmina or a thin client OS"
     Desc = 'FreeRDP, Remmina or a thin client OS to open Windows from Linux: what each is for, why Remote Desktop is slow from Linux and how RDP over UDP fixes it, Windows Home, two monitors, sound, webcam and USB.' }
  @{ Doc = 'docs/guides/raspberry-pi-thin-client.md'; Url = 'raspberry-pi-thin-client.html'; Lang = 'en'
     Title = "Raspberry Pi as a Remote Desktop thin client for Windows $dash OpenThinRDP"
     Desc = 'A Raspberry Pi 4 as an RDP thin client for Windows, RDS and VDI: the same OpenThinRDP system as on a PC, a new SD card image ready for its first boards, how to try it, and a Pi compared with a used x86 thin client.' }
  @{ Doc = 'docs/guides/proxmox-vmware-thin-client.md'; Url = 'proxmox-vmware-thin-client.html'; Lang = 'en'
     Title = "Free thin client for Proxmox, VMware and Nutanix VMs $dash OpenThinRDP"
     Desc = 'A free thin client OS for Windows VMs on Proxmox VE, VMware vSphere/ESXi, Nutanix AHV, XCP-ng and KVM, and Linux desktops through xrdp: RDP over UDP, USB, webcams, a whole fleet managed from one window, no licence per device.' }
  @{ Doc = 'docs/privacy.md'; Url = 'privacy.html'; Lang = 'en'
     Title = "OpenThinRDP privacy $dash the anonymous counts, all of them, and how to switch them off"
     Desc = 'What OpenThinRDP and its manager send to the project: anonymous data at three levels (full, errors only, off), never names, addresses or users. To PostHog in the EU, no IP addresses kept. How to choose the level on one device, a whole site or the manager.' }
  @{ Doc = 'CHANGELOG.md'; Url = 'changelog.html'; Lang = 'en'
     Title = "OpenThinRDP changelog $dash what changed in every release"
     Desc = 'Every release of OpenThinRDP, newest first: new features, fixes, security updates and major updates of the thin client OS and of its Windows manager.' }
  @{ Doc = 'docs/guides/business.md'; Url = 'business.html'; Lang = 'en'
     Title = "Free thin clients for Remote Desktop Services and VDI $dash OpenThinRDP for companies"
     Desc = 'A free thin client OS for RDS session hosts, VDI behind an RD Connection Broker and Windows VMs on Hyper-V, Proxmox or VMware: zero-touch from the domain, no management server, signed updates with pilot devices and rollback, no licence per device.' }
  @{ Doc = 'docs/features.md'; Url = 'features.html'; Lang = 'en'
     Title = "OpenThinRDP features $dash RDP over UDP, USB and webcams, kiosk, signed updates, web page screens"
     Desc = 'Every feature of the OpenThinRDP thin client: RDP over UDP with measurements, sign-in kiosk, reconnection, USB, webcams and smart cards, managed from a shared folder, signed updates with rollback, hardware test, screens that only show a web page.' }
  @{ Doc = 'docs/guides.md'; Url = 'guides.html'; Lang = 'en'
     Title = "OpenThinRDP guides $dash how to do it, step by step"
     Desc = 'Every OpenThinRDP guide by what you want to do: get started, set up the remote desktop, USB and webcams, Wi-Fi, VPN, 802.1X with NPS or FreeRADIUS, RD Gateway, a web page screen, the power schedule, central settings, signed updates and the free manager.' }
  @{ Doc = 'docs/configuration.md'; Url = 'settings.html'; Lang = 'en'
     Title = "Every OpenThinRDP setting $dash remote desktop, USB, Wi-Fi, VPN, 802.1X, RD Gateway"
     Desc = 'Every setting of the OpenThinRDP thin client with its default: brokers and collections, RDP over UDP, RD Gateway, USB devices and webcams, Wi-Fi, VPN, 802.1X with Windows NPS or FreeRADIUS, desktops in the cloud, a web page screen, the power schedule, logo and language.' }
  @{ Doc = 'docs/management.md'; Url = 'management.html'; Lang = 'en'
     Title = "Managing an OpenThinRDP fleet $dash one shared folder, signed updates, remote screen"
     Desc = 'One shared folder runs the whole thin client fleet: central settings for every device, a group or one device, your logo, the screen of any device, signed updates with pilot devices and going back, signed configuration, a fleet on its own key.' }
)
# where each page sits on the site (the breadcrumb) and the pages offered at its end
$section = @{ 'home.html' = 'At home'; 'business.html' = 'For companies'; 'getting-started.html' = 'For companies'; 'replace-dell-thinos.html' = 'For companies'
  'proxmox-vmware-thin-client.html' = 'For companies'; 'used-thin-client.html' = 'For companies'; 'old-pc-thin-client.html' = 'For companies'; 'windows-10-end-of-support.html' = 'At home'
  'linux-rdp-client.html' = 'At home'; 'raspberry-pi-thin-client.html' = 'At home'; 'manager.html' = 'Manager'; 'manager-guide.html' = 'Manager'; 'hyper-v-rds-health-check.html' = 'Manager'
  'settings.html' = 'Guides'; 'management.html' = 'Guides'; 'cant-connect.html' = 'At home'; 'pc.html' = 'At home' }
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
  'alternatives.html' = 'business.html', 'replace-dell-thinos.html', 'features.html'
  'hardware.html' = 'used-thin-client.html', 'old-pc-thin-client.html', 'raspberry-pi-thin-client.html'
  'udp.html' = 'linux-rdp-client.html', 'features.html', 'maturity.html'
  'features.html' = 'udp.html', 'manager.html', 'business.html'
  'replace-dell-thinos.html' = 'used-thin-client.html', 'business.html', 'alternatives.html'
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
      <nav aria-label="Manager"><b>Manager</b><a href="${site}manager.html">The manager</a><a href="${site}hyper-v-rds-health-check.html">Hyper-V and RDS health check</a><a href="${site}manager-guide.html">Manager guide</a><a href="${site}replace-dell-thinos.html">Replace Dell ThinOS</a></nav>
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
  $name = ($p.Title -split ' &#8211; ')[0]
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
    $d = ($q.Desc -split '(?<=[.:?])\s')[0]; if ($d.Length -gt 150) { $d = $d.Substring(0, 147) + '...' }
    "<a href=`"$site$r`"><b>$(($q.Title -split ' &#8211; ')[0])</b><span>$d</span></a>" } }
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
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap" rel="stylesheet">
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
$land = [IO.File]::ReadAllText((Join-Path $here 'landing.html')).Replace('{{NAV}}', (Get-Nav $iso)).Replace('{{FOOT}}', $footHtml).Replace('{{SITE}}', $site).Replace('{{VER}}', $ver).Replace('{{ISO}}', $iso).Replace('{{MGR}}', $mgr).Replace('{{ASSIST}}', $asst).Replace('{{DOWNLOADS}}', $downloads).Replace('{{MODELS}}', $models)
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
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap" rel="stylesheet">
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
[IO.File]::WriteAllText((Join-Path $here 'sitemap.xml'), $sm, $utf8)
# the same under a second name: Search Console kept "Couldn't fetch" on sitemap.xml for weeks (a first failure it never
# tries again); a sitemap submitted under a new name is fetched anew (24/11/2026). Both named in robots.txt
[IO.File]::WriteAllText((Join-Path $here 'sitemap-pages.xml'), $sm, $utf8)
'sitemap.xml written'
# sitemap.txt too, the same pages one per line: Google often cannot fetch the sitemap.xml of a site on GitHub Pages
# (Couldn't fetch, for weeks), and a plain text sitemap was read where the XML one was not (29/10/2026)
[IO.File]::WriteAllText((Join-Path $here 'sitemap.txt'), (($site_pages | ForEach-Object { "$site$($_.Url)" }) -join "`n") + "`n", $utf8)
'sitemap.txt written'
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
