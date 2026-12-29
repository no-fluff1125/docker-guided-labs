# Final project: eighteen issues

You've finished the lessons. Now you're on your own.

You've just taken over the Team Notes app from someone who left in a hurry. It has a web server, an API and a database:

```text
browser  ->  web (nginx, port 8088)  ->  api (Python)  ->  db (Postgres)
```

There are eighteen open issues in `ISSUES.md`. Each one has a different cause. There are no steps and no hints. Every lab comes up at least once, and everything you need was in the lessons.

## Start

```bash
cd ~/docker-labs/final-project
```

```bash
./setup.sh
```

```bash
docker compose up -d --build
```

```bash
./check.sh
```

`check.sh` tests all issues from scratch, which takes two or three minutes. It tells you what it saw, but not why. Run it as often as you like. For the last issue, it needs `sudo`. When it's finished, it stops the app and deletes its data, so start the app again with `docker compose up -d --build`.

## Rules

- You may change every file, except `check.sh`, `setup.sh` and `api/requirements.txt`.
- The app must keep all its features: notes, search, statistics, export, help, the sample and the migration job.
- The API keeps its memory limit of 200 MB.
- The folder `answers` is for afterwards. Open it only when you've finished your report.

## Finish

For each issue, write into `REPORT.md` what you saw, what the cause was, and how you fixed it.

If you can solve all of them without looking at the lessons, you can use every lab on a real app.

Clean up with `../cleanup.sh final`. For the last issue, there's also `../15-rootless/remove-user.sh`.
