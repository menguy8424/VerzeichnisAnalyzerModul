# ╔══════════════════════════════════════════════════════════════════════════════╗
# ║            ULTIMATE VERZEICHNIS-ANALYZER v3.0 - VOLLVERSION                 ║
# ║                    Alle Features eingebaut!                                  ║
# ╚══════════════════════════════════════════════════════════════════════════════╝

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# ══════════════════════════════════════════════════════════════════════════════
# GLOBALE VARIABLEN
# ══════════════════════════════════════════════════════════════════════════════
$script:DarkMode = $false
$script:Data = @()
$script:Duplicates = @()
$script:Favorites = @()
$script:FavFile = "$env:APPDATA\DirAnalyzer_Favorites.txt"

# Farben
$script:Colors = @{
    DarkBg = [System.Drawing.Color]::FromArgb(30, 30, 35)
    DarkPanel = [System.Drawing.Color]::FromArgb(45, 45, 55)
    DarkHeader = [System.Drawing.Color]::FromArgb(25, 25, 30)
    DarkText = [System.Drawing.Color]::FromArgb(220, 220, 220)
    LightBg = [System.Drawing.Color]::FromArgb(245, 245, 250)
    LightPanel = [System.Drawing.Color]::White
    LightHeader = [System.Drawing.Color]::FromArgb(45, 52, 70)
    LightText = [System.Drawing.Color]::Black
    Accent = [System.Drawing.Color]::FromArgb(52, 152, 219)
    Success = [System.Drawing.Color]::FromArgb(46, 204, 113)
    Warning = [System.Drawing.Color]::FromArgb(241, 196, 15)
    Danger = [System.Drawing.Color]::FromArgb(231, 76, 60)
}

# ══════════════════════════════════════════════════════════════════════════════
# HILFSFUNKTIONEN
# ══════════════════════════════════════════════════════════════════════════════
function Format-Size($Bytes) {
    if ($null -eq $Bytes -or $Bytes -eq 0) { return "0 B" }
    $Units = @("B", "KB", "MB", "GB", "TB")
    $i = 0
    $Size = [double]$Bytes
    while ($Size -ge 1024 -and $i -lt 4) { $Size /= 1024; $i++ }
    return "{0:N2} {1}" -f $Size, $Units[$i]
}

function Get-DirSize($Path) {
    try {
        $Sum = (Get-ChildItem -Path $Path -Recurse -File -EA SilentlyContinue | Measure-Object Length -Sum).Sum
        if ($null -eq $Sum) { return 0 }
        return $Sum
    } catch { return 0 }
}

function Get-FileHash256($Path) {
    try {
        return (Get-FileHash -Path $Path -Algorithm MD5 -EA SilentlyContinue).Hash
    } catch { return $null }
}

function Get-SizeColor($Bytes) {
    $GB = $Bytes / 1GB
    if ($script:DarkMode) {
        if ($GB -gt 10) { return [System.Drawing.Color]::FromArgb(180, 80, 80) }
        elseif ($GB -gt 1) { return [System.Drawing.Color]::FromArgb(180, 180, 80) }
        else { return [System.Drawing.Color]::FromArgb(80, 180, 80) }
    } else {
        if ($GB -gt 10) { return [System.Drawing.Color]::FromArgb(255, 180, 180) }
        elseif ($GB -gt 1) { return [System.Drawing.Color]::FromArgb(255, 255, 180) }
        else { return [System.Drawing.Color]::FromArgb(180, 255, 180) }
    }
}

function Load-Favorites {
    if (Test-Path $script:FavFile) {
        $script:Favorites = Get-Content $script:FavFile -EA SilentlyContinue
    }
}

function Save-Favorites {
    $script:Favorites | Out-File $script:FavFile -Force
}

# ══════════════════════════════════════════════════════════════════════════════
# HAUPTFORM ERSTELLEN
# ══════════════════════════════════════════════════════════════════════════════
$Form = New-Object System.Windows.Forms.Form
$Form.Text = "Ultimate Verzeichnis-Analyzer v3.0"
$Form.Size = New-Object System.Drawing.Size(1200, 800)
$Form.StartPosition = "CenterScreen"
$Form.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$Form.AllowDrop = $true

# ══════════════════════════════════════════════════════════════════════════════
# HEADER PANEL
# ══════════════════════════════════════════════════════════════════════════════
$Header = New-Object System.Windows.Forms.Panel
$Header.Dock = "Top"
$Header.Height = 60
$Header.BackColor = $script:Colors.LightHeader

$LblTitel = New-Object System.Windows.Forms.Label
$LblTitel.Text = "Ultimate Verzeichnis-Analyzer"
$LblTitel.Font = New-Object System.Drawing.Font("Segoe UI", 18, [System.Drawing.FontStyle]::Bold)
$LblTitel.ForeColor = [System.Drawing.Color]::White
$LblTitel.Location = New-Object System.Drawing.Point(20, 12)
$LblTitel.AutoSize = $true
$Header.Controls.Add($LblTitel)

$LblVersion = New-Object System.Windows.Forms.Label
$LblVersion.Text = "v3.0 ULTIMATE"
$LblVersion.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$LblVersion.ForeColor = [System.Drawing.Color]::FromArgb(150, 200, 255)
$LblVersion.Location = New-Object System.Drawing.Point(350, 20)
$LblVersion.AutoSize = $true
$Header.Controls.Add($LblVersion)

# Dark Mode Toggle
$BtnDarkMode = New-Object System.Windows.Forms.Button
$BtnDarkMode.Text = "Dark Mode"
$BtnDarkMode.Size = New-Object System.Drawing.Size(100, 30)
$BtnDarkMode.Location = New-Object System.Drawing.Point(1070, 15)
$BtnDarkMode.FlatStyle = "Flat"
$BtnDarkMode.BackColor = [System.Drawing.Color]::FromArgb(60, 60, 70)
$BtnDarkMode.ForeColor = [System.Drawing.Color]::White
$BtnDarkMode.Cursor = "Hand"
$BtnDarkMode.Anchor = "Top, Right"
$Header.Controls.Add($BtnDarkMode)

# ══════════════════════════════════════════════════════════════════════════════
# TOOLBAR PANEL
# ══════════════════════════════════════════════════════════════════════════════
$Toolbar = New-Object System.Windows.Forms.Panel
$Toolbar.Location = New-Object System.Drawing.Point(0, 60)
$Toolbar.Size = New-Object System.Drawing.Size(1184, 55)
$Toolbar.BackColor = $script:Colors.LightPanel
$Toolbar.Anchor = "Top, Left, Right"

# Pfad-Eingabe
$TxtPath = New-Object System.Windows.Forms.TextBox
$TxtPath.Location = New-Object System.Drawing.Point(15, 14)
$TxtPath.Size = New-Object System.Drawing.Size(450, 28)
$TxtPath.Font = New-Object System.Drawing.Font("Segoe UI", 11)
$TxtPath.Anchor = "Top, Left, Right"
$Toolbar.Controls.Add($TxtPath)

# Favoriten Dropdown
$CmbFavorites = New-Object System.Windows.Forms.ComboBox
$CmbFavorites.Location = New-Object System.Drawing.Point(475, 14)
$CmbFavorites.Size = New-Object System.Drawing.Size(180, 28)
$CmbFavorites.DropDownStyle = "DropDownList"
$CmbFavorites.Anchor = "Top, Right"
$CmbFavorites.Items.Add("-- Favoriten --")
$CmbFavorites.SelectedIndex = 0
$Toolbar.Controls.Add($CmbFavorites)

