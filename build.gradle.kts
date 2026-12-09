import java.security.MessageDigest

plugins { base }

val checker = layout.projectDirectory.file("Invoke-PowerShellGuideCheck.ps1")
val report = layout.buildDirectory.file("test-results/pester/results.xml")

val powerShellGuideCheck by tasks.registering(Exec::class) {
    group = "verification"
    commandLine("pwsh", "-NoProfile", "-Command",
        "Import-Module PSScriptAnalyzer -RequiredVersion 1.24.0 -ErrorAction Stop; " +
        "& ./Invoke-PowerShellGuideCheck.ps1 -Path .; exit \$LASTEXITCODE")
}

val pesterTest by tasks.registering(Exec::class) {
    group = "verification"
    commandLine("pwsh", "-NoProfile", "-File", "scripts/Invoke-ProjectPester.ps1",
        "-Path", ".", "-ReportPath", report.get().asFile)
}

val python = providers.gradleProperty("pythonExecutable").getOrElse("python3")

val checkMermaidEnvironment by tasks.registering(Exec::class) {
    group = "verification"
    commandLine(python, "-c", """
        import sys
        from importlib.metadata import version
        if sys.version_info[:2] != (3, 13) or version("PyYAML") != "6.0.4":
            sys.exit("Mermaid tests require Python 3.13 and PyYAML 6.0.4")
    """.trimIndent())
}

val mermaidAuditTest by tasks.registering(Exec::class) {
    group = "verification"
    dependsOn(checkMermaidEnvironment)
    commandLine(python, "-B", "-m", "unittest", "discover", "-s", "reference/scripts",
        "-p", "test_mermaid_audit.py", "-v")
}

tasks.check { dependsOn(powerShellGuideCheck, pesterTest, mermaidAuditTest) }

tasks.register("scriptChecksum") {
    group = "distribution"
    dependsOn(tasks.check)
    val directory = layout.buildDirectory.dir("distributions")
    inputs.file(checker)
    outputs.files(directory.map { it.file(checker.asFile.name) },
        directory.map { it.file(checker.asFile.name + ".sha256") })
    doLast {
        val staged = directory.get().file(checker.asFile.name).asFile
        staged.parentFile.mkdirs()
        checker.asFile.copyTo(staged, overwrite = true)
        val digest = MessageDigest.getInstance("SHA-256").digest(staged.readBytes())
        val hex = digest.joinToString("") { "%02x".format(it) }
        staged.resolveSibling(staged.name + ".sha256").writeText("$hex  ${staged.name}\n")
    }
}
