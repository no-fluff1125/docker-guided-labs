# Lab 5: One image, three environments

**The question this lab answers:** Can environment variables defined in a Dockerfile be overridden at runtime? How would you do it?

**The short answer:** Yes. This lesson shows you how, one step at a time. You don't need to know anything about environment variables yet. Type each command in your terminal, then compare what you get with what's shown here.

## 1. Example

Imagine a small website. The same website runs in three places:

- **Development**, where programmers try things out
- **Staging**, a rehearsal copy where the team tests before customers see anything
- **Production**, the real one that customers use

The website is the same everywhere. Only a few settings are different. For example, development writes down a lot of detail to help find mistakes, and production writes down only warnings.

You could build a separate package for each place. But then you'd have three packages to look after, and the one you tested isn't the one your customers get.

**The better way is to build one package and change only the settings when you start it.** That's what you'll do in this lesson.

In Docker, the package is called an **image**. When you start an image, you get a **container**, which is a running copy of it. You can start many containers from the same image. The settings are called **environment variables**. Each one has a name and a value, such as `APP_ENV=production`, and the program inside the container can read it.

## 2. Do it together

### Step 1: Go to the lab folder

```bash
cd ~/docker-labs/05-one-image-three-environments
```

`cd` means "change directory". Every other command in this lesson works only from this folder.

### Step 2: Look at the app

`cat` shows what's in a file:

```bash
cat app.sh
```

You'll see:

```text
#!/bin/sh
cat /app/welcome.txt
echo "environment: $APP_ENV"
echo "log level: $LOG_LEVEL"
```

This is our whole "website". It's tiny, so you can concentrate on Docker.

- Line 1 says that this file is a shell script.
- Line 2 shows a welcome text from the file `/app/welcome.txt`.
- Lines 3 and 4 print two settings. `$APP_ENV` means "put the value of `APP_ENV` here".

### Step 3: Look at the Dockerfile

A Dockerfile is a text file with the steps for making an image. Docker follows it from top to bottom:

```bash
cat Dockerfile
```

You'll see:

```text
FROM alpine:3
ENV APP_ENV=development
ENV LOG_LEVEL=debug
COPY app.sh /app/app.sh
RUN echo "Welcome to the $APP_ENV site" > /app/welcome.txt
CMD ["sh", "/app/app.sh"]
```

| Line | What it does |
|---|---|
| `FROM alpine:3` | Starts from Alpine, a very small Linux |
| `ENV APP_ENV=development` | Creates the setting `APP_ENV` with a default value |
| `ENV LOG_LEVEL=debug` | Creates a second setting. `debug` means "write down everything" |
| `COPY app.sh /app/app.sh` | Copies our script into the image |
| `RUN echo ...` | Runs a command **while the image is being built**. This one writes the welcome text into a file |
| `CMD ["sh", "/app/app.sh"]` | Says what to run **when a container starts** |

### Step 4: Build the image

```bash
docker build -t lab05-app .
```

- `docker build` makes an image from the Dockerfile.
- `-t lab05-app` gives the image a name. The `t` stands for tag.
- The dot at the end means "use the files in this folder". It's easy to forget.

Docker prints some lines for each step in the Dockerfile. When your prompt comes back without an error, the image is ready.

### Step 5: Start a container

```bash
docker run --rm lab05-app
```

- `docker run` starts a container from an image.
- `--rm` removes the container when it finishes, so nothing is left lying around.
- `lab05-app` is the image to use.

You'll see:

```text
Welcome to the development site
environment: development
log level: debug
```

You didn't give any settings, so the app used the defaults from the `ENV` lines.

### Step 6: Change a setting with -e

```bash
docker run --rm -e APP_ENV=production lab05-app
```

The new part is `-e APP_ENV=production`. The `e` stands for environment. It gives this one container its own value.

You'll see:

```text
Welcome to the development site
environment: production
log level: debug
```

The second line now says `production`. **Your value replaced the default from the Dockerfile**, and you didn't have to build anything again.

The first line still says "development". That looks wrong, and you'll fix it in part 3.

### Step 7: Change many settings with a file