# Buttons
$BtnBrowse = New-Object System.Windows.Forms.Button
$BtnBrowse.Text = "Durchsuchen"
$BtnBrowse.Location = New-Object System.Drawing.Point(665, 12)
$BtnBrowse.Size = New-Object System.Drawing.Size(100, 30)
$BtnBrowse.BackColor = $script:Colors.Accent
$BtnBrowse.ForeColor = [System.Drawing.Color]::White
$BtnBrowse.FlatStyle = "Flat"
$BtnBrowse.Cursor = "Hand"
$BtnBrowse.Anchor = "Top, Right"
$Toolbar.Controls.Add($BtnBrowse)

$BtnAddFav = New-Object System.Windows.Forms.Button
$BtnAddFav.Text = "+"
$BtnAddFav.Font = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Bold)
$BtnAddFav.Location = New-Object System.Drawing.Point(775, 12)
$BtnAddFav.Size = New-Object System.Drawing.Size(35, 30)
$BtnAddFav.BackColor = $script:Colors.Warning
$BtnAddFav.FlatStyle = "Flat"
$BtnAddFav.Cursor = "Hand"
$BtnAddFav.Anchor = "Top, Right"
$Toolbar.Controls.Add($BtnAddFav)

$BtnAnalyze = New-Object System.Windows.Forms.Button
$BtnAnalyze.Text = "ANALYSIEREN"
$BtnAnalyze.Location = New-Object System.Drawing.Point(820, 12)
$BtnAnalyze.Size = New-Object System.Drawing.Size(130, 30)
$BtnAnalyze.BackColor = $script:Colors.Success
$BtnAnalyze.ForeColor = [System.Drawing.Color]::White
$BtnAnalyze.FlatStyle = "Flat"
$BtnAnalyze.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$BtnAnalyze.Cursor = "Hand"
$BtnAnalyze.Anchor = "Top, Right"
$Toolbar.Controls.Add($BtnAnalyze)

$BtnExport = New-Object System.Windows.Forms.Button
$BtnExport.Text = "Export"
$BtnExport.Location = New-Object System.Drawing.Point(960, 12)
$BtnExport.Size = New-Object System.Drawing.Size(80, 30)
$BtnExport.FlatStyle = "Flat"
$BtnExport.Cursor = "Hand"
$BtnExport.Anchor = "Top, Right"
$Toolbar.Controls.Add($BtnExport)

$BtnHTML = New-Object System.Windows.Forms.Button
$BtnHTML.Text = "HTML"
$BtnHTML.Location = New-Object System.Drawing.Point(1050, 12)
$BtnHTML.Size = New-Object System.Drawing.Size(70, 30)
$BtnHTML.FlatStyle = "Flat"
$BtnHTML.Cursor = "Hand"
$BtnHTML.Anchor = "Top, Right"
$Toolbar.Controls.Add($BtnHTML)

# ══════════════════════════════════════════════════════════════════════════════
# FILTER PANEL
# ══════════════════════════════════════════════════════════════════════════════
$FilterPanel = New-Object System.Windows.Forms.Panel
$FilterPanel.Location = New-Object System.Drawing.Point(0, 115)
$FilterPanel.Size = New-Object System.Drawing.Size(1184, 45)
$FilterPanel.BackColor = [System.Drawing.Color]::FromArgb(235, 235, 240)
$FilterPanel.Anchor = "Top, Left, Right"

$LblSearch = New-Object System.Windows.Forms.Label
$LblSearch.Text = "Suche:"
$LblSearch.Location = New-Object System.Drawing.Point(15, 12)
$LblSearch.AutoSize = $true
$FilterPanel.Controls.Add($LblSearch)

$TxtSearch = New-Object System.Windows.Forms.TextBox
$TxtSearch.Location = New-Object System.Drawing.Point(65, 9)
$TxtSearch.Size = New-Object System.Drawing.Size(200, 25)
$FilterPanel.Controls.Add($TxtSearch)

$LblMinSize = New-Object System.Windows.Forms.Label
$LblMinSize.Text = "Min. Groesse:"
$LblMinSize.Location = New-Object System.Drawing.Point(285, 12)
$LblMinSize.AutoSize = $true
$FilterPanel.Controls.Add($LblMinSize)

$CmbMinSize = New-Object System.Windows.Forms.ComboBox
$CmbMinSize.Location = New-Object System.Drawing.Point(375, 9)
$CmbMinSize.Size = New-Object System.Drawing.Size(100, 25)
$CmbMinSize.DropDownStyle = "DropDownList"
$CmbMinSize.Items.AddRange(@("Alle", "> 1 MB", "> 10 MB", "> 100 MB", "> 1 GB", "> 10 GB"))
$CmbMinSize.SelectedIndex = 0
$FilterPanel.Controls.Add($CmbMinSize)

$LblTyp = New-Object System.Windows.Forms.Label
$LblTyp.Text = "Typ:"
$LblTyp.Location = New-Object System.Drawing.Point(495, 12)
$LblTyp.AutoSize = $true
$FilterPanel.Controls.Add($LblTyp)

$CmbTyp = New-Object System.Windows.Forms.ComboBox
$CmbTyp.Location = New-Object System.Drawing.Point(530, 9)
$CmbTyp.Size = New-Object System.Drawing.Size(120, 25)
$CmbTyp.DropDownStyle = "DropDownList"
$CmbTyp.Items.AddRange(@("Alle", "Nur Ordner", "Nur Dateien", "Videos", "Bilder", "Dokumente", "Audio"))
$CmbTyp.SelectedIndex = 0
$FilterPanel.Controls.Add($CmbTyp)

$BtnFilter = New-Object System.Windows.Forms.Button
$BtnFilter.Text = "Filter anwenden"
$BtnFilter.Location = New-Object System.Drawing.Point(670, 7)
$BtnFilter.Size = New-Object System.Drawing.Size(110, 28)
$BtnFilter.BackColor = $script:Colors.Accent
$BtnFilter.ForeColor = [System.Drawing.Color]::White
$BtnFilter.FlatStyle = "Flat"
$BtnFilter.Cursor = "Hand"
$FilterPanel.Controls.Add($BtnFilter)

$BtnReset = New-Object System.Windows.Forms.Button
$BtnReset.Text = "Reset"
$BtnReset.Location = New-Object System.Drawing.Point(790, 7)
$BtnReset.Size = New-Object System.Drawing.Size(70, 28)
$BtnReset.FlatStyle = "Flat"
$BtnReset.Cursor = "Hand"
$FilterPanel.Controls.Add($BtnReset)

# ══════════════════════════════════════════════════════════════════════════════
# TAB CONTROL
# ══════════════════════════════════════════════════════════════════════════════
$TabControl = New-Object System.Windows.Forms.TabControl
$TabControl.Location = New-Object System.Drawing.Point(10, 165)
$TabControl.Size = New-Object System.Drawing.Size(1164, 500)
$TabControl.Anchor = "Top, Bottom, Left, Right"

# --- TAB 1: Hauptanalyse ---
$TabMain = New-Object System.Windows.Forms.TabPage
$TabMain.Text = "Analyse"
$TabMain.BackColor = $script:Colors.LightPanel

