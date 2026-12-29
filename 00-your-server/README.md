# Lab 0: Set up your server

In the lessons you'll work on your own Linux server in the cloud. This page helps you create it and install Docker.

You can use **Azure** or **AWS**. Do step 1 for the one you have. Everything after that is the same.

We tested everything you do *on* the server with Ubuntu 24.04. We couldn't test the steps in the Azure and AWS websites, and they change now and then, so a button may have a slightly different name.

## 1. Create the server

A server in the cloud is a computer in a data center that you use over the internet. Azure calls it a **virtual machine** (VM), and AWS calls it an **EC2 instance**.

### If you use Azure

In the Azure portal, open **Virtual machines** and choose **Create**.

| Setting | Choose | Why |
|---|---|---|
| Image | Ubuntu Server 24.04 LTS, x64 | The lessons were tested on it |
| Size | `Standard_B2s_v2` (2 processors, 8 GB memory) | Enough for every lab. Avoid names with a `p`, such as `B2ps_v2`. Those have Arm processors |
| Login | SSH public key, user `azureuser` | Safer than a password. Azure gives you a key file to download |
| Open ports | SSH (22) | You need it to log in |
| Management | Auto-shutdown: on | Saves money if you forget to stop it |

Then open the server's **Networking** page. Edit the rule for SSH, and change the source from **Any** to **My IP address**.

### If you use AWS

In the AWS console, open **EC2** and choose **Launch instance**.

| Setting | Choose | Why |
|---|---|---|
| Image (AMI) | Ubuntu Server 24.04 LTS, 64-bit (x86) | The lessons were tested on it |
| Instance type | `t3.large` (2 processors, 8 GB memory) | Enough for every lab. Avoid `t4g`. Those have Arm processors |
| Key pair | Create one, and download the file | You log in with it |
| Allow SSH from | **My IP** | Nobody else can even try to log in |
| Storage | 30 GB | The labs use up to about 10 GB |

The user name on AWS is `ubuntu`.

### Make Changes to SG or NSG

AWS Security Groups (SGs) and Azure Network Security Groups (NSGs) are not actual, dedicated firewalls. They are cloud-native, stateful network traffic filtering mechanisms which decide who may connect to your server. You've just allowed only your own address, and only for logging in. Don't open anything else for now. If your address at home changes one day, you have to update this rule.

## 2. Log in

On a Mac or Linux laptop, protect your key file first. You need to do that only once:

```text
chmod 400 <key-file>
```

Copy the labs to the server. Replace the parts in `< >` with your own. `<user>` is `azureuser` on Azure and `ubuntu` on AWS:

```text
scp -i <key-file> docker-labs.tar.gz <user>@<your-server>:~
```

Then log in:

```text
ssh -i <key-file> <user>@<your-server>
```

You're on the server now. Unpack the labs here, not on your laptop:

```bash
tar xzf docker-labs.tar.gz
```

## 3. Install Docker

```bash
cd ~/docker-labs/00-your-server
```

```bash
./setup.sh
```

This script installs Docker and a few small tools. It takes a few minutes.

**Now log out and log in again.** Otherwise your user isn't allowed to use Docker yet:

```bash
exit
```

After you've logged in again, check that everything is ready:

```bash
cd ~/docker-labs/00-your-server && ./check.sh
```

You'll see a list with `✓ Right` in front of each line. If something says `✕ Wrong`, follow the tip next to it.

## 4. Open the lessons in your browser

The lessons are also a web page, with a menu for all labs. Your server can show it, so you can read it from any laptop.

### Start the page

Type this on your server:

```bash
docker run -d --name labs-page --restart unless-stopped -p 80:80 -v /home/ubuntu/docker-labs/docker-labs.html:/usr/share/nginx/html/index.html:ro nginx:alpine
```

On Azure, write `/home/azureuser` instead of `/home/ubuntu`.

This starts a small web server in a container. You'll learn what each part means in the lessons. It starts again by itself when your server restarts.

### Allow it in SG/NSG

A web page uses port 80, and your SG or NSG still blocks it.

- **AWS:** open **EC2**, your instance, **Security**, and click the security group. Choose **Edit inbound rules** and **Add rule**. The type is **HTTP**, and the source is **My IP**.
- **Azure:** open your server's **Networking** page and add an inbound port rule. The source is **My IP address**, the port is **80**, and the protocol is **TCP**.

The page has no password. Everyone you allow here can read it, so add only the addresses of people who need it.

### Open it

Type this into the address bar of your browser. You find the public IP address on the Azure or AWS website:

```text
http://<public-ip>
```

- Type `http://`, not `https://`.
- The public address can change when you stop and start your server.
- The **Copy** buttons may say "Failed", because browsers block them on `http` pages. Select the command with your mouse and copy it instead.

If the page doesn't open, type this on your server:

```bash
curl -I http://127.0.0.1
```

If you see `200 OK`, the page is running. Then check the SG/NSG rule and the address.

In the lessons, you'll see `labs-page` in some lists of containers, and an extra nginx line in Lab 15. That's normal. To remove the page, type `docker rm -f labs-page`, and delete the SG/NSG rule.

## 5. How to work with the lessons

Put two windows side by side: the lesson on one side, and your terminal on the other.

- **Type the commands yourself**, at least the short ones. You'll remember them better than if you copy them.
- **Compare** what you get with "You'll see". Three dots (`...`) mean that yours can be different there. Docker often prints a few more lines, and that's fine.
- **At the end, run `./check.sh`.** It tells you if everything works, and if not, which step to go back to.
- **Clean up** after each lesson with the last command on the page.

### If something goes wrong

| Problem | Solution |
|---|---|
| `permission denied` with `docker.sock` | Log out and in again |
| `port is already allocated` | An earlier lab is still running. Type `~/docker-labs/cleanup.sh all` |
| `the container name ... is already in use` | You've done this step before. Remove the old one with `docker rm -f <name>` |

### Next: Start with Lab 1.
