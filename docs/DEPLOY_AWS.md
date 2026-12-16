# Deploy A1 Expo Leads on AWS (step by step)

**Setup:** one AWS EC2 server (Ubuntu) runs everything: MySQL database + Node.js backend + Nginx with HTTPS.
This is the simplest and cheapest setup, and it makes the later move to Google Cloud easy (one `mysqldump` file).

**சுருக்கம் (Tamil):** ஒரே ஒரு AWS server (EC2). அதில் MySQL database, Node.js backend, Nginx (HTTPS) மூன்றும் ஓடும்.
இது எளிமையானது, செலவும் குறைவு. பின்னர் Google Cloud-க்கு மாற்றுவதும் எளிது.

**Time needed:** about 1 to 1.5 hours.
**You need:** an AWS account, a domain name (example: `a1blowers.com`), and this GitHub repo.

> In every command below, replace the example values written in CAPITALS
> (like `YOUR_DB_PASSWORD`) with your own values.
> கீழே உள்ள command-களில் CAPITAL எழுத்தில் உள்ளவற்றை (உதா: `YOUR_DB_PASSWORD`) உங்கள் சொந்த மதிப்புகளால் மாற்றுங்கள்.

---

## Step 1: Create the server (EC2)

1. Log in to **AWS Console**, then pick the **Mumbai (ap-south-1)** region at the top right (closest to Chennai, so it's faster).
2. Search **EC2**, then click **Launch instance**.
3. Fill in:
   - **Name:** `a1-expo-leads`
   - **Image (AMI):** Ubuntu Server 24.04 LTS
   - **Instance type:** `t3.small` (2 GB RAM, recommended). `t3.micro` is free-tier but only 1 GB RAM, which is tight for MySQL.
   - **Key pair:** click *Create new key pair*, name it `a1-key`, type RSA, format `.pem`. It downloads `a1-key.pem`. **Keep this file safe**, because you can't download it again.
   - **Network settings:** tick **Allow SSH**, **Allow HTTPS**, **Allow HTTP**.
   - **Storage:** 20 GB.
4. Click **Launch instance**.

**Tamil:** AWS Console → EC2 → Launch instance. Ubuntu 24.04, t3.small தேர்வு செய்யுங்கள். Key pair (`a1-key.pem`) download ஆகும், அதை பத்திரமாக வைத்திருங்கள்.
SSH, HTTP, HTTPS மூன்றையும் tick செய்யுங்கள்.

## Step 2: Give the server a fixed IP (Elastic IP)

Without this, the IP changes when the server restarts.

1. EC2 → left menu **Elastic IPs** → **Allocate Elastic IP address** → Allocate.
2. Select it → **Actions → Associate Elastic IP address** → choose your `a1-expo-leads` instance → Associate.
3. Note the IP, for example `13.233.XX.XX`.

**Tamil:** Elastic IP உருவாக்கி server-உடன் இணையுங்கள். இந்த IP மாறாது. அதை குறித்து வையுங்கள்.

## Step 3: Point your domain to the server

At your domain provider (GoDaddy, Hostinger, etc.) → DNS settings → add a record:

| Type | Name | Value |
|---|---|---|
| A | `api` | your Elastic IP (e.g. `13.233.XX.XX`) |

This makes `api.a1blowers.com` point to the server. It can take 5 to 30 minutes to work.

**Tamil:** Domain DNS-ல் `api` என்ற A record சேர்த்து Elastic IP-ஐ கொடுங்கள். இதுதான் Google Cloud-க்கு மாறும்போது உதவும் (இதை மட்டும் மாற்றினால் போதும்).

## Step 4: Connect to the server

On your Windows PC, open PowerShell in the folder where `a1-key.pem` is:

```powershell
ssh -i a1-key.pem ubuntu@YOUR_ELASTIC_IP
```

Type `yes` the first time. You're now inside the server. All the next commands run **on the server**.

**Tamil:** PowerShell-ல் மேலே உள்ள `ssh` command மூலம் server-க்குள் நுழையுங்கள். இனிமேல் வரும் command-கள் அனைத்தும் server-ல் run செய்ய வேண்டும்.

## Step 5: Install the software

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y mysql-server nginx git certbot python3-certbot-nginx
curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
sudo apt install -y nodejs
sudo npm install -g pm2
```

Check: `node -v` should show v22.

**Tamil:** MySQL, Nginx, Git, Certbot (HTTPS), Node.js, PM2 ஆகியவற்றை install செய்கிறோம்.

## Step 6: Set up the database

```bash
sudo mysql_secure_installation
```
Answer: `Y` to remove anonymous users, `Y` to disallow remote root login, `Y` to remove the test database, `Y` to reload.

Now get the code and create the tables:

```bash
cd ~
git clone https://github.com/jegan8172/A1-expo-scan.git
cd A1-expo-scan
sudo mysql < backend/sql/schema.sql
sudo mysql -e "CREATE USER 'a1_leads'@'localhost' IDENTIFIED BY 'YOUR_DB_PASSWORD'; GRANT ALL ON a1_expo_leads.* TO 'a1_leads'@'localhost'; FLUSH PRIVILEGES;"
```

Use a strong `YOUR_DB_PASSWORD` (letters + numbers, at least 12 characters) and note it down.

**Tamil:** Database உருவாக்கி, `a1_leads` என்ற user-க்கு ஒரு வலுவான password கொடுங்கள். அந்த password-ஐ குறித்து வையுங்கள்.

> If the repo is **private**, GitHub will ask for a login during `git clone`. Use your GitHub username and a
> **Personal Access Token** (GitHub → Settings → Developer settings → Personal access tokens) as the password.

## Step 7: Set up the backend

```bash
cd ~/A1-expo-scan/backend
cp .env.example .env
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
```
Copy the long random text it prints. That is your `JWT_SECRET`. Now edit the file:

```bash
nano .env
```

Set these lines:
```
PORT=4000
DB_HOST=localhost
DB_PORT=3306
DB_USER=a1_leads
DB_PASSWORD=YOUR_DB_PASSWORD
DB_NAME=a1_expo_leads
JWT_SECRET=PASTE_THE_LONG_RANDOM_TEXT
JWT_EXPIRES_IN=7d
CORS_ORIGIN=*
```
Save: `Ctrl+O`, `Enter`, then exit: `Ctrl+X`.

> **Save a copy of `JWT_SECRET` somewhere safe.** You need the same value on Google Cloud later.
> **`JWT_SECRET`-ஐ பத்திரமாக copy எடுத்து வையுங்கள்.** Google Cloud-லும் இதே மதிப்பு தேவை.

Install and create the admin login:

```bash
npm install --omit=dev
npm run create-admin -- "Admin Name" YOUR_ADMIN_EMAIL YOUR_ADMIN_PASSWORD
```

Start it with PM2 (keeps it running and restarts it after a reboot):

```bash
pm2 start src/index.js --name a1-leads
pm2 save
pm2 startup
```
`pm2 startup` prints one `sudo env PATH=...` command. **Copy that line and run it.**

Test: `curl http://localhost:4000/api/health` should show `{"ok":true}`.

**Tamil:** `.env` file-ல் database password, JWT_SECRET கொடுங்கள். Admin login உருவாக்குங்கள்.
PM2 backend-ஐ எப்போதும் ஓட வைக்கும் (server restart ஆனாலும்).

## Step 8: Nginx + HTTPS

Create the Nginx site:

```bash
sudo nano /etc/nginx/sites-available/a1-leads
```

Paste this (change the domain):
```nginx
server {
    listen 80;
    server_name api.YOURDOMAIN.com;
    client_max_body_size 5m;

    location / {
        proxy_pass http://127.0.0.1:4000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

Turn it on:
```bash
sudo ln -s /etc/nginx/sites-available/a1-leads /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl reload nginx
```

Get the free HTTPS certificate (the domain from Step 3 must already be working):
```bash
sudo certbot --nginx -d api.YOURDOMAIN.com
```
Enter your email and agree. Choose **redirect** if it asks. The certificate renews automatically.

Test from your PC's browser: open `https://api.YOURDOMAIN.com/api/health`. It should show `{"ok":true}`.

**Tamil:** Nginx உங்கள் domain-ஐ backend-உடன் இணைக்கிறது. Certbot இலவச HTTPS (பூட்டு குறி 🔒) தருகிறது.
Browser-ல் `https://api.YOURDOMAIN.com/api/health` திறந்தால் `{"ok":true}` வர வேண்டும்.

## Step 9: Build the app for the live server

On **your PC** (not the server):

```powershell
cd E:\a1-expo-leads\a1-expo-leads\app
flutter build apk --release --dart-define=API_URL=https://api.YOURDOMAIN.com/api
```

The APK is at `app\build\app\outputs\flutter-apk\app-release.apk`. Share it with staff (WhatsApp, Google Drive) and install it on their phones.
They log in with accounts you create in the **Admin** tab.

**Tamil:** உங்கள் PC-ல் APK build செய்யுங்கள் (domain name உடன்). அந்த APK-ஐ staff phone-களில் install செய்யுங்கள்.
இப்போது Wi-Fi தேவையில்லை, internet இருந்தால் எங்கிருந்தும் app வேலை செய்யும்.

## Step 10: Daily backup (recommended)

On the server:
```bash
mkdir -p ~/backups
crontab -e
```
Choose `nano` if asked, and add this line at the bottom:
```
0 2 * * * sudo mysqldump a1_expo_leads > ~/backups/leads-$(date +\%F).sql
```
This saves a full database copy every night at 2 AM (server time, UTC).

**Tamil:** தினமும் இரவு database backup தானாக எடுக்கப்படும்.

---

## Updating the backend later

When the code changes on GitHub:
```bash
cd ~/A1-expo-scan && git pull
cd backend && npm install --omit=dev
pm2 restart a1-leads
```

## Useful commands

| What | Command |
|---|---|
| See backend logs | `pm2 logs a1-leads` |
| Restart backend | `pm2 restart a1-leads` |
| Backend status | `pm2 status` |
| Restart Nginx | `sudo systemctl reload nginx` |
| Manual DB backup | `sudo mysqldump a1_expo_leads > backup.sql` |

## If something goes wrong

- **Browser can't open `https://api...`:** check the DNS A record (Step 3), and that HTTP/HTTPS are allowed in the EC2 security group.
- **`{"ok":true}` works but app says "Cannot reach server":** the APK was built with the wrong `API_URL`. Rebuild it (Step 9).
- **Backend stops:** run `pm2 logs a1-leads` and look for the error, usually a wrong DB password in `.env`.
- **"Set a strong JWT_SECRET":** `JWT_SECRET` in `.env` is still the example value. Paste the random one from Step 7.

## Cost (approx.)

- `t3.small` in Mumbai: about **US$15–18 per month** (around ₹1,300–1,500), plus a little for storage.
- Elastic IP: free while attached to a running server.
- HTTPS certificate: free.

---

### Later: moving to Google Cloud
See the steps in the project thread: back up with `mysqldump`, import on Google Cloud, start the backend there with the **same `JWT_SECRET`**, then change the `api` DNS record to the new server's IP. The phones keep working without a new APK.
