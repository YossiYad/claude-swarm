# claude-swarm

![claude-swarm: parallel Claude Code workers](assets/swarm.png)

Run multiple Claude Code worker agents in parallel tmux panes inside one terminal window, orchestrated by a master agent. The master splits a large task into independent subtasks, assigns each worker a model sized to its task (haiku / sonnet / opus), tracks progress, and merges the results.

[עברית למטה](#claude-swarm-עברית)

## Installation

Inside Claude Code:

```
/plugin marketplace add YossiYad/claude-swarm
/plugin install claude-swarm@claude-swarm
```

Restart the session (or run `/reload-plugins`). Then either ask for it explicitly:

> Split this into 3 agents: migrate the API routes, update the tests, rewrite the docs.

or just give Claude a large task; when it decomposes into independent subtasks, Claude can activate the `swarm-orchestrator` skill on its own.

## How it works

The current Claude Code session becomes the **master**. It runs the plugin scripts to:

1. `detect-env.sh` - detect the OS and dependencies, pick a mode.
2. `spawn-workers.sh N --models m0,m1,...` - open N workers, each with its assigned model.
3. `send-task.sh IDX "prompt"` - hand each worker a self-contained assignment.
4. `collect-status.sh` - poll every worker's latest output.
5. `teardown.sh [--purge]` - stop everything when done.

### Model assignment

The master sizes each subtask and picks a model per worker:

| Task size | Model |
|---|---|
| Small, mechanical (renames, docs, boilerplate) | haiku |
| Standard coding task | sonnet |
| Large or complex (architecture, cross-cutting refactor) | opus |

### Two modes

**tmux mode (full experience)**: each worker is an interactive `claude` session in its own tmux pane, all tiled in one terminal window. You watch every worker work in real time. The master sends prompts with `tmux send-keys` (literal mode, with a short delay before Enter to avoid a race) and reads progress with `capture-pane`.

**in-process mode (fallback)**: when tmux is unavailable in any form, workers run as headless background `claude -p` processes. Each worker writes to `.claude-swarm/logs/worker-N.log`, and the master shows a plain-text status panel inside the chat instead of live panes. Functionally equivalent, visually simpler.

### Dependency handling

`detect-env.sh` checks and fixes dependencies without manual steps where it safely can:

- **macOS**: installs tmux via Homebrew if missing.
- **Linux**: installs tmux via apt / dnf / pacman.
- **Windows**: tmux does not run natively. If WSL is installed, the scripts run tmux through `wsl.exe tmux` (the `claude` CLI must also be installed inside WSL). If WSL is not installed, the plugin does not try to install it (that needs admin rights and a reboot); it falls back to in-process mode and prints a link to the [WSL install guide](https://learn.microsoft.com/windows/wsl/install).
- **git / gh**: checked and reported; missing tools are flagged to the user.

State lives in `.claude-swarm/` in the project directory. Add it to `.gitignore`.

## Requirements

- Claude Code with an active subscription (workers are real `claude` sessions).
- git, gh CLI recommended.
- For split-panes mode: tmux (auto-installed where possible), or WSL on Windows.

## License

MIT

---

# claude-swarm (עברית)

הרצת כמה סוכני Claude Code במקביל ב-panes של tmux בתוך אותו חלון טרמינל, תחת ניהול של סוכן מאסטר. המאסטר מפצל משימה גדולה לתת-משימות עצמאיות, מקצה לכל worker מודל לפי גודל המשימה (haiku / sonnet / opus), עוקב אחרי ההתקדמות ומאחד את התוצאות.

## התקנה

בתוך Claude Code:

```
/plugin marketplace add YossiYad/claude-swarm
/plugin install claude-swarm@claude-swarm
```

הפעל מחדש את הסשן (או `/reload-plugins`). ואז אפשר לבקש במפורש:

> תפצל את זה ל-3 סוכנים: מיגרציה ל-API routes, עדכון הטסטים, שכתוב הדוקומנטציה.

או פשוט לתת לקלוד משימה גדולה - כשהיא מתפרקת לתת-משימות עצמאיות, קלוד יכול להפעיל את הסקיל `swarm-orchestrator` בעצמו.

## איך זה עובד

הסשן הנוכחי של Claude Code הופך ל**מאסטר**, שמריץ את הסקריפטים של הפלאגין:

1. `detect-env.sh` - זיהוי מערכת ההפעלה והתלויות, בחירת מצב עבודה.
2. `spawn-workers.sh N --models m0,m1,...` - פתיחת N workers, כל אחד עם המודל שהוקצה לו.
3. `send-task.sh IDX "prompt"` - שליחת משימה עצמאית לכל worker.
4. `collect-status.sh` - קריאת הפלט האחרון של כל worker.
5. `teardown.sh [--purge]` - סגירת הכל בסיום.

### הקצאת מודלים

המאסטר מעריך את גודל כל תת-משימה ובוחר מודל לכל worker:

| גודל משימה | מודל |
|---|---|
| קטנה ומכנית (שינויי שמות, דוקומנטציה, boilerplate) | haiku |
| משימת קוד רגילה | sonnet |
| גדולה או מורכבת (ארכיטקטורה, refactor רוחבי) | opus |

### שני מצבים

**מצב tmux (החוויה המלאה)**: כל worker הוא סשן `claude` אינטראקטיבי ב-pane משלו, כולם באותו חלון טרמינל. רואים את כל ה-workers עובדים בזמן אמת. המאסטר שולח פרומפטים עם `tmux send-keys` (מצב literal, עם השהיה קצרה לפני Enter כדי למנוע race) וקורא התקדמות עם `capture-pane`.

**מצב in-process (fallback)**: כש-tmux לא זמין בשום צורה, ה-workers רצים כתהליכי רקע של `claude -p`. כל worker כותב ל-`.claude-swarm/logs/worker-N.log`, והמאסטר מציג פאנל סטטוס טקסטואלי בתוך השיחה במקום panes חיים. שקול פונקציונלית, פשוט יותר ויזואלית.

### טיפול בתלויות

`detect-env.sh` בודק ומתקן תלויות בעצמו איפה שזה בטוח:

- **macOS**: התקנת tmux דרך Homebrew אם חסר.
- **Linux**: התקנת tmux דרך apt / dnf / pacman.
- **Windows**: tmux לא רץ נייטיב. אם WSL מותקן, הסקריפטים מריצים tmux דרך `wsl.exe tmux` (וגם `claude` חייב להיות מותקן בתוך WSL). אם WSL לא מותקן, הפלאגין לא מנסה להתקין אותו (זה דורש הרשאות admin ואתחול) - הוא עובר למצב in-process ומציג קישור ל[הוראות התקנת WSL](https://learn.microsoft.com/windows/wsl/install).
- **git / gh**: נבדקים ומדווחים; כלים חסרים מוצגים למשתמש.

המצב נשמר ב-`.claude-swarm/` בתיקיית הפרויקט. מומלץ להוסיף ל-`.gitignore`.

## דרישות

- Claude Code עם מנוי פעיל (ה-workers הם סשנים אמיתיים של `claude`).
- git ו-gh CLI מומלצים.
- למצב split-panes: tmux (מותקן אוטומטית איפה שאפשר), או WSL ב-Windows.

## רישיון

MIT
