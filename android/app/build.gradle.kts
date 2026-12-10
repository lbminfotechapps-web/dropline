import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

// ==========================================================
// KEYSTORE CONFIGURATION
// ==========================================================

val keystoreProperties = Properties()

val keystorePropertiesFile = rootProject.file("key.properties")

if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use {
        keystoreProperties.load(it)
    }
}

// ==========================================================
// ANDROID CONFIGURATION
// ==========================================================

android {

    namespace = "com.lbm.dropline"

    compileSdk = flutter.compileSdkVersion

    ndkVersion = flutter.ndkVersion

    compileOptions {

        sourceCompatibility = JavaVersion.VERSION_17

        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {

        applicationId = "com.lbm.dropline"

        minSdk = flutter.minSdkVersion

        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode

        versionName = flutter.versionName
    }

    // ======================================================
    // NULL-SAFE SIGNING CONFIGURATION
    // ======================================================

    signingConfigs {

        create("release") {

            keyAlias = keystoreProperties.getProperty("keyAlias")

            keyPassword = keystoreProperties.getProperty("keyPassword")

            storeFile = keystoreProperties.getProperty("storeFile")?.let {
                file(it)
            }

            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    // ======================================================
    // BUILD TYPES
    // ======================================================

    buildTypes {

        debug {

            signingConfig = signingConfigs.getByName("debug")
        }

        release {

            signingConfig = signingConfigs.getByName("release")
        }
    }
}

// ==========================================================
// KOTLIN CONFIGURATION
// ==========================================================

kotlin {

    compilerOptions {

        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// ==========================================================
// FLUTTER CONFIGURATION
// ==========================================================

flutter {

    source = "../.."
}