plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.noorai.noor_ai"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.noorai.noor_ai"
        // Version values come from pubspec.yaml. Split APK builds automatically add
        // 1000 * ABI_VERSION to versionCode (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions).
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Force the unsuffixed pubspec versionCode with
        // `-P force-version-code-ignoring-abi=true` when needed.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Local release builds use the debug keystore so `flutter run --release`
            // works without committing signing secrets. Replace this with a real
            // upload keystore when publishing to a store.
            signingConfig = signingConfigs.getByName("debug")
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
