/// The privacy policy and the terms, in English and Urdu, as shown in the app.
///
/// Lines starting with `# ` are headings and with `- ` are bullets; `**words**` at the start of a
/// line are bold. The times (90 days, 6 years) are carried out by apps/accounts/deletion.py on the
/// server, so change both together.
library;

/// The business that runs KaamNow.
const businessName = 'KaamKaj';
const businessNameUr = 'کام کاج';

const businessAddress = 'House 45, Peer Mansoor Colony, GCP Society, Lahore';
const businessAddressUr = 'مکان نمبر 45، پیر منصور کالونی، جی سی پی سوسائٹی، لاہور';
const policyStartDate = '2 January 2027';
const policyStartDateUr = '2 جنوری 2027';

/// Used when the server's contact details have not loaded.
const _fallbackEmail = 'kaamkaj@kaamkaj.com';
const _fallbackPhone = '03059129168';

/// What the texts need from the server's settings, so they never disagree with the app.
class LegalFacts {
  LegalFacts({String email = '', String phone = '', this.commissionPercent = '10'})
      : email = email.isEmpty ? _fallbackEmail : email,
        phone = phone.isEmpty ? _fallbackPhone : phone;
  final String email;
  final String phone;
  final String commissionPercent;
}

String _starts(bool urdu) => urdu ? 'نافذ: $policyStartDateUr\n' : 'In force from $policyStartDate.\n';

String privacyPolicy(String language, LegalFacts f) => language == 'ur' ? _privacyUr(f) : _privacyEn(f);
String termsOfUse(String language, LegalFacts f) => language == 'ur' ? _termsUr(f) : _termsEn(f);

String _privacyEn(LegalFacts f) => '''
${_starts(false)}KaamNow is run by $businessName, $businessAddress. This policy says what we collect, why, who sees it and how to have it deleted. Questions: ${f.email} or ${f.phone}.
# What we collect and why
- **Name, phone number, password, and email if you give one:** to run your account. Passwords are stored scrambled, so we cannot read them.
- **Job details, address, map location, photos and voice notes (customers):** to find nearby workers and get the job done.
- **CNIC number, photos of the CNIC and any certificates (workers):** to check who a worker is before they take jobs.
- **Services, work area, working hours, skill test results and work photos (workers):** to match workers with jobs and show customers their profile.
- **Live location during a booking (workers):** so the customer can see the worker arriving.
- **Chats, calls for help (SOS), reviews and complaints:** to run bookings, keep people safe and settle problems.
- **Emergency contacts, if you add them:** to text them if you press SOS or share a job. Please ask them before you add their numbers.
- **Payment records, and payout account details for workers:** to record payments, refunds and earnings.
- **Notification details for your phone or browser, if you turn on alerts:** to send alerts.
# Who can see it
- **Workers near a job** see its description, area, approximate location and photos. They do not see the customer's phone number or exact address.
- **The booked worker and customer** see each other's phone numbers while the booking is active. The worker also sees the exact address and can play the voice note.
- **Anyone viewing a worker's profile** sees their name, picture, services, reviews and work photos. They never see the CNIC, phone number or home location.
- **People with a job sharing link** see the job, its status, first names and the worker's position on the way. The link stops working after the job.
- **KaamNow staff** can see account, booking and payment details, CNIC documents, and chats when handling a dispute. Each time staff open a CNIC document in the dashboard, it is recorded.
We do not sell your information.
# Companies that help us
We share only what each one needs:
- our hosting and email companies
- the SMS company, when we text you or your emergency contacts
- map services (OpenStreetMap or Google Maps), when you open a map
- notification services from your browser or phone maker
- JazzCash or Easypaisa, if you pay online
Some of them may store information outside Pakistan. We may also give information to the police or a court when the law requires it.
# How long we keep it
- **Live location:** 30 days.
- **CNIC photos and certificates:** while the worker's account is open, then 90 days.
- **Booking and payment records, with the person's name and, for workers, the CNIC number:** 6 years after the account is deleted.
- **Backups:** 14 days.
- **Everything else:** until you delete it or your account.
# Your choices
- See and change your details in the app.
- Turn off notifications, location and microphone access on your phone or browser.
- Ask us for a copy of your information, or ask us to correct it.
- Delete your account: open Account, then Delete my account.
# Safety and changes
The website uses an encrypted connection, and CNIC documents have no public link. No system is perfectly safe. If a leak affects you, we will tell you.
KaamNow is for people aged 18 and over. We will tell you in the app before an important change to this policy.
''';

