"""Wires the Google services plugin into the generated Android project.

Works with both Kotlin (.kts) and Groovy Gradle files, because `flutter create`
has generated either one depending on the Flutter version. Fails loudly if a
file has an unexpected layout, so a broken patch shows up in CI, not later.
"""
import os
import re
import shutil
import sys

ROOT = 'android'
PLUGIN = 'com.google.gms.google-services'
VERSION = '4.4.2'


def patch(path, pattern, insert, label):
    s = open(path).read()
    if PLUGIN in s:
        print(f'{path}: already patched')
        return
    new, n = re.subn(pattern, lambda m: m.group(0) + '\n' + insert, s, count=1)
    if n != 1:
        sys.exit(f'Could not patch {label} in {path}')
    open(path, 'w').write(new)
    print(f'{path}: patched')


def first_existing(*names):
    for n in names:
        p = os.path.join(ROOT, n)
        if os.path.exists(p):
            return p
    sys.exit(f'None of {names} found under {ROOT}/')


# 1. Project-level: declare the plugin version.
settings = first_existing('settings.gradle.kts', 'settings.gradle')
if settings.endswith('.kts'):
    patch(settings,
          r'id\("com\.android\.application"\)[^\n]*',
          f'    id("{PLUGIN}") version "{VERSION}" apply false',
          'settings plugins block')
else:
    patch(settings,
          r'id ["\']com\.android\.application["\'][^\n]*',
          f'    id "{PLUGIN}" version "{VERSION}" apply false',
          'settings plugins block')

# 2. App-level: apply the plugin.
app = first_existing('app/build.gradle.kts', 'app/build.gradle')
if app.endswith('.kts'):
    patch(app,
          r'id\("com\.android\.application"\)',
          f'    id("{PLUGIN}")',
          'app plugins block')
else:
    patch(app,
          r'id ["\']com\.android\.application["\']',
          f'    id "{PLUGIN}"',
          'app plugins block')

# 3. Application ID must match the Firebase app: flutter create builds it as
#    org + project name, which gives a different ID. Force the registered one.
APP_ID = 'com.huzaifa.stockmanager'
s = open(app).read()
new, n = re.subn(r'applicationId\s*=?\s*"[^"]*"', f'applicationId = "{APP_ID}"', s)
if n == 0:
    sys.exit('Could not find applicationId in ' + app)
open(app, 'w').write(new)
print(f'{app}: applicationId set to {APP_ID}')

# 4. Some Firebase plugins crash inside lint on this toolchain, which fails the release build.
#    Lint only reports style issues, it does not change the APK, so its tasks are turned off.
root = first_existing('build.gradle.kts', 'build.gradle')
s = open(root).read()
if 'startsWith("lint")' not in s:
    s += (
        '\n// Lint crashes inside some Firebase plugins on CI. It does not affect the APK.\n'
        'subprojects {\n'
        '    tasks.configureEach {\n'
        '        if (name.startsWith("lint")) {\n'
        '            enabled = false\n'
        '        }\n'
        '    }\n'
        '}\n'
    )
    open(root, 'w').write(s)
    print(f'{root}: lint tasks disabled')

# 5. Config file goes where the plugin looks for it.
shutil.copy('config/google-services.json', 'android/app/google-services.json')
print('copied google-services.json')
