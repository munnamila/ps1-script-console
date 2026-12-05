Write-Output 'This script intentionally demonstrates warning and error output.'
Write-Warning 'Example warning: no settings or files were changed.'
Write-Error 'Example error for testing the log display.' -ErrorAction Continue
Write-Output 'Execution continues after this non-terminating error.'
Write-Output 'Returning exit code 1 intentionally.'
exit 1
