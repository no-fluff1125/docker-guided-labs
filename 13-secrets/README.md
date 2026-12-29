# Lab 13: Keeping secrets out of sight

**The question this lab answers:** How do you handle secrets in Docker containers, and what are the tradeoffs between ENV vars, Docker Secrets, and external vaults?

**The short answer:** Never put a password into an image or a setting. Give it to the container as a file, only when it's needed. In large companies, a vault hands it out. You'll first see how easy it is to steal a badly kept password, and then do it right.

## 1. Example

A **secret** is anything that opens a door: a password, an access key or a token. (A **token** is a long code that works like a ticket.) Apps need secrets, for example to log in to their database.

The question is where to keep them. Compare it with your house key:

| Where the secret is | Your house key |
|---|---|
| In the image (`ENV` in the Dockerfile) | Engraved on your front door |
| In a setting (`-e` or `environment`) | On a string around your neck. Everyone who meets you sees it |
| In a file for this container only | In your pocket |
| In a vault | With a guard, who hands it over only if you can prove who you are, and writes it down |

An image is copied to many places: to registries, servers and laptops. Whatever is engraved in it goes along.

## 2. Do it together

First you'll play the thief. That's the best way to understand the danger.

### Step 1: Go to the lab folder and start the app

```bash
cd ~/docker-labs/13-secrets
```

```bash
./setup.sh
```

This creates two new secrets, which you'll need in part 3. Now start the badly built version:

```bash
docker compose up -d --build
```

It starts an app and a Postgres database. The app needs a password for the database. While its image was being built, it also needed a token to download a price list from a partner company.

### Step 2: Steal the password with docker inspect

Imagine you've found this container on a server. You don't have any of its files. Ask Docker for its settings:

```bash
docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' lab13-app-1 | grep PASSWORD
```

You'll see:

```text
DB_PASSWORD=pw-old-summer2024
```

That was easy. Everybody who may use Docker on this server can do that.

### Step 3: Steal it from the image

Perhaps you only have the image, because someone uploaded it to a registry. `docker history` shows how it was built:

```bash
docker history --no-trunc --format '{{.CreatedBy}}' lab13-app | grep -E 'TOKEN|PASSWORD'
```

`--no-trunc` shows the full lines instead of short ones.

You'll see:

```text
ENV DB_PASSWORD=pw-old-summer2024
RUN /bin/sh -c API_TOKEN=tok-old-4711 python fetch_prices.py # buildkit
```

Now you have the password **and** the partner's token. The token was used for only one second during the build. But Docker writes every `RUN` line into the image, and it stays there forever.

### Step 4: Steal it from inside

A program can read its own settings, and so can an attacker who gets into the container. Linux keeps them in a special file:

```bash
docker compose exec app sh -c "tr '\0' '\n' < /proc/1/environ | grep PASSWORD"
```

You'll see:

```text
DB_PASSWORD=pw-old-summer2024
```

Many programs also print all their settings into the log when they crash. Then the password is there too.

## 3. Fix a common problem

### Step 5: Think about what has leaked

These two secrets are burnt. You could remove them from the Dockerfile, but every old copy of the image still contains them. **A leaked secret has to be replaced. Deleting it isn't enough.** That's why `setup.sh` made new ones. They're in a folder that only you can open:

```bash
ls -ld secrets; ls -l secrets
```

You'll see:

```text
drwx------ ... secrets
-rw------- ... api_token.txt
-rw------- ... db_password.txt
```

### Step 6: Use the token only during the build

Docker has **build secrets** for this. The secret is visible for one single `RUN` line, as a file under `/run/secrets`. It never becomes a part of the image.

```bash
nano app/Dockerfile
```

Change the `RUN API_TOKEN=...` line, and delete the `ENV DB_PASSWORD=...` line:

```dockerfile
FROM python:3.11-slim
WORKDIR /app
RUN useradd --uid 10001 app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# The price list comes from a partner. Their server wants a token.
COPY fetch_prices.py .
RUN --mount=type=secret,id=api_token python fetch_prices.py

COPY app.py .
USER app
CMD ["python", "app.py"]
```

`--mount=type=secret,id=api_token` means: "for this line only, show me the secret called `api_token`". Now you have to hand it over when you build:

```bash
docker build -q --secret id=api_token,src=secrets/api_token.txt -t lab13-app app
```

`src` says which file the secret is in. Look at the history again:

```bash
docker history --no-trunc --format '{{.CreatedBy}}' lab13-app | grep fetch_prices.py
```

You'll see:

```text
RUN /bin/sh -c python fetch_prices.py # buildkit
```

The command is there, but the token isn't.

### Step 7: Hand over the password as a file

Docker Compose has **secrets** too. They're files that appear in the container under `/run/secrets`. The setting then holds only the *name of the file*, not the password:

```bash
nano compose.yaml
```

```yaml
name: lab13

services:
  app:
    image: lab13-app
    environment:
      DB_PASSWORD_FILE: /run/secrets/db_password
    secrets:
      - db_password
    depends_on:
      db:
        condition: service_healthy

  db:
    image: postgres:17-alpine
    environment:
      POSTGRES_PASSWORD_FILE: /run/secrets/db_password
    secrets:
      - db_password
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres -h 127.0.0.1"]
      interval: 2s
      timeout: 2s
      retries: 30

secrets:
  db_password:
    file: ./secrets/db_password.txt
```

