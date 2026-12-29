# Lab 9: The restart issue

**The question this lab answers:** If a container restarts repeatedly after being run, how would you identify the root cause without modifying the Dockerfile?

**The short answer:** Ask Docker three things, always in this order: What's the exit code? What did the program say last? What does Docker know about it? In this lesson you'll use that on four sick containers.

## 1. Example

Docker can start a container again when it stops. That's useful if a program crashes once in a while. But if the program can't work at all, you get an endless loop: start, crash, start, crash. In `docker ps`, the container is shown as **Restarting**.

You're the doctor now. A good doctor doesn't guess. They always ask the same questions first:

| Question | Command |
|---|---|
| 1. How did it end? | `docker ps -a` shows the **exit code** |
| 2. What did it say last? | `docker logs <name>` |
| 3. What does Docker know about it? | `docker inspect <name>` |

An **exit code** is a number that every program leaves behind when it ends. `0` means "everything went well". Any other number means that something went wrong, and the number tells you what kind of problem it was.

The **root cause** is the real reason behind the problem, not just the symptom.

## 2. Do it together

### Step 1: Go to the lab folder and start the patients

```bash
cd ~/docker-labs/09-restart-clinic
```

```bash
./start.sh
```

It starts four containers. Give them ten seconds, then look at them:

```bash
docker ps -a --filter name=lab09 --format 'table {{.Names}}\t{{.Status}}'
```

- `-a` shows all containers, not only the ones that are running.
- `--filter` shows only names with `lab09`, and `--format` shows only two columns.

You'll see:

```text
NAMES           STATUS
lab09-mailer    Restarting (127) ...
lab09-cleanup   Restarting (0) ...
lab09-reports   Restarting (137) ...
lab09-orders    Restarting (1) ...
```

If one of them says `Up` instead, you looked just while it was trying again. Run the command once more.

All four are restarting. But look at the numbers in the brackets: those are the exit codes, and each one is different. Now examine them one by one.

### Step 2: Patient 1, orders (exit code 1)

Exit code 1 means that **the program itself** ended with an error. So ask what it said last:

```bash
docker logs --tail 3 lab09-orders
```

You'll see:

```text
KeyError: 'PAYMENT_API_URL'
```

`--tail 3` shows only the last three lines. The program looks for a setting called `PAYMENT_API_URL` and can't find it. Somebody forgot to give it to the container.

You can fix that without touching the image. Remove the container, and start it again with the missing setting:

```bash
docker rm -f lab09-orders
```

```bash
docker run -d --name lab09-orders --restart=always -e PAYMENT_API_URL=http://payments.example lab09-orders
```

- `-e` gives the container a setting.
- `--restart=always` tells Docker to start it again whenever it stops.

```bash
docker logs lab09-orders
```

You'll see:

```text
orders: starting
orders: up, sending payments to http://payments.example
```

The first patient is healthy.

### Step 3: Patient 2, reports (exit code 137)

Start with the same question:

```bash
docker logs lab09-reports
```

You'll see nothing at all. An empty log is a clue too. The program didn't even have time to complain. So go on to question 3, and ask Docker:

```bash
docker inspect -f 'exit code: {{.State.ExitCode}}, killed for memory: {{.State.OOMKilled}}, limit: {{.HostConfig.Memory}}' lab09-reports
```

`docker inspect` shows everything Docker knows. `-f` picks out the parts you want.

You'll see:

```text
exit code: 137, killed for memory: true, limit: 104857600
```

- **137** means that the program was ended by force.
- **OOMKilled: true** tells you why. OOM stands for "out of memory".
- The limit is 104,857,600 bytes, which is 100 MB.

The program needs about 160 MB, but it may use only 100. Linux ends it at once, without a warning. That's why the log is empty. Give it more memory:

```bash
docker rm -f lab09-reports
```

```bash
docker run -d --name lab09-reports --restart=always -m 300m --memory-swap 300m lab09-reports
```

`-m 300m` sets the limit to 300 MB. `--memory-swap` with the same number means that it can't use the hard disk as extra memory. Always keep a limit, so that one container can't use up the whole server.

```bash
docker logs lab09-reports
```

You'll see:

```text
reports: up
```

### Step 4: Patient 3, cleanup (exit code 0)

Exit code 0 means that everything went **well**. So why does it restart?

```bash
docker logs --tail 2 lab09-cleanup
```

You'll see:

```text
cleanup: removed 3 old files
cleanup: done
```

This patient isn't sick. It did its job and finished. But look at its restart setting:

```bash
docker inspect -f '{{.HostConfig.RestartPolicy.Name}}' lab09-cleanup
```

You'll see:

```text
always
```

