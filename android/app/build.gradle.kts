import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing: copy android/key.properties.example to android/key.properties
// (git-ignored) and point it at your keystore. Without it, release builds stop:
// an app signed with the debug key could never be updated to a real release.
// To try one locally anyway, set NYAN_ALLOW_DEBUG_SIGNING=true.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

android {
    // Kotlin package only; the public identity is applicationId below.
    namespace = "com.example.nyan_read"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Permanent once published: changing it makes a different app.
        applicationId = "io.github.hakku99.nyanread"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (!keystoreProperties.isEmpty) {
            create("release") {
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
    }
}

gradle.taskGraph.whenReady {
    val packagesRelease = allTasks.any {
        it.project == project && it.name in setOf("packageRelease", "bundleRelease")
    }
    if (packagesRelease && keystoreProperties.isEmpty &&
        System.getenv("NYAN_ALLOW_DEBUG_SIGNING") != "true") {
        throw GradleException(
            "No release key: create android/key.properties (see README), or set " +
                "NYAN_ALLOW_DEBUG_SIGNING=true for a build that is only for testing.")
    }
}

flutter {
    source = "../.."
}
