# Lab 7: Moving to a non-root user

**The question this lab answers:** How can you ensure a container runs as a non-root user and still has the necessary permissions to access volumes and perform tasks?

**The short answer:** Create a user in the Dockerfile and switch to it with `USER`. Then make sure that this user owns the folders it has to write to. The second part is where most people get stuck, so that's what you'll practise.

## 1. Example

On Linux, **root** is the user who may do everything: read every file, delete everything, change every setting. Unless you say otherwise, programs in a container run as root.

That's risky. If an attacker takes over the program, they have root's power inside the container, and it's easier to do damage outside of it too. So the rule is: **give a program only the rights it needs**. A program that saves notes doesn't need to be root.

The difficulty is the files. Every file on Linux belongs to a user. And here's the key to this whole lesson: **Linux doesn't store the user's name, only a number**, the user ID. Root is always number 0. The first normal user on a server is usually 1000. When a program wants to write to a file, Linux compares the numbers.

Think of a locker room. Your key has a number, and it opens only the locker with the same number. Your name doesn't matter.

## 2. Do it together

### Step 1: Go to the lab folder

```bash
cd ~/docker-labs/07-non-root-user
```

### Step 2: Create the old situation

Imagine an app that has been running as root for months. This script starts version 1 three times, so there's some old data:

```bash
./setup.sh
```

You'll see:

```text
running as user 0, 1 notes saved
running as user 0, 2 notes saved
running as user 0, 3 notes saved
```

The app adds one note each time it starts. The notes are in a **named volume** called `lab07-data`, a storage space that Docker manages. It stays when the container is gone.

"User 0" is root. That's what we want to change.

### Step 3: Look at who owns the data

```bash
docker run --rm -v lab07-data:/data alpine:3 ls -ln /data
```

- `-v lab07-data:/data` connects the volume to the folder `/data` in the container.
- `ls -l` lists files with details. The `n` shows the user IDs as numbers.

You'll see:

```text
-rw-r--r-- 1 0 0 ... notes.txt
```

The first `0` after the `1` is the owner: root. The letters `rw-r--r--` mean that the owner may read and write, and everybody else may only read.

### Step 4: Look at the new version

The Dockerfile in this folder is version 2. It doesn't run as root any more:

```bash
cat Dockerfile
```

You'll see:

```text
FROM python:3.11-slim
RUN useradd --uid 10001 app
WORKDIR /app
COPY save.py .
USER app
CMD ["python", "save.py"]
```

- `useradd --uid 10001 app` creates a user called `app` with the number 10001. A high number makes it unlikely that a user on your server has the same one.
- `USER app` means that everything after this line runs as that user.

```bash
docker build -q -t lab07-app:2 .
```

### Step 5: Run it with the old data

```bash
docker run --rm -v lab07-data:/data lab07-app:2
```

You'll see, at the end:

```text
PermissionError: [Errno 13] Permission denied: '/data/notes.txt'
```

This is the moment when many people give up and go back to root. But you know the reason: the file belongs to user 0, and the app is now user 10001. The key doesn't fit the locker.

## 3. Fix a common problem

You'll fix three situations: a new volume, the old volume, and a folder on your server. Each one needs something different.

### Step 6: Prepare the folder in the image

First, a brand-new volume. When Docker creates an empty volume, it copies the owner of the folder from the image. So the image needs a folder `/data` that belongs to `app`:

```bash
nano Dockerfile
```

Change the `RUN` line, so that the file looks like this. A `\` at the end means that the command continues on the next line:

```dockerfile
FROM python:3.11-slim
RUN useradd --uid 10001 app \
 && mkdir /data \
 && chown app:app /data
