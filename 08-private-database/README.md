# Lab 8: A private database

**The question this lab answers:** If your Docker container needs to connect to a private network (e.g., another database container), how would you configure that in Docker Compose?

**The short answer:** Put the containers on the same network and use the service name as the address. Only the containers that need the database share a network with it, and you don't open its port to the outside.

## 1. Example

Most real apps are made of several containers. This one has three:

```text
your browser  ->  web  ->  api  ->  db
```

- **web** is a web server. It receives the visitors.
- **api** is the program behind it. It knows how to get the data.
- **db** is the database. It stores the data.

They have to talk to each other, but not everybody with everybody. Think of a bank. Customers may walk up to the counter. The clerk at the counter may ask a colleague who has the key to the vault. But customers may never walk into the vault. So:

- `web` may talk to `api`.
- `api` may talk to `db`.
- `web` may **not** talk to `db`. If an attacker takes over the web server, the data is still safe.

In Docker you do this with **networks**. Containers on the same network can reach each other. Containers on different networks can't. **Docker Compose** lets you write all of that in one file, `compose.yaml`. Each container in it is called a **service**.

## 2. Do it together

### Step 1: Go to the lab folder

```bash
cd ~/docker-labs/08-private-database
```

### Step 2: Look at the Compose file

```bash
cat compose.yaml
```

You'll see three services:

```text
services:
  web:
    image: nginx:alpine
    ports:
      - "127.0.0.1:8008:80"
  api:
    build: api
    environment:
      DB_HOST: localhost
      DB_PASSWORD: lab-password
    depends_on:
      - db
  db:
    image: postgres:17-alpine
    ports:
      - "5432:5432"
```

(Some lines are left out here.) This is what they mean:

- `image` says which image to use. `build: api` means "build it from the folder `api`".
- `ports` opens a door from your server into the container. `127.0.0.1:8008:80` means that port 8008 on your server leads to port 80 in the container. A **port** is like a room number: one computer has many, and each program listens at its own.
- `environment` gives settings to the program. `DB_HOST` tells the API where the database is.
- `depends_on` says what has to be started first.

### Step 3: Start everything

```bash
docker compose up -d --build
```

- `up` starts all services in the file.
- `-d` runs them in the background.
- `--build` builds the API's image first.

Give it a few seconds, then ask for the notes:

```bash
curl -s http://127.0.0.1:8008/notes
```

You'll see an error page from the web server:

```text
<head><title>502 Bad Gateway</title></head>
```

"Bad Gateway" means: the web server is fine, but it got no answer from the program behind it, the API.

### Step 4: Find out what's wrong

Look at the API's output. `docker compose logs` shows what a service has printed:

```bash
docker compose logs api --tail 4
```

You'll see:

```text
... connection to server at "localhost" ... port 5432 failed: Connection refused
```

The API can't reach the database.

## 3. Fix a common problem

There are four mistakes in this file. You'll fix them one after the other, because each one teaches you something.

### Step 5: Mistake 1, localhost

The API looks for the database at `localhost`. On every computer, `localhost` means "myself". But each container has **its own** `localhost`. For the API, it means the API container, and there's no database in there.

The right address is the **service name**. Compose has a built-in phone book: every service can find the others by their names. So the address of the database is simply `db`.

### Step 6: Mistake 2, starting too early

`depends_on: db` starts the database first. But it only waits until the database container has *started*. Postgres then needs a few more seconds until it accepts connections. It's like a shop: the lights are on, but the door is still locked. The API knocks too early, gets no answer and gives up.

The solution has two parts. A **healthcheck** is a small test that Docker repeats until it succeeds. Then you tell the API to wait for it, with `condition: service_healthy`.

### Step 7: Mistake 3, everyone on one network

The file says nothing about networks, so Compose puts all three services on the same one. That means `web` can reach the database. Try it from inside `web`:

```bash
docker compose exec web nc -zv -w2 db 5432
```

- `docker compose exec web` runs a command inside the `web` container.
- `nc -zv -w2 db 5432` tries to connect to `db` on port 5432, and waits at most 2 seconds.

You'll see:

```text
db (...:5432) open
```

"Open" is bad news here. The solution is two networks: `frontend` for `web` and `api`, and `backend` for `api` and `db`. Only the API is on both, like the clerk in the bank.

### Step 8: Mistake 4, the open door

The database has `ports: "5432:5432"`. That opens it to everything that can reach your server. Containers on the same network don't need `ports` to talk to each other. **`ports` is only for access from outside.** So remove it.

### Step 9: Write the corrected file

```bash
nano compose.yaml
```

Make it look like this:

```yaml
name: lab08

services:
  web:
    image: nginx:alpine
    ports:
      - "127.0.0.1:8008:80"
    volumes:
      - ./web/default.conf:/etc/nginx/conf.d/default.conf:ro
    networks:
      - frontend
    depends_on:
      - api

  api:
    build: api
    image: lab08-api
    environment:
      DB_HOST: db
      DB_PASSWORD: lab-password
    networks:
      - frontend
      - backend
    depends_on:
      db:
        condition: service_healthy

  db:
    image: postgres:17-alpine
    environment:
      POSTGRES_PASSWORD: lab-password
    networks:
      - backend
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres -h 127.0.0.1"]
      interval: 2s
      timeout: 2s
      retries: 30

networks:
  frontend:
  backend:
    internal: true
```

What's new:

- `DB_HOST: db` uses the service name.
- `networks` under each service says which networks it joins. At the bottom, the two networks are created. `internal: true` means that nothing on it can reach the internet either.
- `healthcheck` runs `pg_isready` every 2 seconds. That's a tool from Postgres that asks "are you ready?".
- `ports` is gone from `db`.

