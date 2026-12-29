# Lab 3: COPY vs ADD

**The question this lab answers:** What's the difference between the COPY and ADD commands in a Dockerfile, and when should you prefer one over the other?

**The short answer:** Both put files into an image. `COPY` does only that. `ADD` can also unpack archives and download files. Use `COPY` unless you really want one of those extras.

## 1. Example

An **image** is a finished package with a program inside. You make one with a **Dockerfile**, a text file with the steps for building it. One step you'll need in almost every Dockerfile is putting your own files into the image. There are two instructions for that, `COPY` and `ADD`.

Think of two people helping you move house:

- **COPY** carries your boxes into the new house and puts them down. That's all.
- **ADD** carries them too, but sometimes opens a box and unpacks it without asking. It also goes shopping if you give it a web address.

The second helper sounds more useful. But if you wanted that box to stay closed, you have a problem. In this lesson you'll see exactly when `ADD` does what, and you'll repair a program that broke because of it.

One more word: an **archive** is a file that contains other files, like a zip file. On Linux they often end in `.tar.gz`.

## 2. Do it together

### Step 1: Go to the lab folder

```bash
cd ~/docker-labs/03-copy-vs-add
```

### Step 2: Start the practice download server

You'll download a file later. This script starts a tiny web server for it, on your own server:

```bash
./setup.sh
```

You'll see:

```text
Ready. The download server runs at http://127.0.0.1:8003
```

`127.0.0.1` is the address a computer uses for itself.

### Step 3: COPY an archive

```bash
cat experiment/Dockerfile.copy
```

You'll see:

```text
FROM alpine:3
COPY bundle.tar.gz /files/
CMD ["find", "/files", "-type", "f"]
```

- `FROM alpine:3` starts from Alpine, a very small Linux.
- `COPY bundle.tar.gz /files/` puts the archive into the folder `/files` in the image.
- `CMD` says what to run when a container starts. Here, `find` lists all files in `/files`.

Build it and run it:

```bash
docker build -q -t lab03-copy -f experiment/Dockerfile.copy experiment
```

- `-q` means quiet. Docker prints only the ID of the finished image.
- `-t lab03-copy` gives the image a name.
- `-f` says which Dockerfile to use, because this one doesn't have the standard name.
- `experiment` at the end is the folder with the files for the build.

```bash
docker run --rm lab03-copy
```

You'll see:

```text
/files/bundle.tar.gz
```

The archive is there, still packed. `COPY` copied it, nothing more.

### Step 4: ADD the same archive

The second Dockerfile is the same, except that it says `ADD` instead of `COPY`:

```bash
docker build -q -t lab03-add -f experiment/Dockerfile.add experiment
```

```bash
docker run --rm lab03-add
```

You'll see:

```text
/files/notes/notes.txt
```

The archive is gone. **`ADD` unpacked it**, and only the contents are left. Nobody asked for that, and Docker doesn't tell you.

### Step 5: ADD from a web address

`ADD` can also download. This Dockerfile says `ADD http://127.0.0.1:8003/tool.tar.gz /files/`:

```bash
docker build -q -t lab03-url -f experiment/Dockerfile.url experiment
```

```bash
docker run --rm lab03-url
```

You'll see:

```text
/files/tool.tar.gz
```

It downloaded the file, but this time it did **not** unpack it. So `ADD` unpacks an archive from your folder, but not one from the internet. That's hard to remember, and it's the main reason why most people prefer `COPY`.

### Step 6: ADD with a checksum

When you download something, how do you know that it's really the file you wanted? Someone could have replaced it. The answer is a **checksum**, a long number calculated from the contents of a file. If even one letter changes, the number is completely different. It works like a fingerprint.

`ADD` can compare it for you. The checksum in this Dockerfile is wrong on purpose:

```bash
docker build -t lab03-checksum -f experiment/Dockerfile.checksum experiment
```

You'll see, near the end:

```text
ERROR: failed to build: failed to solve: digest mismatch ...
```

"Digest" is another word for checksum. The build stopped, because the file wasn't the expected one. That's a very useful extra.

### What you know now

| | A normal file | An archive from your folder | A web address |
|---|---|---|---|
| `COPY` | Copies it | Copies it, still packed | Not possible |
| `ADD` | Copies it | **Unpacks it** | Downloads it, still packed. Can compare a checksum |

## 3. Fix a common problem

### Step 7: See the problem

A teammate wrote a program that checks last night's backup. It needs two things: the backup, still packed, and a small tool called `restore.sh`. Look at the Dockerfile:

