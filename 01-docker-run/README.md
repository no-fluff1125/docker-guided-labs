# Lab 1: What `docker run` really does

**The question this lab answers:** What happens internally when you run `docker run hello-world`? What components are involved?

**The short answer:** Docker isn't one program. It's a small team of programs, and each one has its own job. 

In this lesson you'll see each of them on your own server.

## 1. Example

Think of ordering food in a restaurant. You talk only to the waiter. The waiter takes your order to the kitchen, the kitchen gets the ingredients, and a cook prepares the meal. You never see most of that.

Docker works in a similar way. This is the team:

| Program | Its job |
|---|---|
| `docker` | The waiter. It takes your command and passes it on. It doesn't run anything itself |
| `dockerd` | The kitchen manager. It's always running in the background, and people call it the **Docker daemon** |
| `containerd` | Starts and stops containers for `dockerd` |
| `runc` | The cook. It creates the container, and then it leaves |
| `containerd-shim` | Stays with the container for its whole life and keeps an eye on it |

Two more words you need: an **image** is a finished package with a program inside, and a **container** is a running copy of an image. Images come from a **registry**, a kind of app store for images. The default one is Docker Hub.

## 2. Do it together

### Step 1: Go to the lab folder

```bash
cd ~/docker-labs/01-docker-run
```

### Step 2: Start with a clean slate

You may already have the `hello-world` image from Lab 0. Remove it, so you can watch Docker get it again:

```bash
docker rmi -f hello-world
```

- `docker rmi` means "remove image".
- `-f` means "force". It removes the image even if an old container still refers to it. If you don't have the image, Docker says "No such image", and that's fine.

### Step 3: Run hello-world

```bash
docker run hello-world
```

You'll see (three dots mean that yours can be different):

```text
Unable to find image 'hello-world:latest' locally
latest: Pulling from library/hello-world
Status: Downloaded newer image for hello-world:latest
Hello from Docker!
This message shows that your installation appears to be working correctly.
```

Read it from top to bottom. Docker looked for the image on your server, didn't find it, downloaded it from Docker Hub, and then ran it. The program printed its message and stopped.

### Step 4: Run it again

```bash
docker run hello-world
```

You'll see:

```text
Hello from Docker!
```

This time there's no download. The image is already on your server, so Docker uses that copy.

### Step 5: Look at Docker Events

Docker writes down everything it does. These are called **events**. Remove the image once more. Then duplicate your terminal tab, run the `docker events` command below in the duplicate tab, and run `docker run` again in the first tab. You'll see the events in the duplicate tab:

```bash
docker rmi -f hello-world
```

```bash
docker events --format '{{.Type}} {{.Action}}'   # Run this on duplicate tab
```

```bash
docker run hello-world
```

You'll see docker events output:

```text
image pull
container create
container attach
network connect
container start
container die
```

(You may also see `network disconnect` near the end.) Press **Ctrl+C** in the duplicate tab to stop watching.

This is the life of a container:

1. **image pull:** get the image, because it was missing.
2. **container create:** prepare the container from the image.
3. **container attach:** connect the container's output to your screen.
4. **network connect:** plug it into a network.
5. **container start:** start the program.
6. **container die:** the program finished, so the container stopped.

### Step 6: Start a container that stays

`hello-world` is gone too quickly to look at it. This one sleeps for a day:

```bash
docker run -d --name lab01-sleeper alpine:3 sleep 86400
```

- `-d` runs it in the background, so you get your prompt back.
- `--name lab01-sleeper` gives it a name.
- `alpine:3` is the image, a very small Linux.
- `sleep 86400` is the program to run inside. It waits for 86,400 seconds, which is one day.

### Step 7: Find it on your server

Many people think a container is a small computer inside your computer. It isn't. **It's an ordinary program on your server** that sees only its own files and its own network. You can prove it. Ask Docker for the program's number, the **process ID**:

```bash
PID=$(docker inspect -f '{{.State.Pid}}' lab01-sleeper); echo $PID
```

`docker inspect` shows everything Docker knows about a container. `-f` picks out one detail. Now look that number up among all programs on the server:

```bash
ps -o pid,comm -p $PID
```

You'll see:

```text
    PID COMMAND
    ... sleep
```

There it is: `sleep`, running directly on your server.

