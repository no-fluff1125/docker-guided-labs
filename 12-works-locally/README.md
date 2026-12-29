# Lab 12: Works locally, crashes in production

**The question this lab answers:** A container is crashing immediately after startup in production but works fine locally. What are the most likely causes?

**The short answer:** The app is usually fine. Something *around* it is different: a setting, a file, a permission, the processor, or the image itself. In this lesson you'll meet the six most common differences, and learn to recognize each one by its error message.

## 1. Example

"But it works on my machine!" Every developer has said that. **Locally** means on the developer's own computer. **Production** is the server that real customers use.

Docker was made to solve this problem, because the image is the same everywhere. But an image isn't everything. A container also gets things from outside:

- settings
- files that are mounted into it
- the processor of the machine it runs on

If one of these is different, the app can crash at once. It's like a recipe that works in your kitchen and fails in a friend's: same recipe, but another oven.

The good news is that each cause leaves its own typical error message. After this lesson, you'll know them when you see them.

## 2. Do it together

### Step 1: Go to the lab folder and see the app work

```bash
cd ~/docker-labs/12-works-locally
```

```bash
docker build -q -t lab12-app app
```

```bash
./app/works-locally.sh
```

You'll see:

```text
app is up: orders, using postgres://db/orders
```

That's the developer's computer. Everything is fine. Now come six stories from production. Each one has its own folder with a script `run.sh`, which starts the app the way production does.

### Step 2: Story 1, the quotation marks

*"We use the same settings file as in Compose, and there it works."*

```bash
./1-env-file/run.sh
```

You'll see:

```text
error: DATABASE_URL must start with postgres:// but it is "postgres://db.internal/orders"
```

Read the message to the very end. The value starts with a quotation mark, `"postgres://`. Look at the file:

```bash
cat 1-env-file/prod.env
```

You'll see:

```text
DATABASE_URL="postgres://db.internal/orders"
```

**The reason:** Docker Compose removes the quotation marks. `docker run --env-file` doesn't. It hands them to the app as part of the value.

**The solution:** Write the file without them. That works in both:

```bash
nano 1-env-file/prod.env
```

```text
DATABASE_URL=postgres://db.internal/orders
```

```bash
./1-env-file/run.sh
```

You'll see:

```text
app is up: orders, using postgres://db.internal/orders
```

### Step 3: Story 2, the script that may not run

*"I start it with `sh start.sh` on my laptop, and it's fine."*

```bash
./2-start-script/run.sh
```

You'll see:

```text
docker: Error response from daemon: ... exec: "/start.sh": permission denied
```

Look at the permissions of the script:

```bash
ls -l 2-start-script/start.sh
```

You'll see:

```text
-rw-r--r-- ... 2-start-script/start.sh
```

**The reason:** The letters at the start say who may do what. `r` is read, `w` is write, and `x` is execute, which means "run it as a program". There's no `x`. With `sh start.sh`, the shell only *reads* the file, so nobody noticed on the laptop. In the image, the script is started directly.

**The solution:** Give it the permission. `chmod` changes permissions, and `+x` adds "execute":

```bash
chmod +x 2-start-script/start.sh
```

```bash
./2-start-script/run.sh
```

You'll see:

```text
checking settings...
app is up: orders, using postgres://db/orders
```

### Step 4: Story 3, the file that is there and isn't

*"The file is there! I can see it in the image. How can it say 'no such file'?"*

```bash
./3-line-endings/run.sh
```

You'll see:

```text
exec /start.sh: no such file or directory
```

This one drives people crazy, because the file really is there. Look at its first line with `cat -A`, which shows invisible characters:

```bash
head -1 3-line-endings/start.sh | cat -A
```

You'll see:

```text
#!/bin/sh^M$
```

**The reason:** The script was written on Windows. Windows ends each line with an extra invisible character, shown here as `^M`. The first line tells Linux which program should run the script. So Linux looks for a program called `/bin/sh^M`, and *that* one doesn't exist.

**The solution:** Remove the extra characters. `sed` changes text in a file, and this command deletes the `\r` at the end of each line:

```bash
sed -i 's/\r$//' 3-line-endings/start.sh
```

```bash
./3-line-endings/run.sh
```

You'll see:

```text
app is up: orders, using postgres://db/orders
```

### Step 5: Story 4, the wrong processor

*"I built it on my new Mac. It works perfectly there."*

```bash
./4-wrong-cpu/run.sh
```

You'll see:

```text
exec /bin/echo: exec format error
```

**The reason:** There are two common families of processors. New Macs have an **Arm** processor. Most servers have an **x86** processor, also called amd64. A program made for one doesn't run on the other. "Exec format error" always means this. Compare the image with your server:

```bash
docker image inspect -f '{{.Architecture}}' lab12-wrong-cpu; uname -m
```

You'll see:

```text
arm64
x86_64
```

They don't match. Look at the Dockerfile:

```bash
cat 4-wrong-cpu/Dockerfile
```

You'll see:

```text
FROM --platform=linux/arm64 alpine:3
```

**The solution:** Build the image for the processor of your server. Here, it's enough to remove the `--platform` part, because then Docker uses the processor of the machine that builds:

```bash
nano 4-wrong-cpu/Dockerfile
```

