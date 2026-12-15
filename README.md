# szx Linux

**szx Linux 1.0 (Nova)** هو سطح مكتب لينكس خفيف وحديث بواجهة XFCE مخصصة، مُعدّ للتشغيل داخل حاوية Docker والاتصال به عبر RDP. صُمم للنشر على Railway من خلال TCP Proxy، وليس كملف ISO أو جهاز افتراضي كامل.

## ما يتضمنه

- هوية مستقلة: `szx Linux 1.0 (Nova)` وخلفية وشعار مخصصان.
- XFCE خفيف مع مظهر Arc-Dark، شفافية مركبة ناعمة، وخلفية زجاجية حديثة.
- واجهة ولغة عربية: `ar_SA.UTF-8`، خطوط Noto Arabic وAmiri وKACST، وتبديل لوحة مفاتيح عربي/إنجليزي عبر `Alt` + `Shift`.
- Google Chrome في بيئة Railway (amd64)؛ Chromium كخيار توافق عند البناء على معماريات أخرى.
- Telegram Desktop، مدير الملفات Thunar، أرشفة الملفات، محرر Mousepad، الطرفية، وأدوات ضغط الملفات.
- xrdp على المنفذ الداخلي الثابت `3389`، مع كلمة مرور تُمرر من متغير Railway فقط.

## متطلبات Railway

الواجهة الرسومية وChrome يحتاجان عمليًا إلى **ذاكرة 1 GB أو أكثر**. الخدمة حاوية RDP وليست VPS؛ التخزين محلي مؤقت إلا إذا أضفت Volume. لا تحفظ Telegram أو ملفاتك المهمة داخل الحاوية من دون Volume أو نسخة احتياطية.

## النشر على Railway

1. أنشئ مشروعًا جديدًا وخدمة من هذا المستودع، أو ارفع المشروع عبر Railway CLI.
2. في متغيرات الخدمة، أضف القيم التالية:

   | المفتاح | القيمة |
   |---|---|
   | `RDP_PASSWORD` | كلمة مرور قوية وفريدة لحساب `szx` |
   لا تضع كلمة المرور في Git أو Dockerfile.

3. انشر الخدمة، ثم من **Settings → Networking → TCP Proxy** أنشئ TCP Proxy للمنفذ الداخلي `3389`.
4. سيعرض Railway عنوانًا شبيهًا بـ `abc.proxy.rlwy.net:12345`.
5. افتح عميل RDP في ويندوز أو Remmina أو Microsoft Remote Desktop، ثم اتصل بالعنوان الذي عرضه Railway:

   ```text
   Host: abc.proxy.rlwy.net:12345
   Username: szx
   Password: القيمة في RDP_PASSWORD
   ```

> Railway يسمح حاليًا بـ TCP Proxy واحد لكل خدمة. لا تستخدم منفذ Railway الخارجي كمنفذ داخلي؛ أدخل `3389` في إعداد TCP Proxy. خدمة szx Linux تثبّت هذا المنفذ عمدًا كي لا يقع تعارض بين إعداد الخدمة وإعداد الوكيل.

## CLI اختياري

بعد ربط المشروع والخدمة في Railway، من داخل المجلد:

```bash
railway up --new --name szx-linux
printf '%s' 'YOUR_STRONG_PASSWORD' | railway variable set RDP_PASSWORD --stdin --skip-deploys
railway tcp-proxy create --port 3389
```

اعرض العنوان لاحقًا عبر:

```bash
railway tcp-proxy list --json
```

## تشغيل محلي

```bash
docker compose up --build
```

ثم اتصل بـ `127.0.0.1:3389` مع بيانات `docker-compose.yml` بعد تغيير كلمة المرور التجريبية.

## ملاحظات أمنية

- غيّر كلمة المرور فورًا إذا تسربت أو شاركت الرابط.
- RDP المعروض عبر الإنترنت يجب أن يملك كلمة مرور طويلة وفريدة.
- لا تضف كلمة المرور إلى commits أو screenshots أو رسائل عامة.
- لا تقبل الخدمة مستخدم `root` ولا تمنح حساب RDP صلاحيات root أو `sudo`.
- أضف Volume إلى `/home/szx` إذا أردت الاحتفاظ بالإعدادات وملفات المستخدم بين عمليات إعادة النشر.
- استخدم نسخة خدمة واحدة فقط؛ توزيع Railway اتصالات TCP بين النسخ لا يناسب سطح مكتب شخصيًا واحدًا.

## بنية المشروع

- `Dockerfile`: صورة Debian خفيفة وبناء سطح المكتب.
- `rootfs/`: هوية szx Linux، إعدادات XFCE، الخلفية، واختصارات سطح المكتب.
- `Dockerfile`: يكتشفه Railway تلقائيًا لبناء الخدمة وتشغيلها.
- `docker-compose.yml`: اختبار محلي فقط.
