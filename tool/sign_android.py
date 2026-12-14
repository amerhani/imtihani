"""يضبط توقيع APK الثابت بعد `flutter create` (يعمل مع build.gradle و build.gradle.kts).
يقرأ المفتاح من متغيرات البيئة ANDROID_KEYSTORE_B64 و ANDROID_KEYSTORE_PASS؛ إن لم توجد يترك توقيع التجربة."""
import base64, os, pathlib, re, subprocess, sys

def fail(msg):
    print('::error::' + msg, flush=True)
    sys.exit(1)

b64 = re.sub(r'\s+', '', os.environ.get('ANDROID_KEYSTORE_B64', ''))
pw = os.environ.get('ANDROID_KEYSTORE_PASS', '').strip()
# المفتاح نفسه محفوظ مشفّراً في tool/release.jks (لا يُفتح إلا بكلمة المرور السرية)،
# ويُستعمل إذا لم يكن ANDROID_KEYSTORE_B64 صالحاً.
repo_key = pathlib.Path('tool/release.jks')
if len(b64) < 1000 and repo_key.exists():
    b64 = base64.b64encode(repo_key.read_bytes()).decode()
if not b64 or not pw:
    print('::warning::لا يوجد مفتاح توقيع في أسرار GitHub؛ سيُوقَّع APK بمفتاح مؤقت.')
    sys.exit(0)

app = pathlib.Path('android/app')
print(f'طول المفتاح المشفّر: {len(b64)} حرفاً، طول كلمة المرور: {len(pw)}', flush=True)
try:
    raw = base64.b64decode(b64 + '=' * (-len(b64) % 4))
except Exception as e:
    fail(f'محتوى ANDROID_KEYSTORE_B64 ليس base64 صالحاً ({e}). الصق محتوى الملف كاملاً.')
(app / 'release.jks').write_bytes(raw)
chk = subprocess.run(['keytool', '-list', '-keystore', str(app / 'release.jks'), '-storepass', pw],
                     capture_output=True, text=True)
if chk.returncode != 0:
    # لا نوقف البناء: يُبنى APK بمفتاح مؤقت مع تحذير، حتى يُصحَّح السر ANDROID_KEYSTORE_PASS.
    (app / 'release.jks').unlink()
    print('::warning::كلمة مرور المفتاح (ANDROID_KEYSTORE_PASS) غير صحيحة؛ بُني APK بمفتاح مؤقت ولن يعمل زر حساب Google.', flush=True)
    sys.exit(0)
print('المفتاح وكلمة المرور صحيحان.', flush=True)

kts = app / 'build.gradle.kts'
groovy = app / 'build.gradle'
if kts.exists():
    p, s = kts, kts.read_text()
    block = ('    signingConfigs {\n        create("release") {\n'
             '            storeFile = file("release.jks")\n'
             f'            storePassword = "{pw}"\n            keyAlias = "imtihani"\n'
             f'            keyPassword = "{pw}"\n        }}\n    }}\n')
    s = re.sub(r'(android\s*\{\n)', r'\1' + block.replace('\\', '\\\\'), s, count=1)
    s = s.replace('signingConfig = signingConfigs.getByName("debug")',
                  'signingConfig = signingConfigs.getByName("release")')
elif groovy.exists():
    p, s = groovy, groovy.read_text()
    block = ('    signingConfigs {\n        release {\n'
             "            storeFile file('release.jks')\n"
             f"            storePassword '{pw}'\n            keyAlias 'imtihani'\n"
             f"            keyPassword '{pw}'\n        }}\n    }}\n")
    s = re.sub(r'(android\s*\{\n)', r'\1' + block.replace('\\', '\\\\'), s, count=1)
    s = s.replace('signingConfig signingConfigs.debug', 'signingConfig signingConfigs.release')
else:
    fail('ملف build.gradle غير موجود: ' + ', '.join(x.name for x in app.iterdir()))

if 'signingConfigs.getByName("release")' not in s and 'signingConfigs.release' not in s:
    print(s[:1500], flush=True)
    fail('لم يُعثر على سطر التوقيع في ' + str(p))
p.write_text(s)
print('تم ضبط التوقيع الثابت في', p)
