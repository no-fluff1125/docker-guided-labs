# Lab 2: Deleting an image that's in use

**The question this lab answers:** If you remove a Docker image that was used to create a running container, what happens to the container?

**The short answer:** The container keeps running. Docker protects the image's data, and if you force it, only the image's *name* disappears. That still causes trouble later, and you'll see why.

## 1. Example

Sooner or later, a server runs out of disk space, and somebody starts deleting images. Then comes the worried question: "Did I just break the website?"

To answer it, you need to know one thing. An **image** is a finished package with a program inside, and a **container** is a running copy of it. An image has two parts:

- **The data:** the files. Docker gives them a long number, the **image ID**.
- **The name:** a label that points to the data, such as `lab02-app:1`. Another word for it is **tag**.

It's like a jar with a label on it. You can pull the label off, and the jar is still full. This lesson is about the difference between the label and the jar.

## 2. Do it together

### Step 1: Go to the lab folder

```bash
cd ~/docker-labs/02-delete-image-in-use
```

### Step 2: Build an image

```bash
docker build -t lab02-app:1 .
```

- `docker build` makes an image from the file called `Dockerfile` in this folder.
- `-t lab02-app:1` gives it a name. The part after the colon is the version.
- The dot means "use the files in this folder".

### Step 3: Start a container from it

```bash
docker run -d --name lab02-web lab02-app:1
```

`-d` runs it in the background, and `--name` gives the container a name. Check that it's running:

```bash
docker ps --filter name=lab02 --format '{{.Names}}  {{.Image}}  {{.Status}}'
```

You'll see:

```text
lab02-web  lab02-app:1  Up ...
```

### Step 4: Try to delete the image

```bash
docker rmi lab02-app:1
```

You'll see:

```text
Error response from daemon: conflict: unable to delete lab02-app:1 (must be forced) - container ... is using its referenced image ...
```

**Docker refuses.** The container needs this image, so Docker protects it. This error is good news.

### Step 5: Force it

The message says "must be forced". That's what `-f` does:

```bash
docker rmi -f lab02-app:1
```

You'll see:

```text
Untagged: lab02-app:1
```

Look at the word **Untagged**. Docker didn't delete the data. It only removed the name, the label on the jar. Check the container:

```bash
docker exec lab02-web cat /lab.txt
```

You'll see:

```text
important data for app
```

It's still running, and its files are still there.

### Step 6: Can you delete the data too?

The image has no name now, but you can still point to it by its ID. Save the ID, because you'll need it again:

```bash
IMAGE_ID=$(docker inspect -f '{{.Image}}' lab02-web); echo $IMAGE_ID
```

```bash
docker rmi -f $IMAGE_ID
```

You'll see:

```text
Error response from daemon: conflict: unable to delete ... (cannot be forced) - image is being used by running container ...
```

"Cannot be forced". As long as the container is running, nobody can delete the data, not even with `-f`.

### Step 7: Can you restart the container?

```bash
docker restart -t 0 lab02-web
```

`-t 0` means "don't wait before stopping it".

You'll see:

```text
lab02-web
```

That works too. So the website is safe.

## 3. Fix a common problem

### Step 8: The trouble comes later

Now try to start a **new** container from the image:

```bash
docker run --rm lab02-app:1 cat /lab.txt
```

You'll see:

```text
Unable to find image 'lab02-app:1' locally
docker: Error response from daemon: pull access denied for lab02-app, repository does not exist or may require 'docker login'
```

The name is gone, so Docker thinks it doesn't have the image. It tries to download it from Docker Hub. You never put it there, so that fails.

In real life it looks like this: everything runs fine for weeks. Then someone updates or recreates the container, and suddenly it can't start.

### Step 9: Put the name back

The data is still there. It only needs a new label:

```bash
docker tag $IMAGE_ID lab02-app:1
```

`docker tag` gives a name to an image. The first part says which image, the second part is the name. Try again:

```bash
docker run --rm lab02-app:1 cat /lab.txt
```

You'll see:

```text
important data for app
```

Fixed, without building anything again.

### Step 10: Stopped containers count too

Make a second image, and a container that finishes right away:

```bash
docker build -q -t lab02-old:1 --build-arg NOTE=old .
```

`-q` means quiet, so Docker prints only the image ID. `--build-arg NOTE=old` passes a value to the build, so this image is different from the first one.

```bash
docker run --name lab02-stopped lab02-old:1 true
```

`true` is a tiny program that does nothing and ends. The container has stopped now. Try to delete its image:

```bash
docker rmi lab02-old:1
```

You'll see:

```text
Error response from daemon: conflict: unable to delete lab02-old:1 (must be forced) - container ... is using its referenced image ...
```

A stopped container also protects its image, because you might start it again. Remove the container first, then the image:

```bash
docker rm lab02-stopped
```

```bash
docker rmi lab02-old:1
```

You'll see:

```text
Untagged: lab02-old:1
Deleted: sha256:...
```

This time it says **Deleted**. The data is really gone.

### Step 11: How to free disk space safely

You don't have to delete images one by one. This command removes every image that no container uses:

```text
docker image prune -a
```

You don't need to run it now. It would also remove images you'll use in the next labs, and you'd have to download them again.

### Step 12: Make sure everything is right

```bash
./check.sh
```

## 4. Summary

- An image has data (its ID) and one or more names (tags).
- `docker rmi` refuses to delete an image that a container uses, even if that container has stopped.
- `docker rmi -f` with the name removes only the name. The container keeps running.
- Without the name, you can't start new containers. `docker tag` puts it back.
- `docker image prune -a` is the safe way to free disk space.

### The answer to the question

*If you remove a Docker image that was used to create a running container, what happens to the container?*

"Nothing happens to the container. Docker refuses to delete an image that a container uses. If I force it by name, only the tag is removed. The data stays, and the container keeps running and can be restarted. The problem comes later: I can't create a new container from that name, so the next deployment fails unless the image is in a registry."

### Check that you understood

<details><summary>Docker says "Untagged". Is the image's data gone?</summary>

No. Only the name was removed. If the data were gone, Docker would say "Deleted".

</details>

<details><summary>Why can a stopped container keep an image from being deleted?</summary>

You could start that container again, and then it would need the image.

</details>

## 5. Practice (optional)

One image can have several names. Give `lab02-app:1` a second name, `lab02-app:stable`. Then remove the first name. Is the image still there?

<details><summary>Show the solution</summary>

```bash
docker tag lab02-app:1 lab02-app:stable
```

```bash
docker rmi lab02-app:1
```

```bash
docker run --rm lab02-app:stable cat /lab.txt
```

You'll see:

```text
important data for app
```

The image stays as long as it has at least one name. This time Docker didn't even need `-f`, because the image kept its other name.

</details>

### Clean up

```bash
../cleanup.sh 02
```

**Next:** In Lab 3 you'll learn two ways to put files into an image, and why one of them can surprise you.
