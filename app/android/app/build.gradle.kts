import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Keystore rilis sengaja disimpan di luar repo (~/.bilangaja).
val releaseKeyFile = file(
    System.getenv("BILANGAJA_KEY_PROPERTIES")
        ?: "${System.getProperty("user.home")}/.bilangaja/key.properties",
)
val releaseKeyProps = Properties()
val hasReleaseKey = releaseKeyFile.exists()
if (hasReleaseKey) {
    releaseKeyProps.load(FileInputStream(releaseKeyFile))
}

android {
    namespace = "id.kiral.catat"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    buildFeatures {
        resValues = true
    }

    defaultConfig {
        applicationId = "com.bilangaja.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        resValue("string", "app_name", "bilangaja Dev")
    }

    flavorDimensions += "env"

    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            resValue("string", "app_name", "bilangaja Dev")
        }
        create("staging") {
            dimension = "env"
            applicationIdSuffix = ".staging"
            versionNameSuffix = "-staging"
            resValue("string", "app_name", "bilangaja Staging")
        }
        create("prod") {
            dimension = "env"
            resValue("string", "app_name", "bilangaja")
        }
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                keyAlias = releaseKeyProps["keyAlias"] as String
                keyPassword = releaseKeyProps["keyPassword"] as String
                storeFile = file(releaseKeyProps["storeFile"] as String)
                storePassword = releaseKeyProps["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Tanpa keystore, build lokal memakai debug. Jangan unggah ke Play
            // sebelum memastikan build ditandatangani dengan key rilis.
            signingConfig = signingConfigs.getByName(
                if (hasReleaseKey) "release" else "debug",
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
