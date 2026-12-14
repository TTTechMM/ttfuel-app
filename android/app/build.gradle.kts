import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

dependencies {
  // Import the Firebase BoM
  implementation(platform("com.google.firebase:firebase-bom:35.2.0"))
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
            // Without key.properties, a dev release falls back to the debug
            // key so `flutter run --flavor dev --release` works on any
            // machine. A prod release refuses to build instead (below).
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

// People download the prod APK over mobile data, so keep it small: leave out
// x86_64, which only emulators on Intel computers need, and compress the native
// libraries (Android unpacks them when it installs the app).
androidComponents {
    onVariants(
        selector().withFlavor("environment" to "prod").withBuildType("release")
    ) { variant ->
        variant.packaging.jniLibs.excludes.add("lib/x86_64/**")
        variant.packaging.jniLibs.useLegacyPackaging.set(true)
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

// Firebase is for prod only: google-services.json lives in src/prod, and the
// dev flavor (com.tttech.ttfuel.dev) has no Firebase app, so skip its step.
tasks.matching { it.name.startsWith("process") && it.name.contains("Dev") && it.name.endsWith("GoogleServices") }
    .configureEach { enabled = false }

// A prod release is signed with the release key or not built at all, and
// warns loudly while it still talks to the placeholder API URL.
gradle.taskGraph.whenReady {
    val buildsProdRelease = allTasks.any {
        it.project == project && it.name.contains("ProdRelease")
    }
    if (!buildsProdRelease) return@whenReady

    if (!hasReleaseKey) {
        throw GradleException(
            "android/key.properties is missing, so a prod release can't be signed " +
                "with the release key. Create it as \"Releasing\" in the README says, " +
                "or build the dev flavor instead."
        )
    }

    // Prod ignores --dart-define=API_BASE_URL, so only lib/flavor.dart counts.
    val flavorSource = rootProject.file("../lib/flavor.dart")
    val urlIsPlaceholder =
        flavorSource.exists() && flavorSource.readText().contains("PLACEHOLDER")
    if (urlIsPlaceholder) {
        System.err.println(
            "WARNING: this prod release talks to the PLACEHOLDER API URL in " +
                "lib/flavor.dart. Set the real prodApiBaseUrl there before a real release."
        )
    }
}
