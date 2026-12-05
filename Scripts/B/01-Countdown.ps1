param([ValidateRange(1, 300)][int]$Seconds = 10)
Write-Output 'Countdown started. You can click Stop to test cancellation.'
for ($i = 1; $i -le $Seconds; $i++) {
    Write-Output ('Progress: {0}/{1} seconds' -f $i, $Seconds)
    Start-Sleep -Seconds 1
}
Write-Output 'Countdown finished.'
