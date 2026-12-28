import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The keys the builds are signed with, never in git: android/key.properties for Play,
// android/free-key.properties for the free one. Each has storeFile, storePassword, keyAlias,
// keyPassword. Without its file the debug key signs, for testing.
fun key(file: String) = Properties().apply {
    rootProject.file(file).takeIf { it.exists() }?.inputStream()?.use { load(it) }
}

android {
    namespace = "io.github.flesh91.httpsapsan"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        ndk { abiFilters += listOf("arm64-v8a", "x86_64") }
        applicationId = "io.github.flesh91.httpsapsan"
        // Android 10: the first that tells which app a connection is from.
        minSdk = 29
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        for ((name, key) in mapOf("play" to key("key.properties"), "free" to key("free-key.properties"))) {
            if (!key.containsKey("storeFile")) continue
            create(name) {
                storeFile = rootProject.file(key.getProperty("storeFile"))
                storePassword = key.getProperty("storePassword")
                keyAlias = key.getProperty("keyAlias")
                keyPassword = key.getProperty("keyPassword")
            }
        }
    }

    // One source, two builds, told apart in Dart by lib/root.dart:
    //  - `free`, with root (optional) for the certificate in the system store;
    //  - `play`, for Google Play, with no root code at all.
    // Root code and the app's own updates are in src/root; each build has a RootFeatures of its own.
    flavorDimensions += "store"
    productFlavors {
        create("free") {
            dimension = "store"
            signingConfig = signingConfigs.findByName("free") ?: signingConfigs.getByName("debug")
        }
        create("play") {
            dimension = "store"
            applicationIdSuffix = ".play"
            signingConfig = signingConfigs.findByName("play") ?: signingConfigs.getByName("debug")
        }
    }

    // After the flavors: their source sets do not exist before.
    sourceSets {
        for (name in listOf("free")) {
            getByName(name) {
                kotlin.directories += "src/root/kotlin"
                assets.directories += "src/root/assets"
                res.directories += "src/root/res"
            }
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
