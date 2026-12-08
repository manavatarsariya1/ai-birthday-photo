import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing: android/key.properties (git-ignored) points at the upload
// keystore. Without it, release falls back to the debug key (local tests only;
// the Play Store rejects debug-signed builds).
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
} else {
    logger.warn(
        "android/key.properties not found: release build is signed with the DEBUG key " +
            "(not uploadable to the Play Store)."
    )
}

android {
    namespace = "com.aibirthdayphoto.ai_birthday_photo"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Live Play Store package (release builds). Debug / profile builds
        // switch back to the dev package below — see androidComponents.
        applicationId = "birthday.master.studio.birthdaycake"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Keep rules for reminder notifications (see proguard-rules.pro).
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

// Firebase per build type (google-services plugin picks the file by variant):
//   debug / profile → dev package  + android/app/google-services.json
//                     (current project: ai-birthday-photo-app-dev)
//   release         → live package + android/app/src/release/google-services.json
//                     (live project: birthday-photo---2026)
// Anything that hardcodes the package must exist per build type too:
//   app shortcuts → src/main/res/xml/shortcuts.xml (dev package) and
//                   src/release/res/xml/shortcuts.xml (live package).
androidComponents {
    onVariants(selector().withBuildType("debug")) { variant ->
        variant.applicationId.set("com.aibirthdayphoto.ai_birthday_photo")
    }
    onVariants(selector().withBuildType("profile")) { variant ->
        variant.applicationId.set("com.aibirthdayphoto.ai_birthday_photo")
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
    implementation("com.android.installreferrer:installreferrer:2.2")
    implementation("androidx.work:work-runtime:2.11.2")

    // AndroidX — required by Firebase Performance AppStateMonitor (ComponentActivity).
    // Keep activity + core in sync; mismatched versions cause:
    // NoClassDefFoundError: ComponentActivity / PictureInPictureProvider at cold start.
    implementation("androidx.activity:activity:1.10.1")
    implementation("androidx.activity:activity-ktx:1.10.1")
    implementation("androidx.core:core:1.16.0")
    implementation("androidx.core:core-ktx:1.16.0")

    // Core library desugaring
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

// Force one compatible AndroidX pair so transitive Flutter/Firebase deps
// cannot pull an older core that lacks PictureInPictureProvider.
configurations.all {
    resolutionStrategy {
        force("androidx.activity:activity:1.10.1")
        force("androidx.activity:activity-ktx:1.10.1")
        force("androidx.core:core:1.16.0")
        force("androidx.core:core-ktx:1.16.0")
    }
}