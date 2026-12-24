# KaamNow

On-demand local services marketplace for Lahore, Pakistan, using an inDrive-style bidding model.
A customer posts a job, nearby verified workers send prices, the two sides negotiate, and the
customer books the worker they prefer.

This repository holds the **Django REST backend** and, in [`app/`](app/), the **Flutter client**.
The client runs on the web today. The same Flutter code base will build the Android and iOS apps
later, and talks to the backend only through the REST API and the booking WebSocket.

---

## 1. Current status

**Stage 1 (Backend MVP), Stage 2 (Advanced features) and Stage 3 (Flutter web client) are done,
and Stage 4 adds the admin dashboard to the web app.** Every backend feature below has its business logic, REST endpoint(s), validation and
automated tests. All 800 backend tests pass against PostgreSQL 16, and the Flutter app has 248
unit and widget tests plus a browser end-to-end run (see `app/README.md`).

### Stage 1: Backend MVP

| Feature | Where |
|---|---|
| JWT authentication (register, login, refresh with rotation, logout with blacklist, password reset/change) | `apps/accounts` |
| Roles (customer, worker, admin) and role-based permissions | `apps/common/permissions.py` |
| Customer and worker profiles | `apps/accounts` |
| Worker verification (private CNIC upload, admin approve/reject, audit log) | `apps/accounts`, `apps/dashboard` |
| Service categories (13 seeded, admin can add, update, activate, deactivate) | `apps/catalog` |
| Worker service listings | `apps/catalog` |
| Service requests with images, GPS and preferred time | `apps/jobs` |
| Nearby worker discovery (Haversine, PostGIS-ready interface) | `apps/common/geo.py`, `apps/jobs/services.py` |
| Price offers and comparison (price, rating, jobs, distance, experience, verification) | `apps/offers` |
| Price negotiation with full history | `apps/offers/services.py` |
| Booking with row locking and DB unique constraints (no double booking) | `apps/offers/services.py::accept_offer` |
| Booking status flow (confirmed, on the way, arrived, work started, completed, cancelled) | `apps/jobs` |
| Job completion: the customer taps **Job completed**. The worker can say they finished and remind the customer; if the customer does not answer in 24 hours (`JOB_AUTO_COMPLETE_HOURS`), the job completes on its own so the worker is free for new requests. The customer can answer "Not finished yet" with what is left | `POST bookings/{id}/complete/` (`{"confirm": true}`), `POST bookings/{id}/finished/`, `POST bookings/{id}/not-finished/`, `worker_finished_at` and `auto_complete_at` on bookings, `apps/jobs/services.py` |
| Completion code, kept for customers without the app (hashed, expiry, attempt limit, resend cooldown, rate limited). The app no longer uses it | `POST bookings/{id}/completion-otp/`, `apps/jobs/services.py` |
| Commission calculation (default 10%, admin-configurable) | `apps/billing` |
| Cash payment records and a balanced payment ledger | `apps/billing` |
| Ratings and reviews | `apps/reviews` |
| In-app notification history | `apps/notifications` |
| Admin API: dashboard, pending workers, bookings, revenue, commissions, reports, suspensions, audit log | `apps/dashboard` |

### Stage 2: Advanced features

| Feature | Where |
|---|---|
| Real-time chat: REST history + WebSocket delivery, read receipts, participants only | `apps/chat` |
| Live worker location: REST + WebSocket, distance and ETA to the job, short trail, 30-day retention | `apps/tracking` |
| WebSocket booking channel (chat, location, status events) with JWT auth and origin check | `apps/chat/consumers.py`, `config/asgi.py` |
| Personal live channel `ws/me/`: every new notification (offer accepted, new job, message...) reaches the signed-in user at once, even without Firebase; the app shows an alert with an Open button, updates the bell and reloads open lists (job feed, My Offers, bookings) | `apps/notifications/consumers.py`, `app/lib/ui/shell/home_shell.dart` |
| Firebase push notifications (device tokens, FCM HTTP v1 sender in Celery, dead-token cleanup) | `apps/notifications` |
| JazzCash hosted checkout with `pp_SecureHash` request signing and callback verification | `apps/billing/gateways/jazzcash.py` |
| Easypaisa hosted checkout (AES-encrypted request) with server-to-server inquiry before settling | `apps/billing/gateways/easypaisa.py` |
| Worker subscriptions (Free, Professional, Premium) with enforced benefits: commission rate and daily offer limit | `apps/billing` |
| Featured (sponsored) listings: paid placement at the top of category search results, clearly flagged `is_sponsored` | `apps/billing`, `apps/catalog`, `apps/jobs` |
| Emergency requests shown first to workers. No extra fee (Stage 43) | `apps/jobs`, `apps/billing` |
| Complaints and disputes (customers and workers report; admins review, resolve or reject; audited) | `apps/support` |
| Celery scheduled jobs: expire stale requests, expire unpaid online checkouts, expire plans and listings, purge old GPS points | `*/tasks.py`, `CELERY_BEAT_SCHEDULE` |
| Admin API for plans, subscriptions, featured listings, complaints, platform settings and extra revenue | `apps/dashboard` |

### Stage 3: Flutter client (web first)

