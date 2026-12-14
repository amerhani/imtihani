"""يضبط توقيع APK الثابت بعد `flutter create` (يعمل مع build.gradle و build.gradle.kts).
يقرأ المفتاح من متغيرات البيئة ANDROID_KEYSTORE_B64 و ANDROID_KEYSTORE_PASS؛ إن لم توجد يترك توقيع التجربة."""
import base64, os, pathlib, re, sys

b64 = os.environ.get('ANDROID_KEYSTORE_B64', '').strip()
pw = os.environ.get('ANDROID_KEYSTORE_PASS', '').strip()
if not b64 or not pw:
    print('::warning::لا يوجد مفتاح توقيع في أسرار GitHub؛ سيُوقَّع APK بمفتاح مؤقت.')
    sys.exit(0)

app = pathlib.Path('android/app')
(app / 'release.jks').write_bytes(base64.b64decode(b64))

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
    sys.exit('::error::ملف build.gradle غير موجود')

if 'signingConfigs.getByName("release")' not in s and 'signingConfigs.release' not in s:
    sys.exit('::error::لم يُعثر على سطر التوقيع في ' + str(p))
p.write_text(s)
print('تم ضبط التوقيع الثابت في', p)