String _termsEn(LegalFacts f) => '''
${_starts(false)}By using KaamNow you agree to these terms. KaamNow is run by $businessName, $businessAddress. Questions: ${f.email} or ${f.phone}.
# What KaamNow does
KaamNow connects customers with independent workers. Workers are not our employees. The agreement for a job is between the customer and the worker. We check each worker's CNIC before approval, but we cannot promise the quality of every job.
# Your account
- You must be 18 or older and give true details.
- Keep your password private. One person, one account.
- Workers must use their own CNIC and only offer work they are trained and allowed to do.
# Bookings and prices
- The customer and worker agree a price in the app before the job. Emergency jobs have no extra fee.
- Extra parts are added to the bill only if the customer approves them.
- After the worker marks a job finished, the customer should confirm it or say what is left. With no answer in 24 hours, the job is marked completed.
# Payment and commission
- Customers pay the worker in cash, or online when that is available.
- Joining is free. Workers pay no registration fee. KaamNow takes a ${f.commissionPercent}% commission from the worker's price on each completed job, and nothing on cancelled jobs. We will tell workers in the app before these charges change. We take no commission on approved parts or tips.
- Workers owe the commission on cash jobs. If no payment is confirmed within 24 hours of a completed job, we count it as paid in cash and add the commission. A worker who was not paid can tell us in the app, and we will check before charging it. A worker who owes more than the limit shown in the app cannot send new offers until they pay.
# Cancelling
These are the usual fees when a customer cancels. The app shows the exact fee before you confirm.
- **Within 5 minutes of booking:** free.
- **More than 2 hours before the start:** free.
- **Less than 2 hours before the start:** Rs 200.
- **After the worker has set off:** Rs 300.
The fee is never more than the job price. All of it goes to the worker. Workers do not pay a fee, but cancelling often or not turning up can lower their level.
# If something goes wrong
- If the same problem comes back within 7 days, the customer can ask the worker for a free fix in the app.
- Either side can send us a complaint. We look at both sides and may refund, warn or suspend.
- KaamNow is not an emergency service. In danger, call 15 (police) or 1122 (rescue) first, then press SOS.
# Not allowed
- false details, fake reviews or fake bookings
- threats, harassment or discrimination
- illegal or unsafe work
- sharing another person's phone number, address or photos
- trying to break into or overload the app
We may hide content, or suspend or close an account, that breaks these terms. You can ask us to look again through support.
# Responsibility
Workers are responsible for their work, and customers for a safe place to work. As far as the law allows, KaamNow is not responsible for loss caused by a customer or worker. Nothing here removes rights the law gives you.
The laws of Pakistan apply, and the courts of Lahore handle disputes. We will tell you in the app before an important change to these terms.
''';

