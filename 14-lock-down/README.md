# Lab 14: Locking down a container

**The question this lab answers:** What are your strategies for reducing attack surface in Docker containers?

**The short answer:** Take away everything that the program doesn't need: rights, writable files, network connections, open ports and extra software. Whatever isn't there can't be attacked.

## 1. Example

The **attack surface** is everything an attacker could use. Think of a house. Every door and window is a possible way in. You can't live in a house without doors. But you can lock the ones you don't use, and you can make sure that a burglar who gets into the hallway doesn't find the key to the safe there.

It's the same with containers. We assume that one day, an attacker gets into your web server. The question is: **what can they do from there?** In this lesson you'll look at a badly protected container, and lock it down piece by piece.

## 2. Do it together

### Step 1: Go to the lab folder and start the app

```bash
cd ~/docker-labs/14-lock-down
```

```bash
docker compose up -d
```

It starts a web server (`web`), a small API and a database. Check that the page works:

```bash
curl -s http://127.0.0.1:8014
```

You'll see:

```text
<h1>Welcome to the shop</h1>
```

Now imagine that an attacker has taken over the `web` container. `docker compose exec web` lets you type commands in there, just as they could.

### Step 2: Can they change your website?

```bash
docker compose exec web sh -c 'echo "<h1>hacked</h1>" > /usr/share/nginx/html/index.html'
```

```bash
curl -s http://127.0.0.1:8014
```

You'll see:

```text
<h1>hacked</h1>
```

Yes. And it's worse than it looks: that folder is mounted from your server. The attacker changed a file **outside** the container. Put it back:

```bash
echo '<h1>Welcome to the shop</h1>' > site/index.html
```

### Step 3: Can they reach the database?

```bash
docker compose exec web nc -zv -w2 db 5432
```

You'll see:

```text
db (...:5432) open
```

Yes. The web server and the database are on the same network. You know from Lab 8 that they shouldn't be.

### Step 4: How much power do they have?

Linux divides root's power into about 40 separate rights, called **capabilities**. One allows changing the owner of files, another one changing the network, and so on. Count them for a normal container and for our `web` container:

```bash
count() { python3 -c "print(bin(int('$1', 16)).count('1'), 'capabilities')"; }
```

```bash
count $(docker run --rm alpine:3 awk '/CapEff/{print $2}' /proc/1/status)
```

You'll see:

```text
14 capabilities
```

```bash
count $(docker compose exec -T web awk '/CapEff/{print $2}' /proc/1/status)
```

You'll see about 40. (The first line only taught your terminal a small helper called `count`. You don't have to understand it.)

The web server has **all** of them. The reason is one line in `compose.yaml`: `privileged: true`. People add it when something doesn't work, because then everything works. But it also gives the container direct access to your server's devices, such as its hard disk. An attacker in there practically owns the server.

## 3. Fix a common problem

Now lock it down. First you'll learn what each lock does, and then you'll write them all into the file.

### Step 5: Lock 1, take away the rights

Remove `privileged`, and start from zero: `cap_drop: [ALL]` takes away all capabilities. But nginx needs a few to start. Try it without any:

```bash
docker run -d --name lab14-test --cap-drop ALL nginx:alpine
```

```bash
docker logs lab14-test 2>&1 | grep emerg | tail -1
```

You'll see:

```text
nginx: [emerg] chown("/var/cache/nginx/client_temp", 101) failed (1: Operation not permitted)
```

The message says what's missing: nginx wants to change the owner of a folder (`chown`). So you give back only what it needs. For nginx, that's three rights:

- `CHOWN` to change the owner of its folders
- `SETUID` and `SETGID` to switch from root to its own user

**That's the method:** take everything away, read the error, give back one thing at a time.

```bash
docker rm -f lab14-test
```

### Step 6: Lock 2, make the files read-only

`read_only: true` means that nothing in the container can be changed. An attacker can't replace programs or store their own tools. Again, nginx needs a little: it has to write to `/var/cache/nginx` and `/run`. `tmpfs` gives it small folders in memory that disappear when the container stops.

