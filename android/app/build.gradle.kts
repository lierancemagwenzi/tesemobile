import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
android {
    namespace = "com.smatechgroup.smacredit"
    compileSdk = flutter.compileSdkVersion
    ndkVersion="27.0.12077973"
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17

        isCoreLibraryDesugaringEnabled = true
    }

     kotlin {
        jvmToolchain(17)
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }


    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storePassword = keystoreProperties.getProperty("storePassword")

            // This assumes your .jks file is inside the android/app/ folder
            val stFile = keystoreProperties.getProperty("storeFile")
            if (stFile != null) {
                storeFile = file(stFile)
            }
        }
    }

    defaultConfig {
        // Overridden per-flavor below (see flavorDimensions/productFlavors) — this
        // default only applies if a variant somehow doesn't pick a flavor.
        applicationId = "com.smatechgroup.tese"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled=true

    }

    // White-label builds: same app, different backend/branding — see
    // lib/src/brand/app_brand.dart for the Dart-side counterpart (AppBrand.current
    // must be set to match, via the lib/main_tese.dart / lib/main_strima.dart entry
    // points) and android/app/src/<flavor>/ for the per-flavor app name, launcher
    // icon, deep-link hosts (AndroidManifest.xml overlay), and google-services.json.
    flavorDimensions += "brand"
    productFlavors {
        create("tese") {
            dimension = "brand"
            applicationId = "com.smatechgroup.tese"
        }
        create("strima") {
            dimension = "brand"
            applicationId = "com.smatechgroup.strima"
        }
    }

    buildTypes {
        release {
            ndk {
                debugSymbolLevel = "SYMBOL_TABLE"
            }

            isMinifyEnabled = true
            isShrinkResources = true
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("release")
        }
    }

    packaging {
        jniLibs {
            pickFirsts.add("**/*.so")
//            keepDebugSymbols.add("**/*.so")
//
//            // If it still fails, try adding this to avoid conflicts
//            pickFirsts.add("**/*.so")
//            doNotStrip.add("**/*.so")
        }
    }
}
dependencies {
    implementation(platform("com.google.firebase:firebase-bom:33.0.0"))
    implementation("com.google.firebase:firebase-analytics")
    implementation("com.google.firebase:firebase-crashlytics")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.3")
}
flutter {
    source = "../.."
}
