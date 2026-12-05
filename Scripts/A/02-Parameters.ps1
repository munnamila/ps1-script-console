param(
    [string]$Name = 'World',
    [ValidateRange(1, 20)][int]$Count = 3
)
for ($i = 1; $i -le $Count; $i++) {
    Write-Output ('[{0}/{1}] Hello, {2}!' -f $i, $Count, $Name)
}
