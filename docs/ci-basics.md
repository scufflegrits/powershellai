# How PowerShellAI checks a change

*A first tour of continuous integration · December 13, 2026 · [Project snapshot at 1aae573](https://github.com/scufflegrits/powershellai/tree/1aae57340488ebe718d8450e62c7824e5e517abc)*

Imagine you change the PowerShell checker on a Linux machine. It works for you. **How will you know whether it still works on Windows?**

That’s one question **continuous integration (CI)** helps answer. People bring small changes into a shared project regularly. Each time they share a change, automated checks give everyone feedback on that version of the code. In PowerShellAI, you can get that feedback on a branch before the change reaches `master`.

## 1. Follow one change from your computer to GitHub

Suppose you fix how the checker reports two files with the same name. You also add a test that expects to see both folder names. Here’s what happens when you share the fix.

```mermaid
---
config:
  theme: base
  look: classic
  # Use dagre for consistency with the project release guide.
  layout: dagre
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
flowchart TD
  accTitle: From a local edit to a CI result
  accDescr: You save a commit locally, push to GitHub and get check results for that commit.
  subgraph SG_CARD[" "]
    direction TD
    EDIT["Edit the checker and its test"]
    COMMIT["Git saves a local commit"]
    REMOTE["GitHub receives the commit"]
    RUN["GitHub Actions runs checks"]
    RESULT["See the result on the commit"]

    EDIT -->|"Stage and commit"| COMMIT
    COMMIT -->|"Push"| REMOTE
    REMOTE --> RUN
    RUN --> RESULT
  end
  classDef groupCard fill:#ffffff,stroke:none
  class SG_CARD groupCard
```

To **stage** a change means to select it for the next commit. A **commit** is a saved snapshot with an ID. A **branch** is a name that follows a line of commits. Your commit is local until you **push** it. GitHub then holds a copy that other people and CI can use.

One naming detail can make this project confusing. Read `git push main master` from left to right.

| Part | Meaning here |
| --- | --- |
| `git push` | Send local commits to a shared repository. |
| `main` | The local nickname for the GitHub repository, called a **remote**. |
| `master` | The branch being sent. This is PowerShellAI’s primary branch. |

During the recent upgrade, we pushed a separate validation branch first. Once the checks passed, we **fast-forwarded** `master`. That means we moved the branch name to the tested commit. Pushing `master` triggered another run.

**Why your local results can differ.** GitHub checks out the files saved in Git. A local scan of `.` also sees ignored PowerShell files under `input/`. Those files can produce warnings on your computer even when the GitHub run is green.

## 2. What the six checks on GitHub mean

**GitHub Actions** reads a [workflow file](../.github/workflows/powershell.yml), which tells it when to start and what work to schedule. A push, a pull request event, or a manual start can trigger a run. A **pull request** is a proposal to bring changes from one branch into another.

A run contains **jobs**. Each job gets a machine called a **runner**. A job can run many individual tests.

```mermaid
---
config:
  theme: base
  look: classic
  # Use dagre for consistency with the project release guide.
  layout: dagre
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
flowchart TD
  accTitle: How one run becomes six jobs
  accDescr: Each of three groups runs on both Ubuntu Linux and Windows, for six jobs in all.
  subgraph SG_CARD[" "]
    direction TD
    RUN["One GitHub Actions run"]
    GUIDE["PowerShell checks<br/>and Pester tests"]
    FULL["Full Gradle build<br/>Python 3.13"]
    AUDIT["Mermaid tool tests<br/>Python 3.15"]
    PAIR_A["Ubuntu and Windows<br/>2 jobs"]
    PAIR_B["Ubuntu and Windows<br/>2 jobs"]
    PAIR_C["Ubuntu and Windows<br/>2 jobs"]

    RUN --> GUIDE
    RUN --> FULL
    RUN --> AUDIT
    GUIDE --> PAIR_A
    FULL --> PAIR_B
    AUDIT --> PAIR_C
  end
  classDef groupCard fill:#ffffff,stroke:none
  class SG_CARD groupCard
```

Why check PowerShell twice? The PowerShell jobs exercise the [reusable workflow](../.github/workflows/powershell-guide-check.yml) that other repositories can call. The full Gradle jobs check that the same project also works through Gradle and compare test names between two Pester versions. The Python 3.15 jobs check the diagram tooling with a newer Python version.

**A real example.** In the [first upgrade run](https://github.com/scufflegrits/powershellai/actions/runs/49123403997), both Windows Gradle jobs failed. The Windows PowerShell job passed. That narrowed the search to what the Gradle jobs shared. The log showed that Python received code with missing quotation marks. We [changed the quotes](https://github.com/scufflegrits/powershellai/commit/0d818cf50f59efda7c8d0213585fbfcfa101a871), pushed again, and [all six jobs passed](https://github.com/scufflegrits/powershellai/actions/runs/49125365857).

Next time you see a red check, open the failed job, find the first failed step, and read the error just above the final failure message. Compare it with a similar job that passed.

## 3. What Gradle does

**Gradle** lets several machines follow the same [build instructions](../build.gradle.kts). In PowerShellAI, a **build** means checking the project and preparing a verified copy of the checker. The script is already PowerShell, so there’s nothing to compile.

The project includes a small launcher called the **Gradle Wrapper**. On Linux it’s `./gradlew`. On Windows it’s `.\gradlew.bat`. It starts the Gradle version chosen by the project.

Here’s how to read the Linux command used for the full build.

```bash
./gradlew clean scriptChecksum --continue
```

- `clean` clears old build output.
- `scriptChecksum` asks Gradle to prepare the checker and its fingerprint. Gradle first runs the checks that must succeed.
- `--continue` lets independent checks finish after a failure so you can see more than one problem. A failed check still blocks the new copy and fingerprint.

| Check | Question it answers |
| --- | --- |
| Guide checker, including PSScriptAnalyzer | Can we spot syntax errors or rule violations by reading the code? |
| Pester | When we run the tests, does the code behave as expected? |
| Python unit tests | Do the tools that check our Mermaid diagrams behave as expected? |

The tests produce a report in a standard format called **JUnit XML**. After the checks pass, Gradle copies the checker into `build/distributions/` and writes a **SHA-256 checksum** beside it. You can compare that fingerprint with one calculated from a downloaded copy to see whether the file contents match.

## 4. Where Bitbucket and Jenkins would fit

Today, **GitHub stores the shared code and GitHub Actions runs CI**. The repository also contains a [Jenkinsfile](../Jenkinsfile) for a second setup. This diagram compares the two ways to run the full Gradle build. Follow one column at a time.

```mermaid
---
config:
  theme: base
  look: classic
  # Use dagre for consistency with the project release guide.
  layout: dagre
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
flowchart TD
  accTitle: Two ways to run the same Gradle build
  accDescr: GitHub Actions runs Gradle today. A configured Jenkins agent could run the same build from Bitbucket.
  subgraph SG_CARD[" "]
    direction TD
    GITHUB["Today<br/>GitHub stores the code"]
    ACTIONS["GitHub Actions<br/>assigns a runner"]
    CURRENT["Runner starts Gradle"]
    BITBUCKET["Proposed<br/>Bitbucket stores the code"]
    JENKINS["Jenkins<br/>assigns an agent"]
    PLANNED["Agent starts Gradle"]

    GITHUB -->|"Push event"| ACTIONS
    ACTIONS --> CURRENT
    BITBUCKET -->|"Webhook"| JENKINS
    JENKINS --> PLANNED
  end
  classDef groupCard fill:#ffffff,stroke:none
  class SG_CARD groupCard
```

In the proposed setup, **Bitbucket Data Center** hosts the Git repository. A **webhook** is a notification that tells **Jenkins** about a push or pull request update. Jenkins assigns a machine called an **agent** to check out the selected revision and run Gradle.

Jenkins would display available test results, keep the checker and checksum from a successful build, and report the result back to Bitbucket. Each Jenkins build in this design uses one agent. The six GitHub jobs come from the GitHub workflow.

**What’s proven so far?** The Gradle build passed on Windows and Linux in [GitHub Actions](https://github.com/scufflegrits/powershellai/actions/runs/49127213377). We still need to verify a live Bitbucket notification, a Jenkins build, saved files, and the status returned to Bitbucket. You can leave the [detailed design](../jenkins-gradle-design.md) for later.

## 5. See it for yourself in two minutes

1. Open a terminal in the project folder. These commands only read Git information.

   ```bash
   git status -sb
   git remote -v
   git log -3 --oneline
   ```

2. Find the branch name, the remote named `main`, and the short ID of the newest commit.
3. Open [GitHub Actions](https://github.com/scufflegrits/powershellai/actions). Find a run with that same commit ID. If you have local commits you haven’t pushed yet, look for the latest pushed commit instead.
4. Open a PowerShell job and find the test summary. Compare the number of tests inside that job with the six jobs listed for the run.

**What does green mean?** The configured checks passed for that commit. Publishing a release is a separate decision. For example, we prepared the v1.4.0 tag locally after testing. The successful CI run left publication in our hands.
