# Lab 6: The disappearing files

**The question this lab answers:** What happens when you bind mount a host directory into a container where the directory already exists with data? Will the container's files persist?

**The short answer:** The folder from your server covers the container's folder. The container's files are hidden, not deleted. Take the mount away, and they're back.

## 1. Example

A container has its own files, which come from its image. When you delete the container, everything it changed is gone. So if you want to keep data, you store it outside the container and connect it. That's called **mounting**.

There are two kinds:

- A **bind mount** connects a folder from your server. You choose the folder.
- A **named volume** is a storage space that Docker manages for you. You only choose its name.

A few more words you'll see often: the server that runs Docker is called the **host**, and to **persist** means to stay, even when the container is gone.

Now imagine a table with papers on it, and you put a tablecloth over them. You can't see the papers any more, but they're still there. Take the cloth away, and nothing is missing. That's exactly what a bind mount does to files that were already in the container.

## 2. Do it together

### Step 1: Go to the lab folder

```bash
cd ~/docker-labs/06-disappearing-files
```

### Step 2: Build an image that has files in it

```bash
cat Dockerfile
```

You'll see:

```text
FROM alpine:3
ARG VERSION=1
RUN mkdir /site \
 && echo "page from image version $VERSION" > /site/index.html \
 && echo "this file exists only in the image" > /site/extra.txt
```

The image gets a folder `/site` with two files, `index.html` and `extra.txt`. `ARG VERSION=1` is a value you can change when you build. The `CMD` at the end lists every file in `/site` and what's in it.

Build version 1, and then version 2, which you'll need later:

```bash
docker build -q -t lab06-site:1 .
```

```bash
docker build -q -t lab06-site:2 --build-arg VERSION=2 .
```

### Step 3: Run it without a mount

```bash
docker run --rm lab06-site:1
```

You'll see:

```text
extra.txt:this file exists only in the image
index.html:page from image version 1
```

Before each colon is the file name, and after it the text in that file. So far, you see the image's own two files.

### Step 4: Mount a folder that has files

The folder `hostdir` on your server has one file:

```bash
cat hostdir/index.html
```

You'll see:

```text
page from your server
```

Connect this folder to `/site`:

```bash
docker run --rm -v "$PWD/hostdir:/site" lab06-site:1
```

- `-v` makes the mount. Before the colon is the folder on your server, after it the folder in the container.
- `$PWD` means "the folder I'm in". Docker needs the full path.

You'll see:

```text
index.html:page from your server
```

Two things happened. `index.html` is now the one from your server, and `extra.txt` has disappeared. **The files aren't mixed.** Your server's folder covers the whole `/site` folder.

### Step 5: Are the image's files lost?

Run it again without the mount:

```bash
docker run --rm lab06-site:1
```

You'll see:

```text
extra.txt:this file exists only in the image
index.html:page from image version 1
```

Everything is back. The files were hidden, not deleted.

### Step 6: Mount an empty folder

```bash
mkdir -p emptydir
```

```bash
docker run --rm -v "$PWD/emptydir:/site" lab06-site:1
```

You'll see:

```text
(the folder is empty)
```

An empty tablecloth covers the papers too. If your app suddenly has no files at all, this is often the reason.

### Step 7: Use a named volume

Here, there's a name before the colon instead of a path. That's how Docker knows that you mean a named volume. It creates the volume if it doesn't exist yet:

```bash
docker run --rm -v lab06-data:/site lab06-site:1
```

You'll see:

```text
extra.txt:this file exists only in the image
index.html:page from image version 1
```

The volume was empty, but this time you see the image's files. **Named volumes are special:** if the volume is empty, Docker first copies the image's files into it. It never does that for a bind mount.

### Step 8: Upgrade the image, keep the volume

Now start version 2 with the same volume:

```bash
docker run --rm -v lab06-data:/site lab06-site:2
```

You'll see:

```text
extra.txt:this file exists only in the image
index.html:page from image version 1
```

It still says **version 1**! The volume isn't empty any more, so Docker didn't copy anything, and the old files cover the new ones. If you ever hear "I installed the new version, but nothing changed", think of this.

### Step 9: What if you mistype the folder name?

```bash
docker run --rm -v "$PWD/hostdri:/site" lab06-site:1
```

