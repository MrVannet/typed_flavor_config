plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}


android {
    namespace = "com.example.my_example_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        resValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }


    defaultConfig {
        // Default application ID (overridden by productFlavors below)
        applicationId = "com.demoflavor.dev"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "default"
    productFlavors {
        create("dev") {
            dimension = "default"
            applicationId = "com.demoflavor.dev"
            resValue("string", "app_name", "My App dev")
        }
        create("staging") {
            dimension = "default"
            applicationId = "com.demoflavor.staging"
            resValue("string", "app_name", "My App staging")
        }
        create("uat") {
            dimension = "default"
            applicationId = "com.demoflavor.uat"
            resValue("string", "app_name", "My App uat")
        }
        create("prod") {
            dimension = "default"
            applicationId = "com.demoflavor.mobile"
            resValue("string", "app_name", "My App prod")
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
