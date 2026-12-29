# Lab 11: Killed for using too much memory

**The question this lab answers:** Your container keeps getting OOM-killed in production. What are the steps you take to investigate and resolve it?

**The short answer:** First make sure that it really was the memory. Then look at *how* the memory grows, because that tells you the cause. Only then decide: raise the limit, or repair the program.

## 1. Example

Every container can have a **memory limit**, the most it's allowed to use. That protects the server: one greedy program can't take everything.

When a container goes over its limit, Linux ends a program in it. This happens at once, without a warning. It's called an **OOM kill**. OOM stands for "out of memory".

The quick answer is always "give it more memory". Sometimes that's right. Often it only hides the problem. Think of a bathtub that overflows. There are three possible reasons:

1. **The tub is too small.** Somebody normal gets in, and it overflows. You need a bigger tub.
2. **The tap is dripping, and the drain is closed.** The water rises slowly, and any tub will be full one day. You have to open the drain. In a program, this is called a **memory leak**.
3. **Someone pours in ten buckets at once.** You have to pour more slowly.

In this lesson there are three containers, one for each reason.

## 2. Do it together

### Step 1: Go to the lab folder and start the containers

```bash
cd ~/docker-labs/11-memory-kills
```

```bash
./start.sh
```

It builds and starts three small services: `lab11-prices`, `lab11-shop` and `lab11-reports`. The first time, this takes a minute.

### Step 2: Watch the memory

`docker stats` shows how much each container is using:

```bash
docker stats --no-stream --format 'table {{.Name}}\t{{.MemUsage}}' lab11-shop
```

You'll see something like this:

```text
NAME         MEM USAGE / LIMIT
lab11-shop   ...MiB / 128MiB
```

The first number is what it uses now, the second is its limit. Wait ten seconds and run the command again. **The number has grown.** Remember that for later.

You can also watch all containers live with `docker stats`. Press **Ctrl+C** to leave it.

### Step 3: Is it really the memory?

Wait about a minute after the start. Then ask Docker about all three:

```bash
docker inspect -f '{{.Name}}: {{.State.Status}}, restarts: {{.RestartCount}}, killed for memory: {{.State.OOMKilled}}' lab11-prices lab11-shop lab11-reports
```

The part that matters most is `killed for memory: true`. That's the proof. You'll see it for `lab11-prices` and `lab11-reports`, and also for `lab11-shop` if you look shortly after it was killed.

Look closely at `lab11-reports`. It's `running`, with 0 restarts, and still it says `true`. How can that be? You'll find out in step 9.

### Step 4: What do the programs say?

```bash
docker logs lab11-prices
```

You'll see nothing. That's typical. Linux ends the program so suddenly that it can't write anything. **An empty log is a hint, not a dead end.**

Docker keeps a diary, and there you can find the kills. This shows the last two minutes:

```bash
docker events --since 2m --until 0s --filter event=oom --format '{{.Actor.Attributes.name}}' | sort | uniq -c
```

- `--filter event=oom` shows only memory kills.
- `sort | uniq -c` counts how often each name appears.

You'll see a number in front of each name. It says how often Linux had to step in.

## 3. Fix a common problem

Now repair the three containers. Each one needs a different solution.

### Step 5: prices, where the tub is too small

`lab11-prices` was killed again and again, always right after the start. Look at what it does:

```bash
cat prices/app.py
```

You'll see:

```text
price_list = bytearray(80_000_000)
```

It loads a price list of 80 MB. That's normal for this program, and it always needs the same amount. But its limit is 64 MB, so it can never work. **Here, more memory is the right answer.**

```bash
nano start.sh
```

Find the line for `lab11-prices` near the end, and change `64m` to `150m` in both places:

```text
docker run -d --name lab11-prices --restart=always -m 150m --memory-swap 150m lab11-prices
```

- `-m 150m` is the memory limit.
- `--memory-swap` with the same number means that it can't use the hard disk as extra memory.

It needs about 90 MB in total, so 150 leaves some room.

### Step 6: shop, where the water rises slowly

You saw in step 2 that the shop uses more and more memory. That's the sign of a **leak**. A bigger limit would only delay the next kill. Find out which part of the program fills the memory. This little helper uses a Python tool called `tracemalloc`:

```bash
docker run --rm lab11-shop python find_leak.py
```

You'll see:

```text
/app/app.py:8: size=47.7 MiB, count=200, average=244 KiB
```

Line 8 of `app.py` created almost 50 MB. Look at the program:

```bash
head -16 shop/app.py
```

You'll see:

```text
CACHE = {}
def build_page(product_id):
    return f"<h1>Product {product_id}</h1>".ljust(250_000)
def get_page(product_id):
    if product_id not in CACHE:
        CACHE[product_id] = build_page(product_id)
    return CACHE[product_id]
```