$GridMain = New-Object System.Windows.Forms.DataGridView
$GridMain.Dock = "Fill"
$GridMain.BackgroundColor = [System.Drawing.Color]::White
$GridMain.BorderStyle = "None"
$GridMain.RowHeadersVisible = $false
$GridMain.SelectionMode = "FullRowSelect"
$GridMain.AllowUserToAddRows = $false
$GridMain.ReadOnly = $true
$GridMain.AutoSizeColumnsMode = "Fill"
$GridMain.EnableHeadersVisualStyles = $false
$GridMain.ColumnHeadersDefaultCellStyle.BackColor = $script:Colors.LightHeader
$GridMain.ColumnHeadersDefaultCellStyle.ForeColor = [System.Drawing.Color]::White
$GridMain.ColumnHeadersDefaultCellStyle.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$GridMain.ColumnHeadersHeight = 35

$null = $GridMain.Columns.Add("Typ", "Typ")
$null = $GridMain.Columns.Add("Name", "Name")
$null = $GridMain.Columns.Add("Groesse", "Groesse")
$null = $GridMain.Columns.Add("Bytes", "Bytes")
$null = $GridMain.Columns.Add("Geaendert", "Geaendert")
$null = $GridMain.Columns.Add("Pfad", "Pfad")
$GridMain.Columns["Typ"].Width = 70
$GridMain.Columns["Groesse"].Width = 100
$GridMain.Columns["Bytes"].Visible = $false
$GridMain.Columns["Geaendert"].Width = 130

$TabMain.Controls.Add($GridMain)

# --- TAB 2: Dateitypen ---
$TabTypes = New-Object System.Windows.Forms.TabPage
$TabTypes.Text = "Dateitypen"
$TabTypes.BackColor = $script:Colors.LightPanel

$GridTypes = New-Object System.Windows.Forms.DataGridView
$GridTypes.Dock = "Fill"
$GridTypes.BackgroundColor = [System.Drawing.Color]::White
$GridTypes.BorderStyle = "None"
$GridTypes.RowHeadersVisible = $false
$GridTypes.SelectionMode = "FullRowSelect"
$GridTypes.AllowUserToAddRows = $false
$GridTypes.ReadOnly = $true
$GridTypes.AutoSizeColumnsMode = "Fill"
$GridTypes.EnableHeadersVisualStyles = $false
$GridTypes.ColumnHeadersDefaultCellStyle.BackColor = $script:Colors.LightHeader
$GridTypes.ColumnHeadersDefaultCellStyle.ForeColor = [System.Drawing.Color]::White
$GridTypes.ColumnHeadersHeight = 35

$null = $GridTypes.Columns.Add("Extension", "Dateityp")
$null = $GridTypes.Columns.Add("Anzahl", "Anzahl")
$null = $GridTypes.Columns.Add("Groesse", "Gesamtgroesse")
$null = $GridTypes.Columns.Add("Bytes", "Bytes")
$null = $GridTypes.Columns.Add("Prozent", "Anteil")
$GridTypes.Columns["Bytes"].Visible = $false

$TabTypes.Controls.Add($GridTypes)

# --- TAB 3: Top 50 groesste Dateien ---
$TabTop = New-Object System.Windows.Forms.TabPage
$TabTop.Text = "Top 50 Groesste"
$TabTop.BackColor = $script:Colors.LightPanel

$GridTop = New-Object System.Windows.Forms.DataGridView
$GridTop.Dock = "Fill"
$GridTop.BackgroundColor = [System.Drawing.Color]::White
$GridTop.BorderStyle = "None"
$GridTop.RowHeadersVisible = $false
$GridTop.SelectionMode = "FullRowSelect"
$GridTop.AllowUserToAddRows = $false
$GridTop.ReadOnly = $true
$GridTop.AutoSizeColumnsMode = "Fill"
$GridTop.EnableHeadersVisualStyles = $false
$GridTop.ColumnHeadersDefaultCellStyle.BackColor = $script:Colors.Danger
$GridTop.ColumnHeadersDefaultCellStyle.ForeColor = [System.Drawing.Color]::White
$GridTop.ColumnHeadersHeight = 35

$null = $GridTop.Columns.Add("Rang", "#")
$null = $GridTop.Columns.Add("Name", "Dateiname")
$null = $GridTop.Columns.Add("Groesse", "Groesse")
$null = $GridTop.Columns.Add("Bytes", "Bytes")
$null = $GridTop.Columns.Add("Typ", "Typ")
$null = $GridTop.Columns.Add("Pfad", "Pfad")
$GridTop.Columns["Rang"].Width = 40
$GridTop.Columns["Bytes"].Visible = $false
$GridTop.Columns["Groesse"].Width = 100

$TabTop.Controls.Add($GridTop)

# --- TAB 4: Duplikate ---
$TabDupes = New-Object System.Windows.Forms.TabPage
$TabDupes.Text = "Duplikate"
$TabDupes.BackColor = $script:Colors.LightPanel

$PanelDupes = New-Object System.Windows.Forms.Panel
$PanelDupes.Dock = "Top"
$PanelDupes.Height = 50

$BtnFindDupes = New-Object System.Windows.Forms.Button
$BtnFindDupes.Text = "Duplikate suchen (kann dauern!)"
$BtnFindDupes.Location = New-Object System.Drawing.Point(10, 10)
$BtnFindDupes.Size = New-Object System.Drawing.Size(250, 30)
$BtnFindDupes.BackColor = $script:Colors.Warning
$BtnFindDupes.FlatStyle = "Flat"
$BtnFindDupes.Cursor = "Hand"
$PanelDupes.Controls.Add($BtnFindDupes)

$LblDupeStatus = New-Object System.Windows.Forms.Label
$LblDupeStatus.Location = New-Object System.Drawing.Point(280, 16)
$LblDupeStatus.Size = New-Object System.Drawing.Size(600, 20)
$LblDupeStatus.Text = "Klicke auf 'Duplikate suchen' um zu starten"
$PanelDupes.Controls.Add($LblDupeStatus)

$GridDupes = New-Object System.Windows.Forms.DataGridView
$GridDupes.Dock = "Fill"
$GridDupes.BackgroundColor = [System.Drawing.Color]::White
$GridDupes.BorderStyle = "None"
$GridDupes.RowHeadersVisible = $false
$GridDupes.SelectionMode = "FullRowSelect"
$GridDupes.AllowUserToAddRows = $false
$GridDupes.ReadOnly = $true
$GridDupes.AutoSizeColumnsMode = "Fill"
$GridDupes.EnableHeadersVisualStyles = $false
$GridDupes.ColumnHeadersDefaultCellStyle.BackColor = $script:Colors.Warning
$GridDupes.ColumnHeadersDefaultCellStyle.ForeColor = [System.Drawing.Color]::Black
$GridDupes.ColumnHeadersHeight = 35

$null = $GridDupes.Columns.Add("Hash", "Hash")
$null = $GridDupes.Columns.Add("Name", "Dateiname")
$null = $GridDupes.Columns.Add("Groesse", "Groesse")
$null = $GridDupes.Columns.Add("Pfad", "Pfad")
$GridDupes.Columns["Hash"].Width = 120

$TabDupes.Controls.Add($GridDupes)
$TabDupes.Controls.Add($PanelDupes)

# --- TAB 5: Alte Dateien ---
$TabOld = New-Object System.Windows.Forms.TabPage
$TabOld.Text = "Alte Dateien"
$TabOld.BackColor = $script:Colors.LightPanel

$PanelOld = New-Object System.Windows.Forms.Panel
$PanelOld.Dock = "Top"
$PanelOld.Height = 50

$LblOldDays = New-Object System.Windows.Forms.Label
$LblOldDays.Text = "Aelter als (Tage):"
$LblOldDays.Location = New-Object System.Drawing.Point(10, 16)
$LblOldDays.AutoSize = $true
$PanelOld.Controls.Add($LblOldDays)

