Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$script:process = $null
$script:outTask = $null
$script:errTask = $null
$script:files = @()
$form = New-Object System.Windows.Forms.Form
$form.Text = 'PowerShell 脚本控制台'
$form.Size = New-Object System.Drawing.Size(1000, 740)
$form.MinimumSize = New-Object System.Drawing.Size(800, 600)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 10)

function Add-Control($type, $text, $x, $y, $w, $h) {
    $c = New-Object $type
    $c.Text = $text
    $c.SetBounds($x, $y, $w, $h)
    $form.Controls.Add($c)
    return $c
}
$directory = Add-Control System.Windows.Forms.TextBox (Join-Path $PSScriptRoot 'Scripts') 20 20 740 30
$directory.Anchor = 'Top,Left,Right'
$browse = Add-Control System.Windows.Forms.Button '选择目录' 775 18 185 34
$browse.Anchor = 'Top,Right'
$search = Add-Control System.Windows.Forms.TextBox '' 20 65 300 30
$search.AccessibleName = '搜索脚本'
$refresh = Add-Control System.Windows.Forms.Button '刷新列表' 335 63 110 34

$list = Add-Control System.Windows.Forms.TreeView '' 20 110 300 500
$list.Anchor = 'Top,Bottom,Left'
$list.HideSelection = $false
$null = Add-Control System.Windows.Forms.Label '脚本参数（例如：-Name "张三" -Verbose）' 340 110 620 26
$arguments = Add-Control System.Windows.Forms.TextBox '' 340 142 620 30
$arguments.Anchor = 'Top,Left,Right'
$run = Add-Control System.Windows.Forms.Button '运行脚本' 340 185 140 38
$stop = Add-Control System.Windows.Forms.Button '停止' 495 185 100 38
$stop.Enabled = $false
$clear = Add-Control System.Windows.Forms.Button '清空日志' 610 185 120 38
$log = Add-Control System.Windows.Forms.RichTextBox '' 340 240 620 370
$log.Anchor = 'Top,Bottom,Left,Right'
$log.ReadOnly = $true
$log.BackColor = [System.Drawing.Color]::FromArgb(24, 28, 36)
$log.ForeColor = [System.Drawing.Color]::FromArgb(220, 230, 240)
$log.Font = New-Object System.Drawing.Font('Consolas', 10)
$log.WordWrap = $false
$status = Add-Control System.Windows.Forms.Label '请选择脚本；仅运行你信任的脚本。' 20 630 940 50
$status.Anchor = 'Bottom,Left,Right'

function Write-Log([string]$message) {
    $log.AppendText($message + [Environment]::NewLine)
    $log.SelectionStart = $log.TextLength
    $log.ScrollToCaret()
}
function Add-ScriptNodes($nodes, [string]$folder) {
    $entries = @(Get-ChildItem -LiteralPath $folder -ErrorAction Stop | Sort-Object Name)
    foreach ($entry in $entries) {
        if ($entry.PSIsContainer) {
            if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            $node = New-Object System.Windows.Forms.TreeNode
            $node.Text = $entry.Name
            Add-ScriptNodes $node.Nodes $entry.FullName
            if ([string]::IsNullOrWhiteSpace($search.Text) -or $node.Nodes.Count -gt 0) {
                [void]$nodes.Add($node)
            }
        }
    }
    foreach ($entry in $entries) {
        if (-not $entry.PSIsContainer -and $entry.Extension -eq '.ps1' -and
            $entry.Name.IndexOf($search.Text, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
            $node = New-Object System.Windows.Forms.TreeNode
            $node.Text = $entry.Name
            $node.Tag = $entry.FullName
            [void]$nodes.Add($node)
            $script:scriptCount++
        }
    }
}
function Update-List {
    $list.BeginUpdate()
    $list.Nodes.Clear()
    $script:scriptCount = 0
    try {
        if (-not (Test-Path -LiteralPath $directory.Text -PathType Container)) { throw 'Directory does not exist.' }
        $root = New-Object System.Windows.Forms.TreeNode
        $root.Text = (Get-Item -LiteralPath $directory.Text).Name
        [void]$list.Nodes.Add($root)
        Add-ScriptNodes $root.Nodes $directory.Text
        $list.ExpandAll()
        $status.Text = 'Scripts: {0}. Double-click a script to run. Refresh after adding files.' -f $script:scriptCount
    } catch { $status.Text = $_.Exception.Message }
    finally { $list.EndUpdate() }
}
function Start-Script {
    if ($script:process -and -not $script:process.HasExited) { return }
    if (-not $list.SelectedNode -or -not $list.SelectedNode.Tag) { $status.Text = 'Select a .ps1 script, not a folder.'; return }
    $file = Get-Item -LiteralPath $list.SelectedNode.Tag -ErrorAction SilentlyContinue
    if (-not $file) { $status.Text = 'Script missing. Please refresh.'; return }
    try {
        $info = New-Object System.Diagnostics.ProcessStartInfo
        $info.FileName = Join-Path $PSHOME 'powershell.exe'
        $info.Arguments = '-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + $file.FullName + '" ' + $arguments.Text
        $info.WorkingDirectory = $file.DirectoryName
        $info.UseShellExecute = $false
        $info.CreateNoWindow = $true
        $info.RedirectStandardOutput = $true
        $info.RedirectStandardError = $true
        $info.StandardOutputEncoding = [System.Text.Encoding]::UTF8
        $info.StandardErrorEncoding = [System.Text.Encoding]::UTF8
        $script:process = New-Object System.Diagnostics.Process
        $script:process.StartInfo = $info
        [void]$script:process.Start()
        $script:outTask = $script:process.StandardOutput.ReadLineAsync()
        $script:errTask = $script:process.StandardError.ReadLineAsync()
        Write-Log ('>>> ' + $file.FullName + ' ' + $arguments.Text)
        $run.Enabled = $false
        $stop.Enabled = $true
        $status.Text = '正在运行：' + $file.Name
    } catch { Write-Log $_.Exception.Message }
}
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 100
$timer.Add_Tick({
    if (-not $script:process) { return }
    foreach ($stream in @('out', 'err')) {
        for ($i = 0; $i -lt 100; $i++) {
            $task = Get-Variable -Name ($stream + 'Task') -Scope Script -ValueOnly
            if (-not $task -or -not $task.IsCompleted) { break }
            try { $line = $task.GetAwaiter().GetResult() } catch { $line = $null }
            if ($null -eq $line) {
                Set-Variable -Name ($stream + 'Task') -Scope Script -Value $null
                break
            }
            Write-Log $line
            $reader = if ($stream -eq 'out') { $script:process.StandardOutput } else { $script:process.StandardError }
            Set-Variable -Name ($stream + 'Task') -Scope Script -Value ($reader.ReadLineAsync())
        }
    }
    if ($script:process.HasExited -and -not $script:outTask -and -not $script:errTask) {
        $code = $script:process.ExitCode
        Write-Log ('<<< 执行结束，退出码：' + $code)
        $status.Text = '执行结束，退出码：' + $code
        $script:process.Dispose()
        $script:process = $null
        $run.Enabled = $true
        $stop.Enabled = $false
    }
})
$browse.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.SelectedPath = $directory.Text
    if ($dialog.ShowDialog() -eq 'OK') { $directory.Text = $dialog.SelectedPath; Update-List }
    $dialog.Dispose()
})
$refresh.Add_Click({ Update-List })
$search.Add_TextChanged({ Update-List })