- At the bottom, `secrets` says which secrets exist and where they come from.
- Under each service, `secrets` says who gets them.
- Many programs understand settings that end in `_FILE`. The Postgres image does, and so does our app.

### Step 8: Start with a fresh database

Postgres sets its password only once, when it creates its data. The old data still has the old password. So remove it. `-v` also removes the volumes, which is where the data is:

```bash
docker compose down -v
```

```bash
docker compose up -d
```

```bash
docker compose logs app --tail 1
```

You'll see:

```text
... PermissionError: [Errno 13] Permission denied: '/run/secrets/db_password'
```

You know this error from Lab 7. The file belongs to you, and only you may read it. But the app runs as user 10001. Let others read the file:

```bash
chmod 644 secrets/db_password.txt
```

Is that safe? Yes, because the **folder** is still closed. No other user on your server can get to the file. Only the container gets it, because you handed it over.

```bash
docker compose up -d
```

```bash
docker compose logs app --tail 1
```

You'll see:

```text
... connected to the database, running as user 10001
```

### Step 9: Be the thief once more

```bash
docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' lab13-app-1 | grep PASSWORD
```

You'll see:

```text
DB_PASSWORD_FILE=/run/secrets/db_password
```

All you get is the name of a file. The password is gone from sight.

### Step 10: Make sure everything is right

```bash
./check.sh
```

## 4. A vault in the cloud (optional)

A file is much better than a setting. But somebody still has to put it on the server and protect it. A **vault** solves that. The password isn't on the server at all. The server proves who it is, and the vault hands over the secret. It also writes down who asked for what.

You need your own cloud account for this part. It costs only a few cents, if you delete everything afterwards. We tested the programs against a stand-in for the cloud, not against a real account, so a small detail may look different for you.

Choose the cloud where your server runs.

### If your server is on Azure

The service is called **Key Vault**. Open **Cloud Shell**, the `>_` button at the top of the Azure portal. Create a file there with the contents of `cloud-vault/azure/create-vault.sh`, and run it with the names of your resource group and your server:

```text
RG=docker-labs VM=docker-labs-vm bash create-vault.sh
```

It creates a vault with a random password and allows your server to read it. At the end, it prints the address. Then, on your server:

```bash
docker build -q -t lab13-azure cloud-vault/azure
```

```text
docker run --rm -e VAULT_URL=https://<your-vault>.vault.azure.net lab13-azure
```

When you're done, delete the vault in the Azure portal.

### If your server is on AWS

The service is called **Secrets Manager**. Open **CloudShell**, the terminal symbol at the top of the AWS console. Create a file there with the contents of `cloud-vault/aws/create-secret.sh`, and run it with the ID of your server:

```text
INSTANCE=i-0123456789abcdef0 bash create-secret.sh
```

It stores a random password and gives your server a **role**, which is a kind of ID card that allows it to read this one secret. At the end, it prints your region. Then, on your server:

```bash
docker build -q -t lab13-aws cloud-vault/aws
```

```text
docker run --rm -e AWS_REGION=<your-region> lab13-aws
```

When you're done, run `delete-secret.sh` in CloudShell in the same way.

### What happened

In both cases you'll see something like "got the secret ... 24 characters". Look at the program `get_secret.py`. There's no password in it. It asks a special address that exists only inside your server. The cloud answers with a short-lived ID card, because it knows which server is asking. The program shows this card to the vault.

There's a catch: **the ID card belongs to the server, not to one container.** Other containers on the same server may be able to ask for it too. So allow the server as little as possible. Here, it may only read secrets, and on AWS only this one.

## 5. Summary

| Where | Good | Bad |
|---|---|---|
| `ENV` or `-e` | Simple | Visible in `docker inspect`, and often in logs |
| Compose secret (a file) | Simple, and not in the image or in `inspect` | An ordinary file. You have to protect it yourself |
| Docker Swarm secret | Stored encrypted, and only in memory in the container | You need Docker Swarm, which connects several servers |
| Vault (Key Vault, Secrets Manager) | Nothing on the server, clear rules, a record of who read what | More work to set up |

- For a build, use `RUN --mount=type=secret`.
- A leaked secret has to be replaced.

### The answer to the question

*How do you handle secrets in Docker containers, and what are the tradeoffs between ENV vars, Docker Secrets, and external vaults?*

"I never put secrets in an image: not in ENV, not in a RUN line, not in a file that I delete later, because the layers and the history keep them. For builds I use BuildKit secrets. At runtime I avoid environment variables, because docker inspect shows them. On a single server I use Compose secrets, which are files under /run/secrets. Swarm secrets are also encrypted where they're stored, but they need Swarm. In production I prefer a vault with the server's own identity, so no password is stored at all, and there's a record of every access. If a secret has leaked, I replace it."

### Check that you understood

<details><summary>You copy a password file into the image, and delete it in the next line. Is it safe?</summary>

No. The file is still in the earlier layer, and anyone who has the image can get it out.

</details>

<details><summary>Do Compose secrets work without Docker Swarm?</summary>

Yes. Many articles say they don't, but you've just used them. They're ordinary files, though, and not encrypted.

</details>

## 6. Practice (optional)

Read the secret from inside the app's container, to see that it's just a file. Show only its first three characters.

<details><summary>Show the solution</summary>

```bash
docker compose exec app head -c 3 /run/secrets/db_password
```

You'll see:

```text
pw-
```

</details>

### Clean up

```bash
../cleanup.sh 13
```

**Next:** In Lab 14 you'll lock down a container so that an attacker can't do much with it.
