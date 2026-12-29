# Lab 15: Rootless Docker

**The question this lab answers:** Explain how you would implement rootless containers and why they matter.

**The short answer:** Normally, Docker itself runs as root, so everyone who may use Docker can become root. In **rootless mode**, Docker runs as an ordinary user. In this lesson you'll see the danger first, and then set up the safer way.

## 1. Example

**Root** is the user on Linux who may do everything. In Lab 7 you made sure that the *program in the container* doesn't run as root. But there's a second program to think about: the **Docker daemon**, the one that starts all containers. It normally runs as root.

Think of a hotel. In Lab 7 you took the master key away from the guest. But the receptionist still has one, and does whatever the guest asks: "Please open room 12 for me." A clever guest doesn't need their own key.

There are two solutions, and they belong together:

| | What it means |
|---|---|
| A non-root user in the container (Lab 7) | The guest has no master key |
| Rootless Docker (this lab) | The receptionist has no master key either |

You need a user with `sudo` for this lesson, and a second terminal window.

## 2. Do it together

### Step 1: Go to the lab folder

```bash
cd ~/docker-labs/15-rootless
```

### Step 2: See the danger

The file `/etc/shadow` contains the password data of your server. Only root may read it. Try it:

```bash
cat /etc/shadow
```

You'll see:

```text
cat: /etc/shadow: Permission denied
```

Good. Now ask Docker to do it for you. This only counts the lines, so nothing secret appears on your screen:

```bash
docker run --rm -v /etc:/host-etc:ro alpine:3 wc -l /host-etc/shadow
```

You'll see a number and the name of the file:

```text
... /host-etc/shadow
```

It worked! You didn't type `sudo`, and you didn't need a password. `-v /etc:/host-etc` connected your server's folder to the container, and in the container you're root. You could also have *changed* the file.

**Remember this: whoever may use Docker can become root.** So be careful when somebody asks to be added to the `docker` group.

### Step 3: Who runs the containers?

```bash
docker run -d --name lab15-normal alpine:3 sleep 86400
```

```bash
ps -o user,comm -p $(docker inspect -f '{{.State.Pid}}' lab15-normal)
```

You'll see:

```text
USER     COMMAND
root     sleep
```

On your server, the program in the container runs as root.

### Step 4: Create an ordinary user

This script creates a user called `labrootless`. It has no `sudo` and isn't in the `docker` group. You can log in with the same key that you use yourself:

```bash
./make-user.sh
```

### Step 5: Log in as that user

Open a **second terminal window** on your laptop. Log in directly with the new name, and add `-i <your-key-file>` if you normally do that:

```text
ssh labrootless@<your-server>
```

Don't use `sudo su` instead. Rootless Docker needs a real login.

Try to use the normal Docker as this user:

```bash
docker ps
```

You'll see:

```text
permission denied while trying to connect to the docker API at unix:///var/run/docker.sock
```

This user can't use the dangerous way. Now give them their own, safe Docker.

### Step 6: Install rootless Docker

Still in the second window:

```bash
dockerd-rootless-setuptool.sh install
```

It sets up a Docker daemon that belongs only to this user. Look at the end of its output:

- `Current context is now "rootless"` means that the `docker` command now talks to the new Docker.
- One line mentions `loginctl enable-linger`. You'll need that in a moment.

Check it:

```bash
docker info | grep -iE 'rootless|Root Dir'
```

You'll see the word `rootless`, and that Docker keeps its data in `/home/labrootless`.

### Step 7: Try the attack again

```bash
docker run --rm -v /etc:/host-etc:ro alpine:3 wc -l /host-etc/shadow
```

You'll see:

```text
wc: /host-etc/shadow: Permission denied
```

In the container you're still called root. But on the server you're only `labrootless`, and that user may not read the file. The receptionist doesn't have the key either.

### Step 8: Start a web server

It still works for normal tasks:

```bash
docker run -d --name web --restart=always -p 127.0.0.1:8080:80 nginx:alpine
```

Go back to your **first** window and look who runs it on the server:

```bash
ps -eo user:14,args | grep '[n]ginx: master'
```

You'll see:

```text
labrootless    nginx: master process nginx -g daemon off;
```

It's `labrootless`, not root.

## 3. Fix a common problem

### Step 9: The website that disappears at night

Leave the **second** window with `exit`. Wait about 15 seconds. Then try the website from the first window:

```bash
curl -m 5 http://127.0.0.1:8080
```

You'll see:

```text
curl: (7) Failed to connect to 127.0.0.1 port 8080 ...
```

It's gone! **Linux ends all programs of a user when that user logs out**, and that includes their Docker. Many people notice this only the next morning.

You can allow a user's programs to stay. Linux calls that **lingering**. Type this in the first window:

```bash
sudo loginctl enable-linger labrootless
```

Give it 30 seconds and try again. If nothing appears, wait a little longer:

```bash
curl -s -m 5 http://127.0.0.1:8080 | grep title
```

You'll see:

```text
<title>Welcome to nginx!</title>
```

The website is back, although nobody is logged in as `labrootless`. It will also start by itself after a restart of the server. `--restart=always` took care of the container.

### Step 10: Port 80 doesn't work

Rootless Docker has a few limits. If this user tries to open port 80, Docker answers:

```text
cannot expose privileged port 80 ...
```

On Linux, only root may open the ports below 1024. The simplest solution is a higher number, such as 8080.

### Step 11: Make sure everything is right

In the first window, with nobody logged in as `labrootless`:

```bash
./check.sh
```

## 4. Summary

- The normal Docker daemon runs as root. Whoever may use it can become root.
- In rootless mode, the daemon and all containers run as an ordinary user.
- You set it up with `dockerd-rootless-setuptool.sh install`, logged in as that user.
- `sudo loginctl enable-linger <user>` keeps it running after the logout.
- Ports below 1024 need extra settings.
- There's also **Podman**, a program very similar to Docker that works without root from the start.

### The answer to the question

*Explain how you would implement rootless containers and why they matter.*

"Normally the Docker daemon runs as root. So everyone in the docker group can become root on the host, for example by mounting /etc, and an attacker who breaks out of a container is root too. In rootless mode, the daemon and the containers run as an ordinary user. Root in the container is then only that user on the host. I set it up with dockerd-rootless-setuptool.sh as that user, and enable lingering so that it survives the logout. The price is a few limits, such as no ports below 1024. I still use a non-root user in my images, because the two protect against different things."

### Check that you understood

<details><summary>A colleague asks to be added to the <code>docker</code> group. What are you really giving them?</summary>

Root's power over the whole server.

</details>

<details><summary>Your rootless containers stop every evening. Why?</summary>

You log out in the evening. Turn on lingering for that user.

</details>

## 5. Practice (optional)

Compare the two containers on your server, `lab15-normal` and the web server. What does the list of all container programs with their users look like?

<details><summary>Show the solution</summary>

```bash
ps -eo user:14,args | grep -E '[s]leep 86400|[n]ginx: master'
```

You'll see:

```text
root           sleep 86400
labrootless    nginx: master process nginx -g daemon off;
```

</details>

### Clean up

```bash
../cleanup.sh 15
```

This removes the user `labrootless` with everything it owns:

```bash
./remove-user.sh
```

**Next:** You've finished all the lessons. In the [final project](../final-project/README.md) you'll show what you can do.
