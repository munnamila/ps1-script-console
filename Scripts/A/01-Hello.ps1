Write-Output 'Hello from the PowerShell script console!'
Write-Output ('Current time: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Write-Output ('PowerShell version: ' + $PSVersionTable.PSVersion)
Write-Output ('Working directory: ' + (Get-Location).Path)
Write-Output 'Finished successfully.'