`always` means "start it again, whatever the reason". That's right for a web server, which should never stop. It's wrong for a job that has an end. Use `on-failure` for that. It starts the container again only if there was an error:

```bash
docker rm -f lab09-cleanup
```

```bash
docker run -d --name lab09-cleanup --restart=on-failure lab09-cleanup
```

```bash
docker ps -a --filter name=lab09-cleanup --format '{{.Names}}  {{.Status}}'
```

You'll see:

```text
lab09-cleanup Exited (0) ...
```

It ran once and stopped. That's healthy.

### Step 5: Patient 4, mailer (exit code 127)

```bash
docker logs --tail 1 lab09-mailer
```

You'll see:

```text
sh: ... /app/start.sh: not found
```

Exit code 127 always means "command not found". The container was told to run `/app/start.sh`, but there's no such file. So what *is* in the image? Open it and look:

```bash
docker run --rm --entrypoint ls lab09-mailer /app
```

`--entrypoint ls` starts the program `ls` (list files) in a new container instead of the normal one.

You'll see:

```text
run.sh
```

The file is called `run.sh`, not `start.sh`. Somebody mistyped the name in the start command. Start it with the right one:

```bash
docker rm -f lab09-mailer
```

```bash
docker run -d --name lab09-mailer --restart=always lab09-mailer /app/run.sh
```

```bash
docker logs lab09-mailer
```

You'll see:

```text
mailer: up
```

All four patients are healthy, and you never saw a Dockerfile.

## 3. Fix a common problem

### Step 6: You can't get into a restarting container

Many people try `docker exec` first, to look around inside. Let's see what happens with a container that keeps crashing:

```bash
docker run -d --name lab09-loop --restart=always alpine:3 sh -c "exit 1"
```

```bash
docker exec lab09-loop ls
```

You'll see something like this:

```text
Error response from daemon: Container ... is restarting, wait until the container is running
```

It doesn't stay up long enough. First, end the loop:

```bash
docker stop lab09-loop
```

Then start a **new** container from the same image, with a shell instead of the broken program. You did the same with `ls` in step 5. To look around with your keyboard, you'd use this:

```text
docker run --rm -it --entrypoint sh <image>
```

`-it` connects your keyboard to the container. Type `exit` to leave it.

### Exit codes to remember

| Code | Meaning | Look at |
|---|---|---|
| 0 | It finished normally | The restart setting |
| 1 | The program had an error | `docker logs` |
| 126 | The file is there, but may not be run | The file's permissions |
| 127 | The file or command wasn't found | The start command |
| 137 | It was ended by force | `OOMKilled` in `docker inspect` |

### Step 7: Make sure everything is right

```bash
./check.sh
```

## 4. Summary

- Always ask in the same order: exit code, logs, inspect.
- An empty log together with exit code 137 usually means that the memory wasn't enough.
- Exit code 0 isn't an error. Check the restart setting.
- To look into the image, start a new container with `--entrypoint`.
- You can fix most of this in the `docker run` command, without changing the image.

### The answer to the question

*If a container restarts repeatedly after being run, how would you identify the root cause without modifying the Dockerfile?*

"First I look at docker ps -a for the exit code, then at docker logs for the last output, then at docker inspect for the state. The exit code tells me where to look. 1 is usually the application, for example a missing setting. 127 is a wrong command. 137 with OOMKilled true is memory, and then the logs are often empty. 0 means that nothing failed, so the restart policy is wrong. If I need to look around, I start a shell in the same image with --entrypoint."

### Check that you understood

<details><summary>A container restarts, and its log is empty. What do you check next?</summary>

`docker inspect`, especially the exit code and `OOMKilled`. It was probably ended for using too much memory.

</details>

<details><summary>A backup job runs perfectly but starts again and again. What's wrong?</summary>

It has `--restart=always`. A job that has an end should use `on-failure`, or no restart at all.

</details>

## 5. Practice (optional)

Here's a fifth patient. Start it, find out the exit code and the reason:

```bash
docker run -d --name lab09-patient5 --restart=on-failure:3 alpine:3 sh -c "cat /etc/app/settings.conf"
```

<details><summary>Show the solution</summary>

```bash
docker ps -a --filter name=lab09-patient5 --format '{{.Status}}'
```

```bash
docker logs --tail 1 lab09-patient5
```

You'll see:

```text
cat: can't open '/etc/app/settings.conf': No such file or directory
```

The exit code is 1, so the program itself had an error: a settings file is missing. `on-failure:3` means that Docker gives up after three tries.

</details>

### Clean up

```bash
../cleanup.sh 09
```

**Next:** In Lab 10 you'll make a very big image very small.