One thing surprises many people: **`read_only` doesn't cover mounted folders.** For those, you add `:ro` (read-only) at the end of the mount.

### Step 7: Lock 3, no way to become more powerful

Some programs on Linux can give you more rights than you had before. `no-new-privileges:true` switches that off.

### Step 8: Lock 4, separate the networks

`web` belongs on `frontend`, the database on `backend`, and only the API on both. In many examples on the internet, the web server is on both networks. It looks separated, but it isn't. You saw that in step 3.

### Step 9: Lock 5, close the port to the outside

`8014:80` opens the port to everything that can reach your server. `127.0.0.1:8014:80` opens it only for the server itself.

### Step 10: Write it all down

```bash
nano compose.yaml
```

```yaml
name: lab14

services:
  web:
    image: nginx:alpine
    ports:
      - "127.0.0.1:8014:80"
    volumes:
      - ./site:/usr/share/nginx/html:ro
    read_only: true
    tmpfs:
      - /var/cache/nginx
      - /run
    cap_drop:
      - ALL
    cap_add:
      - CHOWN
      - SETUID
      - SETGID
    security_opt:
      - no-new-privileges:true
    networks:
      - frontend

  api:
    image: python:3.11-slim
    init: true
    command: ["python", "-m", "http.server", "8000"]
    networks:
      - frontend
      - backend

  db:
    image: postgres:17-alpine
    environment:
      POSTGRES_PASSWORD: lab-password
    networks:
      - backend

networks:
  frontend:
  backend:
    internal: true
```

```bash
docker compose down
```

```bash
docker compose up -d
```

### Step 11: Attack again

The page should still work:

```bash
curl -s http://127.0.0.1:8014
```

You'll see:

```text
<h1>Welcome to the shop</h1>
```

Now repeat the attacks. Change the page:

```bash
docker compose exec web sh -c 'echo "<h1>hacked</h1>" > /usr/share/nginx/html/index.html'
```

You'll see:

```text
sh: ...can't create /usr/share/nginx/html/index.html: Read-only file system
```

Reach the database:

```bash
docker compose exec web nc -zv -w2 db 5432
```

You'll see:

```text
nc: bad address 'db'
```

And count the rights:

```bash
count $(docker compose exec -T web awk '/CapEff/{print $2}' /proc/1/status)
```

You'll see:

```text
3 capabilities
```

From about 40 down to 3, and the website works as before.

### Step 12: Make sure everything is right

```bash
./check.sh
```

## 4. Look for known holes

A lock doesn't help if it has a known defect. Security researchers publish lists of programs with **known security holes**. A **scanner** compares your image with these lists.

### Step 13: Scan an image

We use a scanner called Trivy. In March 2026, attackers published poisoned versions of it (0.69.4 to 0.69.6). So our script `scan.sh` uses a good version, named by its exact fingerprint. The first scan downloads the lists, which takes a moment:

```bash
./scan.sh python:3.11-slim | grep Total
```

You'll see the number of serious findings. In our test in December 2026, it was 55, and only 2 of them had a fix. Your numbers will be different, because new holes are found every day.

### Step 14: Is the smallest image the safest?

There are images called **distroless**. They contain almost nothing, not even a shell. Here's an older one and a newer one:

```bash
./scan.sh gcr.io/distroless/python3-debian12 | grep Total
```

```bash
./scan.sh gcr.io/distroless/python3-debian13 | grep Total
```

In our test, the older one had 136 findings and the newer one 51. The older one was the smallest of all, and still the worst. So **being up to date matters more than being small**.

### Step 15: Make a sensible rule

Many teams scan every image before a release and stop the release if there are findings. The script `gate.sh` does that. But it stops for *every* serious finding, even if there's no fix yet. Then nothing can ever be released, and soon someone switches it off.

```bash
nano gate.sh
```

