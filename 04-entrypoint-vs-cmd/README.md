# Lab 4: ENTRYPOINT vs CMD

**The question this lab answers:** What's the difference between ENTRYPOINT and CMD in a Dockerfile, and how do they behave when you override them at runtime?

**The short answer:** `ENTRYPOINT` is the program that always runs. `CMD` is the default that you can easily replace. Often you use both together: the program, and its default options.

## 1. Example

When you start a container, Docker has to know which program to run inside. The Dockerfile tells it, with one of two instructions or with both:

- **CMD** is a suggestion: "Run this, unless the user says something else."
- **ENTRYPOINT** is fixed: "Always run this. Whatever the user types is extra information for it."

Think of a coffee machine. The machine always makes coffee. That's the `ENTRYPOINT`. The size is set to "medium" when you walk up to it, but you can press another button. That's the `CMD`.

"Override" means to replace such a default with your own choice. "At runtime" means at the moment when you start the container.

In this lesson you'll first try the three possible combinations. Then you'll repair an app that ignores its options and takes ten seconds to stop.

## 2. Do it together

### Step 1: Go to the lab folder and build three small images

```bash
cd ~/docker-labs/04-entrypoint-vs-cmd
```

```bash
for i in cmd entrypoint both; do docker build -q -t lab04-$i -f experiment/Dockerfile.$i experiment; done
```

This is a loop. It builds three images, one after the other: `lab04-cmd`, `lab04-entrypoint` and `lab04-both`. All three use `echo`, a tiny program that just prints what you give it.

### Step 2: Only CMD

```bash
cat experiment/Dockerfile.cmd
```

You'll see:

```text
FROM alpine:3
CMD ["echo", "hello from CMD"]
```

Start it without any extras:

```bash
docker run --rm lab04-cmd
```

You'll see:

```text
hello from CMD
```

Now type your own command after the image name:

```bash
docker run --rm lab04-cmd echo bye
```

You'll see:

```text
bye
```

**What you type after the image name replaces the whole `CMD`.** "hello from CMD" is gone. So be careful with this:

```bash
docker run --rm lab04-cmd bye
```

You'll see:

```text
... exec: "bye": executable file not found in $PATH
```

Docker replaced the whole `CMD` with `bye`, and tried to run a program called `bye`. There's no such program.

### Step 3: Only ENTRYPOINT

```bash
cat experiment/Dockerfile.entrypoint
```

You'll see:

```text
FROM alpine:3
ENTRYPOINT ["echo", "hello from ENTRYPOINT"]
```

```bash
docker run --rm lab04-entrypoint bye
```

You'll see:

```text
hello from ENTRYPOINT bye
```

This time nothing was replaced. **What you type is added at the end**, as extra information for the program.

### Step 4: Both together

```bash
cat experiment/Dockerfile.both
```

You'll see:

```text
FROM alpine:3
ENTRYPOINT ["echo", "hello"]
CMD ["world"]
```

```bash
docker run --rm lab04-both
```

You'll see:

```text
hello world
```

Docker puts the two together: first the `ENTRYPOINT`, then the `CMD`. Now type something else:

```bash
docker run --rm lab04-both bye
```

You'll see:

```text
hello bye
```

The program stayed the same, and only the default `world` was replaced. This is the most useful combination: a fixed program with default options.

### Step 5: Replace the ENTRYPOINT too

It's fixed, but not locked. There's a special option for it:

```bash
docker run --rm --entrypoint date lab04-both
```

You'll see today's date instead of "hello". `--entrypoint` replaces the program, and it also throws away the image's `CMD`. People use it mostly to look around in an image, with `--entrypoint sh`.

### What you know now

| The Dockerfile has | You type nothing | You type `bye` |
|---|---|---|
| Only `CMD` | Runs the `CMD` | Replaces the `CMD` |
| Only `ENTRYPOINT` | Runs the `ENTRYPOINT` | Adds `bye` to it |
| Both | Runs both, joined together | Replaces the `CMD` part only |

## 3. Fix a common problem

### Step 6: See the problem

The operations team complains about an app: "We tell it to use port 9000, but it always uses 5000. And it takes ten seconds to stop." Look at the Dockerfile:

```bash
cat Dockerfile
```

You'll see:

```text
FROM python:3.11-slim
WORKDIR /app
COPY app.py start.sh ./
RUN chmod +x start.sh
ENTRYPOINT /app/start.sh
CMD ["--port", "8000"]
```

And the start script:

```bash
cat start.sh
```

You'll see:

```text
#!/bin/sh
echo "preparing..."
python /app/app.py
```

Build it, and start it with port 9000:

```bash
docker build -q -t lab04-app .
```

```bash
docker run -d --name lab04-web lab04-app --port 9000
```

Give it a few seconds, then look at what it printed. `docker logs` shows a container's output:

