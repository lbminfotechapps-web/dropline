import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")

    // Add this line
    id("com.google.gms.google-services")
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

    compileSdk = 37

    ndkVersion = flutter.ndkVersion

    compileOptions {

        isCoreLibraryDesugaringEnabled = true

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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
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