$run.Add_Click({ Start-Script })
$list.Add_NodeMouseDoubleClick({ param($sender, $e) if ($e.Node.Tag) { $list.SelectedNode = $e.Node; Start-Script } })
$clear.Add_Click({ $log.Clear() })
$stop.Add_Click({
    if ($script:process -and -not $script:process.HasExited) {
        $script:process.Kill()
        Write-Log '已请求停止脚本进程。'
    }
})
$form.Add_FormClosing({
    param($sender, $eventArgs)
    if ($script:process -and -not $script:process.HasExited) {
        $answer = [System.Windows.Forms.MessageBox]::Show('脚本仍在运行，关闭窗口会停止脚本。继续吗？', '关闭控制台', 'YesNo', 'Question')
        if ($answer -ne 'Yes') { $eventArgs.Cancel = $true; return }
        $script:process.Kill()
    }
    $timer.Stop()
})
$collapse = Add-Control System.Windows.Forms.Button (([string][char]0x6536) + [char]0x8D77) 840 63 120 34
$collapse.Anchor = 'Top,Right'
$script:fullControls = @($form.Controls)
$launcher = Add-Control System.Windows.Forms.Button (([string][char]0x5C55) + [char]0x5F00 + ' PowerShell') 8 8 180 48
$launcher.Visible = $false
$script:isExpanded = $true
$script:expandedSize = $form.Size
$script:expandedLocation = $null
$script:controlBounds = @()
function Set-ConsoleExpanded([bool]$expanded) {
    if ($expanded -eq $script:isExpanded) { return }
    $form.SuspendLayout()
    try {
        if ($expanded) {
            $launcher.Visible = $false
            $form.FormBorderStyle = 'Sizable'
            $form.MinimumSize = New-Object System.Drawing.Size(800, 600)
            $form.Size = $script:expandedSize
            $form.MaximizeBox = $true
            if ($null -ne $script:expandedLocation) { $form.Location = $script:expandedLocation }
            else { $area = [System.Windows.Forms.Screen]::FromControl($form).WorkingArea; $form.Location = New-Object System.Drawing.Point(($area.Left + [int](($area.Width - $form.Width) / 2)), ($area.Top + [int](($area.Height - $form.Height) / 2))) }
            foreach ($item in $script:controlBounds) {
                $item.Control.Bounds = $item.Bounds
                $item.Control.Visible = $true
            }
        } else {
            $form.WindowState = 'Normal'
            $script:expandedSize = $form.Size
            if ($form.Visible) { $script:expandedLocation = $form.Location }
            $script:controlBounds = @($script:fullControls | ForEach-Object {
                [pscustomobject]@{ Control = $_; Bounds = $_.Bounds }
            })
            foreach ($control in $script:fullControls) { $control.Visible = $false }
            $form.MinimumSize = New-Object System.Drawing.Size(210, 110)
            $form.FormBorderStyle = 'FixedSingle'
            $form.MaximizeBox = $false
            $form.ClientSize = New-Object System.Drawing.Size(196, 64)
            $launcher.SetBounds(8, 8, 180, 48)
            $launcher.Visible = $true
            $launcher.BringToFront()
        }
        $script:isExpanded = $expanded
    } finally { $form.ResumeLayout($false) }
}
$launcher.Add_Click({ Set-ConsoleExpanded $true })
$collapse.Add_Click({ Set-ConsoleExpanded $false })
Set-ConsoleExpanded $false
Update-List
$timer.Start()
[void]$form.ShowDialog()
$timer.Dispose()
$form.Dispose()