`build_page` makes a page. `CACHE` keeps each finished page, so that it doesn't have to be made again. A **cache** like this is a good idea, but nobody ever takes anything out of it. The tap is on, and the drain is closed.

### Step 7: Give the cache a maximum size

Python has a ready-made cache that throws out the oldest pages: `lru_cache`.

```bash
nano shop/app.py
```

Change the top part of the file, down to the end of `get_page`. Everything below that stays the same:

```python
"""Shows product pages. Building a page is slow, so finished pages are kept in a cache."""
import time
from functools import lru_cache


def build_page(product_id):
    return f"<h1>Product {product_id}</h1>".ljust(250_000)


@lru_cache(maxsize=100)
def get_page(product_id):
    return build_page(product_id)
```

`maxsize=100` means: keep the 100 pages that were used last, and forget the rest. That's about 25 MB, and it never grows beyond that. Popular pages stay in the cache, so the shop is still fast.


### Step 8: reports, where ten buckets come at once

```bash
cat reports/report.py
```

You'll see:

```text
with open("/sales.csv") as f:
    rows = f.readlines()
total = sum(int(row.split(",")[1]) for row in rows)
```

`readlines()` loads the **whole file** into memory, three million rows, only to add up some numbers. You don't need all rows at the same time. Read one, add it, forget it, and read the next:

```bash
nano reports/report.py
```

```python
"""Adds up the sales in a large file, one row at a time."""
rows = total = 0
with open("/sales.csv") as f:
    for row in f:
        rows += 1
        total += int(row.split(",")[1])

print(f"rows={rows} total={total}", flush=True)
```

Now it needs almost no memory, whatever the size of the file.

### Step 9: Why did reports look healthy?

This one is easy to miss in real life. `lab11-reports` has two programs inside: a main program that stays, and a worker that makes the report. Linux killed only the **worker**. The main program kept running, so Docker saw no reason to restart the container. From the outside, everything looked fine, but no report was ever finished:

```bash
docker logs --tail 2 lab11-reports
```

You'll see:

```text
reports: report failed, trying again soon
```

So don't trust `running` alone. Check `OOMKilled` as well.

### Step 10: Start again and compare

```bash
./start.sh
```

```bash
docker logs --tail 2 lab11-reports
```

You'll see:

```text
rows=3000000 total=148500000
reports: report finished
```

Send 4,000 visitors to the shop at once, with the same limit as before:

```bash
docker run --rm -m 128m --memory-swap 128m lab11-shop python load_test.py
```

You'll see:

```text
survived=yes from_cache=1999 memory=...
```

It survived, about 2,000 pages came from the cache, and the last number shows that it needed far less than its 128 MB.

### Step 11: Make sure everything is right

```bash
./check.sh
```

## 4. Summary

| What you see | The cause | The solution |
|---|---|---|
| Killed right after every start | The limit is too low | Raise the limit |
| Memory rises slowly, kill, restart, and again | A memory leak | Repair the program |
| Sudden peaks | One job loads too much at once | Work in small pieces |

- Proof: `OOMKilled: true` in `docker inspect`, or `oom` in `docker events`.
- The program's own log is usually empty.
- Always keep a limit.

### The answer to the question

*Your container keeps getting OOM-killed in production. What are the steps you take to investigate and resolve it?*

"First I confirm it: exit code 137 and OOMKilled true in docker inspect, or an oom event. The log is usually empty. Then I look at the memory over time with docker stats. If it dies right after starting, the limit is too low for normal use, and I raise it. If the memory climbs slowly, it's a leak, and more memory only delays the next kill. Then I use a memory profiler and look for caches without a maximum size. If it's a sudden peak, one job loads too much at once, and I process the data in pieces. I always keep a limit, and set an alarm at about 80 percent."

### Check that you understood

<details><summary>A container uses 100 MB in the morning, 300 MB at noon and 500 MB in the evening. Should you raise the limit?</summary>

That won't solve it. The memory rises all the time, so it's probably a leak. Find out what's never released.

</details>

<details><summary>A container is <code>running</code> with 0 restarts, but <code>OOMKilled</code> is <code>true</code>. What happened?</summary>

Linux ended a helper program in the container, but not the main program.

</details>

## 5. Practice (optional)

You can change the limit of a running container without starting it again. That's useful in an emergency. Set the limit of `lab11-prices` to 200 MB. (`docker update --help` shows the options.)

<details><summary>Show the solution</summary>

```bash
docker update -m 200m --memory-swap 200m lab11-prices
```

```bash
docker inspect -f '{{.HostConfig.Memory}}' lab11-prices
```

You'll see:

```text
209715200
```

That's 200 MB in bytes. Don't forget to write it in your start script too. Otherwise the old limit is back next time.

</details>

### Clean up

```bash
../cleanup.sh 11
```

**Next:** Lab 12 has six stories about "but it works on my machine".
