import re, os, shutil, glob
A = 'android/app/src/main/AndroidManifest.xml'
m = open(A).read()
m = re.sub(r'android:label="[^"]*"', 'android:label="Memzy Admin"', m)
add = ''.join(f'    <uses-permission android:name="android.permission.{p}"/>\n'
              for p in ['INTERNET'] if p not in m)
m = m.replace('<application', add + '    <application', 1)
open(A, 'w').write(m)

for g in glob.glob('android/app/build.gradle*'):
    s = open(g).read()
    s = re.sub(r'minSdk\s*=\s*[^\n]+', 'minSdk = 23', s)
    s = re.sub(r'minSdkVersion\s+[^\n]+', 'minSdkVersion 23', s)
    if 'lint' not in s:
        s = s.replace('android {', 'android {\n    lint { checkReleaseBuilds = false; abortOnError = false }', 1) if g.endswith('.kts') \
            else s.replace('android {', 'android {\n    lintOptions { checkReleaseBuilds false; abortOnError false }', 1)
    open(g, 'w').write(s)

# launcher icon (adaptive)
for d in glob.glob('tools/icon/mipmap-*'):
    dst = 'android/app/src/main/res/' + os.path.basename(d)
    os.makedirs(dst, exist_ok=True)
    for f in os.listdir(d):
        shutil.copy(d + '/' + f, dst + '/' + f)
os.makedirs('android/app/src/main/res/mipmap-anydpi-v26', exist_ok=True)
open('android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml', 'w').write(
    '<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
    '  <background android:drawable="@mipmap/ic_launcher_background"/>\n  <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n')

os.makedirs('android/app/src/main/res/values', exist_ok=True)
open('android/app/src/main/res/values/colors.xml', 'w').write(
    '<?xml version="1.0" encoding="utf-8"?>\n<resources><color name="mb_bg">#0D0E12</color></resources>\n')
for f in glob.glob('android/app/src/main/res/drawable*/launch_background.xml'):
    open(f, 'w').write('<?xml version="1.0" encoding="utf-8"?>\n<layer-list xmlns:android="http://schemas.android.com/apk/res/android">\n'
                       '  <item android:drawable="@color/mb_bg"/>\n</layer-list>\n')

# compile every plugin against Android 36 (avoids "compileSdk 36 required" errors)
FIX_KTS = '''

// Memzy: compile every plugin against Android 36
subprojects {
    val memzyFix: Project.() -> Unit = {
        val ext = extensions.findByName("android")
        if (ext != null) {
            try {
                ext.javaClass.getMethod("compileSdkVersion", Int::class.javaPrimitiveType).invoke(ext, 36)
            } catch (e: Exception) {
                println("compileSdk fix skipped for " + name + ": " + e)
            }
        }
    }
    if (state.executed) memzyFix() else afterEvaluate { memzyFix() }
}
'''
FIX_GROOVY = '''

// Memzy: compile every plugin against Android 36
subprojects {
    def memzyFix = { p -> if (p.extensions.findByName("android") != null) { p.android.compileSdkVersion 36 } }
    if (project.state.executed) { memzyFix(project) } else { project.afterEvaluate { memzyFix(it) } }
}
'''
for g in ['android/build.gradle.kts', 'android/build.gradle']:
    if os.path.exists(g):
        s2 = open(g).read()
        if 'Memzy: compile every plugin' not in s2:
            s2 += FIX_KTS if g.endswith('.kts') else FIX_GROOVY
            open(g, 'w').write(s2)
print('patched')