| Feature | Where |
|---|---|
| Flutter app for customers and workers: web, Android and iPhone from the same code | `app/` |
| API client: response envelope, JWT refresh with one shared refresh call, readable errors | `app/lib/core/api_client.dart` |
| Customer: browse services, post a job (map pin or GPS, photos, emergency), compare offers and sort them, counter, book | `app/lib/ui/customer/` |
| Worker: verification (CNIC upload, services, base location), go online, job feed, send offers, negotiate | `app/lib/ui/worker/` |
| Both: bookings, live tracking over WebSocket, chat, Job completed button, cash payment, reviews, alerts, complaints | `app/lib/ui/bookings/`, `app/lib/ui/account/` |
| Backend APIs added for client apps: `GET app/config/` (public bootstrap) and `GET offers/` (worker's own offers) | `apps/common/views.py`, `apps/offers/views.py` |
| WebSocket origin check that accepts CORS-allowed web origins and native apps (no Origin header) | `apps/chat/origin.py` |

### Stage 4: Admin dashboard (web)

| Feature | Where |
|---|---|
| Admin dashboard in the same web app at `/admin`, for admin accounts only (customers and workers are redirected away) | `app/lib/ui/admin/`, `app/lib/app.dart` |
| Overview with live stats and charts; revenue for any date range with commissions due and collected | `overview_screen.dart`, `revenue_screen.dart` |
| Worker verification with an in-app CNIC viewer (documents fetched with the admin token, never by public URL) | `workers_screen.dart` |
| Users (suspend, reactivate), jobs, plans, featured listings, complaints, platform settings, audit log | `app/lib/ui/admin/` |
| Typed client for every admin endpoint | `app/lib/api/admin_api.dart`, `app/lib/models/admin_models.dart` |

It uses the admin API from Stages 1 and 2, so the backend is unchanged in this stage.

### Stage 6: Urdu

| Feature | Where |
|---|---|
| Whole customer and worker app in Urdu, right to left, in the Noto Nastaliq Urdu font; English by default (the browser language is ignored); a language menu in the top bar of every screen switches to Urdu, remembered on the device | `app/lib/l10n/`, `app/lib/core/locale_controller.dart` |
| Admin dashboard stays in English for admin accounts | `app/lib/app.dart` |
| The app sends `Accept-Language`; server error messages come back in Urdu (`LocaleMiddleware`, gettext) | `config/settings.py`, `locale/ur/` |
| Each user's language is saved on the account (`language`: `en` or `ur`, `PATCH /auth/me/`) and alerts are written in the recipient's language, whoever triggered them | `apps/accounts/models.py`, `apps/notifications/services.py`, `apps/common/i18n.py` |
| Service names in Urdu (`name_ur`, seeded for the 13 default services, editable by admins); every `category_name` follows the request language | `apps/catalog/` |

Editing server translations: change `locale/ur/LC_MESSAGES/django.po`, then run
`python scripts/compile_messages.py` (or `python manage.py compilemessages` with GNU gettext) and
commit both files. A test fails if the `.mo` file is out of date or a translation loses a `{placeholder}`.
App strings live in `app/lib/l10n/app_en.arb` and `app_ur.arb`; run `flutter gen-l10n` after editing.

### Stage 7: Installable web app (PWA)

| Feature | Where |
|---|---|
| Installs to the home screen on Android, desktop Chrome/Edge and iPhone (Safari, Share, then Add to Home Screen) with the KaamNow name, icon and colours; opens full screen like an app | `app/web/manifest.json`, `app/web/icons/`, `app/web/index.html` |
| "Install KaamNow" card on the customer and worker home screens (until installed or dismissed) and an Install app row on the account screen; iPhone users get the steps instead | `app/lib/core/install/`, `app/lib/ui/widgets/install_widgets.dart` |
| Service worker: app files fetched network-first with an offline copy, a bilingual offline page, and **no caching of API, WebSocket or media responses** (bookings, prices, chats and personal data always come from the server) | `app/web/sw.js`, `app/web/offline.html` |
| Branded loading screen while the app starts | `app/web/index.html` |

Installing needs HTTPS, which the production stack in `deploy/` already provides.

### Stage 8: Push notifications in the web app

| Feature | Where |
|---|---|
| Standard Web Push with VAPID keys (works in Chrome, Edge, Firefox, Safari on Mac, and on iPhone once the app is installed). No Firebase account needed. Payloads are encrypted for each browser (RFC 8291, checked against the RFC test vector) | `apps/notifications/webpush.py` |
| Each browser's subscription is saved per user; subscribing again from the same browser moves it to whoever is signed in, signing out removes it, and subscriptions the push service reports as gone are switched off | `apps/notifications/models.py` (`WebPushSubscription`), `views.py`, `tasks.py` |
| Every in-app alert is also sent as a push, in the user's language, with a link to the right screen (offer, booking, chat, job, complaint, plan); chat messages replace each other instead of piling up | `apps/notifications/tasks.py` (`send_web_push`, `deep_link`) |
| Only real push-service hosts are accepted as endpoints, so the server cannot be pointed at internal URLs | `webpush.validate_subscription` |
| "Get alerts" card on the customer home and worker job feed, and a "Notifications on this device" switch on the account screen; iPhone users are told to install the app first | `app/lib/core/push/`, `app/lib/ui/widgets/push_widgets.dart` |
| The service worker shows the notification and opens the right screen when it is tapped | `app/web/sw.js` |

Turn it on by generating keys once with `python manage.py generate_vapid_keys` (or `deploy/new-env.sh`,
which does it for you) and setting `WEBPUSH_VAPID_PUBLIC_KEY` and `WEBPUSH_VAPID_PRIVATE_KEY`. Without
them the app hides the push options and keeps showing alerts inside the app. Firebase (FCM) push for
the future mobile apps still works alongside it when configured.

### Stage 9: Android app

| Feature | Where |
|---|---|
| The same Flutter app builds for Android, with the KaamNow name, icon and splash screen, package `pk.kaamnow.app` | `app/android/` |
| GitHub builds the APK on every pull request and push to `main`; download it from the run's Artifacts | `.github/workflows/android.yml` |
| The app is run on an Android 14 emulator against a real backend with the demo accounts: customer and worker sign-in, services from the server, Urdu switch, sign-out | `app/integration_test/app_test.dart` |
| JazzCash / Easypaisa checkout opens inside the app (https only); the server still confirms every payment from the gateway's callback | `app/lib/core/checkout_launcher_mobile.dart` |
| Release builds use https only; sign-in tokens are excluded from phone backups; only location (never in the background) and, for voice notes, the microphone are asked for | `AndroidManifest.xml`, `res/xml/data_extraction_rules.xml` |
| Play Store signing from `android/key.properties` or GitHub secrets | `app/android/app/build.gradle.kts`, `app/README.md` |

### Stage 10: Phone verification and password reset by SMS

| Feature | Where |
|---|---|
| Customers and workers confirm their phone number with a 6-digit SMS code before posting jobs or sending offers (admins exempt; on once a real SMS service is set up) | `apps/accounts/phone.py`, `POST auth/phone/send-code/`, `POST auth/phone/verify/` |
| "Forgot password" by SMS code, signing the account out on every other device; the email link still works for accounts with an email | `POST auth/password-reset/`, `POST auth/password-reset/sms-confirm/` |
| Codes are random, stored only as an HMAC, expire after 10 minutes, burn after 5 wrong tries, can be re-sent after 60 seconds, at most 5 per number per day, and never appear in an API response; the reset request answers the same whether or not the number has an account | `apps/accounts/phone.py`, `views.py` |
| SMS through Twilio, or written to the server log while developing; messages in the user's language | `apps/common/sms.py` |
| App: "Confirm your phone number" screen after sign-up (with resend timer and "not your number? log out") and a "Forgot password" screen | `app/lib/ui/auth/verify_phone_screen.dart`, `forgot_password_screen.dart` |

Set it up with `SMS_BACKEND=twilio` and the three `TWILIO_*` values (see `deploy/README.md`).

### Stage 11: iPhone app

| Feature | Where |
|---|---|
| The same Flutter app builds for iPhone (iOS 15+), with the KaamNow name, icon and launch screen, bundle id `pk.kaamnow.app`, portrait only | `app/ios/` |
| Permission prompts explain why location, camera and photos are needed; internet traffic is https only (plain http only to the local network for development) | `app/ios/Runner/Info.plist` |
| GitHub builds the app on a Mac and runs it on an iPhone simulator against a real backend: customer and worker sign-in, services from the server, Urdu switch, sign-out | `.github/workflows/ios.yml`, `app/integration_test/app_test.dart` |
| JazzCash / Easypaisa checkout opens inside the app on iPhone too | `app/lib/core/checkout_launcher_mobile.dart` |

Publishing needs an Apple Developer account (TestFlight, then the App Store); see `app/README.md`.

### Stage 12: push notifications in the Android and iPhone apps

| Feature | Where |
|---|---|
| The phone apps ask permission, register the phone with the server and remove it again on sign-out or when switched off; the token is refreshed automatically | `app/lib/core/push/push_mobile.dart`, `push_controller.dart`, `POST/DELETE notifications/devices/` |
| Tapping a notification opens the right screen (the booking, its chat, the job); while the app is open, alerts show as a bar with an "Open" button | `app/lib/app.dart` |
| Offers, chat and booking changes arrive as urgent alerts with sound (Android channel "Bookings and messages", iPhone high priority); messages from one chat are grouped | `apps/notifications/fcm.py`, `tasks.py`, `MainActivity.kt` |
| Status bar icon and colour on Android; push permission and background delivery on iPhone | `AndroidManifest.xml`, `Runner.entitlements`, `Info.plist` |

It switches on with a free Firebase project: see "Push notifications on phones" in `app/README.md`.
Until then the apps work as before, with alerts inside the app.

### Stage 13: worker payouts and commission settlement

When a customer pays online, KaamNow holds the money and owes the worker their share. When a customer pays
cash, the worker holds it and owes KaamNow the commission. This stage settles both.

| Feature | Where |
|---|---|
| Worker wallet: online earnings held minus cash commission owed, over jobs not yet settled | `apps/billing/wallet.py`, `GET payments/wallet/` |
| The worker asks to be paid the whole balance (from a minimum, Rs 500 by default) to JazzCash, Easypaisa or a bank account (IBAN); the number is checked and shown only to them and admins; they can cancel while it is open | `POST payments/payouts/`, `POST payments/payouts/{id}/cancel/` |
| Admins see open requests, send the money, then mark it paid with the transaction ID or decline it with a reason. The worker is told, the action is in the audit log, and the ledger records the payout and the commission it settled | `admin/settlements/` (`mark-paid`, `reject`), app: admin **Payouts** page |
| A worker who owes commission pays it with JazzCash or Easypaisa; it counts only once the server verifies the gateway's callback, and a failed or expired payment puts the jobs back in the wallet | `POST payments/commission/pay/` |
| Commission handed in at the office or sent by bank transfer: the admin records it with a receipt number (audited); a list shows every worker who owes | `POST admin/workers/{id}/record-commission/`, `GET admin/worker-balances/?owing=true` |
| Workers who owe more than a limit (Rs 5,000 by default, 0 turns it off) cannot send offers until they pay | `check_commission_debt` in offer creation, admin settings |
| Each settlement takes the jobs it covers with it, so no money is counted twice; one open settlement per worker; rows are locked while settling | `WorkerSettlement`, `Commission.settlement` |

The money itself moves outside the app: admins send payouts from KaamNow's JazzCash, Easypaisa or bank account.
Automatic payouts through a gateway's disbursement API can be added later.

### Stage 14: Google Maps

| Feature | Where |
|---|---|
| Maps (job location picker, live tracking with the worker's trail, worker base location, admin worker view) use Google Maps once a key is set, on the web, Android and iPhone; OpenStreetMap until then | `app/lib/ui/widgets/map_view.dart`, `app/lib/core/maps/` |
| Web: the key comes from the server (`GOOGLE_MAPS_BROWSER_KEY`, sent in app config), so adding it needs no rebuild; Google's script loads only then, and the app falls back to OpenStreetMap if it cannot load | `apps/common/views.py`, `maps_loader_web.dart` |
| Android and iPhone: the key is built in from the GitHub variable `GOOGLE_MAPS_API_KEY` (manifest and Info.plist) | `build.gradle.kts`, `AppDelegate.swift`, `.github/workflows/` |
| Browser check with and without a key | `app/e2e/maps.js` |

Set it up: see "Google Maps" in `app/README.md`.

### Stage 15: refunds and payment disputes

KaamNow sends refunds itself (from the JazzCash or Easypaisa merchant portal, a bank or in cash) and records
each one here with its reference, so the books, the worker's wallet and the customer all agree.

| Feature | Where |
|---|---|
| Admins see every payment with who paid, the worker, the gateway transaction ID and past refunds; filter disputed, completed or refunded | `GET admin/payments/` (`?status=`, `?refunded=true`, `?search=`), app: admin **Payments** page |
| Refund a completed booking payment in full or in part (several refunds, never more than was paid), with the method, reference, reason and an optional complaint about that booking. The customer is told, the ledger gets a `customer_refund` entry, and it is in the audit log | `POST admin/payments/{id}/refund/`, `apps/billing/refunds.py` |
| Optionally charge the worker their share of the refund (the refund times their earning over the amount paid). It goes into their wallet as a charge and is settled with their next payout or commission payment; otherwise KaamNow pays it | `WorkerAdjustment`, `apps/billing/wallet.py` |
| Disputed payments (money reported after the checkout closed, or an amount that does not match) are never settled automatically. After checking the merchant portal an admin **accepts** it (it becomes the booking's payment, refused if the booking is already paid), records that it was **refunded**, or **rejects** it (no money arrived). A note is required, the customer is told, and it is audited | `POST admin/payments/{id}/resolve/` |
| The customer sees what was refunded on the booking; the revenue page shows refunds paid | booking detail, `GET admin/revenue/` (`refunds_paid`) |

### Stage 16: promo codes and referrals

Discounts are paid by KaamNow: the customer pays less, and the worker still earns their full share.

| Feature | Where |
|---|---|
| Admins create promo codes: percent off (with an upper limit) or rupees off, smallest booking, one service only, start and end dates, total uses, uses per customer, first booking only. Codes are switched off rather than deleted, and the list shows how often each was used and how much it gave away. Every change is audited | `admin/promo-codes/` (list, create, update), app: admin **Promo codes** page |
| The customer types a code when paying and sees the new amount before choosing cash or online. The server works out every amount from the booking, never from the app, and gives a clear reason when a code cannot be used | `POST promos/check/` (throttled), `POST payments/` with `promo_code` and `use_credit` |
| A code (and credit) is held while a payment is open, so a code with one use left cannot be spent twice at once. It is given back if the payment fails, expires or is replaced, and made final when it is confirmed | `apps/promotions/services.py` (`hold`, `release`, `on_completed`) |
| Promo code and credit together never take off more than a set share of a booking (50% by default), so every payment stays above zero | admin settings `max_discount_percent` |
| Wallet: with a cash payment, the worker received the discount less in cash, so it comes off the commission they owe; with online payments KaamNow still owes them their full share. The ledger records a `promo_discount` entry | `Commission.discount_amount`, `apps/billing/wallet.py` |
| Everyone has an invite code and link to share. A new customer who signs up with it gets welcome credit (Rs 100 by default). When their first booking of Rs 500 or more is paid, the inviter is rewarded (Rs 200 by default): customers as credit for their next booking, workers as money in their wallet | `GET referrals/me/`, `referral_code` on `POST auth/register/`, app: Account → **Invite friends**, invite link `/register?ref=CODE` |
| Admins set the invite reward, welcome credit, smallest qualifying booking and the discount cap | `GET/PATCH admin/settings/`, app: admin **Settings** |

### Stage 17: worker availability and time slots

Workers say when they work, and customers see when workers are free, so nobody gets a job they cannot do.

| Feature | Where |
|---|---|
| Workers set their working days and hours for each day of the week (Pakistan time), or leave it as "available any time" (the default, so existing workers are not affected) | `GET workers/{id}/slots/?date=` · `GET/PUT workers/me/schedule/`, app: Account → **My working hours** |
| Workers add days off (holiday, wedding, leave) up to 90 days at a time and remove them again. The reason stays private | `POST workers/me/time-off/`, `DELETE workers/me/time-off/{id}/` |
| A request has a start time and an expected length (1 to 8 hours, 2 by default). A worker counts as free only when the whole window is inside their hours, not on a day off, and does not overlap another active booking | `duration_minutes` on `POST requests/`, `apps/scheduling/services.py` |
| New job alerts and the worker job feed only include workers who are free for the job. Emergency jobs skip hours and days off (a worker who switched on "available" can take them) but still respect other bookings | `find_nearby_workers(window=...)`, `open_requests_for_worker` |
| A worker cannot send an offer for a time they are not free (`worker_off_hours`, `worker_time_off`, `worker_busy`, HTTP 409). Accepting an offer re-checks under a row lock, so two customers cannot book the same worker for overlapping times | `create_offer`, `accept_offer` |
| When posting a job, the customer sees the day's 2-hour slots with how many matching workers nearby are free in each, and taps one to choose it. Only counts are shown, never who | `GET requests/slots/?category=&latitude=&longitude=&date=`, app: **Post a job** |
| Offers, requests and bookings show the time window ("3 Dec, 10:00 AM to 12:00 PM"), and a worker's public profile shows their working hours | app |

### Stage 18: favourite workers and rebooking

Customers can go back to a worker they liked instead of starting from scratch.

| Feature | Where |
|---|---|
| Customers save workers with a heart on the worker's profile, up to 100. Only verified, active workers are listed, and each customer sees only their own list | `GET/POST favourites/`, `DELETE favourites/{worker_id}/`, `is_favourite` on `GET workers/{id}/` |
| Workers who finished a job for the customer are listed too, most recent first, so they can be booked again without saving them first | `GET favourites/recent/`, app: **My workers** (home screen and Account) |
| **Book again** opens Post a job for that one worker. It shows only that worker's services, and their free and busy 2-hour slots for the chosen day | `GET workers/{id}/slots/?date=` (customers only, free or not, no details) |
| A book-again job goes only to that worker: only they get the alert, see it in their feed and can send an offer. The server refuses it straight away (HTTP 409, nothing saved) if the worker is offline, doesn't offer that service, doesn't cover the address, or isn't free at that time (`worker_unavailable`, `worker_too_far`, `worker_off_hours`, `worker_time_off`, `worker_busy`). Emergency jobs always go to everyone | `worker` on `POST requests/`, `invited_worker` on requests, `is_direct` in the worker's view |
| If the worker can't make it, they tap **I cannot take this job**. The customer is told, and the job goes to the other free workers nearby. The customer can also send it to everyone at any time | `POST requests/{id}/decline/` (invited worker), `POST requests/{id}/open-to-all/` (customer) |

### Stage 19: booking reminders and no-shows

Fewer missed jobs: both sides are reminded before a job, and a no-show can be reported and reviewed.

| Feature | Where |
|---|---|
| The customer and the worker get a reminder the day before (when the job is more than 3 hours away) and an hour before each booked job, in their own language. The customer's reminder names the worker; the worker's names the job and area, never the address. Emergency jobs, jobs booked minutes ago and jobs already under way are skipped. Each reminder is sent once, however often the task runs | Celery beat `send-booking-reminders` (every 5 minutes), `apps/reminders/services.py` |
| Anyone can turn reminders off | `booking_reminders` on `GET/PATCH auth/me/`, app: Account → **Job reminders** |
| Admins can also send the one-hour reminder by SMS (it costs money per message). If an SMS fails, the in-app and push reminders still go out | admin settings `reminder_sms_enabled` |
| If the worker hasn't come 30 minutes after the start, the customer can report it. If the customer isn't there 30 minutes after the worker arrived, the worker can report it. Reporting cancels the booking, tells the other side and alerts admins. It can only be reported once per booking | `POST bookings/{id}/no-show/`, `no_show` on bookings (`you_can_report`, `opens_at`, `reported`), admin settings `no_show_grace_minutes` |
| Admins see each report, how many reports the person has in total, and confirm or dismiss it. Dismissed reports don't count. Every review is audited | `GET admin/no-shows/`, `POST admin/no-shows/{id}/review/`, app: admin **No-shows** page |

### Stage 20: repeating jobs

For work that comes back (cleaning, AC service, gardening, tuition): a customer can have a job done every week, every two weeks or every month by the same worker, without posting it again each time.

| Feature | Where |
|---|---|
| On any booking that wasn't cancelled, the customer taps **Repeat this job**, chooses how often and the first visit (2 hours to 60 days ahead). The job details and address are copied from the booking, and the worker is told | `POST recurring-jobs/from-booking/`, app: booking page → **Repeat this job** |
| Two days before each visit, the job is posted as a book-again request for the usual worker, so only they see it. If they can't take it then (off that day, busy, offline, too far), it goes to every free worker nearby and the customer is told. If it can't be posted at all, the customer is told why. Each visit still goes through a normal offer and accept, so the price is agreed every time. A visit is never posted twice, and visits missed while the server was down are skipped, not posted late | Celery beat `create-recurring-visits` (every 15 minutes), `apps/recurring/services.py` |
| The customer can skip the next visit, pause and resume (visits missed while paused are skipped), change how often or the next date or the budget, and stop repeating. Recent visits show where each one went | `GET recurring-jobs/`, `PATCH recurring-jobs/{id}/`, `POST recurring-jobs/{id}/skip-next/`, `/pause/`, `/resume/`, `/cancel/`, app: Account → **Repeating jobs** |
| The worker sees the repeating jobs they do (customer's first name and area only, no address) and can step away. Future visits then go to every free worker nearby, and the customer is told | `POST recurring-jobs/{id}/leave/`, app: Account → **Repeating jobs** |

### Stage 21: safety (SOS and trip sharing)

Strangers come into people's homes, so both sides get a way to raise an alarm, and family can follow a job.

| Feature | Where |
|---|---|
| Customers and workers add up to 3 emergency contacts (family or friends) | `GET/POST safety/contacts/`, `DELETE safety/contacts/{id}/`, app: Account → **Emergency contacts** |
| During a job (and up to an hour after it), a red **SOS** button is on the booking page. Pressing it, after a confirm that says to call 15 or 1122 first if in danger, alerts every admin at once and texts the person's emergency contacts with their number and a link to follow the job. The other side of the booking is **not** told, so pressing SOS never escalates a situation. A worker's last GPS position is attached. Pressing again while an alert is open doesn't make a second one. If SMS fails, the alert still goes through | `POST bookings/{id}/sos/`, `safety` on bookings (`can_sos`, `sos_status`) |
| Admins see open alerts first, with both phone numbers, the address and the position, mark them as being handled (the person is told) and resolved. Every step is audited | `GET admin/sos-alerts/`, `POST admin/sos-alerts/{id}/handle/`, app: admin **SOS alerts** page |
| **Share with family** makes a private link (optionally texted to emergency contacts). It shows the job, its status and the worker's name, rating and verification, and the worker's position only while they are on the way. It never shows phone numbers or the address. Only a hash of the link is stored. It stops working 3 hours after the job, when shared again, or when turned off | `POST/DELETE bookings/{id}/share/`, public `GET safety/shared/{token}/`, app: `/share/{token}` page (no sign-in), `TRIP_SHARE_URL` |

### Stage 22: worker portfolio photos

Customers choose between offers mostly on trust, so workers can show real photos of their past work.

| Feature | Where |
|---|---|
| Workers add up to 12 photos with a caption and the service. Each upload must be a real JPEG, PNG or WEBP within the size limit. It is then re-encoded: turned upright, shrunk to at most 1600 px, and saved **without EXIF**, so a photo taken in a customer's home never carries that home's GPS position or camera details | `GET/POST workers/me/portfolio/`, app: Account → **My work photos** |
| Workers edit captions, put photos in order and delete them (the file is deleted too). A photo can be linked to a job they finished on KaamNow, which shows "From a KaamNow job" | `PATCH/DELETE workers/me/portfolio/{id}/`, `POST workers/me/portfolio/reorder/`, `booking` on upload |
| Customers see **Past work** on a verified worker's profile and can open each photo full screen | `portfolio` on `GET workers/{id}/`, `GET workers/{id}/portfolio/` |
| Admins see every photo, newest first, and hide anything unsuitable with a reason. The worker is told why and still sees the photo marked as hidden; customers don't. Hiding and showing are audited | `GET admin/portfolio-photos/`, `POST admin/portfolio-photos/{id}/hide/`, `/unhide/`, app: admin **Portfolio photos** page |

### Stage 23: saved addresses

Most customers post from the same few places, so they can save them once and pick one with a tap.

| Feature | Where |
|---|---|
| Customers save up to 10 places: one **Home**, one **Work** and any number of named places (like "Ammi's house"), each with its map pin, address and area. Only the owner can see, change or delete them | `GET/POST addresses/`, `GET/PATCH/DELETE addresses/{id}/`, app: Account → **Saved addresses** |
| One address is used first. The first one saved gets this automatically, the customer can choose another, and when it is deleted the oldest remaining one takes over | `POST addresses/{id}/make-default/`, `make_default` on create and edit |
| **Post a job** starts at the address used first and shows each saved place as a chip that fills in the pin, address and area. Moving the pin or typing a new address offers **Save this place**. A job opened from the map keeps that pin | app: Post a job → Location |
| The API can post a job straight from a saved address. The server fills the pin, address and area from it, and refuses another customer's address | `saved_address` on `POST requests/` |

### Stage 24: worker earnings reports

Workers can see how much they earned in any week, month or date range, where it came from, and download a statement.

| Feature | Where |
|---|---|
| Earnings for This week, This month, Last month, This year or chosen dates (up to 366 days), compared with the same number of days just before. Shows jobs done, the average per job, what customers paid, the commission, and any refund shares taken off | `GET payments/earnings/report/`, app: Earnings → **Earnings reports** |
| A bar for each day, week or month (picked automatically for the length of the range, or set with `group`). Days without jobs show as zero. Tapping a bar shows that day's amount and jobs | `series` in the report |
| Split by service and by how customers paid: cash (the worker holds it), online (KaamNow holds it) or not paid yet | `by_service`, `by_payment` in the report |
| A CSV statement with one row per job and per refund share, oldest first, and a total row. It has no customer names, phone numbers or addresses, follows the app language (Urdu headers open correctly in Excel), and a job title can't run as a spreadsheet formula. The web app downloads it; the phone app opens the share sheet to save it or send it | `GET payments/earnings/statement/`, `THROTTLE_STATEMENT` |
| Days follow Pakistan time, so a job finished at 1 AM counts on the new day | |

### Stage 25: customer receipts

Every payment that has gone through gets a receipt, in the app and as a PDF.

| Feature | Where |
|---|---|
| A receipt with its number, date, booking, who paid, who did the work, the service and job, the job price, emergency fee and discount (with the promo code), the total, how it was paid and the gateway transaction ID. Refunds are listed with the amount paid after them. Worker plan and featured-listing payments get one too | `GET payments/{id}/receipt/`, app: booking → Payment → **Receipt** |
| The PDF (A5) is in English or Urdu. Urdu receipts are right to left in Noto Nastaliq Urdu, with numbers and IDs kept left to right. The language comes from `?lang=`, then the app's language, then the user's saved language | `GET payments/{id}/receipt/pdf/`, app: **Download PDF** (browser download on the web, share sheet on phones), `THROTTLE_RECEIPT` |
| Only the payer, the booking's worker and admins can open a receipt, and only once the payment has gone through. Receipts show no phone numbers, addresses or commission | |
| The company name, address and an optional tax number (NTN) on receipts are settings | `RECEIPT_COMPANY`, `RECEIPT_ADDRESS`, `RECEIPT_TAX_NUMBER` |

### Stage 26: worker levels and badges

Good workers earn a level that customers see, and every worker can see what the next level needs.

| Feature | Where |
|---|---|
| Four levels, worked out by the server (never set by hand), each needing everything below it: **New**; **Rising** (3 jobs, rating 4.0+ once rated); **Trusted** (15 jobs, 4.3+ from at least 5 reviews, at most 1 confirmed no-show and at most 10% of bookings cancelled by the worker in the last 90 days); **Top rated** (50 jobs, 4.7+ from at least 20 reviews, no confirmed no-shows and at most 5% cancelled in 90 days). Only verified workers go above New | `apps/levels/services.py` |
| Badges: Verified, 100+ jobs, 5+ years experience, Customer favourite (saved by 5+ customers), Always on time (10+ jobs in 90 days with no confirmed no-show) | `badges` on workers |
| Levels refresh when a job is completed or reviewed, when the worker cancels, when a no-show is confirmed, on verification or rejection, and every night (old no-shows and cancellations drop out of the 90 days). Moving up sends a notice in the worker's language; moving down is silent | beat `refresh-worker-levels` |
| Customers see the level on offers and worker profiles, and badges on profiles. Listings can be filtered and sorted by level | `level`, `badges` on `GET workers/{id}/` and offers, `worker_level` on `GET services/workers/`, `?min_level=`, `?ordering=-worker__level_rank` |
| Workers see their level, badges and a checklist for the next level with their own numbers | `GET workers/me/level/`, app: Account → **My level** |

### Stage 27: fixed-price service packages

Workers can sell set jobs at a set price, like "AC service, Rs 2,500, 90 minutes". Customers book a
time the worker is free and the booking is confirmed straight away, with no offers or bargaining.

| Feature | Where |
|---|---|
| Workers add up to 10 packages, each for a service they offer: name, fixed price (within the usual offer limits), 30 to 480 minutes, up to 8 "what's included" lines and a description. They can edit, pause or delete them | `GET/POST workers/me/packages/`, `PATCH/DELETE workers/me/packages/{id}/`, app: Account → **My packages** |
| Customers see packages on worker profiles and can browse them by service. With a default saved address, only workers who cover it are listed. Best levels and ratings come first | `GET workers/{id}/packages/`, `GET packages/?category=&latitude=&longitude=&max_price=`, `GET packages/{id}/`, app: Home → **Fixed-price packages** |
| Booking a package checks everything a normal booking does in one transaction: verified phone, worker verified and available, the address inside their radius, the time free (working hours, days off, other bookings), at most 3 active bookings, and no double booking of the same package and time. If any check fails nothing is saved | `POST packages/{id}/book/` (throttled like offers) |
| A package booking is an ordinary booking underneath (request, offer and booking rows at the package price), so tracking, chat, completion, payment, promo codes, receipts, reviews and cancellations all work unchanged. The worker gets a "New package booking" notice in their language | `package` on requests, `package_id` on bookings |
| Paused packages, packages for a service the worker dropped, and packages of unverified or suspended workers are never shown or bookable. Deleting a package keeps its bookings | |
| Admins can hide a misleading package with a reason (audited); the worker is told why and sees it on the package | `GET admin/packages/`, `POST admin/packages/{id}/hide/` and `unhide/`, app: Admin → **Service packages** |

### Stage 28: late cancellation fee

Customers who cancel late pay a small fee that goes to the worker (all of it: KaamNow takes no commission on a cancelled job) for the time they set aside or spent travelling. Workers never pay it.

| Feature | Where |
|---|---|
| Rules, all set by admins: free within 5 minutes of booking; free more than 2 hours before the start; **Rs 200** when cancelling inside those 2 hours; **Rs 300** once the worker is on the way or has arrived; free when the start time has passed and the worker has not set off. Never more than the job price. Can be switched off | `PlatformSettings`, `apps/cancellations/services.py`, app: Admin → **Settings** |
| Before cancelling, the customer sees what it would cost, or until when it is free | `GET bookings/{id}/cancel-fee/`, app: cancel dialog |
| Cancelling late creates the fee in the same transaction and tells both sides. The booking shows it | `cancellation_fee` on bookings |
| The customer pays online (JazzCash or Easypaisa). The fee is settled only after the gateway callback is verified on the server; the worker's share goes to their wallet and the ledger records it. A receipt is available | `GET cancellation-fees/`, `POST cancellation-fees/{id}/pay/` |
| While online payment is available, a customer with an unpaid fee cannot post or book a new job (402, `cancellation_fee_unpaid`). Before the gateways are set up nobody is blocked, and admins collect or waive fees | |
| Admins can waive a fee or record one paid at the office, both audited | `GET admin/cancellation-fees/`, `POST admin/cancellation-fees/{id}/waive/` and `record-received/`, app: Admin → **Cancellation fees** |

**Before going live with online payments:** the JazzCash and Easypaisa adapters follow each
gateway's published integration scheme and are covered by tests with simulated gateway responses.
They have **not** been run against the real sandboxes yet, because that needs your merchant
credentials. Run one sandbox payment per gateway before launch (see section 8).

### Stage 29: tips for workers

After a job, customers can thank the worker with a tip. The whole tip goes to the worker; KaamNow takes no commission.

| Feature | Where |
|---|---|
| The customer tips from the completed booking: a suggested amount (Rs 100, 200 or 500) or their own, with an optional note. Only the booking's customer, only once the job is completed, and only for 7 days after it (admins set the window, the largest tip, and can switch tips off) | `POST bookings/{id}/tip/`, `can_tip` and `tip` on bookings, app: booking screen |
| The amount is checked on the server (at least Rs 50, at most the admin limit), never trusted from the app. One tip per booking; an unpaid tip can be changed | `apps/tips/services.py` |
| **Online** (JazzCash or Easypaisa): the tip is settled only after the gateway callback is verified on the server, then added to the worker's wallet and paid out with their earnings. A receipt is available | `Payment.Purpose.TIP`, ledger entry `tip` |
| **Cash**: the customer records it and the worker confirms they got it, or says it never arrived (the tip is cancelled and the customer told) | `POST tips/{id}/confirm-cash/`, `POST tips/{id}/not-received/` |
| Workers see every tip, the note, and their total | `GET tips/`, `GET tips/summary/`, app: Account → **My tips** |
| Admins see every tip and set the limits | `GET admin/tips/`, app: Admin → **Tips** and **Settings** |

### Stage 30: review photos and worker replies

| Feature | Where |
|---|---|
| After reviewing, the customer can add up to 3 photos of the finished work. Each upload is checked (real JPEG, PNG or WEBP, size limit) and re-encoded, so no GPS position or camera data is kept. Only the review's author can add or remove them | `POST reviews/{id}/photos/`, `DELETE reviews/{id}/photos/{photo_id}/`, app: review dialog |
| Photos show on the worker's profile, with a "With photos" filter. Tapping a photo opens it full screen | `photos` on reviews, `GET workers/{id}/reviews/?with_photos=true` |
| The reviewed worker can reply once, in public. The customer is told. Only that worker can reply, and only to a review that is shown | `POST reviews/{id}/reply/`, `reply`, `replied_at` and `can_reply` on reviews, app: Account → **My reviews** |
| Admins can hide a review (it stops counting toward the worker's rating), hide one photo, or remove a reply. Each action needs a reason and is audited | `GET admin/reviews/`, `POST admin/reviews/{id}/hide/`, `unhide/`, `remove-reply/`, `photos/{photo_id}/hide/` and `unhide/`, app: Admin → **Reviews** |

### Stage 31: before and after job photos

| Feature | Where |
|---|---|
| The worker takes up to 5 "before" photos once they have arrived, and up to 5 "after" photos once work has started (until 24 hours after the job is done). Only the booking's worker can add or remove them, and only while they could still add that kind | `POST bookings/{id}/photos/`, `DELETE bookings/{id}/photos/{photo_id}/`, app: booking screen → **Job photos** |
| Each upload is checked (real JPEG, PNG or WEBP, size limit) and re-encoded, so no GPS position or camera data is kept | `apps/jobphotos/services.py` |
| The photos are taken inside the customer's home, so they are **private**: stored outside the public media folder, with no public link. The booking's customer and worker download them with their login | `GET bookings/{id}/photos/`, `GET bookings/{id}/photos/{photo_id}/file/` |
| The customer sees the photos on the booking and is told when the first "after" photo is added | `job_photos` summary on bookings |
| Admins can see a booking's photos for complaints and disputes. Every photo an admin opens is recorded in the audit log | `GET admin/bookings/{id}/photos/`, `GET admin/bookings/{id}/photos/{photo_id}/file/`, app: Admin → **Jobs** → booking |

### Stage 32: work guarantee

| Feature | Where |
|---|---|
| If a problem comes back within 7 days of a completed job (admins set the days, or switch it off), the customer asks the worker for a free fix, describing what went wrong. One claim per booking, only by the booking's customer | `POST bookings/{id}/guarantee/`, `guarantee` on bookings (`until`, `can_claim`, `claim`), app: booking screen |
| The worker has 48 hours to accept, picking a time to come back within 14 days, or to decline with a reason the customer sees | `POST guarantee-claims/{id}/accept/`, `decline/`, app: booking screen |
| After the fix, the worker marks it done and the customer confirms it is fixed. The customer can withdraw an open claim | `redo-done/`, `confirm-fixed/`, `withdraw/` |
| The customer can send the claim to the KaamNow team if the worker declined, did not answer in 48 hours, did not come a day after the agreed time, or the fix did not work. This opens a complaint (category "Work guarantee claim") with the problem and the worker's answer, handled under Complaints | `escalate/`, `can_escalate` on claims |
| The booking chat stays open while a claim is open, so they can arrange the visit | `apps/chat/services.py` |
| Customers and workers see their claims; admins see every claim and set the guarantee days | `GET guarantee-claims/`, `GET admin/guarantee-claims/`, app: Admin → **Guarantee** and **Settings** |

### Stage 33: parts and materials on the bill

| Feature | Where |
|---|---|
| Once they have arrived, the worker adds the parts they bought for the job: name, quantity, price for one, and an optional photo of the shop receipt. Up to 10 parts and Rs 100,000 per job. Only the booking's worker can add them, and only until the customer starts paying | `POST bookings/{id}/parts/` (multipart), app: booking screen → **Parts and materials** |
| The customer is told and approves or rejects each part (with a reason the worker sees). Only approved parts are added to the bill: `parts_amount` is part of `total_amount`. The worker can remove a part the customer has not answered yet | `POST bookings/{id}/parts/{part_id}/approve/`, `reject/`, `DELETE bookings/{id}/parts/{part_id}/`, `parts` summary on bookings |
| A payment cannot start while a part is still waiting for the customer (`409 parts_pending`), so the price is never changed after the customer has agreed to pay | `apps/billing/services.py` |
| KaamNow takes no commission on parts: commission stays on the agreed price. When the customer pays online, the parts money is added to the worker's wallet; in cash the worker already has it. Receipts list each approved part, and refunds count it in the worker's share | `apps/billing/services.py`, `receipts.py`, `refunds.py` |
| Receipt photos are re-encoded (no GPS or camera data) and private: the booking's customer and worker download them with their login. Admins see a booking's parts for disputes, and every receipt an admin opens is recorded in the audit log | `GET bookings/{id}/parts/`, `GET bookings/{id}/parts/{part_id}/receipt/`, `GET admin/bookings/{id}/parts/`, `GET admin/bookings/{id}/parts/{part_id}/receipt/`, app: Admin → **Jobs** → booking |


### Stage 34: call button and voice notes

| Feature | Where |
|---|---|
| A **Call** button on the booking screen and in the chat opens the phone app with the other side's number filled in. It is an ordinary phone call (no internet calling), and the number is only shown while the booking is active, as before | `app/lib/core/dialer.dart`, `contact` on bookings |
| When posting a job, the customer can record a voice note of up to 2 minutes as well as typing. They can listen to it and record again before posting | app: new job screen, `POST requests/{id}/voice-note/` (multipart `audio`, `seconds`), `DELETE` the same path |
| Only the worker whose offer the customer accepts hears it: it is in the booking, never in what bidding workers see, and it can only be downloaded by the booking's customer and worker. Admins can play it for disputes, and every play is audited | `voice_note` on bookings and on the customer's own job, `GET bookings/{id}/voice-note/`, `GET requests/{id}/voice-note/`, `GET admin/requests/{id}/voice-note/` |
| The recording is private (outside the public media folder, random name, no-store). Its type is checked from the file's first bytes (m4a, ogg, webm, wav or mp3), up to 2 MB, and it can only be changed while the job is open for offers | `apps/voicenotes/` |

### Stage 35: worker approval messages

| Feature | Where |
|---|---|
| New workers are registered only after an admin approves them (this was already the rule: unverified workers cannot go online or send offers). Right after sign-up the app says the registration is pending, and the job feed shows what is missing (both CNIC sides) or, once sent, "Registration pending" | app: sign-up, job feed banner |
| Admins get a notification as soon as a worker has uploaded both CNIC sides, and again if a rejected worker sends new documents | `notify_admins_new_worker` in `apps/accounts/services.py` |
| When an admin approves, the worker gets an app notification and an SMS in their language: "You are registered successfully". A rejection is sent the same way, with the reason. The SMS is sent after the decision is saved, retried if the SMS service fails, and skipped when no SMS service is set up | `apps/accounts/tasks.py` (`text_worker_decision`), `SMS_BACKEND` |

### Stage 36: more cities

| Feature | Where |
|---|---|
| Admins add the cities KaamNow works in: a name (and Urdu name), a centre point and an area in km around it. Lahore is added automatically (50 km around the centre), and jobs already posted there are put in it. Cities are switched off, never deleted | `apps/cities/`, `GET/POST admin/cities/`, `PATCH admin/cities/{id}/` (audited), app: Admin → **Cities** |
| A job can only be posted inside an active city (`400 outside_service_area`, naming the cities KaamNow works in). Where two areas overlap, the nearest city wins. With no city set up at all there is no area limit, as before | `apps/cities/services.py`, `city` and `city_name` on requests |
| Each city can offer only some services (`400 category_not_in_city`); empty means every service | `categories` on cities, `GET services/categories/?city=` |
| Workers set their base inside a city, and see which city they are in | `city_name` on `GET/PATCH workers/me/` |
| The app checks the pin as soon as the customer places it: outside every city it says KaamNow is not there yet and does not post. Inside, it names the city and warns about a service the city does not offer. Before a pin, city buttons move the map to each city | `GET cities/`, `GET cities/locate/`, `cities` in `GET app/config/`, app: new job screen |
| Admins filter jobs by city and see bookings per city in reports | `GET admin/requests/?city=`, `GET admin/bookings/?request__city=`, `bookings_by_city` in `GET admin/reports/` |

### Stage 37: worker skills test

| Feature | Where |
|---|---|
| Admins write multiple-choice questions for each service (2 to 4 answers, the right one marked, optional Urdu). Questions are switched off, never deleted, and every change is audited. `python manage.py seed_skill_questions` adds 5 starter questions each for Electrician, Plumber and AC Technician where a service has none (`scripts\windows.ps1 update` and `seed_demo_data` run it) | `apps/skills/`, `GET/POST admin/skill-questions/`, `PATCH admin/skill-questions/{id}/`, app: Admin → **Skill questions** |
| A new worker takes a test for each of their services that has questions: a few of them at random (5 by default), 15 minutes, 70% to pass. Questions come without the answers, in the worker's language. A failed test can be tried again after 24 hours. Admins change all of this under Settings, or switch tests off | `GET workers/me/skill-tests/`, `POST workers/me/skill-tests/start/`, `POST workers/me/skill-tests/{id}/submit/`, `skill_test_*` in `admin/settings/`, app: job feed → **Take your skills test** |
| An admin cannot approve a worker until every test is passed (`409 skill_test_pending`). Admins see each test's result on the worker's page, and are told when a worker with both CNIC sides passes their last test. Services with no questions need no test, so nothing changes until questions are added. The test is for approval: workers already approved are not asked | `check_can_verify` in `apps/skills/services.py`, `skill_tests` on admin workers, `skill_tests_missing` on `workers/me/`, `GET admin/skill-tests/` |

### Stage 38: business accounts

| Feature | Where |
|---|---|
| A customer opens a business account for their shop, office or company (name, phone, billing email and address, NTN). It waits for KaamNow: admins are told and approve or suspend it with a reason the owner sees | `apps/business/`, `GET/POST/PATCH business/`, `GET/PATCH admin/businesses/`, app: Account → **Business account**, Admin → **Businesses** |
| The owner adds people by phone number (they need a KaamNow customer account) as staff or, owner only, managers. Owner and managers save the business's places (branches). Anyone but the owner can leave. Up to 50 people and 30 places | `POST business/members/`, `DELETE business/members/{id}/`, `POST business/leave/`, `GET/POST business/addresses/`, `PATCH/DELETE business/addresses/{id}/` |
| Once the business is active, members switch on **Book for {business}** on the new job screen and pick one of its places. Business jobs are listed for the owner and managers (staff see their own) | `for_business`, `business_address` on `POST requests/`, `business_name` on requests, `GET business/jobs/` |
| When an admin switches on monthly billing with a limit, a finished business job can be put on the business's monthly bill instead of paying the worker. KaamNow holds the money like an online payment: the commission is collected and the worker's share goes to their wallet. The limit counts jobs not billed yet plus unpaid bills (`409 business_credit_limit`). Promo codes and credit are not used on business payments. A business job can still be paid in cash or online | `business` payment method, `business` on bookings, app: booking → **Put on {business}'s monthly bill** |
| Admins make a monthly bill with every job not billed yet (due in 15 days), and mark it paid with the bank reference. The owner and managers are told, and see each bill with every job, who booked it and the worker | `POST admin/businesses/{id}/invoice/`, `GET admin/business-invoices/`, `POST admin/business-invoices/{id}/mark-paid/`, `GET business/invoices/`, `GET business/invoices/{id}/` |
### Stage 39: customer membership plan

| Feature | Where |
|---|---|
| Admins make membership plans: price and days, a discount on every job (up to 50%, with an optional cap per job) and members' jobs shown first to workers. Plans can be switched off but not deleted; every change is audited. A starter plan, **KaamNow Plus** (Rs 499 for 30 days, 10% off up to Rs 300 a job, priority), is added on update | `apps/membership/`, `GET/POST admin/membership-plans/`, `PATCH admin/membership-plans/{id}/`, app: Admin → **Membership** |
| Customers see the plans with their perks and buy one with JazzCash or Easypaisa. It starts once the payment is verified. Renewing the same plan adds the days on top; switching plans waits until the current one ends (`409 membership_active`). They are reminded 3 days before it ends and told when it has ended. Admins can activate a membership paid another way (e.g. at the office) | `GET membership/plans/`, `GET/POST membership/`, `GET admin/memberships/`, `POST admin/memberships/{id}/activate/`, app: Account → **KaamNow membership** |
| When a member pays for a job (cash or online), their discount comes off first, then any promo code and credit, all within the overall discount cap. KaamNow pays it like a promo code, so the worker's share is unchanged: with cash the worker takes less and owes that much less commission. The pay box and the receipt show the member discount, and the membership screen shows what it has saved | `member_plan`, `member_discount` in `POST promos/check/`, `member_discount` on payments, receipts |
| Jobs from members whose plan has priority are marked for workers and listed first after emergencies | `is_priority` on requests, app: job feed |
| Admins see membership revenue and how many members there are | `membership_revenue`, `active_memberships` in `GET admin/revenue/other/` |

### Stage 40: support chat with KaamNow

| Feature | Where |
|---|---|
| Customers and workers chat with the KaamNow team from Account → **Help / support chat**: about a job, a payment or the app. Each person has one chat; messages are up to 2,000 characters | `apps/helpchat/`, `GET support-chat/`, `GET/POST support-chat/messages/`, app: Account → **Help / support chat** |
| A message puts the chat in **Waiting**. Admins get a notification ("New support message from {name}") once per waiting chat, not for every message | `notify` in `apps/helpchat/services.py` |
| Admins see every chat under Admin → **Support chat**, with Waiting, Open and Closed tabs. Waiting chats come first, the longest-waiting at the top, with the number of unread messages | `GET admin/support-chats/?status=`, `GET admin/support-chats/counts/`, app: Admin → **Support chat** |
| Opening a chat shows the messages and the person's last 5 jobs (as customer or worker). The admin replies as "KaamNow support" (their own name is never shown); the person gets a notification "KaamNow support replied" and sees it in the app within about 10 seconds | `GET admin/support-chats/{id}/`, `GET admin/support-chats/{id}/messages/`, `POST admin/support-chats/{id}/reply/`, `POST support-chat/read/` |
| An admin closes the chat once the problem is sorted (audited). If the person writes again, it opens again as Waiting | `POST admin/support-chats/{id}/close/` |
---

**Keys and accounts to add later** (payments, SMS, Firebase, Google Maps, app stores) and every `.env` value: [`docs/API_KEYS.md`](docs/API_KEYS.md).

### Stage 41: offer timer, seen alerts and the admin progress graph

| Feature | Where |
|---|---|
| A worker's offer disappears if the customer does not answer in time: 3 minutes by default, set by admins under Settings (0 = no timer). Both sides see the time left. Every new price from the worker restarts it, and it stops while the worker has to answer the customer's counter offer | `expires_at`, `expires_in_seconds` on offers, `offer_expiry_minutes` in `admin/settings/`, `apps/offers/services.py::expire_offers` |
| The worker is told when an offer expires and can send it again; it doesn't count as another daily offer | `create_offer`, app: job page |
| Alert pop-ups go away after a few seconds, and opening the Alerts page clears the number on the bell | `app/lib/ui/shell/home_shell.dart`, `app/lib/ui/account/notifications_screen.dart` |
| Progress graph on the admin overview: bookings, jobs posted, completed jobs, commission, new customers or new workers over 7 days, 30 days or 12 months, compared with the period before | `GET admin/progress/?period=7d\|30d\|12m`, `app/lib/ui/admin/progress_card.dart` |

### Stage 42: account deletion, privacy policy and terms

| Feature | Where |
|---|---|
| Customers and workers delete their own account with their password, in the app or on the public page `/#/delete-account`. It is refused while a booking, payment, commission, payout, claim, complaint or SOS alert is open, and the page lists what to finish | `apps/accounts/deletion.py`, `GET/POST auth/delete-account/`, app: Account → **Delete my account** |
| The account closes at once and signs out everywhere. Phone, email, photos, chats, addresses, contacts and the worker profile are erased; the phone and CNIC number can register again. Other users see "Deleted user" | `delete_account()` |
| Staff still see the name and CNIC number on payment records for 6 years, and CNIC photos for 90 days. A daily job then erases them. A suspended worker's CNIC stays blocked | `DeletedAccount`, `erase_deleted_accounts`, `GET admin/users/?deleted=true` |
| Privacy policy and terms in English and Urdu, open without login. The contact and commission come from the server's settings; the business address and start date (2 January 2027) are at the top of the file | `app/lib/legal/legal_text.dart`, `/#/privacy`, `/#/terms` |
| Workers pay only the commission (10%): no registration fee, and the paid plans and featured spots are switched off. An admin can switch them on again under Plans | migration `billing/0018`, `worker_fees` in `app/config/` |

### Stage 43: commission on every completed job, no emergency fee

| Feature | Where |
|---|---|
| Every completed job owes the commission. When no payment is confirmed within 24 hours, it is added to the worker's wallet as for a cash job, and the worker is told. A cancelled job owes nothing, and late cancellation fees go to the worker in full. Celery beat must be running | `apps/billing/unpaid.py`, `charge_finished_jobs` every 10 minutes |
| A worker who was not paid taps **I was not paid** on the booking. The commission waits while KaamNow checks. An admin rejects the complaint to add the commission, or resolves it to leave it off until a payment is confirmed. One report per job | `POST bookings/{id}/not-paid/`, `commission` on bookings, `holds_commission` on admin complaints, app: Admin → **Complaints** |
| A customer who pays after the worker already settled the commission: whatever is still due to the worker goes to their wallet | `_pay_after_settlement` in `apps/billing/services.py` |
| Emergency jobs cost nothing extra. Bookings made before keep the fee the customer agreed to | migration `billing/0020` |

## 2. Tech stack

Python 3.12+ (tested on 3.13) · Django 5.2 · Django REST Framework 3.18 · PostgreSQL 16 ·
SimpleJWT · Django Channels 4 + Daphne (WebSockets) · Redis · Celery 5 · Firebase Cloud Messaging
(HTTP v1) · drf-spectacular (OpenAPI 3) · django-filter · Pillow · Argon2 password hashing ·
pytest + pytest-django + pytest-asyncio · WhiteNoise for static files.

## 3. Project layout

```
config/                 settings, URLs, ASGI (HTTP + WebSockets), Celery app
apps/
  common/               envelope renderer, error handler, pagination, permissions,
                        geo (Haversine), validators, private file storage
  accounts/             User, WorkerProfile, WorkerDocument, auth + worker endpoints
  catalog/              ServiceCategory, WorkerService
  jobs/                 ServiceRequest, ServiceRequestImage, Booking, BookingStatusLog
  offers/               WorkerOffer, Negotiation (bidding, negotiation, accept)
  billing/              PlatformSettings, Commission, Payment, LedgerEntry, SubscriptionPlan,
                        WorkerSubscription, FeaturedPlan, FeaturedListing, gateways/ (JazzCash, Easypaisa)
  reviews/              Review
  notifications/        Notification, DeviceToken, FCM sender
  dashboard/            AuditLog, admin reporting endpoints
  chat/                 ChatMessage, WebSocket consumer + JWT middleware
  tracking/             BookingLocation (live GPS)
  support/              Complaint
  promotions/           PromoCode, Referral, CreditEntry
  scheduling/           WorkingHours, TimeOff, free-time checks and time slots
  favourites/           FavouriteWorker, recent workers (book again)
  reminders/            BookingReminder, NoShowReport, reminder task
  recurring/            RecurringJob, RecurringVisit, task that posts each visit
  safety/               EmergencyContact, SosAlert, TripShare (SOS and share links)
  portfolio/            PortfolioPhoto (work photos, EXIF removed on upload)
  addresses/            SavedAddress (Home, Work and named places)
  levels/               worker levels and badges (stored on WorkerProfile), nightly refresh
  packages/             ServicePackage (fixed-price jobs booked without bidding)
  cancellations/        CancellationFee (late cancellation fees paid to workers)
docs/                   openapi.yaml, Postman collection
scripts/                generate_postman.py
app/                    Flutter client (web, Android, iPhone): lib/, test/, e2e/, integration_test/
```

Each app follows the same pattern: `models.py`, `services.py` (all business rules and
transactions), `serializers.py` (input validation and output shape), `views.py` (thin HTTP
layer), `urls.py`, `admin.py` and `tests/`.

---

## 4. Local setup

### Prerequisites
- Python 3.12 or newer
- PostgreSQL 14 or newer
- Redis 6 or newer (optional locally: without `REDIS_URL` the app uses an in-memory channel layer and
  runs Celery tasks inline, which is fine for development on a single process)

### Windows

`scripts/windows.ps1` does the steps below in Windows PowerShell 5 or 7 (which don't accept `&&`).
Create the database and `.env` first, then from the `KaamNow` folder:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows.ps1 setup    # once
powershell -ExecutionPolicy Bypass -File scripts\windows.ps1 update   # after every git pull
powershell -ExecutionPolicy Bypass -File scripts\windows.ps1 server   # the API on http://localhost:8000
powershell -ExecutionPolicy Bypass -File scripts\windows.ps1 web      # the app in Chrome, in a second window
```

It sets `AUTOBAHN_USE_NVX=0`, without which the WebSocket library's optional C extension fails to build
on Windows. The Android build is capped at 3 GB of memory (`app/android/gradle.properties`) so it runs
on 8 GB laptops.

### Steps

```bash
git clone <repo-url> kaamnow && cd kaamnow
python -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt

# Database
sudo -u postgres psql -c "CREATE USER kaamnow WITH PASSWORD 'kaamnow' CREATEDB;"
sudo -u postgres createdb -O kaamnow kaamnow

# Configuration
cp .env.example .env
# For local development set at least:
#   DJANGO_DEBUG=true
#   DJANGO_SECRET_KEY=<any long random string>
#   POSTGRES_PASSWORD=kaamnow
#   EMAIL_BACKEND=django.core.mail.backends.console.EmailBackend

python manage.py migrate           # creates tables, seeds 13 categories and the 10% commission
python manage.py seed_demo_data    # optional: demo admin, customer and 4 verified workers in Lahore
python manage.py runserver          # serves HTTP and WebSockets (Daphne is installed)

# With Redis, in two more terminals:
celery -A config worker -l info
celery -A config beat -l info
```

Open:
- Swagger UI: http://localhost:8000/api/docs/
- ReDoc: http://localhost:8000/api/redoc/
- OpenAPI schema: http://localhost:8000/api/schema/
- Django admin: http://localhost:8000/django-admin/
- Health check: http://localhost:8000/api/v1/health/

`seed_demo_data` uses the password `KaamNow-Demo-2026` for every demo account
(admin `03000000001`, customer `03000000002`, workers `03001000001` to `03001000004`).
It refuses to run when `DEBUG=False` unless you pass `--force`.

A worker only hears about a job in a service they offer, within their service radius (15 km for
the demo workers, so anywhere in central Lahore) and, for a scheduled job, inside their working hours.
To test a job end to end with the demo workers, pick one of their services:

| Worker | Phone | Area | Services |
|---|---|---|---|
| Bilal Ahmed | `03001000001` | Gulberg | Electrician, AC Technician |
| Usman Tariq | `03001000002` | Johar Town | Plumber |
| Kashif Mehmood | `03001000003` | DHA Phase 5 | Electrician, Appliance Repair |
| Imran Ali | `03001000004` | Shadman | Carpenter, Furniture Repair |

Other services (Painter, Home Cleaning and so on) have no demo worker, so nobody is notified.
After posting, the customer sees how many workers were notified. The worker's **Jobs** tab refreshes
every 20 seconds (or tap the refresh button), and the bell shows the new-job alert within 30 seconds.

To create a real admin instead: `python manage.py createsuperuser` (log in with the phone number).

### Running with Docker

```bash
cp .env.example .env   # set DJANGO_SECRET_KEY, POSTGRES_PASSWORD, DJANGO_ALLOWED_HOSTS
docker compose up --build
```

---

## 5. Tests

```bash
pytest -q
```

The suite has 675 tests and needs a running PostgreSQL (Redis is not needed for tests). It uses the database settings from your
`.env` and creates a separate `test_kaamnow` database. Coverage includes:

- **Authentication**: registration validation, login, suspended accounts, token refresh rotation, logout blacklisting, password reset (single-use token, no account enumeration), throttling.
- **Permissions**: every admin endpoint against anonymous, customer and worker; ownership checks on requests, offers, bookings, payments, notifications and documents.
- **Discovery**: Haversine distances, radius, category, verified, online and suspended filters, sorting by distance.
- **Negotiation**: the spec example (1000, then 800, then 900, then confirm 900), turn-taking, max rounds, outsiders blocked, history.
- **Booking concurrency**: real threads on real PostgreSQL transactions. Five simultaneous accepts produce one booking; a double accept of the same offer produces one booking; concurrent duplicate offers produce one offer; an accept racing a cancel has exactly one winner.
- **OTP**: hashed storage, never present in responses, expiry, attempt limit and burn, resend cooldown, rate limiting, customer in-app confirmation.
- **Payments**: amount always taken from the locked booking price, online methods refused, duplicates refused, worker confirmation, ledger balances, commission rate changes apply only to new completions.
- **Reviews, notifications and admin reports.**
- **Online payments**: JazzCash hash matches an independent implementation of the documented algorithm; forged or tampered callbacks rejected; amount mismatches flagged as disputed; replayed callbacks are idempotent; late success after expiry is flagged; a "success" redirect is ignored when the Easypaisa inquiry says otherwise; gateway outages leave payments pending.
- **Subscriptions and featured listings**: activation only after verified payment, renewals extend, plan commission applied at job completion, daily offer limit enforced, sponsored ordering and labelling, slot limits, expiry.
- **Emergency fee**: locked at request time, included in the payment, separate ledger entry, commission only on the negotiated price.
- **Chat and tracking over WebSockets** (real ASGI app): token, suspension, origin and participant checks; chat and read receipts in both directions; REST messages pushed to sockets; location and status events; customers cannot send fake locations; events isolated per booking.
- **Push**: message format, only active devices, dead tokens deactivated, retries on transient errors.
- **Urdu**: error messages follow `Accept-Language`, alerts use the recipient's saved language (not the sender's), Urdu service names, the saved-language API, and a check that the compiled catalog matches the `.po` file.
- **Availability**: working hours, days off and overlapping bookings; alerts and the job feed only reach free workers; offer and accept refusals; emergency jobs; time slot counts; schedule permissions.
- **Favourites and book again**: save, list, remove and privacy of saved workers; recent workers; only the chosen worker is alerted, sees and can offer on a book-again job; refusals with a reason and nothing saved; decline and open to everyone; one worker's free slots.
- **Reminders and no-shows**: day and hour reminders to both sides exactly once, skipped cases, opting out, each user's language, optional SMS and SMS failures; no-show timing rules for both sides, one report per booking, admin review and audit.
- **Repeating jobs**: repeat only your own, not-cancelled booking; first-visit limits; each visit posted once, two days ahead, to the usual worker or to everyone when they are not free (nothing half-made left behind); failures reported; missed visits skipped after downtime or a pause; pause, resume, skip, change and stop; the worker sees no address and can step away; notices in each user's language; monthly dates at month ends.
- **Safety**: emergency contacts (limits, own number, other people's lists); SOS alerts admins, texts contacts with a working link, never tells the other side, uses the worker's last position, survives SMS failures, one open alert at a time, only for the booking's two people and only during the job or an hour after; admin handling with audit; share links store only a hash, show no phone numbers or address, show the worker's position only while on the way, expire, are replaced and turned off; SMS in the user's language.
- **Portfolio**: uploads lose GPS and camera data, are turned upright and shrunk; fake or wrong files are refused; 12-photo limit; service and finished-job links checked; caption, reorder and delete (file removed) only by the owner; hidden photos never public but shown to the worker with the reason; admin hide/show audited and the worker told in their language; no public portfolio for unverified workers.
- **Saved addresses**: one Home and one Work; the 10-place limit; exactly one used first, moved to the oldest when it is deleted; names required for other places; only customers, and never another customer's addresses; posting a job from your own saved address fills the location, and someone else's is refused.
- **Earnings reports**: totals, the previous period, zero-filled day/week/month series (weeks start Monday), split by service and payment method, refund shares, Pakistan dates at midnight, this month by default, only the worker's own earnings, range and date checks; the CSV statement's rows, order, totals, formula safety, Urdu headers and no customer details.
- **Receipts**: lines for the job price, emergency fee and discount; refunds and the amount after them; worker plan receipts; who can open them (payer, worker, admin) and nobody else; no receipt before the payment goes through; no phone numbers, addresses or commission; Urdu labels; English and Urdu PDFs (the Urdu font is embedded) chosen by `lang`, the app language or the saved language.
- **Levels**: each level's thresholds, unverified workers stay New, confirmed (not dismissed) no-shows and worker cancellations within 90 days, badges, a notice only when moving up (also in Urdu), refreshes on completion, review, worker cancellation, confirmed no-show and the nightly task, the progress checklist, public level and badges, and filtering and sorting listings by level.
- **Complaints** and **scheduled tasks** (including a check that every beat entry points to a registered task).

CI (`.github/workflows/tests.yml`) runs lint, checks for missing migrations, validates the
OpenAPI schema with warnings treated as failures, runs the migrations and runs the full test
suite on PostgreSQL 16.

---

## 6. API overview

Base URL: `/api/v1/`. Authenticate with `Authorization: Bearer <access token>`.

### Response format

Success:
```json
{ "success": true, "data": { ... }, "message": null }
```
Error:
```json
{ "success": false, "error": { "code": "validation_error", "message": "phone: Enter a valid Pakistani mobile number, e.g. 03001234567.", "details": { "phone": ["..."] } } }
```
List responses are paginated: `data = {count, page, total_pages, next, previous, results}`.
Use `?page=` and `?page_size=` (maximum 100). Money is always returned as a decimal string, for example `"1800.00"`.

Common status codes: `400` validation or business rule, `401` not authenticated,
`403` wrong role, `404` not found **or not yours** (private resources return 404 so ids cannot
be probed), `409` state conflict (already booked, wrong turn, and so on), `429` throttled.

### Endpoints

| Area | Endpoints |
|---|---|
| App | `GET app/config/` (public: minimum app versions, emergency fee, offer price limits, which payment methods are configured, WebSocket path) |
| Auth | `POST auth/register/` · `POST auth/login/` · `POST auth/token/refresh/` · `POST auth/logout/` · `GET/PATCH auth/me/` · `POST auth/password-reset/` · `POST auth/password-reset/confirm/` · `POST auth/password-reset/sms-confirm/` · `POST auth/phone/send-code/` · `POST auth/phone/verify/` · `POST auth/password-change/` · `GET/POST auth/delete-account/` |
| Workers | `GET/PATCH workers/me/` · `GET/POST workers/documents/` · `GET workers/nearby/?category=&latitude=&longitude=` · `POST workers/availability/` · `GET/PUT workers/me/schedule/` · `GET workers/me/level/` · `POST workers/me/time-off/` · `DELETE workers/me/time-off/{id}/` · `GET workers/{id}/` · `GET workers/{id}/reviews/` |
| Services | `GET services/categories/` · `GET services/categories/{id}/` · admin `POST`/`PATCH` on categories · `GET/POST services/workers/` · `PATCH/DELETE services/workers/{id}/` |
| Requests | `POST requests/` · `GET requests/` · `GET/PATCH requests/{id}/` · `POST requests/{id}/cancel/` · `GET requests/{id}/nearby-workers/` · `GET requests/slots/?category=&latitude=&longitude=&date=` · `POST requests/{id}/open-to-all/` · `POST requests/{id}/decline/` |
| Favourites | `GET/POST favourites/` · `DELETE favourites/{worker_id}/` · `GET favourites/recent/` |
| Portfolio | `GET/POST workers/me/portfolio/` · `PATCH/DELETE workers/me/portfolio/{id}/` · `POST workers/me/portfolio/reorder/` · `GET workers/{id}/portfolio/` (public) · `portfolio` on `GET workers/{id}/` |
| Saved addresses | `GET/POST addresses/` · `GET/PATCH/DELETE addresses/{id}/` · `POST addresses/{id}/make-default/` · `saved_address` on `POST requests/` |
| Safety | `GET/POST safety/contacts/` · `DELETE safety/contacts/{id}/` · `POST bookings/{id}/sos/` · `POST/DELETE bookings/{id}/share/` · `GET safety/shared/{token}/` (public) |
| Repeating jobs | `GET recurring-jobs/` · `GET/PATCH recurring-jobs/{id}/` · `POST recurring-jobs/from-booking/` · `POST recurring-jobs/{id}/pause/` · `POST recurring-jobs/{id}/resume/` · `POST recurring-jobs/{id}/skip-next/` · `POST recurring-jobs/{id}/cancel/` · `POST recurring-jobs/{id}/leave/` (worker) |
| Offers | `GET/POST requests/{id}/offers/` · `GET offers/` (worker's own, `?status=`) · `GET/PATCH offers/{id}/` · `POST offers/{id}/accept/` · `POST offers/{id}/reject/` · `POST offers/{id}/negotiate/` · `GET offers/{id}/negotiations/` |
| Bookings | `GET bookings/` · `GET bookings/{id}/` · `POST bookings/{id}/status/` · `POST bookings/{id}/finished/` · `POST bookings/{id}/not-finished/` · `POST bookings/{id}/complete/` · `POST bookings/{id}/completion-otp/` · `POST bookings/{id}/cancel/` · `POST bookings/{id}/no-show/` |
| Chat | `GET/POST bookings/{id}/messages/` · `POST bookings/{id}/messages/read/` |
| Tracking | `POST bookings/{id}/location/` (worker) · `GET bookings/{id}/location/` |
| Promotions | `POST promos/check/` · `GET referrals/me/` |
| Payments | `POST payments/` (cash, jazzcash, easypaisa; optional `promo_code`, `use_credit`) · `GET payments/` · `GET payments/{id}/` · `POST payments/{id}/confirm/` · `GET payments/{id}/receipt/` · `GET payments/{id}/receipt/pdf/?lang=` · `GET payments/earnings/` · `GET payments/earnings/report/?start=&end=&group=` · `GET payments/earnings/statement/?start=&end=` (CSV) · `GET payments/wallet/` · `POST payments/payouts/` · `POST payments/payouts/{id}/cancel/` · `POST payments/commission/pay/` · `POST/GET payments/callbacks/jazzcash/` · `POST/GET payments/callbacks/easypaisa/` |
| Subscriptions | `GET subscriptions/plans/` · `POST subscriptions/` · `GET subscriptions/my-subscription/` · `GET subscriptions/history/` |
| Featured | `GET featured/plans/` · `GET/POST featured/` |
| Complaints | `POST complaints/` · `GET complaints/` · `GET complaints/{id}/` |
| Support chat | `GET support-chat/` · `GET/POST support-chat/messages/` · `POST support-chat/read/` · admin: `GET admin/support-chats/` · `GET admin/support-chats/counts/` · `GET admin/support-chats/{id}/` · `GET admin/support-chats/{id}/messages/` · `POST admin/support-chats/{id}/reply/` · `POST admin/support-chats/{id}/close/` |
| Reviews | `POST reviews/` · `GET workers/{id}/reviews/` |
| Notifications | `GET notifications/` · `POST notifications/{id}/read/` · `POST notifications/read-all/` · `GET notifications/unread-count/` · `POST/DELETE notifications/devices/` |
| Admin | `GET admin/dashboard/` · `GET admin/workers/pending/` · `GET admin/workers/{id}/` · `POST admin/workers/{id}/verify/` · `POST admin/workers/{id}/reject/` · `GET admin/documents/{id}/file/` · `GET admin/users/` · `POST admin/users/{id}/suspend/` · `POST admin/users/{id}/reactivate/` · `GET admin/requests/` · `GET admin/bookings/` · `GET admin/revenue/` · `GET admin/commissions/` · `GET/PATCH admin/settings/commission/` · `GET admin/reports/` · `GET admin/audit-logs/` · `GET/PATCH admin/settings/` · `GET admin/revenue/other/` · `admin/subscription-plans/` (list, create, update) · `admin/featured-plans/` (list, create, update) · `GET admin/subscriptions/` · `POST admin/subscriptions/{id}/activate/` · `GET admin/featured-listings/` · `POST admin/featured-listings/{id}/cancel/` · `GET admin/complaints/` · `POST admin/complaints/{id}/status/` · `GET admin/settlements/` · `POST admin/settlements/{id}/mark-paid/` · `POST admin/settlements/{id}/reject/` · `GET admin/worker-balances/` · `POST admin/workers/{id}/record-commission/` · `GET admin/payments/` · `POST admin/payments/{id}/refund/` · `POST admin/payments/{id}/resolve/` · `admin/promo-codes/` (list, create, update) · `GET admin/no-shows/` · `POST admin/no-shows/{id}/review/` · `GET admin/sos-alerts/` · `POST admin/sos-alerts/{id}/handle/` · `GET admin/portfolio-photos/` · `POST admin/portfolio-photos/{id}/hide/` · `POST admin/portfolio-photos/{id}/unhide/` |

Endpoints added beyond the original list, because the flow needs them: `password-reset/confirm`,
`password-change`, `workers/{id}/` (public card), `offers/{id}/negotiations/`,
`bookings/{id}/completion-otp/`, `payments/{id}/confirm/`, `payments/earnings/`,
the notification helpers, and the admin users, suspension, requests, commission settings and audit log endpoints.

Postman: import `docs/KaamNow.postman_collection.json` (185 requests in 12 folders that follow the
full flow; test scripts store tokens and ids automatically). Regenerate it with
`python scripts/generate_postman.py`.

### End-to-end flow

1. **Customer** `POST /requests/` with category, title, description, coordinates, address, preferred time and optional images. Matching workers get a `new_request` notification.
2. **Worker** `GET /requests/` returns the feed: open requests in the worker's categories and inside the worker's radius. Workers see the area, approximate coordinates (about 1 km precision) and distance, but never the address or phone number.
3. **Worker** `POST /requests/{id}/offers/` with `price`, `estimated_arrival_minutes`, `message` and `additional_info`. One offer per worker per request.
4. **Customer** `GET /requests/{id}/offers/?ordering=price|rating|distance|experience|completed_jobs|eta`.
5. **Negotiation**: `POST /offers/{id}/negotiate/` with `{"action":"counter","amount":"800"}` or `{"action":"agree"}`. The parties take turns (`awaiting` shows whose turn it is). A customer cannot accept a price they proposed themselves; the worker must counter or agree first.
6. **Customer** `POST /offers/{id}/accept/` creates the booking at the current price, closes the other offers and notifies everyone.
7. **Worker** `POST /bookings/{id}/status/` moves through `on_the_way`, then `arrived`, then `in_progress`. While the booking is active, each side can see the other's phone number, and the worker can see the exact address.
8. **Worker** `POST /bookings/{id}/finished/`: the customer is asked to confirm. **Customer** `POST /bookings/{id}/complete/` with `{"confirm": true}` (the **Job completed** button) closes the job, or `POST /bookings/{id}/not-finished/` with a reason. If the customer does not answer within `JOB_AUTO_COMPLETE_HOURS`, a scheduled task completes it (`completed_via: "auto"`). The old code flow (`completion-otp/`, then the worker sends `{"otp": "123456"}`) still works for customers without the app.
9. On completion the commission is recorded (for example Rs. 2,000 gives Rs. 200 commission and Rs. 1,800 to the worker).
10. **Customer** `POST /payments/` with `{"booking": id, "method": "cash"}`. **Worker** `POST /payments/{id}/confirm/` writes the ledger entries.
11. **Customer** `POST /reviews/` updates the worker's average rating.

Stage 2 additions to the flow:

- Steps 7 and 8: both sides open the booking WebSocket to chat and to watch the worker's live location and status changes.
- Step 1 with `"is_emergency": true` marks the job as urgent, at no extra fee. Matching workers get an "URGENT" notification, and emergency requests appear first in their feed.
- Step 10 with `"method": "jazzcash"` or `"easypaisa"` returns a `checkout` object `{url, method, fields}`. The app POSTs `fields` to `url` in a WebView. The gateway then calls our callback URL, the server verifies it, and the payment becomes `completed` (or `failed` / `disputed`). The app polls `GET /payments/{id}/` or listens for the `payment` push. Watching for the callback page (`#kaamnow-payment[data-status]`) is also possible.

### WebSocket protocol

Connect to `wss://<host>/ws/bookings/<booking_id>/?token=<access token>`. The `Authorization: Bearer`
header also works. Only the booking's customer and worker can connect. Close codes: `4401` (not
authenticated or suspended) and `4404` (not a participant).

Client to server:

```json
{"type": "chat.message", "body": "Gate code is 1234"}
{"type": "chat.read"}
{"type": "location.update", "latitude": 31.52, "longitude": 74.34, "speed_kmh": 28, "heading": 90, "accuracy_m": 8}
{"type": "ping"}
```

Server to client: `chat.message`, `chat.read`, `location.update` (with `distance_to_customer_km`
and `eta_minutes`), `booking.status`, `error`, `pong`. Each event is `{"type": ..., "data": {...}}`.
Every event is also available over REST, so the socket is a convenience rather than the only
source of data: an app that reconnects can always catch up with `GET /bookings/{id}/messages/` and
`GET /bookings/{id}/location/`.

**Personal channel.** `wss://<host>/ws/me/?token=<access token>` carries the signed-in user's own
events. Every new notification is pushed as
`{"type": "notification", "data": {"id", "type", "title", "body", "data", "created_at"}}` (for example
`offer_accepted` with `{"booking_id", "offer_id"}` for the worker whose offer was accepted). Only the
user the notification belongs to receives it. Close code `4401` means not authenticated; the app
reconnects after refreshing its login. It accepts `{"type": "ping"}` and answers `pong`. The same
notifications are listed by `GET /notifications/`, so after a reconnect the app reloads from REST.

---

## 7. Security design

- **Passwords** are hashed with Argon2 and checked by Django's password validators.
- **JWT**: 30-minute access tokens and 14-day refresh tokens, with rotation and blacklisting. Logout blacklists the refresh token. Suspending a user blacklists all their refresh tokens, and the authentication class rejects their access tokens immediately.
- **Role permissions** live in `apps/common/permissions.py`. Ownership is checked in querysets and again in the service layer.
- **Privacy**: public worker cards never contain the phone number, CNIC or home coordinates. Workers who are not booked never see the customer's address or phone. Reviews show only the customer's first name. Negotiations are visible only to their two participants and admins.
- **CNIC documents** are stored under `PRIVATE_MEDIA_ROOT` with random file names and no URL. Admins download them through `GET /admin/documents/{id}/file/` (sent with `Cache-Control: no-store`), and each download is written to the audit log.
- **Uploads**: extension allow-list, size limits, and content verification (images are opened with Pillow, PDFs must start with `%PDF-`). A file renamed to `.jpg` is rejected.
- **No duplicate bookings**: `SELECT ... FOR UPDATE` on the request row, a re-check inside the lock, and `OneToOne` unique constraints on `Booking.request` and `Booking.offer` as a database-level backstop. Locks are always taken in the same order (request, then offer) to avoid deadlocks.
- **No duplicate offers**: a unique `(request, worker)` constraint, plus the request lock.
- **OTP**: generated with `secrets`, stored as an HMAC-SHA256 hash, never serialised, 15-minute expiry, 5 attempts and then the code is burned, 60-second resend cooldown, and a throttled endpoint. Failed attempts are committed even though the request returns an error.
- **Payments**: the amount always comes from the server (booking total, plan price or featured price), never from the client. Cash payments need the worker's confirmation. Online payments settle only from a verified gateway callback: JazzCash by HMAC-SHA256 `pp_SecureHash` with the merchant integrity salt (constant-time compare, merchant id checked); Easypaisa by a server-to-server inquiry, ignoring whatever the redirect claims. The callback amount must equal the payment amount, otherwise the payment is marked `disputed` and nothing is settled. Callbacks are idempotent. A success that arrives after a checkout expired is flagged as disputed rather than settled automatically. Gateway passwords and hashes are stripped before the callback data is stored. There is at most one live payment per booking (partial unique constraint).
- **WebSockets**: JWT required (suspended users rejected). Browser origins must be in `ALLOWED_HOSTS` or the CORS allow-list (`CORS_ALLOWED_ORIGINS`, `CORS_ALLOWED_ORIGIN_REGEXES`), so the web app can connect from its own domain and other sites cannot; native apps send no Origin and are accepted, and only booking participants can join. Events are scoped to one booking group. Only the assigned worker can publish locations. Chat, location and payment callbacks have their own throttles.
- **Private conversations**: chat is readable only by the two participants (admins cannot read it through the API; staff can view it read-only in Django admin for disputes). Customers see live location only while the booking is active. Old GPS points are purged after 30 days.
- **Throttling**: separate scopes for anonymous users, users, auth, password reset, OTP and offers. All limits are configurable through environment variables.
- **Audit log**: worker verify/reject, document views, user suspend/reactivate, commission and platform-settings changes, category and plan changes, manual subscription activation, featured-listing cancellation and complaint decisions. The audit log cannot be edited in Django admin.
- **Secrets** come only from environment variables. `DEBUG=False` turns on HSTS, SSL redirect and secure cookies, and `manage.py check --deploy` passes.

---

## 8. Deployment

**The step-by-step guide is [`deploy/README.md`](deploy/README.md).** One Ubuntu server runs the whole
stack with `docker compose up -d --build`:

| Service | What it does |
|---|---|
| `web` | Caddy: automatic HTTPS for your domain; serves the Flutter web app; proxies `/api`, `/ws`, `/django-admin`, `/static` to Django; serves `/media`; never serves CNIC documents |
| `api` | Django on Daphne (HTTP and WebSockets), health-checked |
| `migrate` | Applies database migrations before the API starts |
| `worker`, `beat` | Celery background jobs and the scheduler (one beat) |
| `db`, `redis` | PostgreSQL 16 and Redis 7, not reachable from outside the server |
| `backup` | Database dump, CNIC documents and uploads every 24 hours, kept 14 days |

`deploy/setup-server.sh` prepares a fresh server (Docker, firewall, swap, security updates), and
`deploy/new-env.sh` writes the settings file with fresh secrets. The `images and deploy` GitHub
Actions workflow checks on every pull request that both images build. On `main` it publishes them to
GitHub Container Registry, and deploys over SSH once you set `DEPLOY_HOST` (see the guide).

This stack has been run end to end: the full customer and worker journey passed over HTTPS and secure
WebSockets, along with password reset, a backup, and a restore of that backup.
`manage.py check --deploy` reports no issues.

### Without Docker (VM with systemd)

```bash
pip install -r requirements.txt
export $(grep -v '^#' .env | xargs)
python manage.py migrate --noinput
python manage.py collectstatic --noinput
daphne -b 127.0.0.1 -p 8000 --proxy-headers config.asgi:application   # systemd unit 1
celery -A config worker -l info                                        # systemd unit 2
celery -A config beat -l info                                          # systemd unit 3 (run exactly one)
```

Put a TLS-terminating proxy in front that forwards `X-Forwarded-Proto` and allows WebSocket
upgrades on `/ws/`. Serve `MEDIA_ROOT` from it, and **never** serve `PRIVATE_MEDIA_ROOT`.
`deploy/Caddyfile` shows the routes.

### Payment gateway go-live

1. Get sandbox merchant credentials from JazzCash and Easypaisa, and put them in `.env`.
2. Register the callback URLs with each gateway: `https://<host>/api/v1/payments/callbacks/jazzcash/` and `https://<host>/api/v1/payments/callbacks/easypaisa/`.
3. Make one sandbox payment per gateway from the app's WebView. Check that the payment becomes `completed`, that the ledger entries are written, and that a tampered callback is rejected.
4. Switch the `*_CHECKOUT_URL` and `*_INQUIRY_URL` values to the production endpoints the gateways give you, along with the production credentials.

### Firebase push go-live

1. In the Firebase console, create a service account with the "Firebase Cloud Messaging API" enabled and download the JSON key.
2. Put the file on the server outside the repo, then set `FCM_PROJECT_ID` and `FCM_CREDENTIALS_FILE`.
3. The mobile app calls `POST /api/v1/notifications/devices/` after login and whenever FCM gives it a new token, and calls `DELETE` on logout. It should create a notification channel named `kaamnow_default`.

### Production checklist

- `python manage.py check --deploy` reports no issues
- `REDIS_URL` set (needed for shared throttling, WebSocket fan-out across processes, and Celery)
- Exactly one Celery beat process
- Database backups enabled, and `PRIVATE_MEDIA_ROOT` backed up and encrypted at rest
- A real SMTP provider is configured for password-reset emails
- Twilio (or another SMS service) is set up for phone confirmation and SMS password reset
- Gateway sandbox test done (see above); throttle rates reviewed for expected traffic

---

## 9. Design notes and extension points

- **PostGIS**: discovery goes through `apps/common/geo.get_geo_backend()`. To switch, add a `PostGISBackend` that implements `workers_covering_point()` with `ST_DWithin` and set `GEO_BACKEND=postgis`. Callers do not change.
- **New payment gateways**: subclass `billing.gateways.base.PaymentGateway` (`build_checkout`, `verify_callback`), register it in `billing/gateways/__init__.py`, add a method choice and a callback route. Settlement, ledger and fulfilment are shared.
- **Revenue streams**: booking commission (`platform_commission` ledger entries), subscriptions (`subscription_revenue`), featured listings (`featured_revenue`) and emergency fees (`emergency_fee`). `GET /admin/revenue/` covers commission; `GET /admin/revenue/other/` covers the rest.
- **Commission collection**: with cash, commission is recorded as `pending` (the worker holds the money). A completed job with no confirmed payment after 24 hours counts as paid in cash (Stage 43). With JazzCash or Easypaisa it is `collected` automatically. The worker wallet (Stage 13) nets the two: payouts of online earnings and payment of cash commission, both settled by an admin or a verified gateway callback.
- **Plans and pricing**: the seeded plan and featured prices (Free; Professional Rs. 1,500 at 8% commission; Premium Rs. 3,000 at 6%; featured 7 days Rs. 500 and 30 days Rs. 1,500) are placeholders. The paid plans and featured spots are switched off for now (Stage 42). Admins change them through the admin API or Django admin.
- **Phone numbers** are normalised to E.164 (`+923XXXXXXXXX`). Users can log in with `0300...`, `92300...` or `+92300...`.
- **Time zone**: `Asia/Karachi`. Timestamps are returned in ISO 8601 with the offset.
