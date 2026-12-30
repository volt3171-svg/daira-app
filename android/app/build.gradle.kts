import java.util.Properties
plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "com.daira.app"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications بيحتاج desugaring
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.daira.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        // الأجهزة القديمة بمعمارية ٣٢ بت مش مستهدفة، ومكتبة المكالمات بتحط نسخ
        // من ملفاتها لكل معمارية فبتكبر الـAPK من غير داعي.
        ndk {
            abiFilters.clear()
            abiFilters.add("arm64-v8a")
        }
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        ndk {
            abiFilters += listOf("arm64-v8a")
        }
    }

    packaging {
        jniLibs {
            // Store the native libraries compressed: keeps the APK small enough to hand over
            // as a normal download. Android extracts them at install time.
            useLegacyPackaging = true
        }
    }

    lint {
        // فحص الـrelease بيتشغّل مع كل بيلد: لو فيه خطأ حقيقي البيلد بيفشل بدل ما يعدي.
        checkReleaseBuilds = true
        abortOnError = true
    }

    buildTypes {
        release {
            // مفتاح الإصدار من key.properties لما يكون موجود، وغير كده المفتاح التجريبي.
            signingConfig = if (keyProps.isNotEmpty()) {
                signingConfigs.create("release") {
                    storeFile = rootProject.file("app/daira.jks")
                    storePassword = keyProps.getProperty("storePassword")
                    keyAlias = keyProps.getProperty("keyAlias")
                    keyPassword = keyProps.getProperty("keyPassword")
                }
            } else {
                // بيلد الـrelease ممنوع يخرج بمفتاح تجريبي: لو المفتاح مش موجود بنفشل بوضوح.
                throw GradleException("Release keystore missing: build the release with the Daira keystore (android/key.properties + android/app/daira.jks).")
            }
            // التصغير: بيقلل حجم الـAPK، والقواعد في proguard-rules.pro بتحمي أي حاجة
            // شغالة بالـreflection (Flutter plugins / LiveKit / GSON).
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
