import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The upload key of Google Play. The file is not in git, so a computer without it signs with the debug key.
val keyFile = rootProject.file("key.properties")
val keyProperties = Properties().apply { if (keyFile.exists()) keyFile.inputStream().use { load(it) } }

android {
    namespace = "com.harrsh.ludo"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_25
        targetCompatibility = JavaVersion.VERSION_25
    }

    defaultConfig {
        applicationId = "com.harrsh.ludo"
        // You can update the following values to match your application needs. For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions) You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true` flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // The app is in English only. The libraries bring their texts in about 80 languages.
    androidResources {
        localeFilters += "en"
    }

    // Files of the libraries that only build tools and Kotlin reflection read. The app does not use that reflection.
    packaging {
        resources.excludes += listOf("**/*.proto", "**/*.kotlin_builtins")
    }

    signingConfigs {
        if (keyFile.exists()) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (keyFile.exists()) "release" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_25
    }
}

flutter {
    source = "../.."
}

dependencies {
    // For enableEdgeToEdge in MainActivity.
    implementation("androidx.activity:activity:1.13.1")
    // Proofs that a request comes from this app (PlayIntegrity.kt).
    implementation("com.google.android.play:integrity:1.7.0")
}