### Step 8: Who started it?

Every program has a parent, the program that started it. Look up the parent of `sleep`:

```bash
ps -o pid,comm -p $(ps -o ppid= -p $PID)
```

You'll see:

```text
    PID COMMAND
    ... containerd-shim
```

That's the one that stays with the container. Now look for the cook, `runc`:

```bash
pgrep runc || echo "runc is not running"
```

You'll see:

```text
runc is not running
```

`runc` built the container, started `sleep` and left. That's why updating or restarting parts of Docker doesn't have to disturb a running container.

### Step 9: Look from the inside

```bash
docker exec lab01-sleeper ps
```

`docker exec` runs a command inside a running container. Here, that's `ps`, the list of running programs.

You'll see:

```text
PID   USER     TIME  COMMAND
    1 root      0:00 sleep 86400
```

Inside, `sleep` has the number **1**, and there's nothing else except the `ps` you just ran. On your server the same program has a much higher number, and hundreds of others are running. The container has its own, limited view.

### Step 10: Talk to Docker without the docker command

The `docker` command only passes messages to `dockerd`. You can send such a message yourself with `curl`:

```bash
curl -s --unix-socket /var/run/docker.sock http://localhost/containers/json | jq -r '.[].Names[]'
```

You'll see:

```text
/lab01-sleeper
```

`/var/run/docker.sock` is the "phone line" to `dockerd`. The `docker` command uses the same line.

## 3. Fix a common problem

### Step 11: Old containers pile up

`docker ps` shows only running containers. Add `-a` to see all of them:

```bash
docker ps -a --filter ancestor=hello-world
```

You'll see several old `hello-world` containers, marked `Exited (0)`. Each `docker run` made a new one. When a container stops, it isn't deleted. On a busy server, hundreds can pile up.

Remove all stopped containers on this server:

```bash
docker container prune -f
```

It's safe for running containers: `lab01-sleeper` is still there. To avoid the problem, add `--rm` when you start something short. Docker then removes the container as soon as it finishes:

```bash
docker run --rm hello-world > /dev/null; docker ps -a --filter ancestor=hello-world --format '{{.Names}}' | wc -l
```

You'll see:

```text
0
```

Nothing is left behind.

### Step 12: Make sure everything is right

```bash
./check.sh
```

## 4. Summary

This is the whole chain:

```text
you type "docker run"
   docker            passes your command on
   dockerd           finds or downloads the image, and creates the container
   containerd        is asked to start it
   containerd-shim   stays with the container
   runc              builds the container, starts the program, and leaves
   your program      runs
```

- A container is an ordinary program on your server with a limited view.
- Docker downloads an image only if it isn't there yet.
- Stopped containers stay on the server until you remove them. Use `--rm` for short jobs.

### The answer to the question

*What happens internally when you run `docker run hello-world`? What components are involved?*

"The docker command sends my request to the Docker daemon, dockerd. The daemon looks for the image and downloads it from the registry if it's missing. It creates the container and its network connection, and asks containerd to start it. containerd starts a shim, and the shim uses runc to create the container and start the program. runc then exits, and the shim stays. For hello-world, the program prints its message and ends, so the container stops."

### Check that you understood

<details><summary>Why was the second <code>docker run hello-world</code> faster?</summary>

The image was already on the server, so Docker didn't have to download it.

</details>

<details><summary>Is a container a small virtual computer?</summary>

No. It's an ordinary program on your server that sees only its own files, network and programs.

</details>

<details><summary>Which program stays with a running container: <code>runc</code> or <code>containerd-shim</code>?</summary>

`containerd-shim`. `runc` leaves as soon as the container has started.

</details>

## 5. Practice (optional)

Start a web server in a container called `lab01-web` with the image `nginx:alpine`. Find its process ID on the server and the name of the program.

<details><summary>Show the solution</summary>

```bash
docker run -d --name lab01-web nginx:alpine
```

Give it a few seconds to start, then:

```bash
ps -o pid,comm -p $(docker inspect -f '{{.State.Pid}}' lab01-web)
```

You'll see:

```text
    PID COMMAND
    ... nginx
```

</details>

### Clean up

```bash
../cleanup.sh 01
```

**Next:** Lab 2 shows what happens when you delete an image that a container is using.