String _privacyUr(LegalFacts f) => '''
${_starts(true)}کام ناؤ $businessNameUr، $businessAddressUr چلاتا ہے۔ یہ پالیسی بتاتی ہے کہ ہم کون سی معلومات لیتے ہیں، کیوں لیتے ہیں، انہیں کون دیکھ سکتا ہے اور انہیں کیسے ڈیلیٹ کروایا جا سکتا ہے۔ سوالات کے لیے: \u2066${f.email}\u2069 یا \u2066${f.phone}\u2069
# ہم کیا لیتے ہیں اور کیوں
- **نام، فون نمبر، پاس ورڈ، اور ای میل اگر آپ دیں:** آپ کا اکاؤنٹ چلانے کے لیے۔ پاس ورڈ اس طرح محفوظ ہوتا ہے کہ ہم بھی اسے نہیں پڑھ سکتے۔
- **کام کی تفصیل، پتہ، نقشے پر جگہ، تصویریں اور وائس نوٹ (گاہک):** قریبی کاریگر تلاش کرنے اور کام کروانے کے لیے۔
- **شناختی کارڈ نمبر، شناختی کارڈ کی تصویریں اور سرٹیفکیٹ (کاریگر):** کام دینے سے پہلے کاریگر کی شناخت کی جانچ کے لیے۔
- **سروسز، کام کا علاقہ، اوقات، مہارت کے ٹیسٹ کا نتیجہ اور کام کی تصویریں (کاریگر):** کاریگروں کو کام سے ملانے اور گاہکوں کو ان کا پروفائل دکھانے کے لیے۔
- **بکنگ کے دوران لائیو لوکیشن (کاریگر):** تاکہ گاہک کاریگر کو آتے ہوئے دیکھ سکے۔
- **چیٹ، مدد کی پکار (SOS)، ریویو اور شکایات:** بکنگ چلانے، لوگوں کو محفوظ رکھنے اور مسئلے حل کرنے کے لیے۔
- **ہنگامی رابطے، اگر آپ شامل کریں:** جب آپ SOS دبائیں یا کام شیئر کریں تو انہیں پیغام بھیجنے کے لیے۔ ان کا نمبر شامل کرنے سے پہلے ان سے پوچھ لیں۔
- **ادائیگی کا ریکارڈ، اور کاریگروں کے لیے رقم وصول کرنے کا اکاؤنٹ:** ادائیگی، رقم کی واپسی اور کمائی کا حساب رکھنے کے لیے۔
- **آپ کے فون یا براؤزر کی نوٹیفکیشن کی معلومات، اگر آپ الرٹ آن کریں:** الرٹ بھیجنے کے لیے۔
# کون دیکھ سکتا ہے
- **کام کے قریب موجود کاریگر** کام کی تفصیل، علاقہ، اندازاً جگہ اور تصویریں دیکھتے ہیں۔ وہ گاہک کا فون نمبر یا مکمل پتہ نہیں دیکھتے۔
- **بک کیا گیا کاریگر اور گاہک** بکنگ کے دوران ایک دوسرے کا فون نمبر دیکھتے ہیں۔ کاریگر مکمل پتہ بھی دیکھتا ہے اور وائس نوٹ سن سکتا ہے۔
- **کاریگر کا پروفائل دیکھنے والے** اس کا نام، تصویر، سروسز، ریویو اور کام کی تصویریں دیکھتے ہیں۔ وہ شناختی کارڈ، فون نمبر یا گھر کی جگہ کبھی نہیں دیکھتے۔
- **جن کے پاس کام کا شیئر لنک ہو** وہ کام، اس کی صورتحال، پہلے نام اور راستے میں کاریگر کی جگہ دیکھتے ہیں۔ کام کے بعد لنک بند ہو جاتا ہے۔
- **کام ناؤ کا عملہ** اکاؤنٹ، بکنگ اور ادائیگی کی تفصیل، شناختی کارڈ کے کاغذات، اور جھگڑا حل کرتے وقت چیٹ دیکھ سکتا ہے۔ عملہ جب بھی ڈیش بورڈ میں شناختی کارڈ کا کاغذ کھولتا ہے، اس کا ریکارڈ بنتا ہے۔
ہم آپ کی معلومات نہیں بیچتے۔
# ہماری مدد کرنے والی کمپنیاں
ہم ہر ایک کو صرف وہی معلومات دیتے ہیں جس کی اسے ضرورت ہو:
- ہماری ہوسٹنگ اور ای میل کی کمپنیاں
- SMS کمپنی، جب ہم آپ کو یا آپ کے ہنگامی رابطوں کو پیغام بھیجیں
- نقشے کی سروس (OpenStreetMap یا Google Maps)، جب آپ نقشہ کھولیں
- آپ کے براؤزر یا فون بنانے والی کمپنی کی نوٹیفکیشن سروس
- جاز کیش یا ایزی پیسہ، اگر آپ آن لائن ادائیگی کریں
ان میں سے کچھ معلومات پاکستان سے باہر رکھ سکتی ہیں۔ قانون کے تقاضے پر ہم پولیس یا عدالت کو بھی معلومات دے سکتے ہیں۔
# ہم کتنی دیر رکھتے ہیں
- **لائیو لوکیشن:** 30 دن۔
- **شناختی کارڈ کی تصویریں اور سرٹیفکیٹ:** جب تک کاریگر کا اکاؤنٹ کھلا ہے، پھر 90 دن۔
- **بکنگ اور ادائیگی کا ریکارڈ، شخص کے نام اور کاریگر کے شناختی کارڈ نمبر کے ساتھ:** اکاؤنٹ ڈیلیٹ ہونے کے بعد 6 سال۔
- **بیک اپ:** 14 دن۔
- **باقی سب کچھ:** جب تک آپ اسے یا اپنا اکاؤنٹ ڈیلیٹ نہ کریں۔
# آپ کے اختیارات
- ایپ میں اپنی تفصیلات دیکھیں اور بدلیں۔
- اپنے فون یا براؤزر میں نوٹیفکیشن، لوکیشن اور مائیک کی اجازت بند کریں۔
- ہم سے اپنی معلومات کی کاپی مانگیں، یا انہیں درست کرنے کو کہیں۔
- اپنا اکاؤنٹ ڈیلیٹ کریں: اکاؤنٹ کھولیں، پھر ”میرا اکاؤنٹ ڈیلیٹ کریں“ دبائیں۔
# حفاظت اور تبدیلیاں
ویب سائٹ محفوظ (انکرپٹڈ) کنکشن استعمال کرتی ہے، اور شناختی کارڈ کے کاغذات کا کوئی عوامی لنک نہیں۔ کوئی نظام مکمل محفوظ نہیں ہوتا۔ اگر معلومات لیک ہونے سے آپ متاثر ہوں تو ہم آپ کو بتائیں گے۔
کام ناؤ 18 سال اور اس سے زیادہ عمر کے لوگوں کے لیے ہے۔ اس پالیسی میں اہم تبدیلی سے پہلے ہم آپ کو ایپ میں بتائیں گے۔
''';

