import java.security.MessageDigest

plugins { base }

val checker = layout.projectDirectory.file("Invoke-PowerShellGuideCheck.ps1")
val report = layout.buildDirectory.file("test-results/pester/results.xml")

val powerShellGuideCheck by tasks.registering(Exec::class) {
    group = "verification"
    commandLine("pwsh", "-NoProfile", "-File", checker.asFile, "-Path", ".")
}

val pesterTest by tasks.registering(Exec::class) {
    group = "verification"
    commandLine("pwsh", "-NoProfile", "-File", "scripts/Invoke-ProjectPester.ps1",
        "-Path", ".", "-ReportPath", report.get().asFile)
}

val mermaidAuditTest by tasks.registering(Exec::class) {
    group = "verification"
    val python = providers.gradleProperty("pythonExecutable").getOrElse("python3")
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
