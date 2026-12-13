#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string] $Path,

    [string] $ReportPath,

    [ValidateSet('5.7.1', '6.3.0')]
    [string] $PesterVersion = '6.3.0'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ($ReportPath) {
    $outputFile = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ReportPath)
    $null = [System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($outputFile))
    # A discovery or setup failure must never publish a previous run as current.
    if ([IO.File]::Exists($outputFile)) {
        [IO.File]::Move($outputFile, "$outputFile.previous", $true)
    }
}

$pester = Import-Module Pester -RequiredVersion $PesterVersion -PassThru
Write-Information "Using Pester $($pester.Version) on PowerShell $($PSVersionTable.PSVersion)" -InformationAction Continue
$configuration = New-PesterConfiguration
# Pester 5 expands directory names as wildcards during recursive discovery.
if (Test-Path -LiteralPath $Path -PathType Container) {
    $files = @(Get-ChildItem -LiteralPath $Path -File -Recurse -Filter '*.Tests.ps1')
    if ($files.Count -eq 0) {
        throw "No tests found under '$Path'."
    }
    $configuration.Run.Path = @($files | ForEach-Object { [WildcardPattern]::Escape($_.FullName) })
} elseif (Test-Path -LiteralPath $Path -PathType Leaf) {
    $configuration.Run.Path = [WildcardPattern]::Escape($Path)
} else {
    $configuration.Run.Path = $Path
}
$configuration.Run.PassThru = $true
$configuration.Output.Verbosity = 'Detailed'
$result = Invoke-Pester -Configuration $configuration
if ($null -eq $result) {
    throw 'Pester did not return a test result.'
}
if ($ReportPath) {
    $report = ConvertTo-JUnitReport -Result $result
    $report.FirstChild.Encoding = "utf-8"
    $report.Save($outputFile)
}
if ($result.Result -ne 'Passed' -or $result.PassedCount -eq 0) {
    throw 'Pester requires a successful suite with at least one passing test.'
}
exit 0