$NumOldDays = New-Object System.Windows.Forms.NumericUpDown
$NumOldDays.Location = New-Object System.Drawing.Point(130, 12)
$NumOldDays.Size = New-Object System.Drawing.Size(80, 25)
$NumOldDays.Minimum = 1
$NumOldDays.Maximum = 3650
$NumOldDays.Value = 365
$PanelOld.Controls.Add($NumOldDays)

$BtnFindOld = New-Object System.Windows.Forms.Button
$BtnFindOld.Text = "Alte Dateien suchen"
$BtnFindOld.Location = New-Object System.Drawing.Point(230, 10)
$BtnFindOld.Size = New-Object System.Drawing.Size(150, 30)
$BtnFindOld.BackColor = $script:Colors.Accent
$BtnFindOld.ForeColor = [System.Drawing.Color]::White
$BtnFindOld.FlatStyle = "Flat"
$BtnFindOld.Cursor = "Hand"
$PanelOld.Controls.Add($BtnFindOld)

$GridOld = New-Object System.Windows.Forms.DataGridView
$GridOld.Dock = "Fill"
$GridOld.BackgroundColor = [System.Drawing.Color]::White
$GridOld.BorderStyle = "None"
$GridOld.RowHeadersVisible = $false
$GridOld.SelectionMode = "FullRowSelect"
$GridOld.AllowUserToAddRows = $false
$GridOld.ReadOnly = $true
$GridOld.AutoSizeColumnsMode = "Fill"
$GridOld.EnableHeadersVisualStyles = $false
$GridOld.ColumnHeadersDefaultCellStyle.BackColor = [System.Drawing.Color]::Gray
$GridOld.ColumnHeadersDefaultCellStyle.ForeColor = [System.Drawing.Color]::White
$GridOld.ColumnHeadersHeight = 35

$null = $GridOld.Columns.Add("Name", "Dateiname")
$null = $GridOld.Columns.Add("Groesse", "Groesse")
$null = $GridOld.Columns.Add("Geaendert", "Zuletzt geaendert")
$null = $GridOld.Columns.Add("Alter", "Alter (Tage)")
$null = $GridOld.Columns.Add("Pfad", "Pfad")

$TabOld.Controls.Add($GridOld)
$TabOld.Controls.Add($PanelOld)

# --- TAB 6: Leere Ordner ---
$TabEmpty = New-Object System.Windows.Forms.TabPage
$TabEmpty.Text = "Leere Ordner"
$TabEmpty.BackColor = $script:Colors.LightPanel

$PanelEmpty = New-Object System.Windows.Forms.Panel
$PanelEmpty.Dock = "Top"
$PanelEmpty.Height = 50

$BtnFindEmpty = New-Object System.Windows.Forms.Button
$BtnFindEmpty.Text = "Leere Ordner suchen"
$BtnFindEmpty.Location = New-Object System.Drawing.Point(10, 10)
$BtnFindEmpty.Size = New-Object System.Drawing.Size(180, 30)
$BtnFindEmpty.BackColor = $script:Colors.Accent
$BtnFindEmpty.ForeColor = [System.Drawing.Color]::White
$BtnFindEmpty.FlatStyle = "Flat"
$BtnFindEmpty.Cursor = "Hand"
$PanelEmpty.Controls.Add($BtnFindEmpty)

$BtnDeleteEmpty = New-Object System.Windows.Forms.Button
$BtnDeleteEmpty.Text = "Ausgewaehlte loeschen"
$BtnDeleteEmpty.Location = New-Object System.Drawing.Point(210, 10)
$BtnDeleteEmpty.Size = New-Object System.Drawing.Size(180, 30)
$BtnDeleteEmpty.BackColor = $script:Colors.Danger
$BtnDeleteEmpty.ForeColor = [System.Drawing.Color]::White
$BtnDeleteEmpty.FlatStyle = "Flat"
$BtnDeleteEmpty.Cursor = "Hand"
$PanelEmpty.Controls.Add($BtnDeleteEmpty)

$GridEmpty = New-Object System.Windows.Forms.DataGridView
$GridEmpty.Dock = "Fill"
$GridEmpty.BackgroundColor = [System.Drawing.Color]::White
$GridEmpty.BorderStyle = "None"
$GridEmpty.RowHeadersVisible = $false
$GridEmpty.SelectionMode = "FullRowSelect"
$GridEmpty.AllowUserToAddRows = $false
$GridEmpty.ReadOnly = $true
$GridEmpty.AutoSizeColumnsMode = "Fill"
$GridEmpty.EnableHeadersVisualStyles = $false
$GridEmpty.ColumnHeadersDefaultCellStyle.BackColor = [System.Drawing.Color]::DarkGray
$GridEmpty.ColumnHeadersDefaultCellStyle.ForeColor = [System.Drawing.Color]::White
$GridEmpty.ColumnHeadersHeight = 35

$null = $GridEmpty.Columns.Add("Pfad", "Ordnerpfad")
$null = $GridEmpty.Columns.Add("Erstellt", "Erstellt am")

$TabEmpty.Controls.Add($GridEmpty)
$TabEmpty.Controls.Add($PanelEmpty)

# --- TAB 7: Laufwerke ---
$TabDrives = New-Object System.Windows.Forms.TabPage
$TabDrives.Text = "Laufwerke"
$TabDrives.BackColor = $script:Colors.LightPanel

$PanelDrives = New-Object System.Windows.Forms.Panel
$PanelDrives.Dock = "Fill"
$PanelDrives.AutoScroll = $true

$TabDrives.Controls.Add($PanelDrives)

# --- TAB 8: System Info ---
$TabSystem = New-Object System.Windows.Forms.TabPage
$TabSystem.Text = "System Info"
$TabSystem.BackColor = $script:Colors.LightPanel

$TxtSystem = New-Object System.Windows.Forms.RichTextBox
$TxtSystem.Dock = "Fill"
$TxtSystem.Font = New-Object System.Drawing.Font("Consolas", 10)
$TxtSystem.ReadOnly = $true
$TxtSystem.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 35)
$TxtSystem.ForeColor = [System.Drawing.Color]::LightGreen

$TabSystem.Controls.Add($TxtSystem)

# Tabs hinzufuegen
$TabControl.TabPages.AddRange(@($TabMain, $TabTypes, $TabTop, $TabDupes, $TabOld, $TabEmpty, $TabDrives, $TabSystem))

# ══════════════════════════════════════════════════════════════════════════════
# FOOTER / STATUS
# ══════════════════════════════════════════════════════════════════════════════
$Footer = New-Object System.Windows.Forms.Panel
$Footer.Location = New-Object System.Drawing.Point(10, 670)
$Footer.Size = New-Object System.Drawing.Size(1164, 50)
$Footer.BackColor = $script:Colors.LightHeader
$Footer.Anchor = "Bottom, Left, Right"

$LblStatus = New-Object System.Windows.Forms.Label
$LblStatus.Text = "Bereit - Ziehe einen Ordner ins Fenster oder waehle einen Pfad"
$LblStatus.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$LblStatus.ForeColor = [System.Drawing.Color]::White
$LblStatus.Location = New-Object System.Drawing.Point(15, 15)
$LblStatus.AutoSize = $true
$Footer.Controls.Add($LblStatus)

