# Proposed Jenkins and Gradle integration

Developers and Jenkins would run the same Gradle checks. GitHub Actions would keep its reusable PowerShell workflow and share the checker and Pester runner with Gradle.

Solid green arrows show normal progress or successful results. Dashed red arrows show failures and the actions they trigger.

## Jenkins build

```mermaid
---
config:
  theme: base
  look: classic
  layout: elk
  themeVariables:
    darkMode: false
    background: "#ffffff"
    primaryColor: "#eff6ff"
    primaryTextColor: "#0f172a"
    primaryBorderColor: "#2563eb"
    secondaryColor: "#f1f5f9"
    tertiaryColor: "#f8fafc"
    mainBkg: "#eff6ff"
    nodeBorder: "#2563eb"
    textColor: "#0f172a"
    titleColor: "#0f172a"
    lineColor: "#64748b"
    edgeLabelBackground: "#ffffff"
    clusterBkg: "#f8fafc"
    clusterBorder: "#64748b"
    noteBkgColor: "#fefce8"
    noteTextColor: "#0f172a"
    noteBorderColor: "#a16207"
  flowchart:
    nodeSpacing: 35
    rankSpacing: 55
---
flowchart TB
  accTitle: Jenkins verification and artifact publication
  accDescr: All three checks report to Gradle. Independent checks continue after failure. Only a successful build archives the script and checksum.
  subgraph SG_CARD[" "]
    direction TB
    J["Jenkins invokes scriptChecksum with --continue"]
    G["Gradle runs the check dependencies"]
    A["powerShellGuideCheck · log guide findings"]
    B["pesterTest · run Pester and write JUnit XML"]
    C["mermaidAuditTest · run Python unit tests"]
    R{"Did every check pass?"}
    H["Compute SHA-256 of the tested script"]
    Y["Archive script and checksum"]
    F["Mark build failed · skip artifact archive"]
    P["Publish available Pester results in Jenkins"]
    J route0@-->|"Gradle starts"| G
    G route1@-->|"run guide checker"| A
    G route2@-->|"run Pester"| B
    G route3@-->|"run unittest"| C
    A route4@-->|"exit 0"| R
    A route5@-->|"nonzero exit"| R
    B route6@-->|"exit 0"| R
    B route7@-->|"nonzero exit"| R
    C route8@-->|"exit 0"| R
    C route9@-->|"nonzero exit"| R
    R route10@-->|"yes"| H
    R route11@-->|"no"| F
    H route12@-->|"checksum written"| Y
    H route13@-->|"checksum failed"| F
    Y route14@-->|"success · always"| P
    F route15@-->|"failure · always"| P
  end
  style SG_CARD fill:#ffffff,stroke:#ffffff,color:#0f172a
  classDef pass stroke:#15803d,stroke-width:3px
  classDef fail stroke:#b91c1c,stroke-width:3px,stroke-dasharray:6 4
  class route0,route1,route2,route3,route4,route6,route8,route10,route12,route14 pass
  class route5,route7,route9,route11,route13,route15 fail
```

The guide checker writes findings to the console and returns an exit code. Warnings or errors fail its task. A clean run or informational findings alone pass. Pester and the Mermaid unit tests each return their own status to the calling build.

Jenkins would run `./gradlew scriptChecksum --continue`. The proposed `scriptChecksum` task would depend on `check`, allowing developers to run verification alone with `./gradlew check`. Jenkins would use `--continue` so independent checks can finish after a failure. Gradle would return a failing exit status if any check fails. Jenkins would publish `build/test-results/pester/results.xml` from its `post { always { ... } }` block so failed Pester cases appear by name.

After all checks pass, Gradle would hash the exact bytes of `Invoke-PowerShellGuideCheck.ps1` and write `Invoke-PowerShellGuideCheck.ps1.sha256`. Jenkins would archive the tested script and its checksum together only on success.

## Local verification

```mermaid
---
config:
  theme: base
  look: classic
  layout: elk
  themeVariables:
    darkMode: false
    background: "#ffffff"
    primaryColor: "#eff6ff"
    primaryTextColor: "#0f172a"
    primaryBorderColor: "#2563eb"
    secondaryColor: "#f1f5f9"
    tertiaryColor: "#f8fafc"
    mainBkg: "#eff6ff"
    nodeBorder: "#2563eb"
    textColor: "#0f172a"
    titleColor: "#0f172a"
    lineColor: "#64748b"
    edgeLabelBackground: "#ffffff"
    clusterBkg: "#f8fafc"
    clusterBorder: "#64748b"
    noteBkgColor: "#fefce8"
    noteTextColor: "#0f172a"
    noteBorderColor: "#a16207"
  flowchart:
    nodeSpacing: 35
    rankSpacing: 55
---
flowchart TB
  accTitle: Local verification
  accDescr: Gradle returns the aggregate check result to the developer.
  subgraph SG_CARD[" "]
    direction TB
    L["Developer runs ./gradlew check"]
    R{"Did all three verification tasks pass?"}
    S["Return exit code 0"]
    F["Return nonzero exit code"]
    L route0@-->|"run checks"| R
    R route1@-->|"yes"| S
    R route2@-->|"no"| F
  end
  style SG_CARD fill:#ffffff,stroke:#ffffff,color:#0f172a
  classDef pass stroke:#15803d,stroke-width:3px
  classDef fail stroke:#b91c1c,stroke-width:3px,stroke-dasharray:6 4
  class route0,route1 pass
  class route2 fail
```

## GitHub Actions

```mermaid
---
config:
  theme: base
  look: classic
  layout: elk
  themeVariables:
    darkMode: false
    background: "#ffffff"
    primaryColor: "#eff6ff"
    primaryTextColor: "#0f172a"
    primaryBorderColor: "#2563eb"
    secondaryColor: "#f1f5f9"
    tertiaryColor: "#f8fafc"
    mainBkg: "#eff6ff"
    nodeBorder: "#2563eb"
    textColor: "#0f172a"
    titleColor: "#0f172a"
    lineColor: "#64748b"
    edgeLabelBackground: "#ffffff"
    clusterBkg: "#f8fafc"
    clusterBorder: "#64748b"
    noteBkgColor: "#fefce8"
    noteTextColor: "#0f172a"
    noteBorderColor: "#a16207"
  flowchart:
    nodeSpacing: 35
    rankSpacing: 55
---
flowchart TB
  accTitle: GitHub Actions callers
  accDescr: The reusable workflow reports to its caller. Repository CI also runs the Mermaid tests as a separate job.
  subgraph SG_CARD[" "]
    direction TB
    A["Repository workflow"]
    D["Downstream workflow"]
    W["Reusable PowerShell workflow"]
    P{"Guide checker and requested Pester tests passed?"}
    M{"Mermaid unit tests passed?"}
    S["Return successful PowerShell job to caller"]
    F["Return failed PowerShell job to caller"]
    Y["Mermaid job succeeds in repository CI"]
    N["Mermaid job fails in repository CI"]
    A route0@-->|"call"| W
    D route1@-->|"call"| W
    W route2@-->|"run requested checks"| P
    A route3@-->|"run separate job"| M
    P route4@-->|"yes"| S
    P route5@-->|"no"| F
    M route6@-->|"yes"| Y
    M route7@-->|"no"| N
  end
  style SG_CARD fill:#ffffff,stroke:#ffffff,color:#0f172a
  classDef pass stroke:#15803d,stroke-width:3px
  classDef fail stroke:#b91c1c,stroke-width:3px,stroke-dasharray:6 4
  class route0,route1,route2,route3,route4,route6 pass
  class route5,route7 fail
```
