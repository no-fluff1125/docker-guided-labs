# Lab 10: Shrinking a Python image

**The question this lab answers:** You want to reduce the image size of a Python application container that currently uses the python:3.11 base image. What steps would you take to optimize the image?

**The short answer:** Start from a smaller base image, build in two stages, and keep out everything the app doesn't need. In this lesson, an image shrinks from about 1.8 GB to less than 300 MB.

## 1. Example

An **image** is a finished package with your app inside. But there's more in it than your app: a small Linux system, Python, libraries and tools. All of that comes from the **base image**, the one named in the `FROM` line of the Dockerfile.

Why does the size matter?

- Big images take longer to download, so every start on a new server is slower.
- Storage costs money, and every version is stored.
- Every extra program can have security holes.

Think of packing for a weekend trip. The full `python:3.11` image is like taking your whole toolbox, your winter clothes and your bookshelf. The app needs none of it. In this lesson you'll pack again, step by step. Twice, something important will be missing, and you'll learn how to notice that and what to do.

One more word: an image is made of **layers**. Each line in the Dockerfile adds one on top of the others, like the floors of a building.

## 2. Do it together

### Step 1: Go to the lab folder

```bash
cd ~/docker-labs/10-shrink-python-image
```

### Step 2: Make it realistic

Real projects contain a lot of clutter. This script adds some to the folder `app`:

```bash
./setup.sh
```

You'll see:

```text
Ready. The app folder is now ...
```

### Step 3: Look at the starting point

```bash
cat app/Dockerfile
```

You'll see:

```text
FROM python:3.11
WORKDIR /app
COPY . .
RUN pip install -r requirements.txt
CMD ["gunicorn", "--bind", "0.0.0.0:8000", "app:app"]
```

- `COPY . .` copies **everything** in the folder into the image.
- `pip install -r requirements.txt` installs the Python libraries that are listed in that file.
- `CMD` starts the app with `gunicorn`, a web server for Python.

Build it and look at the size. The first build has to download a lot, so it can take a few minutes:

```bash
docker build -q -t lab10-app:before app
```

```bash
docker images lab10-app:before --format '{{.Repository}}:{{.Tag}}  {{.Size}}'
```

You'll see a size of more than 1 GB, for example `1.76GB`. The app itself has only about ten lines of code!