```dockerfile
FROM alpine:3
CMD ["echo", "app is up: compiled for this processor"]
```

```bash
./4-wrong-cpu/run.sh
```

You'll see:

```text
app is up: compiled for this processor
```

On a Mac, you'd build for a normal server with `docker build --platform linux/amd64`.

### Step 6: Story 5, the file nobody may read

*"I can open that settings file without any problem."*

```bash
./5-config-file/run.sh
```

You'll see, at the end:

```text
PermissionError: [Errno 13] Permission denied: '/etc/app/config.json'
```

```bash
ls -l 5-config-file/config.json
```

You'll see:

```text
-rw------- ... 5-config-file/config.json
```

**The reason:** `-rw-------` means that only the owner may read and write the file. The owner is you, so you can open it. But the app in the container runs as another user, number 10001. You know this from Lab 7.

**The solution:** This file contains no secrets, so everybody may read it. `644` means that the owner may read and write, and all others may read:

```bash
chmod 644 5-config-file/config.json
```

```bash
./5-config-file/run.sh
```

You'll see:

```text
app is up: orders in production, using postgres://db/orders
```

### Step 7: Story 6, the old image

*"We released the fix yesterday. But production still shows version 1."*

First, this script plays the release. It puts version 2 into a small registry on your server. A **registry** is a store for images. Your server still has version 1 from last week:

```bash
./6-old-image/publish.sh
```

```bash
./6-old-image/run.sh
```

You'll see:

```text
app is up: version 1
```

**The reason:** Both versions have the same name, `latest`. When you type `docker run`, Docker looks on your server first. It finds an image with that name and uses it. It doesn't check whether there's a newer one in the registry. In spite of its name, **`latest` doesn't mean "the newest"**. It's just a label.

**The solution:** Tell Docker to look in the registry every time:

```bash
nano 6-old-image/run.sh
```

```sh
#!/usr/bin/env bash
docker run --rm --pull always localhost:5012/lab12-shop:latest
```

```bash
./6-old-image/run.sh
```

You'll see:

```text
app is up: version 2
```

Even better: give every release its own number, such as `lab12-shop:2`, and never use the same one twice. Then everyone knows exactly what's running.

## 3. Fix a common problem

### Step 8: Which settings did the crashed container really have?

When you suspect a wrong setting, you want to see what the container got. On the internet, you'll often find this command:

```text
docker run --rm <image> env
```

But that starts a **new** container, with other settings. It tells you nothing about the one that crashed. Let's do it right. Start a container that crashes:

```bash
docker run -d --name lab12-crashed -e DATABASE_URL=mysql://db/orders lab12-app
```

Now ask Docker about exactly this container. It works even though the container has stopped:

```bash
docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' lab12-crashed | grep DATABASE
```

You'll see:

```text
DATABASE_URL=mysql://db/orders
```

There's the mistake: `mysql` instead of `postgres`. The log says the same:

```bash
docker logs lab12-crashed
```

You'll see:

```text
error: DATABASE_URL must start with postgres:// but it is mysql://db/orders
```

### Step 9: Make sure everything is right

```bash
./check.sh
```

## 4. Summary

| The message | The likely cause | The solution |
|---|---|---|
| A value starts with `"` | Quotation marks in the settings file | Remove them |
| `permission denied` for a script | The script may not be run | `chmod +x` |
| `no such file or directory`, but it's there | Windows line endings | `sed -i 's/\r$//'` |
| `exec format error` | Wrong processor | Build with `--platform linux/amd64` |
| `Permission denied` for a settings file | The app's user may not read it | `chmod 644`, if it isn't a secret |
| It runs, but it's the old version | The same name for a newer image | `--pull always`, or a number for each release |

You already know two more causes from earlier labs: a database that isn't ready yet (Lab 8), and too little memory (Lab 11).

### The answer to the question

*A container is crashing immediately after startup in production but works fine locally. What are the most likely causes?*

"I start with the exit code, docker logs and docker inspect. Then I compare the two environments. The usual suspects are a missing or badly quoted setting, a file the app's user can't read, a script that isn't executable or has Windows line endings, an image built for the wrong processor, less memory, a database that isn't ready, or simply another image with the same tag. To avoid it, I build the image once, use a fixed version number everywhere, and test it with the settings of production."

### Check that you understood

<details><summary>You see <code>exec format error</code>. What do you check first?</summary>

The processor. Compare the image's architecture with the one of the server.

</details>

<details><summary>Why does <code>docker run app:latest</code> sometimes start an old version?</summary>

Docker uses the copy that's already on the server. It doesn't check for a newer one unless you say `--pull always`.

</details>

## 5. Practice (optional)

Find out which exit code you get in story 2 if you take the permission away again with `chmod -x`. `echo $?` shows the exit code of the last command.

<details><summary>Show the solution</summary>

```bash
chmod -x 2-start-script/start.sh; ./2-start-script/run.sh; echo "exit code $?"
```

You'll see:

```text
exit code 126
```

126 means: the file is there, but it may not be run. Give the permission back afterwards:

```bash
chmod +x 2-start-script/start.sh
```

</details>

### Clean up

```bash
../cleanup.sh 12
```

**Next:** In Lab 13 you'll learn how to keep passwords safe.
