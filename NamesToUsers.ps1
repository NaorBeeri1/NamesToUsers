Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function Show-MultiLineInputBox {
    param (
        [string]$Title = "Enter items (one per line):",
        [string]$InitialText = ""
    )
    $form = New-Object System.Windows.Forms.Form
    $form.Text = $Title
    $form.Width = 600
    $form.Height = 400
    $form.StartPosition = 'CenterScreen'
    $form.FormBorderStyle = 'FixedDialog'
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.Topmost = $true

    $textbox = New-Object System.Windows.Forms.TextBox
    $textbox.Multiline = $true
    $textbox.ScrollBars = 'Vertical'
    $textbox.AcceptsReturn = $true
    $textbox.AcceptsTab = $true
    $textbox.WordWrap = $true
    $textbox.Text = $InitialText
    $textbox.Font = New-Object System.Drawing.Font("Consolas", 10)
    $textbox.SetBounds(10, 10, 560, 300)
    $form.Controls.Add($textbox)

    $okButton = New-Object System.Windows.Forms.Button
    $okButton.Text = "OK"
    $okButton.Size = New-Object System.Drawing.Size(90, 30)
    $okButton.Location = New-Object System.Drawing.Point(270, 320)
    $okButton.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Controls.Add($okButton)

    $backButton = New-Object System.Windows.Forms.Button
    $backButton.Text = "<-- Back"
    $backButton.Size = New-Object System.Drawing.Size(90, 30)
    $backButton.Location = New-Object System.Drawing.Point(150, 320)
    $backButton.Add_Click({
        $form.Tag = "Back"
        $form.Close()
    })
    $form.Controls.Add($backButton)

    $form.AcceptButton = $okButton

    $form.ShowDialog() | Out-Null

    if ($form.Tag -eq "Back") {
        return "__BACK__"
    } elseif ($form.DialogResult -eq 'OK') {
        return $textbox.Text -split "`r?`n" | Where-Object { $_.Trim() -ne "" } | ForEach-Object { $_.Trim() }
    } else {
        return $null
    }
}

function Show-ChoiceBox {
    param (
        [string]$Title = "Select one",
        [string[]]$Options
    )
    $data = $Options | ForEach-Object { [PSCustomObject]@{ Option = $_ } }
    $selected = $data | Out-GridView -Title $Title -PassThru
    return $selected.Option
}

# === Script Start ===
do {
    $inputs = Show-MultiLineInputBox -Title "Enter display names/emails/usernames"
    if (-not $inputs -or $inputs -eq "__BACK__") { break }

    $cleanInputs = $inputs | ForEach-Object {
        $line = $_.Trim()

        if ($line -match '<([^>]+@[^>]+)>') {
            $line = $matches[1]
        }

        $line -replace '^[^\p{L}0-9@.]+', '' `
             -replace '[^\p{L}0-9@.]+$', '' `
             -replace '\s+', ' '
    } | Where-Object { $_ -ne "" }

    $forest = Get-ADForest
    $results = @()

    foreach ($input in $cleanInputs) {
        $matches = @()

        foreach ($domain in $forest.Domains) {
            try {
                $userByEmail = Get-ADUser -Filter { mail -eq $input } -Server $domain -Properties mail, SamAccountName
                if ($userByEmail) {
                    $matches += $userByEmail | Select-Object @{Name="Domain"; Expression={$domain}}, DisplayName, SamAccountName, mail, @{Name="Source"; Expression={"Email"}}
                    continue
                }

                $userByDisplay = Get-ADUser -Filter { DisplayName -eq $input } -Server $domain -Properties mail, SamAccountName, DisplayName, EntityAdminName, extensionAttribute10
                if ($userByDisplay) {
                    $matches += $userByDisplay | Select-Object @{
                        Name="Domain"; Expression={$domain}
                    }, DisplayName, SamAccountName, mail, EntityAdminName, @{
                        Name="CloudSync"; Expression={
                            if ($_.extensionAttribute10 -like "*AADSync*") { "✅ AADSync" } else { "❌ Local" }
                        }
                    }, @{Name="Source"; Expression={"DisplayName"}}
                    continue
                }

                $userBySAM = Get-ADUser -Filter { SamAccountName -eq $input } -Server $domain -Properties mail, DisplayName
                if ($userBySAM) {
                    $matches += $userBySAM | Select-Object @{Name="Domain"; Expression={$domain}}, DisplayName, SamAccountName, mail, @{Name="Source"; Expression={"Username"}}
                    continue
                }

                $group = Get-ADGroup -Filter { Name -eq $input } -Server $domain
                if ($group) {
                    $matches += $group | Select-Object @{Name="Domain"; Expression={$domain}}, @{Name="DisplayName"; Expression={$group.Name}}, @{Name="SamAccountName"; Expression={$group.SamAccountName}}, @{Name="mail"; Expression={""}}, @{Name="Source"; Expression={"Group"}}
                }

            } catch {}
        }

        if ($matches.Count -eq 0) {
            $results += "❌ '$input' not found in any domain."
            continue
        } elseif ($matches.Count -eq 1) {
            $results += $matches[0].SamAccountName
        } else {
            $options = @()
            foreach ($entry in $matches) {
                $cloud = if ($entry.CloudSync) { $entry.CloudSync } else { "" }
                $id = if ($entry.EntityAdminName) { $entry.EntityAdminName } else { "N/A" }
                $options += "Domain: $($entry.Domain) | Username: $($entry.SamAccountName) | Email: $($entry.mail) | Cloud: $cloud | ID: $id | Source: $($entry.Source)"
            }

            $selection = Show-ChoiceBox -Title "Multiple matches for '$input'. Choose one:" -Options $options
            if ($selection) {
                $selectedIndex = $options.IndexOf($selection)
                $results += $matches[$selectedIndex].SamAccountName
            }
        }
    }

    $outPath = "$env:USERPROFILE\Desktop\SamAccountNames_Resolved.txt"
    $results | Out-File -FilePath $outPath -Encoding UTF8

    Show-MultiLineInputBox -Title "Resolved SamAccountNames (saved to Desktop)" -InitialText ($results -join "`r`n") | Out-Null

} while ($false)

Write-Host "🛑 Done." 