### Step 10: Start again and test

```bash
docker compose down
```

`down` stops and removes the old containers. Now start the new version:

```bash
docker compose up -d --build
```

You'll notice that it waits for the database this time.

```bash
curl -s http://127.0.0.1:8008/notes
```

You'll see:

```text
["buy milk","learn Docker networks"]
```

The notes travel from the database through the API and the web server to you. Can `web` still reach the database?

```bash
docker compose exec web nc -zv -w2 db 5432
```

You'll see:

```text
nc: bad address 'db'
```

It can't even find the name. The vault is closed to customers.

### Step 11: Run a one-time job next to the app

Sometimes you need a short job that uses the database, for example to count the notes. The job must be on the right network. Look at what your networks are called:

```bash
docker network ls --filter name=lab08 --format '{{.Name}}'
```

You'll see:

```text
lab08_backend
lab08_frontend
```

Compose puts the project's name in front: `lab08` and `backend` become `lab08_backend`. In the first version, without your own networks, there was only one, and Compose called it `lab08_default`. **When you change the networks in the file, their names change too.** A script that still uses the old name then fails.

It's easier to let Compose do it:

```bash
docker compose run --rm api python -c "import os; print('looking for', os.environ['DB_HOST'])"
```

You'll see, at the end:

```text
looking for db
```

- `docker compose run` starts one more container of the service `api`, with your own command.
- It gets the same settings and the same networks as the service in the file, so you don't have to repeat anything.
- `--rm` removes it when it's finished.

## 4. A database in another project

In larger companies, one team looks after the database and another after the app. Each team has its own Compose file. Compose gives every project its own networks, so they can't see each other. Let's connect them.

### Step 12: Stop the first version

```bash
docker compose down
```

### Step 13: Give the database's network a fixed name

The database team's file is `part2/db/compose.yaml`:

```bash
nano part2/db/compose.yaml
```

Add the `networks` lines, under `db` and at the bottom:

```yaml
# The database team's project
name: lab08-db

services:
  db:
    image: postgres:17-alpine
    environment:
      POSTGRES_PASSWORD: lab-password
    networks:
      - shared
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres -h 127.0.0.1"]
      interval: 2s
      timeout: 2s
      retries: 30

networks:
  shared:
    name: lab08-shared
    internal: true
```

`name: lab08-shared` gives the network a name that other projects can use.

### Step 14: Let the app join it

```bash
nano part2/app/compose.yaml
```

```yaml
# The app team's project
name: lab08-app

services:
  web:
    image: nginx:alpine
    ports:
      - "127.0.0.1:8008:80"
    volumes:
      - ../../web/default.conf:/etc/nginx/conf.d/default.conf:ro
    networks:
      - frontend
    depends_on:
      - api

  api:
    build: ../../api
    image: lab08-api
    restart: on-failure
    environment:
      DB_HOST: db
      DB_PASSWORD: lab-password
    networks:
      - frontend
      - database

networks:
  frontend:
  database:
    external: true
    name: lab08-shared
```

- `external: true` means "this network already exists, so don't create it". Only `api` joins it.
- `restart: on-failure` starts the API again if it crashes. You need it here because `depends_on` can't look into another project. If the database isn't ready yet, the API simply tries again.

### Step 15: Start both

The database first, because it creates the network. `--wait` waits until it's healthy:

```bash
docker compose -f part2/db/compose.yaml up -d --wait
```

```bash
docker compose -f part2/app/compose.yaml up -d
```

```bash
curl -s http://127.0.0.1:8008/notes
```

You'll see:

```text
["buy milk","learn Docker networks"]
```

Two projects, one private connection between them.

### Step 16: Make sure everything is right

```bash
./check.sh
```

It starts and stops both versions by itself, so it takes a minute.

## 5. Summary

- Containers on the same network reach each other by **service name**. `localhost` means the container itself.
- Use several networks to keep things apart. Only the container in the middle is on both.
- `ports` is for access from outside. A database doesn't need it.
- Compose names a network after the project, such as `lab08_backend`. For a one-time job, use `docker compose run --rm`.
- `depends_on` with a `healthcheck` waits until the database is really ready.
- For another Compose project, use a network with a fixed name and `external: true`.

### The answer to the question

*If your Docker container needs to connect to a private network, how would you configure that in Docker Compose?*

"In Compose, services on the same network reach each other by service name, so my API connects to a host called db. To keep the database private, I make two networks: the web server is on the frontend, the database on the backend, and only the API is on both. I don't publish the database's port. I add a healthcheck and depends_on with service_healthy, so the API waits until the database is ready. If the database belongs to another project, I join its network as an external network."

### Check that you understood

<details><summary>Why can't the API reach the database at <code>localhost</code>?</summary>

Inside the API container, `localhost` is the API container itself. The database is in another container.

</details>

<details><summary>You remove <code>ports</code> from the database. Can the API still reach it?</summary>

Yes. `ports` is only for access from outside. Containers on the same network don't need it.

</details>

## 6. Practice (optional)

Prove that the database can't reach the internet in your first version. Start it again with `docker compose up -d`. Then try to connect from `db` to `1.1.1.1` on port 443.

<details><summary>Show the solution</summary>

```bash
docker compose -f part2/app/compose.yaml down && docker compose -f part2/db/compose.yaml down && docker compose up -d
```

```bash
docker compose exec db nc -z -w2 1.1.1.1 443
```

The command ends with an error and prints nothing useful. That's what `internal: true` does. An attacker in the database couldn't send your data anywhere.

</details>

### Clean up

```bash
../cleanup.sh 08
```

The password is written openly in this file. That's not good, and Lab 13 shows a better way.

**Next:** In Lab 9 you'll find out why a container keeps restarting.