$LblTotal = New-Object System.Windows.Forms.Label
$LblTotal.Text = ""
$LblTotal.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$LblTotal.ForeColor = [System.Drawing.Color]::FromArgb(100, 200, 255)
$LblTotal.Location = New-Object System.Drawing.Point(800, 15)
$LblTotal.AutoSize = $true
$LblTotal.Anchor = "Right"
$Footer.Controls.Add($LblTotal)

# Progress Bar
$Progress = New-Object System.Windows.Forms.ProgressBar
$Progress.Location = New-Object System.Drawing.Point(10, 725)
$Progress.Size = New-Object System.Drawing.Size(1164, 20)
$Progress.Anchor = "Bottom, Left, Right"
$Progress.Style = "Continuous"
$Progress.Visible = $false

# ══════════════════════════════════════════════════════════════════════════════
# KONTEXTMENU
# ══════════════════════════════════════════════════════════════════════════════
$CtxMenu = New-Object System.Windows.Forms.ContextMenuStrip

$CtxOpen = New-Object System.Windows.Forms.ToolStripMenuItem("Im Explorer oeffnen")
$CtxCopy = New-Object System.Windows.Forms.ToolStripMenuItem("Pfad kopieren")
$CtxDelete = New-Object System.Windows.Forms.ToolStripMenuItem("Loeschen")
$CtxDelete.ForeColor = [System.Drawing.Color]::Red
$CtxProps = New-Object System.Windows.Forms.ToolStripMenuItem("Eigenschaften")

$CtxMenu.Items.AddRange(@($CtxOpen, $CtxCopy, (New-Object System.Windows.Forms.ToolStripSeparator), $CtxDelete, $CtxProps))

$GridMain.ContextMenuStrip = $CtxMenu
$GridTop.ContextMenuStrip = $CtxMenu
$GridDupes.ContextMenuStrip = $CtxMenu
$GridOld.ContextMenuStrip = $CtxMenu

# ══════════════════════════════════════════════════════════════════════════════
# FUNKTIONEN
# ══════════════════════════════════════════════════════════════════════════════

function Apply-Theme {
    if ($script:DarkMode) {
        $Form.BackColor = $script:Colors.DarkBg
        $Header.BackColor = $script:Colors.DarkHeader
        $Toolbar.BackColor = $script:Colors.DarkPanel
        $FilterPanel.BackColor = $script:Colors.DarkPanel
        $Footer.BackColor = $script:Colors.DarkHeader
        $TxtPath.BackColor = [System.Drawing.Color]::FromArgb(60, 60, 70)
        $TxtPath.ForeColor = $script:Colors.DarkText
        $TxtSearch.BackColor = [System.Drawing.Color]::FromArgb(60, 60, 70)
        $TxtSearch.ForeColor = $script:Colors.DarkText
        $LblSearch.ForeColor = $script:Colors.DarkText
        $LblMinSize.ForeColor = $script:Colors.DarkText
        $LblTyp.ForeColor = $script:Colors.DarkText
        $GridMain.BackgroundColor = $script:Colors.DarkPanel
        $GridMain.DefaultCellStyle.BackColor = $script:Colors.DarkPanel
        $GridMain.DefaultCellStyle.ForeColor = $script:Colors.DarkText
        $BtnDarkMode.Text = "Light Mode"
    } else {
        $Form.BackColor = $script:Colors.LightBg
        $Header.BackColor = $script:Colors.LightHeader
        $Toolbar.BackColor = $script:Colors.LightPanel
        $FilterPanel.BackColor = [System.Drawing.Color]::FromArgb(235, 235, 240)
        $Footer.BackColor = $script:Colors.LightHeader
        $TxtPath.BackColor = [System.Drawing.Color]::White
        $TxtPath.ForeColor = $script:Colors.LightText
        $TxtSearch.BackColor = [System.Drawing.Color]::White
        $TxtSearch.ForeColor = $script:Colors.LightText
        $LblSearch.ForeColor = $script:Colors.LightText
        $LblMinSize.ForeColor = $script:Colors.LightText
        $LblTyp.ForeColor = $script:Colors.LightText
        $GridMain.BackgroundColor = [System.Drawing.Color]::White
        $GridMain.DefaultCellStyle.BackColor = [System.Drawing.Color]::White
        $GridMain.DefaultCellStyle.ForeColor = $script:Colors.LightText
        $BtnDarkMode.Text = "Dark Mode"
    }
}

function Update-Favorites {
    $CmbFavorites.Items.Clear()
    $CmbFavorites.Items.Add("-- Favoriten --")
    foreach ($fav in $script:Favorites) {
        $CmbFavorites.Items.Add($fav)
    }
    $CmbFavorites.SelectedIndex = 0
}

function Start-MainAnalysis {
    $Path = $TxtPath.Text
    if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path $Path)) {
        [System.Windows.Forms.MessageBox]::Show("Bitte gueltiges Verzeichnis waehlen!", "Hinweis", "OK", "Warning")
        return
    }
    
    $GridMain.Rows.Clear()
    $GridTypes.Rows.Clear()
    $GridTop.Rows.Clear()
    $script:Data = @()
    
    $LblStatus.Text = "Analysiere..."
    $BtnAnalyze.Enabled = $false
    $Progress.Visible = $true
    $Progress.Value = 0
    $Form.Cursor = "WaitCursor"
    [System.Windows.Forms.Application]::DoEvents()
    
    try {
        # Alle Dateien rekursiv sammeln
        $AllFiles = Get-ChildItem -Path $Path -Recurse -File -EA SilentlyContinue
        $AllDirs = Get-ChildItem -Path $Path -Directory -EA SilentlyContinue
        
        $Total = 0
        $TypeStats = @{}
        $TopFiles = @()
        
        # Erste Ebene analysieren
        $Items = Get-ChildItem -Path $Path -EA SilentlyContinue
        $Count = 0
        $ItemCount = $Items.Count
        
        foreach ($Item in $Items) {
            $Count++
            $Progress.Value = [math]::Min(100, [int](($Count / $ItemCount) * 100))
            $LblStatus.Text = "Analysiere: $($Item.Name)"
            [System.Windows.Forms.Application]::DoEvents()
            
            if ($Item.PSIsContainer) {
                $Size = Get-DirSize $Item.FullName
                $Type = "Ordner"
                $Modified = $Item.LastWriteTime
            } else {
                $Size = $Item.Length
                $Type = "Datei"
                $Modified = $Item.LastWriteTime
            }
            
            $script:Data += [PSCustomObject]@{
                Typ = $Type
                Name = $Item.Name
                Groesse = $Size
                Geaendert = $Modified
                Pfad = $Item.FullName
                Extension = $Item.Extension
            }
            
            $Total += $Size
        }
        
        # Dateityp-Statistiken
        foreach ($File in $AllFiles) {
            $Ext = if ($File.Extension) { $File.Extension.ToLower() } else { "(kein)" }
            if (-not $TypeStats.ContainsKey($Ext)) {
                $TypeStats[$Ext] = @{ Count = 0; Size = 0 }
            }
            $TypeStats[$Ext].Count++
            $TypeStats[$Ext].Size += $File.Length
            
            $TopFiles += [PSCustomObject]@{
                Name = $File.Name
                Size = $File.Length
                Extension = $Ext
                Path = $File.FullName
            }
        }
        
        # Hauptgrid fuellen
        $script:Data = $script:Data | Sort-Object Groesse -Descending
        foreach ($Item in $script:Data) {
            $Row = $GridMain.Rows.Add(
                $Item.Typ,
                $Item.Name,
                (Format-Size $Item.Groesse),
                $Item.Groesse,
                $Item.Geaendert.ToString("dd.MM.yyyy HH:mm"),
                $Item.Pfad
            )
            $GridMain.Rows[$Row].DefaultCellStyle.BackColor = Get-SizeColor $Item.Groesse
        }
        
        # Dateitypen Grid
        $TypesSorted = $TypeStats.GetEnumerator() | Sort-Object { $_.Value.Size } -Descending
        $TotalSize = ($TypeStats.Values | Measure-Object -Property Size -Sum).Sum
        foreach ($Type in $TypesSorted) {
            $Percent = if ($TotalSize -gt 0) { ($Type.Value.Size / $TotalSize) * 100 } else { 0 }
            $Row = $GridTypes.Rows.Add(
                $Type.Key,
                $Type.Value.Count,
                (Format-Size $Type.Value.Size),
                $Type.Value.Size,
                "{0:N1}%" -f $Percent
            )
        }
        
        # Top 50 Grid
        $Top50 = $TopFiles | Sort-Object Size -Descending | Select-Object -First 50
        $Rank = 1
        foreach ($File in $Top50) {
            $Row = $GridTop.Rows.Add(
                $Rank,
                $File.Name,
                (Format-Size $File.Size),
                $File.Size,
                $File.Extension,
                $File.Path
            )
            if ($Rank -le 10) {
                $GridTop.Rows[$Row].DefaultCellStyle.BackColor = [System.Drawing.Color]::FromArgb(255, 200, 200)
            }
            $Rank++
        }
        
        $LblTotal.Text = "Gesamt: $(Format-Size $Total) | $($script:Data.Count) Elemente | $($AllFiles.Count) Dateien"
        $LblStatus.Text = "Analyse abgeschlossen!"
        
    } catch {
        [System.Windows.Forms.MessageBox]::Show("Fehler: $_", "Fehler", "OK", "Error")
    } finally {
        $BtnAnalyze.Enabled = $true
        $Progress.Visible = $false
        $Form.Cursor = "Default"
    }
}