With ten settings, you'd have to type `-e` ten times. A file is easier. Here's one:

```bash
cat staging.env
```

You'll see:

```text
APP_ENV=staging
LOG_LEVEL=info
```

There's one setting on each line. Give the whole file to the container with `--env-file`:

```bash
docker run --rm --env-file staging.env lab05-app
```

You'll see:

```text
Welcome to the development site
environment: staging
log level: info
```

Both settings came from the file.

### Step 8: What if you use both?

The file says `staging`. Now you also say `production` with `-e`:

```bash
docker run --rm --env-file staging.env -e APP_ENV=production lab05-app
```

You'll see:

```text
Welcome to the development site
environment: production
log level: info
```

`-e` wins. The log level still comes from the file, because you didn't give another value for it. So this is the order, from strongest to weakest:

1. `-e` on the command line
2. `--env-file`
3. `ENV` in the Dockerfile

An easy way to remember it: whatever you type last, closest to the moment of starting, wins.

## 3. Fix a common problem

### Step 9: Why is the first line stuck?

Whatever you did, the first line said "Welcome to the **development** site". Look at this line in the Dockerfile again:

```dockerfile
RUN echo "Welcome to the $APP_ENV site" > /app/welcome.txt
```

`RUN` works at **build time**, the moment when Docker makes the image. This is what happened, in order:

1. **You built the image.** At that moment, `APP_ENV` was `development`. Docker wrote "Welcome to the development site" into the file and saved it in the image.
2. **You started a container with `-e APP_ENV=production`.** The setting changed, but the text was already in the file. Nobody wrote it again.

The text is now a fixed part of the image. People say it's "baked in". This happens in real projects too. A team sets everything to production, but one value was baked in during the build and never changes.

The fix is to write the text at **runtime**, the moment when the container starts.

### Step 10: Take the line out of the Dockerfile

Open the file in the editor `nano`:

```bash
nano Dockerfile
```

Move to the line that starts with `RUN` using the arrow keys, and press **Ctrl+K** to delete it. Save with **Ctrl+O** and **Enter**, and close with **Ctrl+X**.

The file should now look like this:

```dockerfile
FROM alpine:3
ENV APP_ENV=development
ENV LOG_LEVEL=debug
COPY app.sh /app/app.sh
CMD ["sh", "/app/app.sh"]
```

The `ENV` lines stay. They're still useful as defaults.

### Step 11: Let the app write the text

```bash
nano app.sh
```

Replace line 2, `cat /app/welcome.txt`, with an `echo` line. The file should now look like this:

```sh
#!/bin/sh
echo "Welcome to the $APP_ENV site"
echo "environment: $APP_ENV"
echo "log level: $LOG_LEVEL"
```

This script runs each time a container starts, so `$APP_ENV` always has the current value. Save and close as before.

### Step 12: Build again and test

You changed files that go into the image, so you need a new image. If you forget this, you'll keep testing the old one:

```bash
docker build -t lab05-app .
```

```bash
docker run --rm -e APP_ENV=production lab05-app
```

You'll see:

```text
Welcome to the production site
environment: production
log level: debug
```

Fixed. All three lines are now under your control. Without a setting, you still get the default:

```bash
docker run --rm lab05-app
```

You'll see:

```text
Welcome to the development site
environment: development
log level: debug
```

### Step 13: Can you change a container that's already running?

Start one that keeps running:

```bash
docker run -d --name lab05-running lab05-app sleep 86400
```

- `-d` runs it in the background, so you get your prompt back. Docker prints a long ID.
- `--name lab05-running` gives the container a name.
- `sleep 86400` replaces the normal command. It does nothing for a day, which keeps the container alive.

Ask the container for its setting. `docker exec` runs a command inside a running container:

```bash
docker exec lab05-running printenv APP_ENV
```

You'll see:

```text
development
```

There's no Docker command to change that value now. **Settings are fixed when the container is created.** So you remove the container and start a new one with the new setting:

```bash
docker rm -f lab05-running
```

```bash
docker run -d --name lab05-running -e APP_ENV=production lab05-app sleep 86400
```