You'll see:

```text
(the folder is empty)
```

There's no folder `hostdri`. It should have been `hostdir`. Docker didn't complain. It created an empty folder with the wrong name and used that one. There's a safer way to write it:

```bash
docker run --rm --mount type=bind,src="$PWD/hostdri2",dst=/site lab06-site:1
```

You'll see:

```text
docker: Error response from daemon: invalid mount config for type "bind": bind source path does not exist: ...
```

`--mount` does the same as `-v`, but gives you an error if the folder doesn't exist. It's a good habit for scripts. Remove the folder that Docker created by accident:

```bash
rmdir hostdri
```

### What you know now

| You mount | The container sees |
|---|---|
| A folder from the server with files | Only the server's files |
| An empty folder from the server | Nothing |
| An empty named volume | The image's files, copied into the volume |
| A named volume that already has files | Only the files in the volume |

## 3. Fix a common problem

### Step 10: See the problem

This happens to almost every developer. The project is in the folder `dev`. Its image works:

```bash
docker build -q -t lab06-dev dev && docker run --rm lab06-dev
```

You'll see:

```text
hello developer, the library works
```

But the developer wants to edit the code without building the image again each time. So they mount the source code, using this Compose file:

```bash
cat dev/compose.yaml
```

You'll see:

```text
name: lab06-dev
services:
  app:
    build: .
    image: lab06-dev
    volumes:
      - ./app:/app
```

**Docker Compose** starts containers from a file instead of long commands. The line `./app:/app` is a bind mount, just like `-v`. Try it:

```bash
docker compose -f dev/compose.yaml run --rm app
```

You'll see, at the end:

```text
ModuleNotFoundError: No module named 'greetings'
```

The app can't find its library any more.

### Step 11: Understand it

When the image was built, the library was put into the folder `/app/vendor`. But the mount covers all of `/app`, and that includes `/app/vendor`. The developer's own folder has no `vendor` in it, so the library is hidden.

### Step 12: Repair it

You need the mount for the source code, but not for `vendor`. The trick is to put a volume on top of just that one folder:

```bash
nano dev/compose.yaml
```

Add the last line, so that the file looks like this:

```yaml
name: lab06-dev

services:
  app:
    build: .
    image: lab06-dev
    volumes:
      - ./app:/app
      - /app/vendor
```

A line with only one path creates a new, empty volume there. You know from step 7 what Docker does with an empty volume: it copies the image's files into it. So the library is visible again.

```bash
docker compose -f dev/compose.yaml run --rm app
```

You'll see:

```text
hello developer, the library works
```

JavaScript developers know this as the "node_modules problem". The solution is the same.

### Step 13: Make sure everything is right

```bash
./check.sh
```

## 4. Summary

- A bind mount covers the container's folder completely. Files aren't mixed.
- The covered files are hidden, not deleted.
- An empty named volume is filled with the image's files first. A bind mount never is.
- After an upgrade, an old volume still has the old files.
- `-v` silently creates a missing folder. `--mount` gives an error.

### The answer to the question

*What happens when you bind mount a host directory into a container where the directory already exists with data? Will the container's files persist?*

"The host directory wins. The container sees only the host's files. The image's files in that directory are hidden but not deleted, and they're back when I start the container without the mount. Anything the container writes there goes to the host. A named volume is different: if it's empty, Docker first copies the image's files into it."

### Check that you understood

<details><summary>You mount an empty folder from your server over a folder with 100 files. How many files does the container see?</summary>

None. The empty folder covers all of them.

</details>

<details><summary>You install a new version of an image, but the website still looks old. What could be the reason?</summary>

The files are in a named volume from the old version, and they cover the new ones.

</details>

## 5. Practice (optional)

Make the volume from step 8 show the page of version 2. You're allowed to delete the old data.

<details><summary>Show the solution</summary>

Delete the volume. The next start creates a new, empty one, and Docker fills it from version 2:

```bash
docker volume rm lab06-data
```

```bash
docker run --rm -v lab06-data:/site lab06-site:2
```

You'll see:

```text
index.html:page from image version 2
```

Be careful with this in real life. Deleting a volume deletes the data in it.

</details>

### Clean up

```bash
../cleanup.sh 06
```

**Next:** Lab 7 is about who may read and write those files.