function Find-Duplicates {
    $Path = $TxtPath.Text
    if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path $Path)) {
        [System.Windows.Forms.MessageBox]::Show("Zuerst Verzeichnis analysieren!", "Hinweis", "OK", "Warning")
        return
    }
    
    $GridDupes.Rows.Clear()
    $LblDupeStatus.Text = "Suche Duplikate... (kann lange dauern bei vielen Dateien)"
    $Form.Cursor = "WaitCursor"
    [System.Windows.Forms.Application]::DoEvents()
    
    try {
        $Files = Get-ChildItem -Path $Path -Recurse -File -EA SilentlyContinue
        $Hashes = @{}
        $Count = 0
        
        foreach ($File in $Files) {
            $Count++
            if ($Count % 50 -eq 0) {
                $LblDupeStatus.Text = "Pruefe Datei $Count von $($Files.Count)..."
                [System.Windows.Forms.Application]::DoEvents()
            }
            
            $Hash = Get-FileHash256 $File.FullName
            if ($Hash) {
                if (-not $Hashes.ContainsKey($Hash)) {
                    $Hashes[$Hash] = @()
                }
                $Hashes[$Hash] += $File
            }
        }
        
        $DupeCount = 0
        $DupeSize = 0
        
        foreach ($Hash in $Hashes.Keys) {
            if ($Hashes[$Hash].Count -gt 1) {
                foreach ($File in $Hashes[$Hash]) {
                    $Row = $GridDupes.Rows.Add(
                        $Hash.Substring(0, 12) + "...",
                        $File.Name,
                        (Format-Size $File.Length),
                        $File.FullName
                    )
                    $DupeCount++
                    $DupeSize += $File.Length
                }
            }
        }
        
        $LblDupeStatus.Text = "Gefunden: $DupeCount Duplikate | Potenzielle Ersparnis: $(Format-Size $DupeSize)"
        
    } catch {
        $LblDupeStatus.Text = "Fehler: $_"
    } finally {
        $Form.Cursor = "Default"
    }
}

function Find-OldFiles {
    $Path = $TxtPath.Text
    $Days = $NumOldDays.Value
    
    if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path $Path)) {
        [System.Windows.Forms.MessageBox]::Show("Zuerst Verzeichnis waehlen!", "Hinweis", "OK", "Warning")
        return
    }
    
    $GridOld.Rows.Clear()
    $Form.Cursor = "WaitCursor"
    $Cutoff = (Get-Date).AddDays(-$Days)
    
    try {
        $OldFiles = Get-ChildItem -Path $Path -Recurse -File -EA SilentlyContinue | Where-Object { $_.LastWriteTime -lt $Cutoff }
        
        foreach ($File in ($OldFiles | Sort-Object LastWriteTime)) {
            $Age = [int]((Get-Date) - $File.LastWriteTime).TotalDays
            $Row = $GridOld.Rows.Add(
                $File.Name,
                (Format-Size $File.Length),
                $File.LastWriteTime.ToString("dd.MM.yyyy"),
                $Age,
                $File.FullName
            )
        }
        
        $LblStatus.Text = "$($OldFiles.Count) Dateien aelter als $Days Tage gefunden"
        
    } finally {
        $Form.Cursor = "Default"
    }
}

function Find-EmptyFolders {
    $Path = $TxtPath.Text
    
    if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path $Path)) {
        [System.Windows.Forms.MessageBox]::Show("Zuerst Verzeichnis waehlen!", "Hinweis", "OK", "Warning")
        return
    }
    
    $GridEmpty.Rows.Clear()
    $Form.Cursor = "WaitCursor"
    
    try {
        $Folders = Get-ChildItem -Path $Path -Recurse -Directory -EA SilentlyContinue
        $EmptyCount = 0
        
        foreach ($Folder in $Folders) {
            $Items = Get-ChildItem -Path $Folder.FullName -EA SilentlyContinue
            if ($Items.Count -eq 0) {
                $Row = $GridEmpty.Rows.Add(
                    $Folder.FullName,
                    $Folder.CreationTime.ToString("dd.MM.yyyy HH:mm")
                )
                $EmptyCount++
            }
        }
        
        $LblStatus.Text = "$EmptyCount leere Ordner gefunden"
        
    } finally {
        $Form.Cursor = "Default"
    }
}