(Your number can be a bit different. Docker versions don't all count in the same way.)

### Step 4: Find out what's so big

`docker history` shows every layer and its size:

```bash
docker history lab10-app:before --format '{{.Size}}  {{.CreatedBy}}' | cut -c1-90
```

The biggest layers aren't yours. They come from the base image `python:3.11`, which contains compilers and many other tools.

### Step 5: Use a smaller base image

There's a slim version, `python:3.11-slim`. It has Python, but not the tools:

```bash
nano app/Dockerfile
```

Change only the first line:

```dockerfile
FROM python:3.11-slim
WORKDIR /app
COPY . .
RUN pip install -r requirements.txt
CMD ["gunicorn", "--bind", "0.0.0.0:8000", "app:app"]
```

```bash
docker build -t lab10-app app
```

You'll see, somewhere in a long message:

```text
... Error: pg_config executable not found.
```

It doesn't work. Don't worry, this happens to nearly everyone.

## 3. Fix a common problem

### Step 6: Understand the error

The app uses a library called `psycopg2` to talk to a Postgres database. This library isn't ready-made. `pip` has to **compile** it, which means turning its source code into a program. For that, it needs a compiler and some extra files. The big image has them, and the slim one doesn't.

You could install the compiler in the slim image. But then it would be in the final image again, although you only need it for one minute.

### Step 7: Build in two stages

The solution is called a **multi-stage build**. You use two images in one Dockerfile:

1. The **first stage** is the workshop. It has the compiler, and builds the libraries.
2. The **second stage** is the shipment. It starts clean, and takes over only the finished libraries.

Docker throws the workshop away at the end.

```bash
nano app/Dockerfile
```

Replace everything with this:

```dockerfile
# Stage 1: the workshop
FROM python:3.11-slim AS build
RUN apt-get update \
 && apt-get install -y --no-install-recommends gcc libc6-dev libpq-dev
RUN python -m venv /venv
COPY requirements.txt .
RUN /venv/bin/pip install --no-cache-dir -r requirements.txt

# Stage 2: the shipment
FROM python:3.11-slim
COPY --from=build /venv /venv
WORKDIR /app
COPY . .
CMD ["/venv/bin/gunicorn", "--bind", "0.0.0.0:8000", "app:app"]
```

| Line | What it does |
|---|---|
| `FROM ... AS build` | Starts the first stage and calls it `build` |
| `apt-get install ... gcc libpq-dev` | Installs the compiler and the Postgres files. `apt-get` is the installer of this Linux |
| `python -m venv /venv` | Makes a folder that will hold all the libraries together |
| `--no-cache-dir` | Tells `pip` not to keep its downloads |
| Second `FROM` | Starts again with a clean image |
| `COPY --from=build /venv /venv` | Takes only that one folder from the workshop |

```bash
docker build -q -t lab10-app app
```

This time it builds. Now start it:

```bash
docker run --rm lab10-app
```

You'll see, near the end:

```text
ImportError: libpq.so.5: cannot open shared object file: No such file or directory
```

### Step 8: Understand the second error

The library is compiled now, but while it *runs*, it needs another small file from Postgres, `libpq.so.5`. In the workshop it was there. In the shipment it's missing.

This is important: **a build without errors doesn't mean that the app works.** Always start it once.

You don't need the big package `libpq-dev` in the second stage. The small one, `libpq5`, is enough. You'll add it in the next step, together with two other improvements.

### Step 9: Keep the clutter out

`COPY . .` still copies everything, including the clutter from step 2. Make a file called `.dockerignore`. Docker leaves out whatever is listed in it:

```bash
nano app/.dockerignore
```

```text
.git
venv
tests
__pycache__
```

- `.git` is the history of the project.
- `venv` holds libraries for the programmer's own computer.
- `tests` and `__pycache__` aren't needed to run the app.

### Step 10: Write the final Dockerfile

```bash
nano app/Dockerfile
```

Only the second stage changes:

```dockerfile
# Stage 1: the workshop
FROM python:3.11-slim AS build
RUN apt-get update \
 && apt-get install -y --no-install-recommends gcc libc6-dev libpq-dev
RUN python -m venv /venv
COPY requirements.txt .
RUN /venv/bin/pip install --no-cache-dir -r requirements.txt

# Stage 2: the shipment
FROM python:3.11-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends libpq5 \
 && rm -rf /var/lib/apt/lists/*
RUN useradd --uid 10001 app
COPY --from=build /venv /venv
WORKDIR /app
COPY . .
USER app
CMD ["/venv/bin/gunicorn", "--bind", "0.0.0.0:8000", "app:app"]
```

- `libpq5` is the small file that was missing.
- `rm -rf /var/lib/apt/lists/*` deletes the installer's lists, about 20 MB. It has to be in the **same** `RUN` line. Deleting something in a later line doesn't make the image smaller, because the earlier layer still contains it.
- `useradd` and `USER app` make sure that the app doesn't run as root. You know that from Lab 7.

### Step 11: Test it and compare

```bash
docker build -q -t lab10-app app
```

```bash
docker run -d --name lab10-web -p 127.0.0.1:8010:8000 lab10-app
```

```bash
curl -s http://127.0.0.1:8010/
```

You'll see:

```text
{"database_driver":"2.9.10 ...","status":"ok"}
```

It works. Now the moment of truth:

```bash
docker images lab10-app --format '{{.Tag}}  {{.Size}}'
```

You'll see the two sizes. In our test, `before` had 1.76 GB and `latest` had 242 MB. That's about **seven times smaller**, with the same app inside.

### Step 12: See why later builds are fast

Change the app a little, and build again:

```bash
echo "# a small change" >> app/app.py; docker build --progress=plain -t lab10-app app 2>&1 | grep -c CACHED
```

It takes only a moment, and the number shows how many steps Docker could skip. It installed no libraries again. That's because `requirements.txt` is copied **before** the rest of the code. Docker repeats a step only if something before it has changed.

### Step 13: Make sure everything is right

```bash
./check.sh
```

## 4. Summary

In this order, from most to least effect:

1. **Use a slim base image.** This saves the most by far.
2. **Build in two stages**, so the compiler stays out.
3. **Write a `.dockerignore`**, so the clutter stays out.
4. **Clean up in the same `RUN` line**, and use `--no-cache-dir`.
5. **Copy `requirements.txt` first.** That doesn't save space, but it saves time.

And always start the app once to see if it still works.

### The answer to the question

*You want to reduce the image size of a Python application container that currently uses the python:3.11 base image. What steps would you take?*

"First I measure with docker images and docker history. Then I switch from python:3.11 to python:3.11-slim. If a library has to be compiled, I use a multi-stage build: I compile in the first stage and copy only the finished libraries into a clean slim stage. There I install only what's needed at runtime, such as libpq5. I add a .dockerignore, use --no-cache-dir, and clean up in the same RUN line. I copy requirements.txt before the code, so later builds are fast. Then I start the app, because a missing library shows up only when it runs."

### Check that you understood

<details><summary>Why is the compiler not in the final image, although you installed it?</summary>

You installed it in the first stage. The final image starts from a clean base and takes over only the folder `/venv`.

</details>

<details><summary>You delete a large file in a later <code>RUN</code> line. Does the image get smaller?</summary>

No. The file is still in the earlier layer. Delete it in the same line that created it.

</details>

## 5. Practice (optional)

Show that your clutter really isn't in the image any more. Look for the folders `venv` and `.git` in `/app`.

<details><summary>Show the solution</summary>

```bash
docker run --rm lab10-app ls -a /app
```

You'll see:

```text
Dockerfile
app.py
requirements.txt
```

Neither `venv` nor `.git` is there. You could add `Dockerfile` and `.dockerignore` to the list as well, because the app doesn't need them.

</details>

### Clean up

```bash
../cleanup.sh 10
```

**Next:** Lab 11 is about containers that use too much memory.
