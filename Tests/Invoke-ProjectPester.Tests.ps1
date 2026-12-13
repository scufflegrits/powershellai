Describe 'Project Pester launcher' {
    It 'handles <Case> and replaces stale results' -ForEach @(
        @{ Case = 'empty'; Body = ''; Status = 1 }
        @{ Case = 'skip'; Body = "It 'skip' -Skip {}"; Status = 1 }
        @{ Case = 'setup'; Body = "BeforeAll { throw 'setup' }; It 'test' { 1 | Should -Be 1 }"; Status = 1 }
        @{ Case = 'failure'; Body = "It 'fails' { 1 | Should -Be 2 }"; Status = 1 }
        @{ Case = 'success'; Body = "It 'passes' { 1 | Should -Be 1 }"; Status = 0 }
        @{ Case = 'blocked'; Body = "It 'passes' { 1 | Should -Be 1 }"; Status = 1 }
    ) {
        $runner = Join-Path $PSScriptRoot '../scripts/Invoke-ProjectPester.ps1'
        $folder = Join-Path $TestDrive "suite [$Case]"
        $null = [IO.Directory]::CreateDirectory($folder)
        if ($Body) {
            Set-Content -LiteralPath "$folder/one.Tests.ps1" -Value "Describe 'fixture' { $Body }"
        }
        $report = Join-Path $folder 'results.xml'
        Set-Content -LiteralPath $report -Value 'stale'
        if ($Case -eq 'blocked') {
            $report = Join-Path $report 'blocked.xml'
        }
        $version = (Get-Module Pester).Version.ToString()
        $errors = Join-Path $TestDrive "$Case.err"
        $output = & pwsh -NoProfile -File $runner -Path $folder -ReportPath $report -PesterVersion $version 2> $errors
        $LASTEXITCODE | Should -Be $Status -Because ($output | Out-String)
        if ($Case -in 'blocked', 'empty') {
            [IO.File]::Exists($report) | Should -BeFalse
        } else {
            [xml] $xml = [IO.File]::ReadAllText($report)
            $xml.testsuites.tests | Should -Be 1
            if ($Case -eq 'failure') {
                $xml.testsuites.failures | Should -Be 1
            }
            if ($Case -eq 'success') {
                $xml.testsuites.failures | Should -Be 0
            }
        }
    }
}
