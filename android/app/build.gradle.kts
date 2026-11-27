import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The release key's details live in android/key.properties, which is
// git-ignored (as is every *.jks and *.keystore). See "Releasing" in the README.
val keyPropertiesFile = rootProject.file("key.properties")
val hasReleaseKey = keyPropertiesFile.exists()
val keyProperties = Properties().apply {
    if (hasReleaseKey) keyPropertiesFile.inputStream().use { load(it) }
}

android {
    namespace = "com.tttech.ttfuel.ttfuel_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.tttech.ttfuel"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Dev and prod install side by side and can't be confused: different
    // application IDs, names and launcher icons (dev's carries a DEV banner,
    // from src/dev/res). The API base URL follows the flavor in lib/flavor.dart.
    flavorDimensions += "environment"
    productFlavors {
        create("dev") {
            dimension = "environment"
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appName"] = "TT Fuel Dev"
            // Dev talks to the API on the Mac over plain HTTP.
            manifestPlaceholders["usesCleartextTraffic"] = "true"
        }
        create("prod") {
            dimension = "environment"
            manifestPlaceholders["appName"] = "TT Fuel"
            // HTTPS only.
            manifestPlaceholders["usesCleartextTraffic"] = "false"
        }
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                // storeFile is relative to android/app, or absolute.
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without key.properties, release builds fall back to the debug
            // key so `flutter run --release` still works on any machine.
            // Such an APK must not be shared: see the warning below.
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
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

// Loud warnings when a prod release build isn't ready to share.
gradle.taskGraph.whenReady {
    val buildsProdRelease = allTasks.any {
        it.project == project && it.name.contains("ProdRelease")
    }
    if (!buildsProdRelease) return@whenReady

    if (!hasReleaseKey) {
        System.err.println(
            "WARNING: android/key.properties is missing, so this prod release " +
                "is signed with the DEBUG key. Don't share it. See \"Releasing\" in the README."
        )
    }

    // Flutter hands `--dart-define`s to Gradle base64-encoded, comma-separated.
    val dartDefines = (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.filter { it.isNotEmpty() }
        ?.map { String(Base64.getDecoder().decode(it)) }
        .orEmpty()
    val overridesUrl = dartDefines.any { it.startsWith("API_BASE_URL=") }
    val flavorSource = rootProject.file("../lib/flavor.dart")
    val urlIsPlaceholder =
        flavorSource.exists() && flavorSource.readText().contains("PLACEHOLDER")
    if (urlIsPlaceholder && !overridesUrl) {
        System.err.println(
            "WARNING: this prod release talks to the PLACEHOLDER API URL in " +
                "lib/flavor.dart. Set the real one, or pass " +
                "--dart-define=API_BASE_URL=https://..., before a real release."
        )
    }
}
