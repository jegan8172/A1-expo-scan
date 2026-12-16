# A1 Expo Leads

Staff at an expo scan a visitor's **QR code** or **visiting card**, check the details, and save them into one shared lead list.
Admins manage expos and staff accounts, see a dashboard, and export leads to Excel.

```
backend/   Node.js + Express API, MySQL
app/       Flutter app (Android, iPhone, web)
```

## 1. Database (MySQL 8)

```bash
mysql -u root -p < backend/sql/schema.sql
mysql -u root -p -e "CREATE USER 'a1_leads'@'%' IDENTIFIED BY 'StrongPassword'; GRANT ALL ON a1_expo_leads.* TO 'a1_leads'@'%';"
```

Tables: `users` (admin/staff logins), `expos`, `leads`.
Lead fields: company name, contact person, designation, phone, alt phone, email, website, company address, city, industry,
product interest, rating (hot/warm/cold), notes, source (qr/card/manual), scanned raw text, captured by, date/time.

## 2. API server (Node.js 18+)

```bash
cd backend
cp .env.example .env        # fill in DB details and a long random JWT_SECRET
npm install
npm run create-admin -- "Admin Name" admin@company.com StrongPass123
npm start                   # http://localhost:4000/api/health
```

In production run it with `pm2 start src/index.js --name a1-leads` behind Nginx with **HTTPS**
(phones block camera use and plain-http APIs in many cases). Set `CORS_ORIGIN` to the web app's address.

### API summary (all need `Authorization: Bearer <token>` except login)

| Method | Path | Who | What |
|---|---|---|---|
| POST | /api/auth/login | all | email + password → token |
| GET | /api/auth/me | all | current user |
| POST | /api/auth/change-password | all | change own password |
| GET/POST/PUT | /api/expos | read: all, write: admin | expos (`?active=1` for active only) |
| GET | /api/leads | all | list; filters `search, expo_id, industry, rating, captured_by, from, to, limit, offset` |
| GET | /api/leads/stats | all | dashboard numbers (same filters) |
| GET | /api/leads/check-duplicate | all | `?phone=&email=` |
| GET | /api/leads/export | all | Excel file (same filters) |
| POST | /api/leads | all | create (captured_by = logged-in user) |
| PUT | /api/leads/:id | staff: own leads, admin: all | update |
| DELETE | /api/leads/:id | admin | delete |
| GET/POST/PUT | /api/users | admin | staff accounts (create, disable, reset password) |

## 3. Flutter app

```bash
cd app
flutter pub get
flutter test                                  # card / QR parser tests
flutter run --dart-define=API_URL=https://api.yourdomain.com/api
flutter build apk --release --dart-define=API_URL=https://api.yourdomain.com/api
flutter build web --release --no-web-resources-cdn --dart-define=API_URL=https://api.yourdomain.com/api
flutter build ipa --dart-define=API_URL=https://api.yourdomain.com/api   # on a Mac
```

Upload `app/build/web` to any static host (same server under Nginx is fine).
For iOS set the deployment target to 15.5+ in `ios/Podfile` (needed by Google ML Kit).

### Screens
- **Login** – staff email + password.
- **Capture** – pick the current expo, then *Scan QR code*, *Scan visiting card* (camera or gallery), or *Type details*.
  The form is pre-filled; staff check it, add industry, product interest, hot/warm/cold and notes, then save.
  Duplicate phone/email shows a warning before saving.
- **Leads** – search, filter by expo / industry / rating / date, tap to edit, download Excel.
- **Dashboard** – totals, today, hot/warm/cold, leads by industry and by staff.
- **Admin** (admins only) – add expos and switch them on/off, add staff, reset passwords, block staff.

### How scanning works
- **QR**: reads vCard and MECARD contact QR codes fully. A website link QR fills only the website field. Plain-text QR is read like a card.
- **Visiting card**: Google ML Kit reads the text on the phone (free, offline, no API key), then `lib/utils/contact_parser.dart`
  sorts it into fields (email, website, phones with +91 formatting, company, name, designation, address, city from the PIN code).
  Card layouts vary, so staff should always check the form. The original scanned text is saved with each lead for checking.
- Card reading works in the Android/iPhone app. On the web version, use QR or type the details.

### Possible next steps
- AI card reading (higher accuracy, small cost per card) as an optional mode.
- Offline queue so leads save without network at the expo and sync later.
- Send a WhatsApp/email thank-you to the visitor after saving.