WORKDIR /app
COPY save.py .
USER app
CMD ["python", "save.py"]
```

- `mkdir /data` creates the folder.
- `chown app:app /data` makes `app` its owner. The name stands for "change owner".

These steps have to come before `USER app`, because only root may change owners.

```bash
docker build -q -t lab07-app:2 .
```

```bash
docker run --rm -v lab07-new:/data lab07-app:2
```

You'll see:

```text
running as user 10001, 1 notes saved
```

A new volume now works without any extra steps, and the app isn't root.

### Step 7: Repair the old volume

The old volume already has files, and Docker doesn't touch those. You have to change their owner once. A small container can do that for you. It runs as root, but only for this one command:

```bash
docker run --rm --user 0 -v lab07-data:/data lab07-app:2 chown -R 10001:10001 /data
```

- `--user 0` runs this one container as root.
- `chown -R 10001:10001 /data` changes the owner of the folder and of everything in it.

Now version 2 works with the old data:

```bash
docker run --rm -v lab07-data:/data lab07-app:2
```

You'll see:

```text
running as user 10001, 4 notes saved
```

Four notes: the three old ones and a new one. Nothing was lost.

### Step 8: Use a folder from your server

Sometimes the data is in an ordinary folder on your server. The setup script made one called `hostdata`. It belongs to you:

```bash
ls -ln hostdata; id -u
```

You'll see your own user ID twice: as the owner of the file, and on the last line. Try the script that runs the app with this folder:

```bash
./run-host.sh
```

You'll see, at the end:

```text
PermissionError: [Errno 13] Permission denied: '/data/notes.txt'
```

It's the same problem with different numbers. The folder belongs to you, and the app is 10001. Docker never changes the owner of your own folders, and you wouldn't want it to. So do it the other way round: run the app with **your** number.

```bash
nano run-host.sh
```

Add `--user "$(id -u):$(id -g)"` to the last line:

```sh
#!/usr/bin/env bash
# Runs the app with the folder ./hostdata from this server.
cd "$(dirname "$0")" || exit 1
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD/hostdata:/data" lab07-app:2
```

`id -u` is your user ID, and `id -g` is the ID of your group.

```bash
./run-host.sh
```

You'll see:

```text
running as user ..., 2 notes saved
```

The number is yours, not 0. The new files belong to you as well, so you can edit and delete them without `sudo`.

### Step 9: The fix you shouldn't use

On the internet, you'll often read `chmod 777`. It allows **everyone** to read, write and delete. The error goes away, but now every user and every program on the server can change your data. It's like leaving all lockers open because one key didn't fit.

### Step 10: Make sure everything is right

```bash
./check.sh
```

## 4. Summary

- Programs in a container run as root unless you change it. Use `USER` in the Dockerfile.
- Linux compares user **numbers**, not names.
- **New volume:** create the folder in the image and give it to your user.
- **Old volume:** change the owner once, with a short root container.
- **Folder on the server:** run the container with the folder owner's number.
- Don't use `chmod 777`.

### The answer to the question

*How can you ensure a container runs as a non-root user and still has the necessary permissions to access volumes and perform tasks?*

"I create a user with a fixed ID in the Dockerfile, give it the folders it needs, and switch to it with USER. For volumes, only the user ID counts. A new named volume copies the owner from the image, so I prepare the folder there. For an existing volume, I change the owner once with chown. For a bind mount, I run the container with the ID of the folder's owner, using --user. I don't use chmod 777."

### Check that you understood

<details><summary>Your app works with a new volume but not with the old one. Why?</summary>

The old volume's files still belong to the old user, usually root. A new volume copies the right owner from the image.

</details>

<details><summary>A user is called <code>app</code> in the container and <code>maria</code> on the server, and both have the number 1000. Can <code>app</code> write to Maria's files?</summary>

Yes. Linux compares only the numbers.

</details>

## 5. Practice (optional)

Show that the app in version 2 really can't do root's work. Try to create a file in `/etc` with it.

<details><summary>Show the solution</summary>

```bash
docker run --rm lab07-app:2 touch /etc/test
```

You'll see:

```text
touch: cannot touch '/etc/test': Permission denied
```

That's the protection you wanted. An attacker who takes over the app can't change the system files either.

</details>

### Clean up

```bash
../cleanup.sh 07
```

**Next:** In Lab 8 you'll connect several containers and keep the database private.