function Update-DriveInfo {
    $PanelDrives.Controls.Clear()
    $Y = 20
    
    $Drives = Get-WmiObject -Class Win32_LogicalDisk -Filter "DriveType=3"
    
    foreach ($Drive in $Drives) {
        $Total = $Drive.Size
        $Free = $Drive.FreeSpace
        $Used = $Total - $Free
        $Percent = if ($Total -gt 0) { [int](($Used / $Total) * 100) } else { 0 }
        
        # Drive Panel
        $DrivePanel = New-Object System.Windows.Forms.Panel
        $DrivePanel.Location = New-Object System.Drawing.Point(20, $Y)
        $DrivePanel.Size = New-Object System.Drawing.Size(600, 80)
        $DrivePanel.BackColor = [System.Drawing.Color]::White
        $DrivePanel.BorderStyle = "FixedSingle"
        
        # Label
        $DriveLbl = New-Object System.Windows.Forms.Label
        $DriveLbl.Text = "$($Drive.DeviceID) $($Drive.VolumeName)"
        $DriveLbl.Font = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Bold)
        $DriveLbl.Location = New-Object System.Drawing.Point(10, 8)
        $DriveLbl.AutoSize = $true
        $DrivePanel.Controls.Add($DriveLbl)
        
        # Progress
        $DriveProgress = New-Object System.Windows.Forms.ProgressBar
        $DriveProgress.Location = New-Object System.Drawing.Point(10, 35)
        $DriveProgress.Size = New-Object System.Drawing.Size(580, 25)
        $DriveProgress.Value = [math]::Min(100, $Percent)
        if ($Percent -gt 90) { $DriveProgress.ForeColor = [System.Drawing.Color]::Red }
        elseif ($Percent -gt 70) { $DriveProgress.ForeColor = [System.Drawing.Color]::Orange }
        $DrivePanel.Controls.Add($DriveProgress)
        
        # Info
        $DriveInfo = New-Object System.Windows.Forms.Label
        $DriveInfo.Text = "$(Format-Size $Used) / $(Format-Size $Total) verwendet ($Percent%) | $(Format-Size $Free) frei"
        $DriveInfo.Location = New-Object System.Drawing.Point(10, 62)
        $DriveInfo.AutoSize = $true
        $DrivePanel.Controls.Add($DriveInfo)
        
        # Button
        $DriveBtn = New-Object System.Windows.Forms.Button
        $DriveBtn.Text = "Analysieren"
        $DriveBtn.Location = New-Object System.Drawing.Point(480, 5)
        $DriveBtn.Size = New-Object System.Drawing.Size(100, 25)
        $DriveBtn.Tag = $Drive.DeviceID + "\"
        $DriveBtn.Add_Click({
            $TxtPath.Text = $this.Tag
            $TabControl.SelectedTab = $TabMain
            Start-MainAnalysis
        })
        $DrivePanel.Controls.Add($DriveBtn)
        
        $PanelDrives.Controls.Add($DrivePanel)
        $Y += 100
    }
}

function Update-SystemInfo {
    $Info = @"
╔══════════════════════════════════════════════════════════════════════════════╗
║                           SYSTEM INFORMATION                                  ║
╚══════════════════════════════════════════════════════════════════════════════╝

"@
    
    $OS = Get-CimInstance Win32_OperatingSystem
    $CPU = Get-CimInstance Win32_Processor
    $RAM = Get-CimInstance Win32_PhysicalMemory | Measure-Object Capacity -Sum
    
    $Info += "BETRIEBSSYSTEM`n"
    $Info += "═══════════════════════════════════════════════════════════════════`n"
    $Info += "  Name:        $($OS.Caption)`n"
    $Info += "  Version:     $($OS.Version)`n"
    $Info += "  Architektur: $($OS.OSArchitecture)`n`n"
    
    $Info += "PROZESSOR`n"
    $Info += "═══════════════════════════════════════════════════════════════════`n"
    $Info += "  Name:        $($CPU.Name)`n"
    $Info += "  Kerne:       $($CPU.NumberOfCores)`n"
    $Info += "  Threads:     $($CPU.NumberOfLogicalProcessors)`n`n"
    
    $Info += "ARBEITSSPEICHER`n"
    $Info += "═══════════════════════════════════════════════════════════════════`n"
    $Info += "  Gesamt:      $(Format-Size $RAM.Sum)`n"
    $Info += "  Frei:        $(Format-Size ($OS.FreePhysicalMemory * 1KB))`n`n"
    
    $Info += "LAUFWERKE`n"
    $Info += "═══════════════════════════════════════════════════════════════════`n"
    
    Get-WmiObject Win32_LogicalDisk -Filter "DriveType=3" | ForEach-Object {
        $Used = $_.Size - $_.FreeSpace
        $Pct = if ($_.Size -gt 0) { [int](($Used / $_.Size) * 100) } else { 0 }
        $Info += "  $($_.DeviceID) $(Format-Size $Used) / $(Format-Size $_.Size) ($Pct%)`n"
    }
    
    $Info += "`nPOWERSHELL`n"
    $Info += "═══════════════════════════════════════════════════════════════════`n"
    $Info += "  Version:     $($PSVersionTable.PSVersion)`n"
    $Info += "  Edition:     $($PSVersionTable.PSEdition)`n"
    
    $TxtSystem.Text = $Info
}

function Apply-Filter {
    $SearchText = $TxtSearch.Text.ToLower()
    $MinSizeFilter = $CmbMinSize.SelectedItem
    $TypeFilter = $CmbTyp.SelectedItem
    
    $MinBytes = switch ($MinSizeFilter) {
        "> 1 MB" { 1MB }
        "> 10 MB" { 10MB }
        "> 100 MB" { 100MB }
        "> 1 GB" { 1GB }
        "> 10 GB" { 10GB }
        default { 0 }
    }
    
    $Extensions = switch ($TypeFilter) {
        "Videos" { @(".mp4", ".avi", ".mkv", ".mov", ".wmv", ".flv", ".webm") }
        "Bilder" { @(".jpg", ".jpeg", ".png", ".gif", ".bmp", ".webp", ".svg", ".ico") }
        "Dokumente" { @(".pdf", ".doc", ".docx", ".xls", ".xlsx", ".ppt", ".pptx", ".txt", ".rtf") }
        "Audio" { @(".mp3", ".wav", ".flac", ".aac", ".ogg", ".wma", ".m4a") }
        default { $null }
    }
    
    $GridMain.Rows.Clear()
    
    foreach ($Item in $script:Data) {
        $Show = $true
        
        # Suchfilter
        if ($SearchText -and -not $Item.Name.ToLower().Contains($SearchText)) { $Show = $false }
        
        # Groessenfilter
        if ($Item.Groesse -lt $MinBytes) { $Show = $false }
        
        # Typfilter
        if ($TypeFilter -eq "Nur Ordner" -and $Item.Typ -ne "Ordner") { $Show = $false }
        if ($TypeFilter -eq "Nur Dateien" -and $Item.Typ -ne "Datei") { $Show = $false }
        if ($Extensions -and $Item.Typ -eq "Datei") {
            if (-not ($Extensions -contains $Item.Extension.ToLower())) { $Show = $false }
        }
        
        if ($Show) {
            $Row = $GridMain.Rows.Add(
                $Item.Typ,
                $Item.Name,
                (Format-Size $Item.Groesse),
                $Item.Groesse,
                $Item.Geaendert.ToString("dd.MM.yyyy HH:mm"),
                $Item.Pfad
            )
            $GridMain.Rows[$Row].DefaultCellStyle.BackColor = Get-SizeColor $Item.Groesse
        }
    }
    
    $LblStatus.Text = "Filter angewendet: $($GridMain.Rows.Count) Elemente angezeigt"
}