```bash
docker logs lab04-web
```

You'll see:

```text
preparing...
listening on port 5000
```

It should be 9000. Now stop it, and measure how long that takes:

```bash
time docker stop lab04-web
```

You'll see, among other lines:

```text
real    0m10...s
```

Ten seconds. There are three separate mistakes in these two short files. Let's fix them one by one.

### Step 7: Mistake 1, the missing square brackets

Compare these two lines:

```dockerfile
ENTRYPOINT /app/start.sh
ENTRYPOINT ["/app/start.sh"]
```

- The first is called the **shell form**. Docker starts a shell (`/bin/sh`), and the shell starts your script. Your options and the `CMD` go to the shell, which ignores them.
- The second is the **exec form**. Docker starts your script directly and gives it the options.

**Always use the square brackets.** Open the Dockerfile:

```bash
nano Dockerfile
```

Change the `ENTRYPOINT` line, save with **Ctrl+O** and **Enter**, and close with **Ctrl+X**. The file should look like this:

```dockerfile
FROM python:3.11-slim
WORKDIR /app
COPY app.py start.sh ./
RUN chmod +x start.sh
ENTRYPOINT ["/app/start.sh"]
CMD ["--port", "8000"]
```

### Step 8: Mistakes 2 and 3, in the start script

Now the script receives `--port 9000`, but it doesn't pass it on to the app. In a shell script, `"$@"` means "everything I was given". So the last line needs `"$@"` at the end.

The third mistake explains the ten seconds. When you stop a container, Docker sends a polite "please stop" message. It sends it only to the **first program** in the container. Here, that's the shell script, not the app. The script doesn't pass the message on. Docker waits ten seconds and then ends everything by force.

The word `exec` solves that. It means "replace yourself with this program". The script turns into the app, so the app becomes the first program and gets the message.

```bash
nano start.sh
```

The file should look like this:

```sh
#!/bin/sh
echo "preparing..."
exec python /app/app.py "$@"
```

### Step 9: Build again and test

Remove the old container first, because its name is still taken:

```bash
docker rm -f lab04-web
```

```bash
docker build -q -t lab04-app .
```

```bash
docker run -d --name lab04-web lab04-app --port 9000
```

```bash
docker logs lab04-web
```

You'll see:

```text
preparing...
listening on port 9000
```

The option works. Now stop it:

```bash
time docker stop lab04-web
```

You'll see, among other lines:

```text
real    0m0...s
```

Less than a second. Look at the last thing the app said:

```bash
docker logs --tail 1 lab04-web
```

You'll see:

```text
goodbye: finished open requests, saved state
```

The app got the message, finished its work and said goodbye. Before the fix, it never had the chance.

### Step 10: Make sure everything is right

```bash
./check.sh
```

This one starts and stops the app a few times.

## 4. Summary

- `CMD` is a default. What you type after the image name replaces it.
- `ENTRYPOINT` is the fixed program. What you type is added to it.
- Together: a fixed program with default options.
- `--entrypoint` replaces the program and drops the image's `CMD`.
- Always use square brackets for both.
- In a start script, end with `exec yourprogram "$@"`. Then options and the stop message reach your app.

### The answer to the question

*What's the difference between ENTRYPOINT and CMD in a Dockerfile, and how do they behave when you override them at runtime?*

"ENTRYPOINT is the program the container always runs. CMD is a default: either a whole command, or the default options for the ENTRYPOINT. What I type after the image name replaces CMD and leaves ENTRYPOINT alone. To replace ENTRYPOINT I need the --entrypoint flag, and that also drops the image's CMD. I use the form with square brackets for both. Without them, Docker puts a shell in between. The shell ignores options and often doesn't pass on the stop signal, so stopping takes ten seconds."

### Check that you understood

<details><summary>An image has <code>ENTRYPOINT ["ping"]</code> and <code>CMD ["localhost"]</code>. What does <code>docker run image example.com</code> do?</summary>

It runs `ping example.com`. Your word replaces the `CMD`, and the `ENTRYPOINT` stays.

</details>

<details><summary>A container always needs exactly ten seconds to stop. What's the likely reason?</summary>

The stop message doesn't reach the app, because a shell is the first program in the container. After ten seconds, Docker ends it by force.

</details>

## 5. Practice (optional)

Start your fixed app without any options. Which port does it use, and where does that number come from?

<details><summary>Show the solution</summary>

```bash
docker run -d --name lab04-default lab04-app
```

```bash
docker logs lab04-default
```

You'll see:

```text
listening on port 8000
```

The number comes from the `CMD ["--port", "8000"]` line in the Dockerfile. You typed nothing, so the default was used.

</details>

### Clean up

```bash
../cleanup.sh 04
```

**Next:** In Lab 5 you'll run one image in three different places, just by changing its settings.
