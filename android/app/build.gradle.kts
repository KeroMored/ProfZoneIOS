import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
 //   id("com.google.firebase.crashlytics")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// قراءة ملف key.properties بشكل مباشر وآمن للـ DSL الجديد
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

android {
    namespace = "com.mored.profzone"
    compileSdk = 36
    ndkVersion = "29.0.13846066" // ✅ Keep your working NDK version

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.mored.profzone"
        minSdk = flutter.minSdkVersion  // ✅ Android 6.0+ (supports Galaxy Tab A 2016)
        targetSdk = 36 // ✅ Updated to API 36 (Android 16 with 16KB support)
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        
        // ✅ Support for 16 KB page sizes
        ndk {
            abiFilters.clear()
            abiFilters.addAll(listOf("armeabi-v7a", "arm64-v8a", "x86", "x86_64"))
        }
    }

     signingConfigs {
        create("release") {
            // اكتب بياناتك هنا مباشرة لتفادي أي NullPointerException
            keyAlias = "upload"
            keyPassword = "123456"
            storePassword = "123456"
            
            // الكي موجود في مجلد android الرئيسي مباشرة
            storeFile = rootProject.file("upload-keystore.jks")
        }
    }

    buildTypes {
        release {
            // ربط الـ release بالـ signing config بشكل صريح
            signingConfig = signingConfigs.getByName("release")

            isMinifyEnabled = true
            isShrinkResources = true

            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
    packagingOptions {
        jniLibs {
            useLegacyPackaging = true
            // ✅ Keep all native libs for 16KB compatibility check
            pickFirsts.add("lib/*/libsqlite3.so")
            pickFirsts.add("lib/*/libpdfium.so")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