function Export-ToHTML {
    if ($script:analysisResults.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show("Keine Daten zum Exportieren!", "Fehler")
        return
    }
    
    $saveDialog = New-Object System.Windows.Forms.SaveFileDialog
    $saveDialog.Filter = "HTML|*.html"
    $saveDialog.FileName = "Analyse_$(Get-Date -Format 'yyyyMMdd_HHmmss').html"
    
    if ($saveDialog.ShowDialog() -eq "OK") {
        $totalSize = ($script:analysisResults | Measure-Object -Property Groesse -Sum).Sum
        
        $html = New-Object System.Text.StringBuilder
        
        [void]$html.AppendLine("<!DOCTYPE html>")
        [void]$html.AppendLine("<html>")
        [void]$html.AppendLine("<head>")
        [void]$html.AppendLine("<meta charset='UTF-8'>")
        [void]$html.AppendLine("<title>Verzeichnis-Analyse</title>")
        [void]$html.AppendLine("<style>")
        [void]$html.AppendLine("body { font-family: Arial, sans-serif; background: #1a1a2e; color: #fff; padding: 20px; }")
        [void]$html.AppendLine("h1 { color: #00d4ff; }")
        [void]$html.AppendLine("table { width: 100%; border-collapse: collapse; margin-top: 20px; }")
        [void]$html.AppendLine("th { background: #00d4ff; color: #000; padding: 12px; text-align: left; }")
        [void]$html.AppendLine("td { padding: 10px; border-bottom: 1px solid #333; }")
        [void]$html.AppendLine("tr:hover { background: #2a2a4e; }")
        [void]$html.AppendLine(".info { color: #888; margin-bottom: 20px; }")
        [void]$html.AppendLine(".large { color: #ff6b6b; }")
        [void]$html.AppendLine(".medium { color: #feca57; }")
        [void]$html.AppendLine("</style>")
        [void]$html.AppendLine("</head>")
        [void]$html.AppendLine("<body>")
        [void]$html.AppendLine("<h1>Verzeichnis-Analyse</h1>")
        [void]$html.AppendLine("<p class='info'>Pfad: $($script:currentPath)<br>")
        [void]$html.AppendLine("Gesamt: $(Format-Size $totalSize) | $($script:analysisResults.Count) Elemente</p>")
        [void]$html.AppendLine("<table>")
        [void]$html.AppendLine("<tr><th>Typ</th><th>Name</th><th>Groesse</th><th>Pfad</th></tr>")
        
        foreach ($item in $script:analysisResults) {
            $sizeClass = ""
            if ($item.Groesse -gt 10GB) { $sizeClass = "large" }
            elseif ($item.Groesse -gt 1GB) { $sizeClass = "medium" }
            
            [void]$html.AppendLine("<tr class='$sizeClass'>")
            [void]$html.AppendLine("<td>$($item.Typ)</td>")
            [void]$html.AppendLine("<td>$($item.Name)</td>")
            [void]$html.AppendLine("<td>$(Format-Size $item.Groesse)</td>")
            [void]$html.AppendLine("<td>$($item.Pfad)</td>")
            [void]$html.AppendLine("</tr>")
        }
        
        [void]$html.AppendLine("</table>")
        [void]$html.AppendLine("</body>")
        [void]$html.AppendLine("</html>")
        
        $html.ToString() | Out-File -FilePath $saveDialog.FileName -Encoding UTF8
        [System.Windows.Forms.MessageBox]::Show("HTML erfolgreich exportiert!", "Erfolg")
    }
}


# ══════════════════════════════════════════════════════════════════════════════
# EVENT HANDLER
# ══════════════════════════════════════════════════════════════════════════════
$BtnDarkMode.Add_Click({ $script:DarkMode = -not $script:DarkMode; Apply-Theme })
$BtnBrowse.Add_Click({
    $Dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    if ($Dlg.ShowDialog() -eq "OK") { $TxtPath.Text = $Dlg.SelectedPath }
})
$BtnAddFav.Add_Click({
    if ($TxtPath.Text -and (Test-Path $TxtPath.Text)) {
        if ($script:Favorites -notcontains $TxtPath.Text) {
            $script:Favorites += $TxtPath.Text
            Save-Favorites; Update-Favorites
        }
    }
})
$CmbFavorites.Add_SelectedIndexChanged({
    if ($CmbFavorites.SelectedIndex -gt 0) { $TxtPath.Text = $CmbFavorites.SelectedItem }
})
$BtnAnalyze.Add_Click({ Start-MainAnalysis })
$TxtPath.Add_KeyDown({ if ($_.KeyCode -eq "Enter") { Start-MainAnalysis } })
$BtnExport.Add_Click({
    if ($script:Data.Count -eq 0) { return }
    $Dlg = New-Object System.Windows.Forms.SaveFileDialog
    $Dlg.Filter = "CSV|*.csv"; $Dlg.FileName = "Analyse.csv"
    if ($Dlg.ShowDialog() -eq "OK") {
        $script:Data | Export-Csv -Path $Dlg.FileName -NoTypeInformation -Encoding UTF8
    }
})
$BtnHTML.Add_Click({ Export-ToHTML })
$BtnFilter.Add_Click({ Apply-Filter })
$BtnReset.Add_Click({ $TxtSearch.Text = ""; $CmbMinSize.SelectedIndex = 0; $CmbTyp.SelectedIndex = 0; Apply-Filter })
$BtnFindDupes.Add_Click({ Find-Duplicates })
$BtnFindOld.Add_Click({ Find-OldFiles })
$BtnFindEmpty.Add_Click({ Find-EmptyFolders })
$BtnDeleteEmpty.Add_Click({
    if ($GridEmpty.SelectedRows.Count -gt 0) {
        $Result = [System.Windows.Forms.MessageBox]::Show("Ausgewaehlte Ordner loeschen?", "Bestaetigen", "YesNo", "Warning")
        if ($Result -eq "Yes") {
            foreach ($Row in $GridEmpty.SelectedRows) {
                Remove-Item $Row.Cells["Pfad"].Value -Force -EA SilentlyContinue
            }
            Find-EmptyFolders
        }
    }
})

# Kontextmenu
$CtxOpen.Add_Click({
    $Grid = $TabControl.SelectedTab.Controls | Where-Object { $_ -is [System.Windows.Forms.DataGridView] } | Select-Object -First 1
    if ($Grid -and $Grid.SelectedRows.Count -gt 0) {
        $Path = $Grid.SelectedRows[0].Cells["Pfad"].Value
        if ($Path) { Start-Process explorer.exe -ArgumentList "/select,`"$Path`"" }
    }
})
$CtxCopy.Add_Click({
    $Grid = $TabControl.SelectedTab.Controls | Where-Object { $_ -is [System.Windows.Forms.DataGridView] } | Select-Object -First 1
    if ($Grid -and $Grid.SelectedRows.Count -gt 0) {
        $Path = $Grid.SelectedRows[0].Cells["Pfad"].Value
        if ($Path) { [System.Windows.Forms.Clipboard]::SetText($Path) }
    }
})

# Drag & Drop
$Form.Add_DragEnter({ if ($_.Data.GetDataPresent("FileDrop")) { $_.Effect = "Copy" } })
$Form.Add_DragDrop({
    $Dropped = $_.Data.GetData("FileDrop")
    if ($Dropped -and (Test-Path $Dropped[0])) { $TxtPath.Text = $Dropped[0]; Start-MainAnalysis }
})

# Tab-Wechsel
$TabControl.Add_SelectedIndexChanged({
    if ($TabControl.SelectedTab -eq $TabDrives) { Update-DriveInfo }
    if ($TabControl.SelectedTab -eq $TabSystem) { Update-SystemInfo }
})

# Doppelklick in Ordner navigieren
$GridMain.Add_CellDoubleClick({
    if ($GridMain.SelectedRows.Count -gt 0) {
        if ($GridMain.SelectedRows[0].Cells["Typ"].Value -eq "Ordner") {
            $TxtPath.Text = $GridMain.SelectedRows[0].Cells["Pfad"].Value
            Start-MainAnalysis
        }
    }
})

# ══════════════════════════════════════════════════════════════════════════════
# FORM ZUSAMMENBAUEN & STARTEN
# ══════════════════════════════════════════════════════════════════════════════
$Form.Controls.AddRange(@($Header, $Toolbar, $FilterPanel, $TabControl, $Footer, $Progress))
Load-Favorites; Update-Favorites; Apply-Theme

[void]$Form.ShowDialog()
