# Docker labs

Created by **Shoeb Shaikh**

15 guided lessons and a final project. The lessons explain everything step by step, with real commands on your own Linux server.

## Before you start

**Prerequisites:** you should know the fundamentals of Linux and networking. For example, you can move between folders, edit a file and read file permissions, and you know what an IP address and a port are.

**These are Docker labs.** They focus on Docker, and don't explain every Linux command or networking concept they use. If a command or a concept is new to you, ask an AI assistant or search online. For example, copy the command and ask: "What does each part of this command do?"

## Get started

**Start here:** [Lab 0: Set up your server](00-your-server/README.md)

**Get the labs:** type this on your server. The lessons expect the folder to be called `docker-labs`:

```bash
git clone https://github.com/no-fluff1125/docker-guided-labs ~/docker-labs
```

You can then skip the two steps in Lab 0, part 2, that copy and unpack `docker-labs.tar.gz`.

**Prefer a web page?** `docker-labs.html` has the same lessons with a menu. Open it on your laptop with a double-click, or let your server show it. [Lab 0](00-your-server/README.md) explains how, in part 4.

## How a lesson works

1. **Example.** What this is about.
2. **Do it together.** You type one command at a time. The lesson explains each part and shows what you'll see.
3. **Fix a common problem.** You see a typical mistake, learn why it happens, and repair it with the exact lines.
4. **Summary.** The most important points, and a clear answer to the question of the lab.
5. **Practice.** One small exercise with its solution.

At the end of each lesson, `./check.sh` tells you if everything works, and `../cleanup.sh` tidies up.

Do the lessons in order, because they build on each other.

## The lessons

| Lab | You learn |
|---|---|
| [0. Set up your server](00-your-server/README.md) | Azure or AWS, logging in, installing Docker |
| **How Docker works** | |
| [1. What `docker run` really does](01-docker-run/README.md) | The programs behind the `docker` command |
| [2. Deleting an image that's in use](02-delete-image-in-use/README.md) | Images, names and IDs |
| **Building images** | |
| [3. COPY vs ADD](03-copy-vs-add/README.md) | Putting files into an image |
| [4. ENTRYPOINT vs CMD](04-entrypoint-vs-cmd/README.md) | How a container knows what to run |
| [5. One image, three environments](05-one-image-three-environments/README.md) | Settings |
| **Data, permissions and networks** | |
| [6. The disappearing files](06-disappearing-files/README.md) | Folders and volumes |
| [7. Moving to a non-root user](07-non-root-user/README.md) | Users and permissions |
| [8. A private database](08-private-database/README.md) | Networks and Compose |
| **Finding problems** | |
| [9. The restart issue](09-restart-clinic/README.md) | Why a container keeps restarting |
| [10. Shrinking a Python image](10-shrink-python-image/README.md) | Small images |
| [11. Killed for using too much memory](11-memory-kills/README.md) | Memory limits and leaks |
| [12. Works locally, crashes in production](12-works-locally/README.md) | Six typical causes |
| **Security** | |
| [13. Keeping secrets out of sight](13-secrets/README.md) | Passwords and tokens |
| [14. Locking down a container](14-lock-down/README.md) | Making attacks harder |
| [15. Rootless Docker](15-rootless/README.md) | Docker without root |
| **On your own** | |
| [Final project](final-project/README.md) | Eighteen problems from all the labs, without a guide |