Add `--ignore-unfixed` to the last line. It ignores findings that nobody can fix yet:

```sh
#!/usr/bin/env bash
# Runs before every release. It stops the release (exit code 1) if the image has serious security holes.
cd "$(dirname "$0")" || exit 2
./scan.sh "${1:?Usage: ./gate.sh IMAGE}" --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1
```

Now it stops only when you can do something about it: install the update.

## 5. Your server's firewall (optional)

A **firewall** decides which connections may come in. You have two: one from your cloud, outside the server, and possibly Ubuntu's own, `ufw`, on the server. Many people rely on `ufw`. There's a surprise.

**Be careful:** if you leave out the first command, you lock yourself out of your server.

```bash
sudo ufw allow OpenSSH
```

```bash
sudo ufw --force enable
```

`ufw` now blocks everything except your login. Start a web server on port 8080 and forbid that port explicitly:

```bash
docker run -d --name lab14-open -p 8080:80 nginx:alpine; sudo ufw deny 8080
```

Now allow port 8080 in your **cloud's** firewall, but only from your own address. On Azure, that's the NSG of your server. On AWS, it's the security group. Then try it **from your laptop**:

```text
curl -m 5 http://<your-server>:8080
```

You'll see the nginx page, although `ufw` forbids it. Docker writes its own network rules, and connections to its open ports never pass the rules of `ufw`. The cloud's firewall is outside your server, so it works.

The best protection doesn't need a firewall at all. Open the port only for the server itself, as in step 9:

```bash
docker rm -f lab14-open; docker run -d --name lab14-open -p 127.0.0.1:8080:80 nginx:alpine
```

Now your laptop can't reach it any more. At the end, undo everything. Delete the rule in your cloud's firewall, and then:

```bash
docker rm -f lab14-open; sudo ufw delete deny 8080; sudo ufw disable
```

## 6. Summary

| Lock | What it stops |
|---|---|
| No `privileged` | Access to the whole server |
| `cap_drop: ALL`, and give back only what's needed | Tricks that need special rights |
| `read_only`, and `:ro` for mounts | Changing files and storing tools |
| `no-new-privileges` | Becoming more powerful |
| Separate networks | Attacking the database from the web server |
| `127.0.0.1` in front of the port | Access from other computers |
| Scanning and updating | Known security holes |

Add what you learned earlier: a user who isn't root (Lab 7), a small image (Lab 10) and secrets as files (Lab 13).

### The answer to the question

*What are your strategies for reducing attack surface in Docker containers?*

"I start with the image: small, up to date and scanned. The program runs as a non-root user, never privileged, with all capabilities dropped except the ones it needs, no-new-privileges, and a read-only file system. I use separate networks, so only the API can reach the database, and I publish ports only on localhost unless they must be public. Secrets are never in the image. And I test it like an attacker, because a setting that looks right doesn't always protect anything."

### Check that you understood

<details><summary>You use <code>read_only: true</code>, but an attacker still changed a file in a mounted folder. Why?</summary>

`read_only` doesn't cover mounts. You need `:ro` at the end of the mount.

</details>

<details><summary>A program doesn't start after <code>cap_drop: ALL</code>. What do you do?</summary>

Read the error message, and give back only the one right that's missing. Don't use `privileged`.

</details>

## 7. Practice (optional)

There's a version of nginx that never runs as root: `nginxinc/nginx-unprivileged:alpine`. Start it with **no** rights at all and read-only. It needs only one writable folder, `/tmp`.

<details><summary>Show the solution</summary>

```bash
docker run -d --name lab14-small --cap-drop ALL --read-only --tmpfs /tmp nginxinc/nginx-unprivileged:alpine
```

```bash
docker exec lab14-small id -u
```

You'll see:

```text
101
```

It runs as user 101, not as root (0), and needs no special rights.

</details>

### Clean up

```bash
../cleanup.sh 14
```

**Next:** In Lab 15 you'll run Docker itself without root.
