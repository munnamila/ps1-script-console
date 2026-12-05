Write-Output ('Computer: ' + [Environment]::MachineName)
Write-Output ('Operating system: ' + [Environment]::OSVersion.VersionString)
Write-Output ('64-bit process: ' + [Environment]::Is64BitProcess)
Write-Output ('Logical processors: ' + [Environment]::ProcessorCount)
Write-Output 'This script only reads information and does not change settings.'
