# Bitbucket Data Center builds with Jenkins and Gradle

A push or pull-request update in Bitbucket Data Center triggers a Jenkins Multibranch Pipeline. Jenkins runs the same Gradle checks developers can run locally. Bitbucket Branch Source reports the build status on the revision and links to Jenkins.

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
    EVENT["Bitbucket Data Center · push or pull-request update"]
    JOB["Webhook triggers Jenkins Multibranch Pipeline"]
    SOURCE["Check out the revision selected by Bitbucket Branch Source"]
    BAD["Build failed · checkout error"]
    GREEN["Bitbucket revision · successful build with link to Jenkins"]
    RED["Bitbucket revision · failed build with link to Jenkins"]
    EVENT hook@-->|"event delivered"| JOB
    JOB discover@-->|"build scheduled"| SOURCE
    SOURCE ready@-->|"checkout succeeds"| J
    SOURCE checkoutError@-->|"checkout fails"| BAD
    BAD notifyError@-->|"report failure"| RED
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
    P route12@-->|"build successful"| Y
    Y notifyOk@-->|"archive succeeds"| GREEN
    Y archiveError@-->|"archive fails"| RED
    P notifyFail@-->|"build failed"| RED
    H route13@-->|"checksum failed"| F
    H route14@-->|"checksum ready · publish available tests"| P
    F route15@-->|"failure · always"| P
  end
  style SG_CARD fill:#ffffff,stroke:#ffffff,color:#0f172a
  classDef pass stroke:#15803d,stroke-width:3px
  classDef fail stroke:#b91c1c,stroke-width:3px,stroke-dasharray:6 4
  class hook,discover,ready,notifyOk pass
  class checkoutError,notifyError,notifyFail,archiveError fail
  class route0,route1,route2,route3,route4,route6,route8,route10,route12,route14 pass
  class route5,route7,route9,route11,route13,route15 fail
```

The guide checker writes findings to the console and returns an exit code. Warnings or errors fail its task. A clean run or informational findings alone pass. Pester and the Mermaid unit tests each return their own status to the calling build.

Jenkins runs the wrapper with `clean scriptChecksum --continue`. Independent checks continue after a failure. Jenkins publishes the available JUnit report and archives the tested script and SHA-256 file together on success. Bitbucket receives the final build status through the branch source plugin.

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
