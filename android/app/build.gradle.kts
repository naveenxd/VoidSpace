plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "in.devh.voidx"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        // 'jvmTarget: String' is deprecated. Please migrate to the compilerOptions DSL.
        // Updated syntax for jvmTarget
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "in.devh.voidx"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // NOTE: the release keystore path/passwords below predate this cleanup and
    // are still committed; move them to key.properties/CI secrets and rotate.
    val releaseKeystore = file("/home/naveenxd/JKSKEYS/my-release-key.jks")

    signingConfigs {
        if (releaseKeystore.exists()) {
            create("release") {
                storeFile = releaseKeystore
                storePassword = "devhxd"
                keyAlias = "devhxd"
                keyPassword = "devhxd"
            }
        }
    }

    buildTypes {
        release {
            // Falls back to debug signing when the private keystore is absent
            // (other machines / CI), so `flutter build apk --release` works.
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

dependencies {
        implementation("androidx.sqlite:sqlite-bundled:2.6.0") 
}

flutter {
    source = "../.."
}