```bash
docker exec lab05-running printenv APP_ENV
```

You'll see:

```text
production
```

That's normal in Docker. Containers are meant to be replaced, not repaired.

## 4. Write it down with Compose

Typing long commands every day leads to mistakes. **Docker Compose** lets you write your containers and their settings in a file called `compose.yaml`. Each container in that file is called a **service**.

### Step 14: Look at the file

```bash
cat compose.yaml
```

You'll see:

```text
name: lab05

services:
  development:
    build: .
    image: lab05-app
```

- `name` is the name of the project.
- `services` starts the list of containers.
- `development` is a service. `build: .` says where its Dockerfile is, and `image` says which image it uses.

### Step 15: Add staging and production

```bash
nano compose.yaml
```

Add the two new services at the end, so the file looks like this:

```yaml
name: lab05

services:
  development:
    build: .
    image: lab05-app

  staging:
    image: lab05-app
    env_file: staging.env

  production:
    image: lab05-app
    environment:
      APP_ENV: production
      LOG_LEVEL: warning
```

The spaces at the start of the lines matter. Use the space bar, not the Tab key.

You now know both ways to give settings to a service:

- `env_file` reads them from a file. It's the same idea as `--env-file`.
- `environment` lists them right here. It's the same idea as `-e`.

If a service has both, `environment` wins. All three services use the same image. Only the settings are different.

### Step 16: Try both

```bash
docker compose run --rm staging
```

You'll see (Compose may also print a few lines about creating a network and a container):

```text
Welcome to the staging site
environment: staging
log level: info
```

```bash
docker compose run --rm production
```

You'll see:

```text
Welcome to the production site
environment: production
log level: warning
```

One image, three environments. You've done it.

### Step 17: Make sure everything is right

```bash
./check.sh
```

It tests your files with real Docker. If something is wrong, it shows what's different and which step to go back to.

## 5. Summary

- `ENV` in a Dockerfile sets a **default**. You can override it when you start a container.
- From strongest to weakest: `-e`, then `--env-file`, then `ENV` in the Dockerfile.
- In Compose, `environment` is stronger than `env_file`.
- `RUN` works at **build time**. Whatever it writes is baked into the image.
- You can't change the settings of an existing container. You create a new one.
- Don't put passwords in `ENV`. Anyone who can use Docker on that machine, or has the image, can read them. Lab 13 shows a better way.

### The answer to the question

*Can environment variables defined in a Dockerfile be overridden at runtime? How would you do it?*

"Yes. ENV in a Dockerfile is only a default. I can override it with -e, with --env-file, or with environment and env_file in Compose. If I use several, -e is the strongest. But I can't override something that a RUN line already wrote into the image, and I can't change a container that already exists. I create a new one."

### Check that you understood

Answer each question for yourself, then open the answer.

<details><summary>You run a container with <code>-e LOG_LEVEL=error</code>, but the Dockerfile says <code>debug</code>. Which one does the app get?</summary>

`error`. The Dockerfile only sets the default, and `-e` replaces it.

</details>

<details><summary>You changed <code>app.sh</code>, but the container still shows the old text. What did you forget?</summary>

To build the image again. The container uses the copy of `app.sh` that's inside the image.

</details>

<details><summary>Why did the welcome line ignore <code>-e APP_ENV=production</code> at first?</summary>

A `RUN` line had written it while the image was being built. At that time, `APP_ENV` was still `development`.

</details>

## 6. Practice (optional)

Now try something small by yourself. The team wants a fourth environment called **testing**, with the log level `info`. Add it to `compose.yaml`, and run it with:

```text
docker compose run --rm testing
```

<details><summary>Show the solution</summary>

Add this at the end of `compose.yaml`:

```yaml
  testing:
    image: lab05-app
    environment:
      APP_ENV: testing
      LOG_LEVEL: info
```

The first line of the output is then "Welcome to the testing site". You didn't have to build anything, because the image is the same.

</details>

### Clean up

This removes what you created in this lesson:

```bash
../cleanup.sh 05
```

**Next:** Lab 6 shows why files sometimes seem to disappear in a container.
