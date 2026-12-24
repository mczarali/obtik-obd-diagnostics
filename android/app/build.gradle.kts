import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "com.zaralioglu.obtik"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.zaralioglu.obtik"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                    ?: error("android/key.properties içinde keyAlias eksik.")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                    ?: error("android/key.properties içinde keyPassword eksik.")
                storePassword = keystoreProperties.getProperty("storePassword")
                    ?: error("android/key.properties içinde storePassword eksik.")
                val storeFilePath = keystoreProperties.getProperty("storeFile")
                    ?: error("android/key.properties içinde storeFile eksik.")
                storeFile = file(storeFilePath)
                if (!storeFile!!.exists()) {
                    error("Release keystore dosyası bulunamadı: ${storeFile!!.absolutePath}")
                }
            }
        }
    }

    buildTypes {
        release {
            if (hasReleaseKeystore) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                val isReleaseTask = gradle.startParameter.taskNames.any {
                    it.contains("Release", ignoreCase = true)
                }
                if (isReleaseTask) {
                    error(
                        "Kalıcı release imzası gerekli: android/key.properties ve secrets/obtik-release.jks " +
                            "bulunamadı. Debug anahtarıyla sahte release APK üretilmesi engellendi."
                    )
                }
                signingConfig = signingConfigs.getByName("debug")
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
