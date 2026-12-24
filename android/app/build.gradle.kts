import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
 //   id("com.google.firebase.crashlytics")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// بيانات التوقيع بتتقرا من android/key.properties — الملف ده مش مرفوع على الريبو
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

// مسار ملف الكي: من storeFile في key.properties، وإلا بندور في المكانين المعتادين
val keystoreCandidates = mutableListOf<java.io.File>()
if (keystorePropertiesFile.exists()) {
    val configured = (keystoreProperties["storeFile"] as String?)?.trim().orEmpty()
    if (configured.isNotEmpty()) keystoreCandidates.add(rootProject.file(configured))
}
keystoreCandidates.add(rootProject.file("upload-keystore.jks"))
keystoreCandidates.add(file("upload-keystore.jks"))
val releaseKeystore = keystoreCandidates.firstOrNull { it.exists() }

// لو مفيش key.properties أو مفيش ملف كي، الـ release يتبني من غير توقيع
// بدل ما الـ build يقع على جهاز مفيهوش المفاتيح.
val hasReleaseSigning = keystorePropertiesFile.exists() && releaseKeystore != null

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
            // القيم دي بتيجي من android/key.properties (keyAlias / keyPassword /
            // storePassword / storeFile) — مفيش أي قيمة مكتوبة في الكود.
            val keystore = releaseKeystore
            if (keystore != null && keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storePassword = keystoreProperties["storePassword"] as String
                storeFile = keystore
            }
        }
    }

    buildTypes {
        release {
            // ربط الـ release بالـ signing config لما يكون فيه كي متاح
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }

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