String _termsUr(LegalFacts f) => '''
${_starts(true)}کام ناؤ استعمال کر کے آپ ان شرائط سے اتفاق کرتے ہیں۔ کام ناؤ $businessNameUr، $businessAddressUr چلاتا ہے۔ سوالات کے لیے: \u2066${f.email}\u2069 یا \u2066${f.phone}\u2069
# کام ناؤ کیا کرتا ہے
کام ناؤ گاہکوں کو خود مختار کاریگروں سے ملاتا ہے۔ کاریگر ہمارے ملازم نہیں ہیں۔ کام کا معاہدہ گاہک اور کاریگر کے درمیان ہوتا ہے۔ ہم منظوری سے پہلے ہر کاریگر کا شناختی کارڈ چیک کرتے ہیں، لیکن ہر کام کے معیار کی ضمانت نہیں دے سکتے۔
# آپ کا اکاؤنٹ
- آپ کی عمر 18 سال یا اس سے زیادہ ہونی چاہیے اور تفصیلات درست ہونی چاہئیں۔
- اپنا پاس ورڈ کسی کو نہ بتائیں۔ ایک شخص، ایک اکاؤنٹ۔
- کاریگر صرف اپنا شناختی کارڈ استعمال کریں اور وہی کام پیش کریں جس کی انہیں تربیت اور اجازت ہو۔
# بکنگ اور قیمت
- گاہک اور کاریگر کام سے پہلے ایپ میں قیمت طے کرتے ہیں۔ ایمرجنسی کام کی کوئی اضافی فیس نہیں۔
- اضافی پرزے بل میں تب ہی شامل ہوتے ہیں جب گاہک منظور کرے۔
- جب کاریگر کام کو مکمل بتائے تو گاہک تصدیق کرے یا بتائے کہ کیا باقی ہے۔ 24 گھنٹے میں جواب نہ ملے تو کام مکمل سمجھا جاتا ہے۔
# ادائیگی اور کمیشن
- گاہک کاریگر کو نقد ادائیگی کرتے ہیں، یا آن لائن جب یہ سہولت موجود ہو۔
- شامل ہونا مفت ہے۔ کاریگروں سے کوئی رجسٹریشن فیس نہیں لی جاتی۔ کام ناؤ ہر مکمل کام پر کاریگر کی قیمت میں سے ${f.commissionPercent}% کمیشن لیتا ہے، اور منسوخ کام پر کچھ نہیں لیتا۔ یہ چارجز بدلنے سے پہلے ہم کاریگروں کو ایپ میں بتائیں گے۔ منظور شدہ پرزوں اور ٹپ پر ہم کوئی کمیشن نہیں لیتے۔
- نقد کاموں کا کمیشن کاریگر کے ذمے ہوتا ہے۔ اگر کام مکمل ہونے کے 24 گھنٹے کے اندر ادائیگی کی تصدیق نہ ہو تو ہم اسے نقد ادائیگی سمجھ کر کمیشن شامل کر دیتے ہیں۔ جس کاریگر کو ادائیگی نہ ہوئی ہو وہ ایپ میں ہمیں بتا سکتا ہے، اور ہم کمیشن لینے سے پہلے جانچ کریں گے۔ جس کاریگر کے ذمے ایپ میں دکھائی گئی حد سے زیادہ رقم ہو، وہ ادائیگی تک نئی پیشکش نہیں بھیج سکتا۔
# منسوخی
گاہک کے منسوخ کرنے پر عام فیس یہ ہے۔ تصدیق سے پہلے ایپ اصل فیس دکھاتی ہے۔
- **بکنگ کے 5 منٹ کے اندر:** مفت۔
- **شروع ہونے سے 2 گھنٹے سے زیادہ پہلے:** مفت۔
- **شروع ہونے سے 2 گھنٹے سے کم پہلے:** 200 روپے۔
- **کاریگر کے روانہ ہونے کے بعد:** 300 روپے۔
فیس کبھی کام کی قیمت سے زیادہ نہیں ہوتی۔ یہ پوری کاریگر کو ملتی ہے۔ کاریگر فیس نہیں دیتے، لیکن بار بار منسوخ کرنے یا نہ پہنچنے سے ان کا لیول کم ہو سکتا ہے۔
# اگر کوئی مسئلہ ہو
- اگر وہی خرابی 7 دن کے اندر دوبارہ آ جائے تو گاہک ایپ میں کاریگر سے مفت ٹھیک کرنے کو کہہ سکتا ہے۔
- دونوں میں سے کوئی بھی ہمیں شکایت بھیج سکتا ہے۔ ہم دونوں کی بات دیکھتے ہیں اور رقم واپس، تنبیہ یا اکاؤنٹ معطل کر سکتے ہیں۔
- کام ناؤ ایمرجنسی سروس نہیں ہے۔ خطرے میں پہلے 15 (پولیس) یا 1122 (ریسکیو) پر کال کریں، پھر SOS دبائیں۔
# یہ منع ہے
- غلط تفصیلات، جعلی ریویو یا جعلی بکنگ
- دھمکی، ہراسانی یا امتیازی سلوک
- غیر قانونی یا غیر محفوظ کام
- کسی اور کا فون نمبر، پتہ یا تصویریں شیئر کرنا
- ایپ میں نقب لگانے یا اس پر بوجھ ڈالنے کی کوشش
ان شرائط کی خلاف ورزی پر ہم مواد چھپا سکتے ہیں، یا اکاؤنٹ معطل یا بند کر سکتے ہیں۔ آپ سپورٹ کے ذریعے ہم سے دوبارہ جائزہ لینے کو کہہ سکتے ہیں۔
# ذمہ داری
کاریگر اپنے کام کے، اور گاہک کام کی محفوظ جگہ دینے کے ذمہ دار ہیں۔ جہاں تک قانون اجازت دے، گاہک یا کاریگر کی وجہ سے ہونے والے نقصان کا ذمہ دار کام ناؤ نہیں ہے۔ یہاں لکھی کوئی بات آپ کے قانونی حقوق ختم نہیں کرتی۔
پاکستان کا قانون لاگو ہوگا، اور جھگڑے لاہور کی عدالتیں سنیں گی۔ ان شرائط میں اہم تبدیلی سے پہلے ہم آپ کو ایپ میں بتائیں گے۔
''';