```bash
cat Dockerfile
```

You'll see:

```text
FROM alpine:3
WORKDIR /app
ADD app.sh .
ADD backup.tar.gz /backups/
ADD http://127.0.0.1:8003/tool.tar.gz /tools/
CMD ["sh", "/app/app.sh"]
```

`WORKDIR /app` means "work in the folder `/app` from here on". The rest is `ADD` everywhere. Build it and run it:

```bash
docker build -q -t lab03-app .
```

```bash
docker run --rm lab03-app
```

You'll see:

```text
ERROR: /backups/backup.tar.gz is missing
ERROR: /tools/restore.sh is missing
```

The build worked, but the program fails. You already know why:

- `ADD` unpacked the backup, so the file `backup.tar.gz` isn't there any more.
- `ADD` didn't unpack the downloaded tool, so `restore.sh` is still inside its archive.

### Step 8: Get the checksum of the tool

You'll fix the download first. The makers of a tool usually publish its checksum next to it. Get it:

```bash
curl -s http://127.0.0.1:8003/tool.tar.gz.sha256
```

You'll see:

```text
0bb303958796259f39d4193248ff34115a3387a1c0811929ae506559f00cfaa5 tool.tar.gz
```

### Step 9: Repair the Dockerfile

```bash
nano Dockerfile
```

Change it so that it looks like this. You can copy the long number from here. In `nano`, **Ctrl+K** deletes a line, **Ctrl+O** and **Enter** saves, and **Ctrl+X** closes the editor:

```dockerfile
FROM alpine:3
WORKDIR /app
COPY app.sh .
COPY backup.tar.gz /backups/
ADD --unpack=true --checksum=sha256:0bb303958796259f39d4193248ff34115a3387a1c0811929ae506559f00cfaa5 http://127.0.0.1:8003/tool.tar.gz /tools/
CMD ["sh", "/app/app.sh"]
```

This is what changed:

| Line | Why |
|---|---|
| `COPY app.sh .` | It's an ordinary file, so the simple instruction is enough |
| `COPY backup.tar.gz /backups/` | The backup must stay packed |
| `ADD ... tool.tar.gz /tools/` | Here you want the extras. `--checksum` makes sure it's the right file, and `--unpack=true` says clearly that you want it unpacked |

### Step 10: Build again and test

```bash
docker build -q -t lab03-app .
```

```bash
docker run --rm lab03-app
```

You'll see:

```text
backup found
restore tool 1.4: the backup is valid
```

Both problems are fixed.

If the build says that it doesn't know `--unpack`, your Docker is too old for it. Use these two lines instead of the `ADD` line:

```dockerfile
ADD --checksum=sha256:0bb303958796259f39d4193248ff34115a3387a1c0811929ae506559f00cfaa5 http://127.0.0.1:8003/tool.tar.gz /tmp/tool.tar.gz
RUN mkdir /tools && tar -xzf /tmp/tool.tar.gz -C /tools && rm /tmp/tool.tar.gz
```

### Step 11: Make sure everything is right

```bash
./check.sh
```

## 4. Summary

- `COPY` puts files into the image and changes nothing. Use it by default.
- `ADD` unpacks archives from your folder, without asking.
- `ADD` can download from a web address, but doesn't unpack that file unless you say `--unpack=true`.
- When you download something, always use `--checksum`.

### The answer to the question

*What's the difference between the COPY and ADD commands in a Dockerfile, and when should you prefer one over the other?*

"Both put files into the image. COPY only copies files. ADD can do more: it unpacks local archives automatically, and it can download from a URL. That can surprise you, because a local archive is unpacked but a downloaded one isn't. So I use COPY by default, because it's predictable. I use ADD when I need an extra, mostly for downloads, and then always with a checksum."

### Check that you understood

<details><summary>You want a <code>.tar.gz</code> file to stay packed inside the image. Which instruction do you use?</summary>

`COPY`. `ADD` would unpack it.

</details>

<details><summary>What happens if a downloaded file has changed, and you used <code>--checksum</code>?</summary>

The build stops with an error, so the wrong file never gets into your image.

</details>

## 5. Practice (optional)

Change one character of the checksum in your `Dockerfile` and build it again. What happens? Then change it back.

<details><summary>Show the solution</summary>

The build stops with "digest mismatch", just like in step 6. After you've put the right number back, it works again.

</details>

### Clean up

```bash
../cleanup.sh 03
```

**Next:** Lab 4 explains how a container knows what to run, and why some containers take ten seconds to stop.
